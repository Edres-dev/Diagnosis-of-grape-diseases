# Model Training & Evaluation

This document covers how the two YOLOv8 models used by `grape-ai-service` were built: dataset preparation, preprocessing/augmentation, training configuration, and evaluation results. It complements [`README.md`](README.md), which documents the runtime inference API.

The system uses a **two-stage pipeline**, so two models were trained separately:

1. **Disease model** (`disease_best.pt`) — YOLOv8-seg, classifies/segments `black_rot`, `downy_mildew`, `powdery_mildew` on a grape leaf.
2. **Detector / leaf-verification model** (`detector_best.pt`) — YOLOv8-seg, confirms the photo is actually a grape leaf (`vines_leaf`) before the disease model runs.

---

## 1. Dataset Collection

The disease model was trained on the **Leaf Disease Dataset (LDD)** — *Leaf Diseases Dataset for Grape Diseases Object Detection and Instance Segmentation*, developed by the University of Parma. Grape-specific images were selected from LDD and uploaded to **Roboflow** for annotation management, preprocessing, and export.

Annotation was performed with **Label Studio** and reviewed by agricultural specialists to ensure labeling reliability and accurate boundaries between healthy and diseased regions.

![Dataset upload to Roboflow](docs/images/01-dataset-upload-roboflow.png)

## 2. Data Preprocessing

Agricultural photos vary in lighting, angle, and image size, so a preprocessing pass was applied before training to standardize inputs and improve the model's ability to generalize. Preprocessing goals:

- Improve image quality and reduce noise
- Standardize image dimensions to match YOLOv8's input requirements
- Increase data diversity to reduce overfitting on a limited dataset
- Preserve the visual features that matter for diagnosis (spots, discoloration) — augmentations were deliberately chosen to avoid distorting disease characteristics

### Data Augmentation

Applied in Roboflow, on top of the base dataset:

| Augmentation | Setting | Purpose |
|---|---|---|
| Flip | Horizontal and vertical | Leaf orientation invariance |
| Rotation | Random, −15° to +15° | Recognize leaves that aren't perfectly upright |
| Shear | Up to 10°, horizontal/vertical | Simulate different camera viewing angles |
| Brightness | −10% to +10% | Robustness to both dim and strong lighting |

![Preprocessing and augmentation settings](docs/images/02-preprocessing-augmentation.png)

### Format Conversion

Annotations were converted from **COCO** format to **YOLO** format, since YOLOv8 training expects the YOLO label format.

![COCO to YOLO format conversion](docs/images/03-format-conversion-coco-to-yolo.png)

### Train / Validation Split

The dataset was split **80% training / 20% validation**.

![Train/validation split](docs/images/04-train-val-split.png)

### Dataset Configuration (`data.yaml`)

Before training, a YOLO dataset config file was prepared, defining:

- `train` — path to training images
- `val` — path to validation images
- `nc` — number of classes
- `names` — class names the model learns to recognize

See [`model_AI/data.yaml.example`](model_AI/data.yaml.example) for the structure used.

![data.yaml configuration](docs/images/05-data-yaml-config.png)

## 3. Training Setup & Hyperparameters

The disease model uses **YOLOv8-seg** for instance segmentation (rather than plain bounding-box detection), since precisely outlining diseased regions on the leaf matters for the diagnosis.

| Setting | Value | Rationale |
|---|---|---|
| Base model | `yolov8m-seg.pt` (medium) | Strategic balance between accuracy and inference speed — larger capacity than the "nano/small" variants for learning complex disease patterns, without the cost of the largest variant |
| Image size (`imgsz`) | 640 × 640 | Balance between detail resolution and processing speed |
| Epochs | 100 | Enough full passes over the dataset to learn complex patterns |
| Batch size | 16 | Sized to fit the available GPU memory |
| Patience (early stopping) | 30 | Training stops automatically if performance doesn't improve for 30 consecutive epochs, preventing overfitting and saving compute time |
| Output location | Google Drive | Ensures training artifacts persist beyond the lifetime of the (cloud/notebook) training session |

![Training hyperparameters](docs/images/06-training-hyperparameters-code.png)

## 4. Monitoring Training

Training progress was tracked epoch-by-epoch through the live training log, which reports loss values, mAP, GPU utilization, and time per step — confirming the run completed successfully without errors.

![Training run monitoring](docs/images/07-training-run-monitoring.png)

## 5. Evaluation Results

Metrics compared between the first and final epoch on the validation set:

| Metric | Initial | Final |
|---|---|---|
| mAP50 (bounding box) | 34% | **60.3%** |
| mAP50 (mask / segmentation) | 33% | **58.3%** |
| Precision | — | **73.3%** |
| Recall | — | **54.2%** |

**Reading the results:**

- The **mAP50** scores (~0.60 box / ~0.58 mask) show solid improvement from the untrained baseline and reflect reasonable localization/segmentation quality given the complexity and size of the dataset.
- **Precision (73.3%)** is notably higher than **recall (54.2%)** — most of what the model flags as diseased is correct, but the model is conservative and misses some true disease cases. This is an explicit, known trade-off: the training used **confidence thresholds tuned toward precision** (see `CONF_THRES_DISEASE = 0.4` in `app.py`) to minimize false alarms, at the cost of some missed detections.
- The gap between precision and recall is the clearest lever for future improvement — mainly through a larger and more diverse training set.

### Field Testing

After training, the model was additionally tested against new field photos and reviewed with an agricultural expert. Diagnosis accuracy on grape leaves was good, but field testing surfaced an important failure mode: **the model misdiagnosed non-grape leaves (e.g. tomato) as diseased**, because some disease symptoms look visually similar across plant species.

| Misdiagnosis on a tomato leaf | Correct diagnosis on a grape leaf |
|---|---|
| ![False positive on tomato leaf](docs/images/08-test-false-positive-tomato-leaf.jpg) | ![Correct grape leaf diagnosis](docs/images/09-test-correct-grape-diagnosis.jpg) |

## 6. Fixing Cross-Species False Positives: The Leaf-Verification (Detector) Model

To prevent the disease model from running on the wrong kind of leaf, a **second model** was trained purely to answer: *"is this a grape leaf, or something else?"* — this became `detector_best.pt`, run as **stage one** of the pipeline (see [`app.py`](app.py)).

### Building the detector's dataset

Three source datasets were combined:

| Source | Content |
|---|---|
| Leaf Disease Dataset (LDD) | Grape leaf images |
| Roboflow | Tomato leaf images |
| Roboflow | Cucumber leaf images |

Since the datasets came from different sources and formats, a Python script was written to merge them into one unified dataset:

- Read each source's annotation files
- Relabel every image into just two unified classes: **`vines_leaf`** (grape) and **`other_leaf`** (everything else)
- Copy images into a single combined folder
- Regenerate image IDs and annotations
- Produce new train/validation/test splits for the merged dataset

![Merging datasets for the leaf-verification model](docs/images/10-leaf-verification-dataset-merge.png)

### Training and result

The same **YOLOv8-seg** architecture was used to train a binary classifier between grape leaves and other leaves. Once deployed as stage one of the pipeline, only images confirmed as grape leaves are passed on to the disease model — eliminating the tomato/cucumber false-positive issue and improving overall system reliability.

| Correctly identified as a grape leaf | Correctly identified as a non-grape leaf |
|---|---|
| ![Detector: grape leaf](docs/images/11-detector-grape-leaf-result.jpg) | ![Detector: other leaf](docs/images/12-detector-other-leaf-result.jpg) |

## 7. Deploying Both Models as One Service

The two trained models are combined into a single inference pipeline and exposed over HTTP via **FastAPI** (see [`app.py`](app.py) and the main [`README.md`](README.md#how-it-works) for the request/response contract):

1. Detector model rejects anything that isn't a grape leaf before any disease analysis runs.
2. Disease model then segments and classifies the diseased regions on confirmed grape-leaf images.

Model file paths are intentionally hard-coded constants in `app.py` rather than dynamically resolved, to keep the two-stage pipeline's behavior predictable and stable in production:

```python
DETECTOR_MODEL_PATH = "model_AI/detector_best.pt"
DISEASE_MODEL_PATH  = "model_AI/disease_best.pt"
```

## 8. Retraining Notes

If you retrain either model:

- Keep the class index mappings in `app.py` (`DETECTOR_CLASSES`, `DISEASE_CLASSES`) in sync with your `data.yaml` — a mismatch silently produces wrong labels instead of an error.
- The confidence thresholds (`CONF_THRES_DETECTOR`, `CONF_THRES_DISEASE`, `CONF_THRES_HEALTHY` in `app.py`) were tuned for the dataset described above; revisit them if you significantly change the training data or want a different precision/recall trade-off.
- Recall (54.2%) is the main known weak point — prioritize adding more diverse, real-world field images (varied lighting, angles, disease severity) over further hyperparameter tuning.
