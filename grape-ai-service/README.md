# grape-ai-service

A stateless **FastAPI** microservice that performs two-stage computer-vision inference on grape leaf photos using **YOLOv8** (Ultralytics). It is called by [`DOGD_API`](../DOGD_API/README.md) and has no database or knowledge of users — its only job is: *"given this image, what disease (if any) does this grape leaf have?"*

## How It Works

The service runs two YOLOv8 models in sequence:

1. **Detector model** (`detector_best.pt`) — confirms the image actually contains a grape leaf (as opposed to some other object or plant) before doing any disease analysis.
2. **Disease model** (`disease_best.pt`) — a segmentation model that identifies disease regions on the leaf and classifies them as one of three diseases.

```mermaid
flowchart TD
    A[Uploaded image] --> B{Detector model:<br/>is this a grape leaf?}
    B -- no --> C[status: not_grape]
    B -- yes --> D{Disease model:<br/>segment + classify}
    D -- disease found, conf ≥ threshold --> E[status: disease_detected]
    D -- healthy, conf ≥ threshold --> F[status: disease_not_detected]
    D -- no confident signal --> G[status: uncertain]
```

Detected diseases:

| Class (English) | Class (Arabic, returned to clients) |
|---|---|
| `black_rot` | العفن الأسود |
| `downy_mildew` | البياض الزغبي |
| `powdery_mildew` | البياض الدقيقي |

> The service returns human-readable `message` and `final_report` fields in Arabic, since the end users of the mobile app are Arabic-speaking farmers. The `status` and `class` machine-readable fields stay in English/snake_case for easy integration.

## Confidence Thresholds

| Threshold | Value | Purpose |
|---|---|---|
| `CONF_THRES_DETECTOR` | 0.7 | Minimum confidence to accept "this is a grape leaf" |
| `CONF_THRES_DISEASE` | 0.4 | Minimum confidence to report a specific disease |
| `CONF_THRES_HEALTHY` | 0.6 | Minimum confidence to report "no disease detected" |

Detected masks are also sanity-checked (`valid_mask`) to reject masks that are effectively noise or cover almost the entire frame.

## API

### `POST /diagnose`

**Request:** `multipart/form-data` with a single `file` field containing the image.

**Response:**

```json
{
  "status": "disease_detected",
  "detected_object": "الورقة",
  "class": "البياض الزغبي",
  "confidence": 87.42,
  "message": "تم اكتشاف مرض.",
  "final_report": "تم اكتشاف مرض البياض الزغبي في الورقة."
}
```

`status` will be one of: `not_grape`, `disease_detected`, `disease_not_detected`, `uncertain`.

## Setup

### Prerequisites

- Python 3.10+
- Trained YOLOv8 weight files: `model_AI/detector_best.pt` and `model_AI/disease_best.pt` — hosted on **Hugging Face Hub** (not committed to Git; see [`model_AI/README.md`](model_AI/README.md) for how to download or publish them)
- Optional: an NVIDIA GPU + CUDA for faster inference (the service automatically falls back to CPU if none is available)

### Install & Run

```bash
pip install -r requirements.txt

# Download the trained weights from Hugging Face Hub into model_AI/
python scripts/download_models.py

python app.py
```

The service starts on `http://0.0.0.0:8000`. Point `DOGD_API`'s `AIService:BaseUrl` configuration at this address.

### Dependencies

```
ultralytics
torch
opencv-python
fastapi
uvicorn
numpy
huggingface_hub
```

## Model Training & Evaluation

For how `detector_best.pt` and `disease_best.pt` were actually trained — dataset sourcing, preprocessing/augmentation, hyperparameters, accuracy metrics, and how the cross-species false-positive issue was solved — see [`MODEL_TRAINING.md`](MODEL_TRAINING.md).

## Notes for Model Training / Retraining

If you retrain the models, make sure the class index mappings in `app.py` (`DETECTOR_CLASSES`, `DISEASE_CLASSES`) match the classes defined in your `data.yaml` — a mismatch here will silently produce wrong labels rather than an error.
