# Context

## The product

FMD (FindMyDentist, findmydentist.io) is an Indian dental platform. People involved:

- **Patients**: find a verified dentist; later book, keep records, ask FMD AI.
- **Dentists**: get their State Dental Council registration verified, build a professional profile.
- **Clinic staff**: owner, dentist or receptionist of a clinic, working in "Clinic OS".
- Later: dental students (FMD Scholar) and dental companies.

One FMD account per person. A dentist is an account with a dentist profile. Clinic access comes from
membership of a clinic, with a role. The same person can be patient, dentist and clinic owner.

## Who builds what (since 29 Nov 2026)

| Team | Owns | Where |
|---|---|---|
| Backend team | FastAPI server, FMD Admin, their own web apps | `github.com/findmydentist/main-websie` (local: `../main-websie`) |
| Website team (frontend half 1) | The website, Next.js | `github.com/findmydentist/fmd-website` (local: `../fmd-website/web`) |
| **App team (frontend half 2, this repo)** | **The Flutter mobile app** | `github.com/swaraj-shubh/fmd-app` (local: this folder) |

The backend team also has web apps in `main-websie/client/` (`main`, `clinic-os`, `admin`). They are wired to the
real API, so they are the best reference for how a screen talks to the backend. FMD Admin (staff who review
dentists) stays web-only: **not in the app**.

Open question for the teams: the backend's `client/main` is deployed at app.findmydentist.io and overlaps with
the website. Which one is the public site is not decided. The app does not depend on the answer.

## Environments

| | URL | Notes |
|---|---|---|
| Production API | `https://api.findmydentist.io/api/v1` | Behind a password gate (HTTP basic auth) until launch. `/api/v1/health` is open. |
| Production web | app., clinic., admin.findmydentist.io | Same gate |
| Local API | `http://localhost:8000/api/v1` | See `main-websie/README.md` (uv, Postgres, Redis). `SMS_PROVIDER=log` prints codes in the API terminal. |

Production runs on one Google Cloud VM in Mumbai (Docker Compose behind Caddy). Settings:
`main-websie/deploy/gcp/production.config.env`. Notable: `KYC_PROVIDER=manual` (no automatic ID/selfie check;
staff confirm identity by hand), `GEOCODER=nominatim`, only `+91` phone numbers.

## The prototype

`../fmd-website/phone_prototype/` (live: fmd-app-prototype.vercel.app). Plain HTML, no build.

- **Phase 1 mode** (`?mode=phase1`): what to build now. Its rules are ported from the backend and tested against
  real API answers; its dentists and searches are real responses recorded from the backend running on its own
  test data. Dashed "Prototype" boxes are demo controls, not app screens.
- **Full idea mode**: every planned screen with sample data. A roadmap only. Some of it conflicts with backend
  rules (see 07-roadmap.md).
- 12 design drafts; the chosen one is **Draft 01 Obsidian Royal**.

## Decisions made

1. **Flutter**, one app, one account, tab bar per role (patient, dentist, clinic). Role switching in-app.
2. **Build Phase 1 from the backend**, not from the full draft.
3. **Draft 01 Obsidian Royal** is the look.
4. **Never paid ranking**: owner decision 11 Nov 2026 (NMC 6 Oct 2026 guidelines; DCI code). Nothing paid or
   "sponsored" may change search order. No ratings or reviews in Phase 1.
5. **Specialist titles only from a verified MDS.** A dentist's own "areas of practice" never read as specialties.
6. English only for now.

## Decisions still open

1. How the app authenticates (cookie jar vs token response): see 02-backend.md "Blockers".
2. Clinic OS in the app for receptionists, or owners and dentists only?
3. Students and companies: not in version 1 (no backend).
4. Payments: no backend yet; check app store rules before choosing in-app vs web checkout.

## Working rules for this repo

- Git: commit on a branch, push and open PRs only when the owner asks.
- **No AI attribution in commits or PRs**: no `Co-Authored-By` lines, no "Generated with" lines. The owner asked
  for this explicitly.
- Don't invent features the backend can't serve. If a screen needs an API that doesn't exist, say so and use a
  fake data source behind the same interface, clearly marked.
- Health data is sensitive (India's DPDP Act). Never log personal data; keep tokens in secure storage.
