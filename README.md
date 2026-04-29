# 🍇 DOGD — Diagnosis of Grape Diseases

**An AI-powered, end-to-end platform that helps farmers detect grape leaf diseases from a photo, get a treatment plan, and stay ahead of weather-driven outbreaks — with a mobile app, a REST API, a computer-vision microservice, and an admin console.**

[![.NET](https://img.shields.io/badge/.NET-9.0-512BD4?logo=dotnet)](#-backend-api-dogd_api)
[![Flutter](https://img.shields.io/badge/Flutter-Dart%203.8-02569B?logo=flutter)](#-mobile-app-flutter_application_55555)
[![FastAPI](https://img.shields.io/badge/FastAPI-YOLOv8-009688?logo=fastapi)](#-ai-service-grape-ai-service)
[![React](https://img.shields.io/badge/React-19%20%2B%20TypeScript-61DAFB?logo=react)](#-admin-panel-my-ts-app)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

---

## 📖 Overview

Grape farmers often only find out about leaf diseases like **black rot**, **downy mildew**, or **powdery mildew** once the damage is already visible and hard to reverse. DOGD closes that gap by putting a computer-vision diagnosis tool directly in the farmer's pocket.

A farmer takes a photo of a leaf in the mobile app. The photo is verified as a grape leaf, then screened for disease by a two-stage YOLOv8 pipeline. If a disease is found, the system returns a confidence score and generates a step-by-step treatment plan — complete with dosage, safety notes, and automated reminders for the next application. In parallel, the platform watches local weather conditions and proactively warns farmers when temperature and humidity create ideal conditions for an outbreak.

An admin panel lets agronomists manage the disease catalog, treatment protocols, and an educational content library — no redeploy required.

## ✨ Key Features

**For farmers (mobile app)**
- 📸 Photo-based leaf diagnosis (two-stage AI: "is this a grape leaf?" → "which disease, if any?")
- 🩺 Diagnosis history and detailed reports per case
- 💊 Step-by-step treatment plans with dosage, safety instructions, and text-to-speech playback
- ⏰ Automated dose reminders and treatment-progress tracking
- 🌦️ Farm-level weather monitoring with disease-risk alerts
- 📚 Searchable educational library (diseases, prevention, recommendations)
- 🔔 Push notifications (Firebase Cloud Messaging)
- 🔐 Firebase Authentication (email + Google sign-in)

**For agronomists / admins (web panel)**
- 🦠 Manage the disease catalog and reference images
- 📋 Build and edit treatment plans and their ordered steps
- 📚 Manage library categories and articles
- 🔑 Secure JWT-based admin login

**Platform-wide**
- 🤖 Custom-trained YOLOv8 models for leaf detection and disease segmentation
- ⚙️ Background jobs (Hangfire) for hourly weather checks and treatment reminders
- 🌐 Clean REST API consumed by both the mobile app and the admin panel

## 🖼️ Screenshots

### Mobile App

| Home | Login | Library |
|---|---|---|
| ![Home](docs/screenshots/home.jpg) | ![Login](docs/screenshots/mobile-login.jpg) | ![Library](docs/screenshots/mobile-library.jpg) |

| Diagnosis | Diagnosis Result | Treatment Plan |
|---|---|---|
| ![Diagnosis](docs/screenshots/mobile-diagnosis.jpg) | ![Diagnosis Result](docs/screenshots/mobile-diagnosis-result.jpg) | ![Treatment Plan](docs/screenshots/mobile-treatment-plan.jpg) |

| Weather | Notifications | Logs |
|---|---|---|
| ![Weather](docs/screenshots/mobile-weather.jpg) | ![Notifications](docs/screenshots/mobile-noti.jpg) | ![Logs](docs/screenshots/mobile-logs.jpg) |

### Admin Panel

| Library | Treatment Management |
|---|---|
| ![Admin Library](docs/screenshots/admin-library.png) | ![Admin Treatment](docs/screenshots/admin-treatment-management.png) |

## 🏗️ System Architecture

```mermaid
flowchart LR
    subgraph Client Apps
        A[📱 Flutter Mobile App]
        B[💻 React Admin Panel]
    end

    subgraph Backend
        C[DOGD_API<br/>ASP.NET Core 9]
        D[(SQL Server)]
        H[Hangfire Jobs<br/>Weather + Reminders]
    end

    subgraph AI
        E[grape-ai-service<br/>FastAPI + YOLOv8]
    end

    F[Firebase<br/>Auth + FCM]
    G[OpenWeather API]

    A -- REST/JSON --> C
    B -- REST/JSON --> C
    C -- image upload --> E
    E -- diagnosis result --> C
    C <--> D
    C -- push tokens/notifications --> F
    C -- current weather --> G
    H --> C
```

Diagnosis flow in short: **mobile app → DOGD_API → grape-ai-service (YOLOv8 detector + disease model) → diagnosis stored → treatment plan returned → reminders scheduled via Hangfire → push notifications via Firebase.**

See [`ARCHITECTURE.md`](ARCHITECTURE.md) for a deeper breakdown of the data model, request flow, and background jobs.

## 🧰 Tech Stack

| Layer | Technology |
|---|---|
| Mobile app | Flutter (Dart), Bloc/Cubit, Clean Architecture, Firebase Auth/Messaging, Google Maps, `flutter_tts` |
| Backend API | ASP.NET Core 9 (C#), Entity Framework Core 9, SQL Server, JWT auth, Hangfire, FirebaseAdmin SDK |
| AI microservice | Python, FastAPI, Ultralytics YOLOv8, PyTorch, OpenCV |
| Admin panel | React 19, TypeScript, Vite, Zustand, Tailwind CSS, Radix UI / shadcn-style components |
| Infra / cross-cutting | Firebase (Auth, Cloud Messaging), OpenWeather API, SQL Server (also used as the Hangfire job store) |

## 📂 Repository Structure

```
Diagnosis-of-grape-diseases-main/
├── DOGD_API/                  # ASP.NET Core 9 REST API (core backend)
├── grape-ai-service/          # FastAPI + YOLOv8 computer-vision microservice
├── flutter_application_55555/ # Flutter mobile app (farmer-facing)
├── my-ts-app/                 # React + TypeScript admin panel
├── ARCHITECTURE.md            # System design, data model, request flows
├── CONTRIBUTING.md            # Contribution guidelines
└── LICENSE
```

Each component has its own README with detailed setup instructions:

- [`DOGD_API/README.md`](DOGD_API/README.md)
- [`grape-ai-service/README.md`](grape-ai-service/README.md) — includes [`MODEL_TRAINING.md`](grape-ai-service/MODEL_TRAINING.md) (dataset, preprocessing, hyperparameters, evaluation results)
- [`flutter_application_55555/README.md`](flutter_application_55555/README.md)
- [`my-ts-app/README.md`](my-ts-app/README.md)

## 🚀 Getting Started

### Prerequisites

| Component | Requirement |
|---|---|
| DOGD_API | [.NET 9 SDK](https://dotnet.microsoft.com/download), SQL Server or LocalDB |
| grape-ai-service | Python 3.10+, trained YOLOv8 weight files (hosted on [Hugging Face Hub](https://huggingface.co), fetched via `scripts/download_models.py`) |
| flutter_application_55555 | Flutter SDK, a Firebase project (Auth + Messaging) |
| my-ts-app | Node.js 18+ |

### Recommended startup order

1. **AI service** — so the API has something to call for diagnosis.
   ```bash
   cd grape-ai-service
   pip install -r requirements.txt
   python scripts/download_models.py   # fetches detector_best.pt / disease_best.pt from Hugging Face Hub
   python app.py                        # runs on http://localhost:8000
   ```
2. **Backend API**
   ```bash
   cd DOGD_API
   cp appsettings.Local.example.json appsettings.Local.json   # fill in secrets locally
   dotnet ef database update
   dotnet run
   ```
3. **Admin panel**
   ```bash
   cd my-ts-app
   cp .env.example .env   # set VITE_API_URL
   npm install
   npm run dev
   ```
4. **Mobile app**
   ```bash
   cd flutter_application_55555
   cp dart_defines.example.json dart_defines.json   # set API_BASE_URL, OPENWEATHER_API_KEY
   flutter pub get
   flutter run --dart-define-from-file=dart_defines.json
   ```

Full configuration keys, environment variables, and troubleshooting notes live in each component's README.

## 🔌 API at a Glance

The backend exposes REST resources for diagnosis, diseases, treatment plans, farms, the content library, notifications, and admin auth. See [`DOGD_API/README.md`](DOGD_API/README.md#-api-endpoints) for the full endpoint reference.

## 🗺️ Roadmap Ideas

- [ ] Replace the placeholder text-to-speech service with a production TTS provider
- [ ] Add automated tests for the AI service and the API
- [ ] CI/CD pipeline (build + test on push)
- [ ] Add API versioning and OpenAPI/Swagger UI in production

## 🤝 Contributing

Contributions, issues, and feature requests are welcome. Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) before opening a pull request.

## 📄 License

This project is licensed under the [MIT License](LICENSE).

## 🎓 About

This project was built as a graduation project focused on applying computer vision and full-stack engineering to a real agricultural problem: helping grape farmers catch and treat leaf disease early.
