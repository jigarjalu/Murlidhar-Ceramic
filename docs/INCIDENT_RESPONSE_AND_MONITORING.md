# Audit Logging, Monitoring, Backup & Incident Response

## 1. Security-Critical Events Monitored

| Event | Mechanism | PII / Secrets Logged |
| :--- | :--- | :--- |
| Unauthenticated / unauthorized admin call | Cloud Functions `logger.warn` + `audit_logs` (`permission_denied`) | Only `actorUid` and `action` (no passwords/tokens) |
| Rate-limit violation | Cloud Functions `logger.warn` + `audit_logs` (`rate_limit_exceeded`) | Only `actorUid` and `targetAction` |
| Enquiry submission | `audit_logs` (`enquiry_submitted`) | Only `actorUid` and `enquiryId` |
| Admin product & enquiry-status mutations | `audit_logs` (`admin_upsert_product`, `admin_update_enquiry_status`) | `actorUid`, `targetId`, `newStatus` / `showPrice` |
| Auth failures & brute-force attempts | Firebase Authentication & Google Cloud Logging | Managed by Firebase Auth |

`audit_logs` is locked down in `firestore.rules` (`allow read, write: if false;`) so only backend Cloud Functions and Firebase Console operators can access it.

## 2. Log Retention Policy

- **`audit_logs` collection:** Each document includes `expiresAt` set to **90 days** after creation. Enable a Firestore TTL policy on `audit_logs.expiresAt` in Firebase Console → Firestore → Settings → Time-to-live.
- **Cloud Logging:** Default 30-day retention for Cloud Functions operational logs.

## 3. Usage & Billing Alerts

In **Google Cloud Console → Billing → Budgets & alerts** (linked to `murlidhar-ceramic-prod` and `murlidhar-ceramic-dev`):
1. Set a monthly budget alert at **50%**, **80%**, and **100%** of expected spend.
2. Monitor **Firestore Reads/Writes** and **Cloud Functions Invocations** weekly for anomalous spikes.

## 4. Backup & Recovery

1. Enable **Firestore Point-in-Time Recovery (PITR)** and scheduled daily exports to a restricted Cloud Storage bucket (`gs://murlidhar-ceramic-backups`) in `murlidhar-ceramic-prod`:
   ```bash
   gcloud firestore databases update --enable-pitr --project=murlidhar-ceramic-prod
   ```
2. Test restoring a snapshot to `murlidhar-ceramic-dev` quarterly to verify recovery readiness.

## 5. Incident Response Runbook

### Scenario A: Suspected Compromised Admin Account
1. **Revoke admin privileges and active sessions immediately:**
   ```bash
   GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json node scripts/set_admin_claim.js <uid> revoke
   ```
2. Disable the user in **Firebase Console → Authentication → Users**.
3. Review `audit_logs` for `actorUid == <uid>` to identify modified products or enquiries and revert if needed.

### Scenario B: Enquiry Spam / Traffic Spike
1. Check Cloud Logging for `rate_limit_exceeded` and Firebase App Check metrics.
2. Enable/verify **App Check enforcement** (`ENFORCE_APP_CHECK=true` + Firestore/Auth enforcement in Console).
3. Tighten `maxRequests` / `windowMs` in `functions/index.js` if required.

### Scenario C: Suspected Data Exposure
1. Verify `firestore.rules` in Firebase Console matches repository `firestore.rules`.
2. Preserve `audit_logs` and Cloud Logging exports for investigation.
3. Rotate any affected credentials and notify affected users if PII was exposed.
