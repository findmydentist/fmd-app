# Backend (the API the app uses)

Source of truth: `../main-websie/server` (FastAPI, Postgres, Redis), commit `bef000c` (25 Nov 2026). When this
file and the code disagree, the code wins; the interactive docs are at `/docs` on a local server, and the full
schema at `/openapi.json` (generate Dart models from it rather than typing them by hand).

Base path: `/api/v1`. JSON in and out, except uploads (multipart). Phone numbers are E.164 (`+919876543210`),
dates ISO.

## Blockers: fix with the backend team before app work depends on them

1. **Every POST/PUT/PATCH/DELETE from the app is refused (403).** `app/core/csrf.py` refuses state-changing
   requests whose `Origin` (or `Referer`) isn't in `ALLOWED_ORIGINS`, and in staging/production a request with
   no Origin is refused too. Native apps send no Origin. Ask for an exemption for the app (for example: requests
   authenticated with `Authorization: Bearer`, or a signed app header). Do not fake a browser Origin.
2. **Tokens are cookies only.** Login/register set `fmd_access` (JWT, 15 min) and `fmd_refresh` (opaque, rotates)
   as HttpOnly cookies. `POST /auth/refresh` reads the refresh token **only from the cookie**. The API does accept
   `Authorization: Bearer <access>` for requests. Options: (a) persist a cookie jar (dio + cookie_jar, stored in
   secure storage), which works today; (b) ask for a mobile token response (tokens in the body, refresh from the
   body). Decide with the backend team. Their auth doc already flags this ("a mobile app must implement rotation
   itself").
3. **Refresh rotation rules**: one refresh at a time. Reusing an old refresh token after 30 s is treated as theft
   and kills the session (both devices logged out). Serialise refreshes in the client.
4. **Password gate** on production until launch: test builds need the basic-auth login or the gate turned off.
5. **User-Agent**: the sessions list ("Devices") names devices from the User-Agent and only knows web browsers.
   Send a clear UA (e.g. `FMD/1.0 (Android 14; Pixel 8)`) and ask the backend team to show app sessions properly.
6. **Links that point at websites**: clinic invites go to `https://clinic.findmydentist.io/invite/<token>`;
   identity checks (if Persona is ever switched on) return to `/dentist-profile/verify` on the web. The app needs
   App Links / Universal Links for those paths, or the backend needs app URLs.
7. No push notifications exist. SMS autofill on Android needs the app hash in the MSG91 template.

## Errors

- App errors: `{"error": {"code": "...", "message": "..."}}`. Show `message` to the user as-is. Codes seen:
  `bad_request`, `unauthorized`, `forbidden`, `not_found`, `conflict`, `too_many_requests`.
- Validation (422): `{"detail": [{"loc": [...], "msg": "Value error, ...", ...}]}`. Show `detail[0].msg` with the
  `Value error, ` prefix removed. (The backend team's web app shows it raw as `field: Value error, ...`; don't.)
- `401` with message `Not authenticated` = access token missing/expired: refresh once, then retry. Any other 401
  (wrong code, wrong password) must **not** be retried; it would burn the user's code attempts.
- `429` = rate limited; show the message.
- Real messages are in `04-rules-and-messages.md` and `reference/api-recorded-session.json`.

## Limits worth knowing

- Codes (OTP): 6 digits, valid 5 min, 5 tries; resend after 30 s; 10/hour and 20/day per number or email;
  3 per 30 s and 30/hour per IP. Only `+91` numbers.
- Password login: 10 failures lock the account 15 min (an OTP login unlocks it). Passwords: 8–128 chars with a
  lowercase, an uppercase, a number and a special character; breached passwords are refused.
- Sessions: idle 14 days, absolute 60 days.
- Uploads: 10 MB; type checked from the bytes; photos re-encoded to JPEG (EXIF/GPS removed); PDFs accepted.
- Search: 60 searches, 120 suggestions, 120 profiles, 300 photos per minute per IP. 20 results a page.

## Endpoints

### Auth (`/auth`)

| Method and path | Body | Notes |
|---|---|---|
| `POST /auth/otp` | `{identifier, purpose: "signup"\|"login"\|"reset_password"}` | `identifier` = phone or email (`phone` also accepted). 204. |
| `POST /auth/register` | `{full_name, phone, password, otp, marketing_opt_in, accept_terms: true, age_confirmed: true, account_type: "patient"\|"dentist"}` | Verifies the code inline, starts a session. `dentist` creates the dentist profile and opens a verification application. |
| `POST /auth/login/password` | `{login, password}` | `login` = phone or email. Returns the user, or `{mfa_required: true, challenge_token}`. |
| `POST /auth/mfa/verify` | `{challenge_token, code}` | Second step when two-step is on (code by SMS). |
| `POST /auth/login/otp` | `{identifier, code}` | |
| `POST /auth/otp/verify` | `{identifier, purpose: "reset_password", code}` | Returns `{proof_token}`. |
| `POST /auth/password/reset` | `{identifier, proof_token, new_password}` | Signs out every device. |
| `POST /auth/login/proof` | `{identifier, proof_token}` | Log in after a reset code without changing the password. |
| `POST /auth/refresh` | (refresh cookie) | 204 with new cookies, or 401 + cleared cookies. |
| `POST /auth/logout`, `POST /auth/logout-all` | | |
| `GET /auth/me` | | `MeRead`: the user, flattened personal details, `photo_url`, `mfa_methods`, `dentist_profile` (or null), `workspaces: [{clinic_id, clinic_name, role}]`. Load this on start. |

### Account and profile (`/me`)

| Method and path | Body / notes |
|---|---|
| `PATCH /me` | Personal details. **Send every field** (it replaces them all): `full_name, date_of_birth, year_of_birth, gender, address_line1, address_line2, landmark, city, state, postal_code, country, emergency_contact_name, emergency_contact_phone`. Address: all empty, or line 1 + city + state + PIN. India: `state` is a code from `/reference/indian-states`, PIN 6 digits. Emergency contact: both or neither. |
| `PUT /me/photo` (multipart `file`), `DELETE /me/photo`, `GET /me/photo` | Own photo (auth needed to view). `photo_url` changes with each upload. |
| `GET /me/address/pincode/{pin}` | `{source, postal_code, city, state, localities[]}`; 404 "We don't know that PIN code. Check it, or fill in the address." |
| `GET /me/address/reverse?lat&lng` | Address guess from location (OpenStreetMap in production; show "Location data © OpenStreetMap contributors" when `source` is `openstreetmap`). |
| `POST /me/password` | `{current_password, new_password}`; signs out other devices. |
| `POST /me/email` | `{email, otp_code?}`; then a code goes to that email. `otp_code` is needed to replace a **verified** email (get it with `POST /me/email/change-start`, sent to the phone). |
| `POST /me/email/verify` | `{code}` |
| `POST /me/email/remove` then `DELETE /me/email` | `{otp_code}` (code sent to the phone) |
| `POST /me/mfa/start`, `POST /me/mfa` `{code}`, `DELETE /me/mfa` `{password}` | Two-step on/off (SMS). |
| `GET /me/sessions`, `DELETE /me/sessions/{id}` | Devices. |
| `GET /me/dentist-profile`, `PUT /me/dentist-profile` | Registration: `{council, registration_no, registration_year}`. `council` is a code from `/reference/dental-councils`. Changing council/number resets verification; refused while a review is open. A patient calling PUT becomes a dentist. |
| `PATCH /me/dentist-profile/details` | `{about (≤1500), languages: [codes] (≤15)}` (send both) |
| `PUT /me/dentist-profile/items/{kind}` | `{items: [...]}` replaces the section. `kind`: `practice_area` (≤10, `{code}`), `treatment` (≤60, `{code}` or `{title}`), `experience` / `award` / `membership` (≤30, `{id?, title, organisation, city, start_year, end_year}`). Send `id` for existing entries so FMD's "hidden" decisions stay. |

`DentistProfileRead` also returns `public_id` (FMD Dentist ID), `verification_status`
(`unverified|pending|verified|rejected`), verified `degrees` and `specialties`, `experience_years` and
`specialist_years` (only from verified dates), each item's `hidden_reason`, `about_hidden_reason`,
`photo_hidden_reason`, `suspended_reason`, and `completeness {percent, missing[]}`.

### Verification (`/me/verification`)

| Method and path | Body / notes |
|---|---|
| `GET /me/verification` | `VerificationState`: `case` (or null), `requirements: [{key, label, done}]`, `can_edit`, `can_submit`, `identity_attempts_left`, `identity_manual`, `identity_test_mode`. Every call returns this whole state: re-render from it. |
| `POST /me/verification` | Start (or reopen) an application. |
| `PATCH /me/verification` | `{registration_type: "permanent"\|"provisional", registration_valid_until, hpr_id, dci_id, name_differs, name_on_documents}` |
| `POST /me/verification/qualifications` | `{degree: "BDS"\|"MDS", specialty (MDS code), university, year}` |
| `PATCH /me/verification/qualifications/{id}`, `DELETE ...` | Fix college/year/specialty (certificate stays); remove. |
| `POST /me/verification/documents` (multipart) | `kind` (`registration_certificate`, `degree_certificate`, `name_change_proof`, `renewal_receipt`, `other`), `file`, `qualification_id` (for a degree certificate). Uploading the same kind again replaces it. Max 20 documents. |
| `DELETE /me/verification/documents/{id}`, `GET .../{id}/file` | |
| `POST /me/verification/submit` | `{consent: true}` |
| `POST /me/verification/identity`, `POST .../identity/refresh` | Only when an automatic provider is on. Production is `manual`: identity counts as done and staff check it. |

Case statuses: `draft → submitted → in_review → approved | needs_info | rejected`. `needs_info` is editable again
and shows `decision_note`. After `approved`, a new application ("Add a specialty or update documents") carries
over verified degrees (`carried_over: true`, no new certificate). Admin decisions happen in FMD Admin (web).

### Reference lists (`/reference`, no sign-in except colleges)

`dental-councils` (32, `{code, name}`), `indian-states`, `countries`, `mds-specialties` (9), `practice-areas`
(18), `treatments` (`{code, name, group}`, 11 groups), `languages?q=&limit=` (no `q`: English and India's
languages; `limit` ≤ 50), `colleges?q=` (signed in; spellings already on verified degrees, ≤10). Full lists are in
`reference/api-samples.json`.

### Find a dentist (`/providers`, public)

| Method and path | Notes |
|---|---|
| `GET /providers?q&specialty&treatment&language&sort=relevance\|experience\|name&page` | `{items, total, page, pages, interpreted_as[], corrected_query, relax[], search_id}`. Card: `public_id, name, photo_url, council_name, degrees[], specialties[], experience_years, specialist_years, languages[], practice_areas[], reasons[], new_on_fmd`. |
| `GET /providers/suggest?q=` (2–60 chars) | `[{kind: specialty\|concern\|treatment\|practice_area\|dentist, label, hint, params, public_id}]`. Pick: a dentist opens their profile; anything else runs `params` as a search. |
| `GET /providers/{public_id}?sid=&pos=` | Public profile; 404 when not listed. Send `sid` (the search's `search_id`) and `pos` (1-based) when opened from results. |
| `GET /providers/{public_id}/photo?v=` | Public photo (cache it). |

Only verified, unsuspended, active dentists appear. Order = relevance + small profile-quality bonus + a fading
"New on FMD" boost; equal matches rotate daily. Never payment. The app must not reorder results.

### Clinics and invitations

| Method and path | Who | Body / notes |
|---|---|---|
| `POST /clinics` | Signed in **with a verified email** | `{name, city, phone, email?, gstin?}`; you become owner. |
| `GET /clinics/{id}` | Member | `{clinic, role}`; a non-member gets 404. |
| `PATCH /clinics/{id}` | Owner | Same fields. GSTIN unique. |
| `GET /clinics/{id}/members` | Member | `[{user: {id, full_name, phone, email}, role, status}]` |
| `PATCH /clinics/{id}/members/{user_id}` | Owner | `{role?, status?: active\|deactivated}`. A clinic always keeps one active owner. |
| `POST /clinics/{id}/invitations` | Owner | `{email, role: owner\|dentist\|receptionist}` → invite + `url` (shown once). Emails the link. Replaces a pending invite to the same email. Expires in 7 days. |
| `GET /clinics/{id}/invitations`, `DELETE .../{invitation_id}` | Owner | Pending invites; revoke. |
| `GET /invitations/{token}` | Anyone | `{clinic_name, clinic_city, role, email_hint, expires_at}`; 404 when invalid/used/expired. |
| `POST /invitations/{token}/accept` | Signed in | If your email is verified it must match the invite. If you have no email, the invite's email is added **unverified**. |

Clinic OS needs a verified email before anything else ("Add your work email").

## What the backend does NOT have yet

Booking/appointments, patient records, payments/memberships, Explore posts, jobs, chat, notifications/push,
FMD AI, clinic locations/timings/branches, clinic calendar/patients/billing/reports, students, companies,
reviews/ratings, change phone, account deletion. See 07-roadmap.md.
