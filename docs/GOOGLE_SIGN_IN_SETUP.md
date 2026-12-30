# Google Sign-In Setup & Troubleshooting

Jugaad uses Firebase Auth (`jugaad-prod-app-2026`) for Google Sign-In on Web and Android.

## Common Error: `unauthorized-domain` on Web

> *"This domain is not authorized for OAuth operations for your Firebase project."*

**Cause:** Firebase Auth authorizes `localhost` by default, **not** `127.0.0.1`.

### Fix
1. Always open the local Flutter web app at **`http://localhost:3000/`** (not `http://127.0.0.1:3000/`).
2. Or add `127.0.0.1` and any custom/staging/production domains in:
   **Firebase Console → `jugaad-prod-app-2026` → Authentication → Settings → Authorized domains → Add domain**.

## Common Error: `popup-blocked` on Web

Allow pop-ups for `http://localhost:3000` in your browser settings and retry.

## Android Checklist

1. Generate your debug/release SHA-1 and SHA-256 fingerprints:
   ```powershell
   cd apps\mobile\android
   .\gradlew signingReport
   ```
2. Add both fingerprints under **Firebase Console → Project Settings → Your Android app**.
3. Re-download `google-services.json` into `apps/mobile/android/app/`.
4. Ensure **Google** is enabled under **Authentication → Sign-in method**.
