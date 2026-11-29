# Backend APIs and what the app uses

Every endpoint in `main-websie/server` (commit `bef000c`), all under `/api/v1`: **89 endpoints**. Checked against
the app code on 29 Nov 2026: the app uses **63**; 26 are unused (20 of them are FMD Admin, which stays web-only).

To regenerate the list from the backend:
`grep -E '@\w+\.(get|post|put|patch|delete)\(' ../main-websie/server/app/api/v1/endpoints/*.py`.
Request and response shapes: `http://localhost:8000/docs` on a local backend, or `02-backend.md`.

Legend: ✅ used · ⚙️ used only in a special case (see note) · ❌ not used

## Health

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| GET | `/health` | Liveness check | ❌ | Not needed: the app checks the session with `GET /auth/me`. |

## Auth (`/auth`)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| POST | `/auth/otp` | Send a code (signup, login, reset_password) | ✅ | `features/auth/data/auth_repository.dart` |
| POST | `/auth/otp/verify` | Check a reset code → proof token | ✅ | Forgot password |
| POST | `/auth/register` | Create an account (patient or dentist) | ✅ | Register |
| POST | `/auth/login/password` | Password login (may return `mfa_required`) | ✅ | Log in |
| POST | `/auth/mfa/verify` | Second step of a password login | ✅ | Log in (two-step) |
| POST | `/auth/login/otp` | Code login | ✅ | Log in |
| POST | `/auth/password/reset` | New password with the proof token | ✅ | Forgot password |
| POST | `/auth/login/proof` | Log in with the proof token, keep the password | ❌ | The Phase 1 flow always sets a new password. |
| POST | `/auth/refresh` | Rotate the session cookies | ✅ | `core/api/api_client.dart` (one shared refresh) |
| POST | `/auth/logout` | Sign out this device | ✅ | Account → Sign out, Clinic OS Settings |
| POST | `/auth/logout-all` | Sign out every device | ✅ | Security & settings |
| GET | `/auth/me` | User, dentist profile, clinic workspaces | ✅ | `core/state.dart` (on launch and after changes) |

## Profile (`/me`)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| PATCH | `/me` | Personal details (replaces all fields) | ✅ | Edit personal details |
| PUT | `/me/photo` | Upload own photo | ✅ | Account → Add/Change photo |
| DELETE | `/me/photo` | Remove own photo | ✅ | Account → Remove |
| GET | `/me/photo` | View own photo (needs sign-in) | ✅ | Through the `photo_url` from `/auth/me` |
| GET | `/me/address/pincode/{pin}` | City, state, localities for a PIN | ✅ | Edit personal details |
| GET | `/me/address/reverse` | Address from location | ✅ | "Use my current location" |
| GET | `/me/dentist-profile` | Dentist profile | ❌ | The same data comes in `GET /auth/me`. |
| PUT | `/me/dentist-profile` | Council, registration number, year | ✅ | Registration form, "Are you a dentist?" |
| PATCH | `/me/dentist-profile/details` | About and languages | ✅ | My profile → About, Languages |
| PUT | `/me/dentist-profile/items/{kind}` | Replace a section (areas, treatments, experience, awards, memberships) | ✅ | My profile section editors |

## Account and security (`/me`)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| POST | `/me/password` | Change password | ✅ | Security & settings |
| POST | `/me/email` | Add or replace email (sends a code) | ✅ | Email settings (also Clinic OS) |
| POST | `/me/email/verify` | Verify email | ✅ | Email settings |
| POST | `/me/email/change-start` | Phone code to replace a verified email | ✅ | Email → Change |
| POST | `/me/email/remove` | Phone code to remove the email | ✅ | Email → Remove |
| DELETE | `/me/email` | Remove email | ✅ | Email → Remove |
| POST | `/me/mfa/start` | Start turning on two-step | ✅ | Two-step verification |
| POST | `/me/mfa` | Turn on two-step | ✅ | Two-step verification |
| DELETE | `/me/mfa` | Turn off two-step | ✅ | Two-step verification |
| GET | `/me/sessions` | Devices | ✅ | Devices & sessions |
| DELETE | `/me/sessions/{session_id}` | Sign out one device | ✅ | Devices & sessions |

## Dentist verification (`/me/verification`)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| GET | `/me/verification` | Whole verification state | ✅ | Verification, banner |
| POST | `/me/verification` | Start or reopen an application | ✅ | Start verification, new application |
| PATCH | `/me/verification` | Registration details (auto-saved) | ✅ | Step 1 |
| POST | `/me/verification/qualifications` | Add a degree | ✅ | Step 2 |
| PATCH | `/me/verification/qualifications/{qualification_id}` | Edit a degree | ✅ | Step 2 |
| DELETE | `/me/verification/qualifications/{qualification_id}` | Remove a degree | ✅ | Step 2 |
| POST | `/me/verification/documents` | Upload a document | ✅ | Upload slots |
| DELETE | `/me/verification/documents/{document_id}` | Remove a document | ❌ | Uploading the same kind again replaces it. The call exists in `verification_repository.dart`, but no button uses it. |
| GET | `/me/verification/documents/{document_id}/file` | Download own document | ❌ | The app shows the file name, not a preview. |
| POST | `/me/verification/submit` | Submit for review | ✅ | Step 4 |
| POST | `/me/verification/identity` | Start an automatic identity check | ⚙️ | Only when the server isn't `KYC_PROVIDER=manual`. Production is manual, so never in practice. |
| POST | `/me/verification/identity/refresh` | Re-check the identity result | ⚙️ | Same as above. |

## Reference lists (`/reference`)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| GET | `/reference/dental-councils` | 32 councils | ✅ | Registration form |
| GET | `/reference/indian-states` | States and union territories | ✅ | Address |
| GET | `/reference/countries` | Country codes | ✅ | Address |
| GET | `/reference/practice-areas` | 18 areas | ✅ | Areas of practice |
| GET | `/reference/treatments` | Treatments, grouped | ✅ | Find filters, Treatments offered |
| GET | `/reference/languages` | Language search | ✅ | Find filter, Languages |
| GET | `/reference/mds-specialties` | 9 MDS specialties | ✅ | Find filter, degrees |
| GET | `/reference/colleges` | College spellings (needs sign-in) | ✅ | Step 2 college suggestions |

## Find a dentist (`/providers`, public)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| GET | `/providers` | Search | ✅ | Find a dentist |
| GET | `/providers/suggest` | Suggestions while typing | ✅ | Find a dentist |
| GET | `/providers/{public_id}` | Public profile (`sid`, `pos` sent) | ✅ | Dentist profile |
| GET | `/providers/{public_id}/photo` | Public photo | ✅ | Through the cards' `photo_url` |

## Clinics (`/clinics`)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| POST | `/clinics` | Register a clinic (verified email needed) | ✅ | Register your clinic |
| GET | `/clinics/{clinic_id}` | Clinic and my role (404 if not a member) | ✅ | Clinic OS Home, Settings |
| PATCH | `/clinics/{clinic_id}` | Edit clinic details (owner) | ✅ | Clinic OS Settings |
| GET | `/clinics/{clinic_id}/members` | Team | ✅ | Staff, Home |
| PATCH | `/clinics/{clinic_id}/members/{user_id}` | Change role, deactivate (owner) | ✅ | Staff |
| POST | `/clinics/{clinic_id}/invitations` | Create an invite (owner) | ✅ | Staff → Invite staff |
| GET | `/clinics/{clinic_id}/invitations` | Pending invites (owner) | ✅ | Staff, Home checklist |
| DELETE | `/clinics/{clinic_id}/invitations/{invitation_id}` | Revoke an invite (owner) | ✅ | Staff |

## Invitations (`/invitations`)

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| GET | `/invitations/{token}` | Invite preview | ✅ | Invite link screen |
| POST | `/invitations/{token}/accept` | Accept (signed in) | ✅ | Invite link screen |

## Webhooks

| Method | Path | Purpose | App | Where / why not |
|---|---|---|---|---|
| POST | `/webhooks/persona` | Identity provider callback | ❌ | Server to server. |

## FMD Admin (`/admin`): web-only, not in the app

FMD Admin is a separate platform for FMD staff (01-context.md). None of these are used in the app, by design.

| Method | Path | Purpose | App |
|---|---|---|---|
| POST | `/admin/auth/login` | Admin email + password | ❌ |
| POST | `/admin/auth/resend` | Resend the emailed code | ❌ |
| POST | `/admin/auth/verify` | Admin sign-in code | ❌ |
| POST | `/admin/auth/logout` | Admin sign out | ❌ |
| GET | `/admin/me` | Signed-in admin | ❌ |
| GET | `/admin/verifications` | Review queue | ❌ |
| GET | `/admin/verifications/counts` | Counts per tab | ❌ |
| GET | `/admin/verifications/reasons` | Rejection reasons | ❌ |
| GET | `/admin/verifications/{case_id}` | Case detail | ❌ |
| GET | `/admin/verifications/{case_id}/documents/{document_id}` | View a document | ❌ |
| POST | `/admin/verifications/{case_id}/decision` | Approve, ask for info, reject | ❌ |
| POST | `/admin/verifications/{case_id}/revoke` | Revoke a verification | ❌ |
| POST | `/admin/verifications/{case_id}/reopen` | Reopen a rejected case | ❌ |
| GET | `/admin/dentists` | Search dentists | ❌ |
| GET | `/admin/dentists/{user_id}` | Dentist detail | ❌ |
| POST | `/admin/dentists/{user_id}/items/{item_id}/hide` | Hide a profile entry | ❌ |
| POST | `/admin/dentists/{user_id}/items/{item_id}/unhide` | Unhide a profile entry | ❌ |
| POST | `/admin/dentists/{user_id}/{part}/hide` | Hide About or photo | ❌ |
| POST | `/admin/dentists/{user_id}/{part}/unhide` | Unhide About or photo | ❌ |
| POST | `/admin/dentists/{user_id}/{action}` | Suspend, deactivate and similar | ❌ |

## Totals

| Group | Endpoints | Used by the app |
|---|---|---|
| Health | 1 | 0 |
| Auth | 12 | 11 |
| Profile | 10 | 9 |
| Account and security | 11 | 11 |
| Dentist verification | 12 | 10 (2 only when identity isn't manual) |
| Reference lists | 8 | 8 |
| Find a dentist | 4 | 4 |
| Clinics | 8 | 8 |
| Invitations | 2 | 2 |
| Webhooks | 1 | 0 |
| FMD Admin | 20 | 0 |
| **Total** | **89** | **63** |
