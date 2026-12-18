# Firebase Environment & Configuration Guide

This document defines how **Murlidhar Ceramic** separates development and production Firebase environments and enforces that production builds never run in mock mode.

## 1. Registered Platform Identifiers

| Platform | Identifier | Source |
| :--- | :--- | :--- |
| Android | `com.murlidhar.ceramic.murlidhar_ceramic` | `android/app/build.gradle.kts` |
| iOS | `com.murlidhar.ceramic.murlidharCeramic` | `ios/Runner.xcodeproj/project.pbxproj` |

## 2. Environment Separation (`APP_ENV` and `USE_MOCK`)

`AppEnvironment` (`lib/core/config/app_environment.dart`) controls environment selection via `--dart-define`:

| Build Type / Command | `APP_ENV` | `USE_MOCK` | Behavior |
| :--- | :--- | :--- | :--- |
| Local dev (default debug) | `dev` | `true` (default in debug) | Mock repositories active; Firebase init skipped |
| Local dev (live Firebase) | `dev` | `false` | Connects to **dev** Firebase project |
| Production / Release build | `prod` | `false` (enforced) | Connects to **prod** Firebase project |
| Any build with `USE_MOCK=true` + (`prod` or `--release`) | Any | `true` | **Fails closed** with `StateError` on startup |

### Run / Build Commands

```bash
# Development with mock data (debug only)
flutter run

# Development against dev Firebase project
flutter run --dart-define=APP_ENV=dev --dart-define=USE_MOCK=false

# Production release build (mock mode forbidden)
flutter build appbundle --release --dart-define=APP_ENV=prod --dart-define=USE_MOCK=false
```

## 3. Firebase Project Setup (Dev & Prod)

Create two separate Firebase projects:
1. **Development:** e.g. `murlidhar-ceramic-dev`
2. **Production:** e.g. `murlidhar-ceramic-prod`

Register Android (`com.murlidhar.ceramic.murlidhar_ceramic`) and iOS (`com.murlidhar.ceramic.murlidharCeramic`) apps in each project, then run FlutterFire CLI:

```bash
# Development configuration
flutterfire configure --project=murlidhar-ceramic-dev --out=lib/firebase_options_dev.dart

# Production configuration
flutterfire configure --project=murlidhar-ceramic-prod --out=lib/firebase_options_prod.dart
```

Place `google-services.json` in `android/app/src/dev/` and `android/app/src/prod/` (using Android product flavors) and enable `id("com.google.gms.google-services")` in `android/app/build.gradle.kts` once the config files are present.

## 4. Credential & Secret Hygiene

- **Client config values** (`apiKey`, `appId`, `projectId`, `messagingSenderId`) in `google-services.json` / `GoogleService-Info.plist` / `FirebaseOptions` are public client identifiers, not backend secrets.
- **Never** include Firebase Admin SDK service-account JSON files (`*firebase-adminsdk*.json`, `service-account*.json`), private keys, or `.env` secrets in the Flutter app or commit them to Git (enforced in `.gitignore`).
