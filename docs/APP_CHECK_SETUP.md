# Firebase App Check Setup & Rollout Guide

Firebase App Check adds application/device attestation signals to Firebase requests so unauthorized or modified clients are harder to abuse. **App Check does not replace Firebase Authentication, Firestore Security Rules, or Cloud Functions rate limiting.**

## 1. Platform Attestation Providers

| Platform | Development (`APP_ENV=dev`, debug) | Production (`APP_ENV=prod` or `--release`) |
| :--- | :--- | :--- |
| Android | `AndroidDebugProvider` | `AndroidPlayIntegrityProvider` |
| iOS / macOS | `AppleDebugProvider` | `AppleAppAttestWithDeviceCheckFallbackProvider` |
| Web (Chrome) | `WebDebugProvider` (or `ReCaptchaV3Provider` if key provided) | `ReCaptchaV3Provider` (requires `--dart-define=RECAPTCHA_SITE_KEY=...`) |
| Windows | `WindowsDebugProvider` | `WindowsDebugProvider` (no production attestation provider available) |

## 2. Rollout Steps (Monitor Before Enforcing)

1. **Register Apps in Firebase Console → Build → App Check:**
   - **Android:** Register Play Integrity with your release SHA-256 certificate fingerprint.
   - **iOS:** Register App Attest (with DeviceCheck fallback) in Apple Developer + Firebase Console.
   - **Web:** Register a reCAPTCHA v3 site key and pass it at build time:
     ```bash
     flutter build web --release --dart-define=APP_ENV=prod --dart-define=USE_MOCK=false --dart-define=RECAPTCHA_SITE_KEY=<your-site-key>
     ```
2. **Development Testing:**
   - Run the app in dev mode; copy the App Check debug token printed in logs and register it under **App Check → Apps → Manage debug tokens** in `murlidhar-ceramic-dev`.
3. **Monitor Metrics:**
   - In **Firebase Console → App Check → Metrics**, verify that legitimate requests show **Verified** tokens before turning on enforcement.
4. **Enable Enforcement (Only After Verification):**
   - Enable App Check enforcement for **Cloud Firestore** and **Firebase Authentication** in the Firebase Console.
   - Set `ENFORCE_APP_CHECK=true` in `functions/.env` (or Cloud Functions environment config) and redeploy `functions/`.
