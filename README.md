# FMD app

Flutter app for FMD (FindMyDentist): **Phase 1**, everything the backend serves today. Patients and dentists
sign in, find verified dentists, manage their account; dentists get verified and build their profile; clinic
staff use Clinic OS. Spec and context: [`docs/README.md`](docs/README.md). What production still needs from the
backend team: [`BLOCKERS.md`](BLOCKERS.md).

## Demo mode (the default for now)

The app currently runs on **demo data**: every endpoint in `docs/apis.md` is answered on the phone by
`lib/core/api/demo/` from `data/`, so no backend, SMS or network is needed. Accounts, password and OTP are in
[`data/README.md`](data/README.md) (and available from the **Demo login** button).

```sh
flutter run --dart-define-from-file=env/demo.json      # or no flag at all
```

**Switching to the real backend** is a build setting: the `local`, `staging` and `production` env files set
`FMD_DATA=api`. The screens and repositories are the same in both.

## Setup

| Tool | Version |
|---|---|
| Flutter | 3.50.1 stable (Dart 3.14) |
| Java | 17 or 21 (Android builds) |
| Android SDK | platform 36, build-tools 36.1.0, platform-tools |
| Xcode | for iOS (macOS only) |

```sh
flutter pub get
flutter doctor
```

## Run the local backend

The app is built against `../main-websie/server`. See `../main-websie/README.md` for Postgres, Redis and `uv`.

```sh
cd ../main-websie/server
uv sync && uv run alembic upgrade head
uv run python -m scripts.seed_search_directory --yes   # 100 test dentists (89 listed)
cd -
tool/run_local_backend.sh                               # http://0.0.0.0:8000
```

`tool/run_local_backend.sh` sets what the app needs locally, and passes any other environment through
(e.g. `DB_PORT=5433 REDIS_URL=memory://`):

- `APP_ENV=local`: requests without an `Origin` are allowed (BLOCKERS.md #1).
- `COOKIE_SECURE=false`: the session cookies travel over plain http.
- `KYC_PROVIDER=manual`: as in production.
- `SMS_PROVIDER=log`, `EMAIL_PROVIDER=log`: codes print in the terminal (`DEV OTP for +91… (signup): 123456`).

## Run the app

Each flavour is a file in `env/`, passed with `--dart-define-from-file`:

| Flavour | File | API |
|---|---|---|
| demo (default) | `env/demo.json` | none: demo data |
| local, Android emulator | `env/local.json` | `http://10.0.2.2:8000/api/v1` |
| local, real phone | `env/<name>.local.json` (git-ignored) | `http://<your LAN IP>:8000/api/v1` |
| staging | `env/staging.json` | placeholder: BLOCKERS.md #8 |
| production | `env/production.json` | `https://api.findmydentist.io/api/v1` |

```sh
echo '{"FMD_FLAVOR":"local","FMD_API_BASE":"http://192.168.1.30:8000/api/v1"}' > env/phone.local.json
flutter run --dart-define-from-file=env/phone.local.json
```

Plain http is allowed in **debug builds only** (`android/app/src/debug/AndroidManifest.xml`). Production test
builds behind the password gate also take `FMD_GATE_USER` and `FMD_GATE_PASSWORD`; never publish such a build.

## Tests

```sh
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test                       # rules, API client, forms, router (the live tests skip themselves)
```

Against a running local backend (signs up throwaway accounts with numbers `+918…`):

```sh
FMD_API_LOG=/tmp/fmd-api.log tool/run_local_backend.sh &     # codes are read from this log
FMD_API_BASE=http://localhost:8000/api/v1 FMD_API_LOG=/tmp/fmd-api.log flutter test test/live
```

| Suite | What it checks |
|---|---|
| `test/rules_test.dart` | The port of `docs/reference/rules.js` against `api-recorded-session.json`: requirements and `can_submit` in all 9 states, year problems, profile strength, Dentist ID check digits, language search order, section errors. |
| `test/api_client_test.dart` | Error mapping, one shared refresh for parallel 401s, no refresh when signed out, no retry on other 401s, no `Origin` header. |
| `test/forms_test.dart` | Each form's validation, server error and busy states, with real recorded server answers. |
| `test/router_test.dart` | Guards: signed out, session restore and deep links, expired session, dentist-only tabs, Clinic OS workspace. |
| `test/live/` | Against the real backend: sign up as a dentist, complete verification and submit; search "bleeding gums" and open a profile; verify an email, register a clinic, invite and accept as a receptionist; token refresh. The ported rules must match the server's requirements at every step. |

CI (`.github/workflows/ci.yml`) runs format, analyze and tests, then builds Android and iOS (unsigned).

## Release builds

Android: create an upload key once, keep it safe (losing it means you can't update the app on Play),
then point `android/key.properties` at it. Both files are git-ignored.

```sh
keytool -genkey -v -keystore ~/fmd-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
cat > android/key.properties <<EOF
storeFile=/home/you/fmd-upload.jks
storePassword=…
keyAlias=upload
keyPassword=…
EOF
flutter build appbundle --release --dart-define-from-file=env/production.json
```

iOS (on a Mac): set the team in Xcode (`ios/Runner.xcworkspace`), keep the Associated Domains capability, then
`flutter build ipa --release --dart-define-from-file=env/production.json`.

Bump `version:` in `pubspec.yaml` for each release.

## Layout

```
lib/
  app/       config (flavours), router (guards, deep links), theme (Draft 01 tokens), splash
  core/      api (client, errors, user agent), storage (cookie jar in secure storage), rules (rules.js port),
             models (match server/app/schemas), state (session, active clinic), reference lists, widgets
  features/  auth, home, find, account, dentist_profile, verification, clinic, invite: data/ and ui/
  shells/    the floating dock and the app/workspace switcher
```

Decisions and the gaps found between the docs and the backend are in `docs/08-app-decisions.md`.
