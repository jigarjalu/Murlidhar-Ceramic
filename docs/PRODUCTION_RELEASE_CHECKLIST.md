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
8. **Build Production Release:**
   ```bash
   flutter build appbundle --release --dart-define=APP_ENV=prod --dart-define=USE_MOCK=false
   ```
