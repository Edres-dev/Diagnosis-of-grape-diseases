# DOGD Mobile App

The farmer-facing **Flutter** application for the DOGD platform: capture a leaf photo, get an AI diagnosis, follow a step-by-step treatment plan, and receive weather-based disease-risk alerts.

## Features

- 📸 **Diagnosis** — capture or pick a photo, send it for AI analysis, and view the result with confidence score
- 🗂️ **Diagnosis history & details** — review past diagnoses and their outcomes
- 💊 **Treatment plans** — ordered steps with dosage, pesticide info, and safety notes; mark steps as executed and get reminders for the next dose
- 🔊 **Audio playback** — listen to treatment instructions via text-to-speech
- 🌾 **Farm management** — register farms with GPS location (Google Maps) to enable location-aware weather alerts
- 🌦️ **Weather-based agricultural advisor** — proactive risk warnings based on local conditions
- 📚 **Educational library** — browse disease/prevention/recommendation articles, mark favorites
- 🔔 **Push notifications** — Firebase Cloud Messaging for reminders and alerts
- 🔐 **Authentication** — Firebase Auth with email/password and Google sign-in
- 👤 **Profile & support** — user profile screen and in-app support/help screen

## Architecture

The app follows **Clean Architecture** organized by feature, with **Cubit** (`flutter_bloc`) for state management and **get_it** for dependency injection:

```
lib/
├── core/                # Shared infrastructure: API client, DI, error handling, shared widgets
└── features/
    ├── app/              # App shell / main navigation
    ├── auth/              # Login, registration, password reset
    ├── diagnosis/          # data / domain / presentation (Clean Architecture layers)
    ├── home/               # Home dashboard widgets
    ├── library/            # Educational content
    ├── notifications/      # In-app notifications
    ├── profile/            # User profile
    ├── support/             # Help/support screen
    └── weather/            # Weather + agricultural advisor
```

Each feature under `diagnosis`, `library`, `notifications`, and `profile` follows the same internal split:

- `data/` — remote/local data sources, models, repository implementations
- `domain/` — entities, repository interfaces, use cases
- `presentation/` — screens, Cubits/state, widgets

## Tech Stack

| Concern | Package(s) |
|---|---|
| State management | `flutter_bloc` (Cubit), `equatable` |
| Dependency injection | `get_it` |
| Networking | `http` |
| Auth | `firebase_auth`, `google_sign_in` |
| Push notifications | `firebase_messaging`, `flutter_local_notifications` |
| Location & maps | `geolocator`, `google_maps_flutter` |
| Audio / TTS | `flutter_tts`, `just_audio`, `audio_video_progress_bar` |
| Content rendering | `flutter_markdown`, `markdown` |
| Media | `image_picker`, `cached_network_image` |
| Local storage | `shared_preferences`, `path_provider` |
| PDF / sharing | `pdf`, `printing`, `share_plus` |

Supported platforms (present in the repo): **Android, iOS, Web, Windows, Linux, macOS**.

## Getting Started

### Prerequisites

- Flutter SDK (Dart `^3.8.1`, per `pubspec.yaml`)
- A Firebase project with **Authentication** and **Cloud Messaging** enabled
- A running instance of [`DOGD_API`](../DOGD_API/README.md)
- An [OpenWeather](https://openweathermap.org/api) API key (used for client-side weather features, if applicable)

### Setup

1. Configure environment values:
   ```bash
   cp dart_defines.example.json dart_defines.json
   ```
   Then set:
   ```json
   {
     "API_BASE_URL": "http://<your-api-host>:<port>",
     "OPENWEATHER_API_KEY": "your-openweather-api-key"
   }
   ```
   > `10.0.2.2` is the special address for reaching your host machine's `localhost` from the Android emulator.

2. Add your Firebase configuration files (not included in the repo):
   - `android/app/google-services.json`
   - `ios/Runner/GoogleService-Info.plist`

3. Install dependencies:
   ```bash
   flutter pub get
   ```

4. Run the app with the dart-defines file:
   ```bash
   flutter run --dart-define-from-file=dart_defines.json
   ```

### Testing

```bash
flutter test
```

## Notes

- `firebase.json` is present for FlutterFire CLI configuration; regenerate it with `flutterfire configure` if you point the app at your own Firebase project.
- Notification handling relies on both `firebase_messaging` (remote push) and `flutter_local_notifications` (local scheduling for reminders).
