# What production needs from the backend team

The app works end to end against a **local** backend today (`tool/run_local_backend.sh`). It can't ship
against production until these are fixed in `main-websie/server`. Checked against commit `bef000c` and the live
API on 29 Nov 2026.

| # | Blocker | Why the app needs it | Suggested fix |
|---|---|---|---|
| 1 | **Requests without an `Origin` are refused outside `APP_ENV=local/test`** (`app/core/csrf.py`, `NO_ORIGIN_ENVS`). | Native apps send no `Origin`. Every POST/PUT/PATCH/DELETE from the app gets `403 Request origin not allowed` on staging and production. The app does **not** fake a browser Origin. | Exempt app requests. For example: requests that carry `Authorization: Bearer`, or a signed app header such as `X-FMD-Client: android/<version>` checked against a secret or Play Integrity / App Attest. |
| 2 | **Tokens are cookies only.** `POST /auth/refresh` reads the refresh token only from the `fmd_refresh` cookie. | The app stores cookies in an encrypted jar (Android Keystore / iOS Keychain via `flutter_secure_storage`), which works today. A token response is cleaner for mobile and lets the app drop cookie handling. | Optional: return `{access_token, refresh_token}` in the body when asked (`X-FMD-Client`), and accept the refresh token in the body. Keep the same rotation and 30 s reuse rule. The client already serialises refreshes. |
| 3 | **Production is behind a password gate.** `GET /api/v1/health` answers 200; `/reference/*` and `/providers` answer 401. | Test builds can't reach production. | Turn the gate off at launch. Until then, test builds can pass `FMD_GATE_USER` / `FMD_GATE_PASSWORD` (`--dart-define`), but those builds must never be published. |
| 4 | **Devices list only knows web browsers.** | The app sends `User-Agent: FMD/<version> (<OS> <version>; <device>)`. The app already shows it as "FMD app on Android 15 (Xiaomi …)", but the web shows it as "Browser". | Recognise `FMD/` user agents in the web's device list (and in FMD Admin). |
| 5 | **Invite links point at the web**: `https://clinic.findmydentist.io/invite/<token>`. | The app claims that path (Android `autoVerify` intent filter, iOS `applinks:clinic.findmydentist.io`), but the OS only hands it over when the domain says so. | Serve `/.well-known/assetlinks.json` (package `io.findmydentist.fmd_app` + the release key's SHA-256) and `/.well-known/apple-app-site-association` (Team ID + bundle id, path `/invite/*`) on `clinic.findmydentist.io`. |
| 6 | **SMS autofill on Android** needs the app's hash in the MSG91 OTP template. | Without it, Android can't offer the code automatically (iOS one-time-code autofill works already). | Add the 11-character app signature hash (from the release key) to the DLT template, or use the SMS User Consent API. The app's OTP field already sets the `oneTimeCode` autofill hint. |
| 7 | **Identity check returns to the web** if Persona is ever switched on. | Production runs `KYC_PROVIDER=manual`, so nothing to do today. With Persona, its hosted page returns to `/dentist-profile/verify` on the web. | Add an app return URL (app link) or a redirect page that opens the app. The app already handles the non-manual case: Start identity check opens the provider, then "I've finished: check again" calls `POST /me/verification/identity/refresh`. |
| 8 | **No staging API URL is known.** | `env/staging.json` holds a placeholder (`https://staging-api.findmydentist.io/api/v1`). | Tell the app team the staging URL, or that there is none. |

Not blockers, but worth knowing:

- No push notifications exist, so verification decisions arrive by email/SMS and on the next app open.
- Change phone number and account deletion don't exist yet (DPDP Act duties; `docs/07-roadmap.md`).
