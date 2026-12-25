# Production Security Review & Release Readiness Checklist

Use this checklist before publishing **Murlidhar Ceramic** to production (`APP_ENV=prod`, `USE_MOCK=false`).

## Code & Build Verification (Completed in Repository)

- [x] **Mock mode disabled in production:** `AppEnvironment.isMockMode` is `false` for `APP_ENV=prod` and `kReleaseMode`; `AppEnvironment.validate()` fails closed if `USE_MOCK=true` is passed.
- [x] **No mock credentials or OTP bypasses:** `OtpScreen`, `123456` OTP bypass, and `admin@murlidhar.com` / `admin123` are removed.
- [x] **Admin RBAC & route protection:** `routerProvider` (`adminRouteRedirect`) guards `/admin/*`, `FirebaseAuthRepository` verifies Custom Claim `admin == true`, and `scripts/set_admin_claim.js` provisions/revokes admins.
- [x] **Firestore Security Rules:** Deny-by-default `firestore.rules` enforces UID ownership on `users` and `enquiries`, `admin == true` on `products`/`categories`, and denies client access to `rate_limits` and `audit_logs`.
- [x] **Storage:** Verified `firebase_storage` is not used.
- [x] **Local storage & logging:** `LocalSessionStorage` scrubs legacy `mc_logged_in_*` keys and clears enquiry caches on logout; zero PII in logs.
- [x] **External integrations:** `ExternalUrlValidator` allowlists `https`, `whatsapp://send`, and `tel` URIs and sanitizes outbound WhatsApp messages.
- [x] **Android release signing:** `android/app/build.gradle.kts` reads `android/key.properties` when present and enables `isMinifyEnabled` / `isShrinkResources`.

## Operator Pre-Release Actions (Required in Firebase / Google Cloud / Build Machine)

1. **Create `murlidhar-ceramic-prod` Firebase project** and configure `google-services.json` / `GoogleService-Info.plist` / `firebase_options_prod.dart`.
2. **Deploy Firestore Rules & Indexes to prod:**
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes --project murlidhar-ceramic-prod
   ```
3. **Run Firestore Rules Emulator Tests (requires Java + Firebase CLI):**
   ```bash
   firebase emulators:exec --only firestore "node test/firestore_rules_test.js"
   ```
4. **Provision Production Admin UID:**
   ```bash
   GOOGLE_APPLICATION_CREDENTIALS=/path/to/prod-sa.json node scripts/set_admin_claim.js <ADMIN_UID> grant
   ```
5. **Deploy Cloud Functions (requires Blaze plan) & Enable App Check Enforcement:**
   - Deploy `functions/` to `murlidhar-ceramic-prod`.
   - Register Play Integrity SHA-256, Apple App Attest, and Web `RECAPTCHA_SITE_KEY`.
   - Verify App Check metrics, then enable enforcement in Console and set `ENFORCE_APP_CHECK=true`.
6. **Configure Android Release Keystore (`android/key.properties`):**
   - Create `upload-keystore.jks` and `android/key.properties` (excluded from Git via `.gitignore`).
7. **Enable PITR Backups, 90-day TTL on `audit_logs.expiresAt`, and Billing Alerts** (see `docs/INCIDENT_RESPONSE_AND_MONITORING.md`).
8. **Restrict Firebase API Keys (Google Cloud Console → APIs & Services → Credentials):**
   - Restrict Android key to `com.murlidhar.ceramic.murlidhar_ceramic` + your Play App Signing SHA-256.
   - Restrict iOS key to `com.murlidhar.ceramic.murlidharCeramic`.
   - Restrict Web key to your authorized production domain(s).
   - Restrict API access to only **Identity Toolkit (Firebase Auth)**, **Cloud Firestore**, **Firebase App Check**, and **Cloud Functions**.
9. **Enable 2-Step Verification (2SV) on All Operator Accounts:**
   - **Google / Firebase:** `myaccount.google.com/security` → **2-Step Verification** (prefer Authenticator app or hardware security key over SMS).
   - **Google Play Console:** Enabled via Google Account + Play Console **Users and permissions**.
   - **GitHub (`jigarjalu`):** **Settings → Password and authentication → Two-factor authentication**.
10. **Dependency & Vulnerability Scan:**
    - Run `flutter pub outdated` and `osv-scanner -r .` before each release.
11. **Build Obfuscated Production Release (keep `build/symbols/` private!):**
    ```bash
    flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define=APP_ENV=prod --dart-define=USE_MOCK=false
    ```
