# Flutter structure

A starting point; change it if there's a good reason, and write the reason down here.

## Layout: by feature, not by role

```
lib/
  main.dart
  app/
    router.dart            # go_router: one shell (dock) per role, guards, deep links
    theme/                 # tokens from 05-design.md
  core/
    api/                   # dio client, auth interceptor (serialised refresh), error mapping
    auth/                  # session, current user (GET /auth/me), active role
    storage/               # secure storage (cookie jar or tokens)
    rules/                 # port of docs/reference/rules.js
    widgets/               # buttons, fields, badges, cards, skeleton, empty/error/offline
  features/
    auth/                  # welcome, login, register, code, forgot password
    account/               # personal details, photo, address, security, sessions
    find/                  # search, suggestions, results, public profile, how results work
    dentist_profile/       # my profile hub and section editors
    verification/          # the 4-step wizard and its states
    clinic/                # gate, register, home, staff, invites, settings
    invite/                # invite link landing
      <feature>/data/      # API calls and models (generated from /openapi.json)
      <feature>/state/     # providers
      <feature>/ui/        # screens and widgets
  shells/
    patient_shell.dart  dentist_shell.dart  clinic_shell.dart
test/
```

Booking, records, Explore, chat and so on get their own `features/` folders when their APIs exist
(07-roadmap.md). Only the shells (tabs) and permissions differ by role.

## Packages (suggested)

| Need | Package |
|---|---|
| State | `flutter_riverpod` |
| Navigation, deep links | `go_router` (+ App Links / Universal Links for invite URLs) |
| HTTP | `dio`, plus `dio_cookie_manager` + `cookie_jar` if the API stays cookie-only |
| Secrets | `flutter_secure_storage` |
| Models | generate from `/openapi.json` (e.g. `openapi_generator` dart-dio), or `freezed` + `json_serializable` |
| Images, files | `image_picker`, `file_picker`, `cached_network_image` |
| SMS code autofill (Android) | `sms_autofill` or the platform's one-time-code autofill |
| Location (address autofill) | `geolocator`, asked only when the user taps "Use my current location" |

## The API client

- One `Dio` with base URL per flavour (local, staging, production). Production needs the password-gate login
  until launch.
- Auth interceptor: on `401` with message `Not authenticated`, run **one** shared refresh, then retry once; any
  other 401 is a real error. If refresh fails, clear the session and go to Log in.
- Map errors to a single `ApiError(message, status, code)` using the rules in 02-backend.md "Errors".
- Send a clear `User-Agent` (`FMD/<version> (<OS> <version>; <device>)`).
- Never log request bodies (passwords, codes, health data).

## Testing

- Port `docs/reference/rules.js` and test it against `docs/reference/api-recorded-session.json` (requirements in
  9 verification states, profile strength, Dentist ID check digits, language search order, section errors). The
  prototype's `tests/test-p1.mjs` shows exactly what to assert.
- Widget tests for each form's error and busy states.
- A smoke test against a local backend (`main-websie/README.md` shows how to run it; `scripts.seed_search_directory`
  loads 100 test dentists).
