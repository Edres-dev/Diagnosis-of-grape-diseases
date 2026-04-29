# DOGD_API

The core backend for the DOGD platform — an **ASP.NET Core 9** Web API that handles authentication, diagnosis orchestration, treatment plans, the content library, farms, weather-based alerts, and push notifications. It is the single source of truth consumed by both the Flutter mobile app and the React admin panel.

## Tech Stack

- **ASP.NET Core 9** (C#) — Web API
- **Entity Framework Core 9** + **SQL Server** — persistence
- **JWT Bearer Authentication** — admin login
- **Firebase Admin SDK** — verifying end-user identity and sending push notifications
- **Hangfire** (SQL Server storage) — background jobs and dashboard
- **BCrypt.Net** — admin password hashing
- **MailKit** — email capability

## Project Structure

```
DOGD_API/
├── Application/
│   ├── BackgroundJobs/     # Hangfire jobs (weather monitoring, treatment reminders)
│   ├── DTOs/               # Request/response models, grouped by feature
│   └── Services/           # Business logic (AI client, auth, diagnosis, library, weather, ...)
├── Controllers/            # Thin HTTP endpoints, grouped by resource
│   └── Admin/               # Admin-only endpoints (auth, treatment plan management)
├── Data/                   # AppDbContext, admin seeding
├── Migrations/             # EF Core migrations
├── Models/                 # EF Core entities
└── Program.cs              # Composition root / startup
```

## Getting Started

### Prerequisites

- [.NET 9 SDK](https://dotnet.microsoft.com/download)
- SQL Server (LocalDB is fine for local development)
- A running instance of [`grape-ai-service`](../grape-ai-service/README.md) for diagnosis to work end-to-end

### Setup

1. Copy the local settings template and fill in your own secrets:
   ```bash
   cp appsettings.Local.example.json appsettings.Local.json
   ```
   `appsettings.Local.json` is git-ignored and layered on top of `appsettings.json` at startup.

2. Apply database migrations:
   ```bash
   dotnet ef database update
   ```

3. Run the API:
   ```bash
   dotnet run
   ```

On first run, an initial admin account is seeded from the `InitialAdmin` configuration section.

## Configuration Reference

All of the following live under `appsettings.Local.json` (or environment variables in production):

| Key | Description |
|---|---|
| `ConnectionStrings:DefaultConnection` | SQL Server connection string (also used by Hangfire's job store) |
| `Jwt:Key` | Signing key for admin JWTs — must be a long random secret |
| `Jwt:Issuer` / `Jwt:Audience` | JWT issuer/audience claims |
| `Jwt:ExpMinutes` | Admin token lifetime in minutes |
| `InitialAdmin:Username` / `InitialAdmin:Password` | Seeded on first startup if no admin exists |
| `OpenWeather:ApiKey` | API key for [OpenWeatherMap](https://openweathermap.org/api), used by the weather monitoring job |
| `Firebase:CredentialsPath` | Path to a Firebase service-account JSON file (enables auth verification and push notifications) |
| `Cors:AllowedOrigins` | Array of allowed origins for the admin panel / mobile app |
| `AIService:BaseUrl` | Base URL of the `grape-ai-service` instance (default `http://127.0.0.1:8000/`) |

> If `Firebase:CredentialsPath` isn't set or the file isn't found, the app still starts, but Firebase-dependent features (auth verification, push notifications) stay disabled and a warning is logged.

## API Endpoints

All routes are prefixed with `/api` unless noted otherwise.

### Diagnosis

| Method | Route | Description |
|---|---|---|
| `POST` | `/api/diagnosis/analyze` | Upload a leaf photo for AI diagnosis |
| `GET` | `/api/diagnosis/last?userId=` | Get a user's most recent diagnosis |

### Diseases (admin-managed catalog)

| Method | Route | Description |
|---|---|---|
| `GET` | `/api/disease` | List all diseases |
| `GET` | `/api/disease/{id}` | Get a disease by ID |
| `POST` | `/api/disease` | Create a disease (JSON) |
| `POST` | `/api/disease` (form) | Create a disease with an uploaded image |
| `PUT` | `/api/disease/{id}` | Update a disease (JSON or form + image) |
| `GET` | `/api/disease/{id}/reference-images` | List reference images |
| `POST` | `/api/disease/{id}/reference-images` | Upload reference images |
| `DELETE` | `/api/disease/{id}/reference-images/{imageId}` | Delete a reference image |

### Treatment (farmer-facing)

| Method | Route | Description |
|---|---|---|
| `GET` | `/api/treatment/plan/{diagnosisId}` | Get the treatment plan for a diagnosis |
| `POST` | `/api/treatment/execute-step/{diagnosisId}` | Log execution of a treatment step |
| `GET` | `/api/treatment/tts/plan/{diagnosisId}` | Get audio (text-to-speech) for the plan |

### Treatment Plans (admin)

| Method | Route | Description |
|---|---|---|
| `GET` | `/api/admin/treatment-plans/{planId}` | Get a plan |
| `GET` | `/api/admin/treatment-plans/by-disease/{diseaseId}` | Get a plan by disease |
| `POST` | `/api/admin/treatment-plans` | Create a plan |
| `PUT` | `/api/admin/treatment-plans` | Update a plan |
| `DELETE` | `/api/admin/treatment-plans/{planId}` | Delete a plan |
| `GET` | `/api/admin/treatment-plans/{planId}/steps` | List steps |
| `POST` | `/api/admin/treatment-plans/steps` | Add a step |
| `PUT` | `/api/admin/treatment-plans/steps` | Update a step |

### Farms

| Method | Route | Description |
|---|---|---|
| `GET` | `/api/farms?userId=` | List a user's farms |
| `GET` | `/api/farms/{id}` | Get a farm |
| `POST` | `/api/farms` | Register a farm (used for weather monitoring) |
| `DELETE` | `/api/farms/{id}` | Remove a farm |

### Library (educational content)

| Method | Route | Description |
|---|---|---|
| `GET` | `/api/librarycategory` | List categories |
| `POST` | `/api/librarycategory` | Create a category |
| `GET` | `/api/library/category/{categoryId}/items` | List items in a category |
| `GET` | `/api/library/item/{id}` | Get an item |
| `POST` | `/api/library/item` | Create an item (with optional image) |
| `PUT` | `/api/library/item/{id}` | Update an item |
| `DELETE` | `/api/library/item/{id}` | Delete an item |

### Notifications

| Method | Route | Description |
|---|---|---|
| `POST` | `/api/notification/register-token` | Register a device's FCM token |
| `POST` | `/api/notification/send-user` | Send a notification to one user |
| `POST` | `/api/notification/send-all` | Broadcast to all users |
| `GET` | `/api/notifications/{userId}` | Get a user's notifications |
| `GET` | `/api/notifications/unread-count?userId=` | Get unread count |

### Users & Admin Auth

| Method | Route | Description |
|---|---|---|
| `POST` | `/api/user/firebase-register` | Sync a Firebase-authenticated user into the local DB |
| `GET` | `/api/user/me?firebaseUid=` | Get the current user's profile |
| `POST` | `/api/admin/auth/login` | Admin login → returns a JWT |

### Agricultural Logs

| Method | Route | Description |
|---|---|---|
| `GET` | `/api/agriculturallog/{userId}/history` | Diagnosis history for a user |
| `GET` | `/api/agriculturallog/diagnosis/{diagnosisId}` | Full details for one diagnosis |

## Background Jobs

- **`WeatherMonitoringJob`** runs hourly, checking each registered farm's local weather against per-disease risk thresholds and notifying at-risk users.
- **`TreatmentReminderJob`** schedules the next dose reminder after a treatment step is executed.

Job status can be inspected at `/hangfire` once the API is running.

## Database Migrations

```bash
# Add a new migration after changing a model
dotnet ef migrations add <MigrationName>

# Apply pending migrations
dotnet ef database update
```
