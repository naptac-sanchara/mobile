# Sanchara

Flutter mobile client for trip tracking, companion management, and consent-aware background location.

![Sanchara](assets/Sanchara_logo.png)

## Stack

- **Flutter / Dart** — cross-platform UI
- **Firebase** — project config via FlutterFire (`firebase_options.dart`, platform service files)
- **Google Maps** — trip map views
- **Background location** — `geolocator`, `flutter_background_service`, local notifications
- **HTTP API** — auth, permissions, and trip ingestion against the Sanchara backend

## Features in this codebase

- Registration, OTP verification, and login
- Trip form, history, and map screens
- Companion list / form
- Consent dialog and settings for location, notifications, and background activity
- Dashboard and admin dashboard screens

## Setup

### Prerequisites

- Flutter SDK (stable, Dart `^3.8`)
- Android Studio / Xcode toolchains for device or emulator builds
- A Firebase project (API keys rotated; do not reuse old credentials)

### Configure secrets locally

Copy the example templates and fill in **your** values — never commit the real files:

```bash
cp .env.example .env
cp android/app/google-services.json.example android/app/google-services.json
cp ios/Runner/GoogleService-Info.plist.example ios/Runner/GoogleService-Info.plist
cp lib/firebase_options.dart.example lib/firebase_options.dart
```

Or regenerate Firebase config with FlutterFire:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

### Run

```bash
flutter pub get
flutter analyze
flutter run
```

## Project structure

```
lib/
  main.dart                 # App entry, routes
  firebase_options.dart     # FlutterFire options (local / generated)
  dialogs/                  # Consent UI
  screens/                  # Auth, trips, companions, dashboard, settings
  services/                 # Trip manager, API, consent, permissions
  widgets/                  # Shared widgets (e.g. bottom nav)
android/                    # Android host + Gradle
ios/                        # iOS host
assets/                     # Branding assets
test/                       # Widget tests
```

## License

MIT — see [LICENSE](LICENSE).
