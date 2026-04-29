# Architecture

This document describes how the four DOGD components fit together, the core data model, and the background processes that keep the system reactive.

## 1. Components

| Component | Role | Talks to |
|---|---|---|
| `flutter_application_55555` | Farmer-facing mobile client | `DOGD_API` (REST), Firebase (Auth, FCM) |
| `my-ts-app` | Admin web console | `DOGD_API` (REST) |
| `DOGD_API` | Core backend: business logic, persistence, auth, jobs | SQL Server, `grape-ai-service`, Firebase Admin SDK, OpenWeather API |
| `grape-ai-service` | Stateless computer-vision inference service | Called by `DOGD_API` only |

`grape-ai-service` has no database and no knowledge of users, farms, or treatment plans — it only receives an image and returns a diagnosis verdict. This keeps the ML component swappable and independently scalable/deployable from the business backend.

## 2. Diagnosis Request Flow

```mermaid
sequenceDiagram
    participant U as Farmer (Flutter app)
    participant API as DOGD_API
    participant AI as grape-ai-service
    participant DB as SQL Server

    U->>API: POST /api/diagnosis/analyze (leaf photo)
    API->>AI: POST /diagnose (multipart image)
    AI->>AI: Stage 1 - YOLOv8 detector (is this a grape leaf?)
    AI->>AI: Stage 2 - YOLOv8 segmentation (disease classification)
    AI-->>API: { status, class, confidence, final_report }
    API->>DB: Save Diagnosis (+ link to Disease, TreatmentPlan)
    API-->>U: Diagnosis result + treatment plan reference
    U->>API: GET /api/treatment/plan/{diagnosisId}
    API->>DB: Read TreatmentPlan + Steps
    API-->>U: Ordered treatment steps (dosage, safety info)
```

The AI service returns one of four statuses:

- `not_grape` — the image doesn't contain a recognizable grape leaf
- `disease_detected` — a disease was found, with a class name and confidence
- `disease_not_detected` — a leaf was found and looks healthy
- `uncertain` — a leaf was found but the model isn't confident either way

## 3. Core Data Model

```mermaid
erDiagram
    USER ||--o{ FARM : owns
    USER ||--o{ DIAGNOSIS : requests
    DIAGNOSIS }o--|| DISEASE : classified_as
    DIAGNOSIS ||--o{ TREATMENT_EXECUTION : logs
    DISEASE ||--o| TREATMENT_PLAN : has
    DISEASE ||--o{ REFERENCE_IMAGE : has
    TREATMENT_PLAN ||--o{ TREATMENT_STEP : contains
    LIBRARY_CATEGORY ||--o{ LIBRARY_ITEM : contains
    USER ||--o{ NOTIFICATION : receives
    USER ||--o{ NOTIFICATION_SUBSCRIPTION : configures
```

Key entities:

- **User** — synced from Firebase Auth (`FirebaseUid`), holds FCM token for push notifications.
- **Farm** — a user's registered plot with GPS coordinates, used for weather monitoring.
- **Diagnosis** — one photo-analysis event: image, confidence, resulting disease, and status (`Not_Treated` / `In_Progress` / `Treated`).
- **Disease** — the catalog entry (name, description, reference images) an admin manages.
- **TreatmentPlan / TreatmentStep** — an ordered protocol per disease, each step with pesticide, dosage, mix quantity, and safety notes.
- **TreatmentExecution** — a logged application of a treatment step, used to compute the next reminder date.
- **DiseaseWeatherRule** — temperature/humidity thresholds per disease used by the weather job to raise proactive alerts.
- **LibraryCategory / LibraryItem** — educational content shown in the app.
- **Notification / NotificationSubscription** — push-notification history and per-user opt-in preferences.
- **Admin** — separate identity used only by the admin panel (JWT login, bcrypt-hashed password).

## 4. Background Jobs (Hangfire)

| Job | Schedule | Purpose |
|---|---|---|
| `WeatherMonitoringJob` | Hourly | Pulls current weather per registered farm from OpenWeather and compares it against `DiseaseWeatherRule` thresholds; sends a push notification when conditions favor an outbreak. |
| `TreatmentReminderJob` | Triggered per treatment execution | Schedules the next dose reminder based on the plan's `DoseIntervalDays`. |

Hangfire uses the same SQL Server database as the main application and exposes a dashboard (`/hangfire`) for inspecting job history.

## 5. Authentication Model

Two independent identity flows exist by design:

- **End users (farmers):** authenticate via **Firebase Authentication** (email/password or Google). `DOGD_API` verifies the Firebase ID token and links it to a local `User` row (`FirebaseUid`).
- **Admins:** authenticate against a **local `Admin` table** with a bcrypt-hashed password and receive a **JWT** issued by `DOGD_API` (`AdminAuthController`). This keeps the admin panel independent of Firebase and avoids giving admin accounts client-side Firebase tokens.

## 6. Why a Separate AI Microservice?

- **Independent scaling** — inference is CPU/GPU-heavy and can be scaled or deployed separately from the transactional API.
- **Language fit** — Python has first-class support for YOLOv8/Ultralytics and PyTorch; C# does not need to host that runtime.
- **Replaceability** — the model pipeline can be retrained or swapped without touching business logic, as long as the `/diagnose` contract is preserved.
