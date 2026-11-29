# Demo data

Used when the app is built with `FMD_DATA=demo` (the default for now). The demo backend
(`lib/core/api/demo/`) answers the endpoints in `docs/apis.md` from these files, with the real backend's
response shapes, rules and messages. Nothing leaves the phone.

| File | What | Where it came from |
|---|---|---|
| `accounts.json` | Demo accounts and the demo clinic (the changeable state starts from this) | The website's demo accounts (`fmd-website/web/src/lib/fmdDemo.ts`) plus accounts for each verification state |
| `dentists.json` | 89 public dentist profiles and search cards | Recorded backend answers (`node tool/make_demo_data.mjs`) |
| `searches.json`, `suggest.json` | Search and suggestion answers | Same |
| `address.json` | PIN code and location lookups | Same |
| `reference.json` | Councils, states, countries, specialties, areas, treatments, languages | The backend's `/reference/*` |
| `languages.json` | Language catalogue for search | Recorded |
| `photos/`, `locations.json` | Dentist portraits and clinics | Website portraits (`python3 tool/make_portraits.py`, repeated across dentists) and the backend's test directory |

All people, numbers and registrations are fictitious.

## Signing in

The **Demo login** button (Welcome and Log in) signs in with one tap. To use the forms instead:

Password for every account: `Demo@1234`. OTP for everything: `123456`.

| Mobile | Account |
|---|---|
| 90000 00001 | Patient |
| 90000 00002 | Verified dentist, also a dentist at Smile Studio Dental |
| 90000 00003 | Clinic owner (verified dentist) |
| 90000 00004 | New dentist, not verified |
| 90000 00005 | Dental student with FMD Scholar, no email (Clinic OS asks for one) |
| 90000 00006 | Dentist under review |
| 90000 00007 | Dentist asked for more information |
| 90000 00008 | Dentist rejected |
| 90000 00009 | Clinic receptionist (read-only Clinic OS) |
| 90000 00010 | Dental company (Demo Dental Supplies) |

Demo-only behaviour: a verification you submit moves to "Under review" after 20 s and is approved after 60 s
(pull to refresh), standing in for FMD Admin.
