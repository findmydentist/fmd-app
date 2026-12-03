# Phase 3 APIs (proposed: the backend does not have these)

Clinic OS today, calendar, patients and tasks. Only the demo backend answers them; the screens appear only in
demo builds. All need clinic membership (404 otherwise).

| Method and path | Body | Notes |
|---|---|---|
| `GET /clinics/{id}/today` | | Counts for today, open and overdue tasks, next visits |
| `GET /clinics/{id}/appointments?date=` | | `{date, closed, appointments, week}` |
| `POST /clinics/{id}/appointments` | `{patient_id, dentist_id, date, time, type}` | 409 if that dentist is busy or the clinic is closed |
| `PATCH /clinics/{id}/appointments/{aid}?date=` | `{status}` | unconfirmed → confirmed/cancelled; confirmed → checked_in/no_show/cancelled; checked_in → completed |
| `GET /clinics/{id}/patients?q=&flag=` | | `recall`, `in_treatment`, `consent_missing` |
| `POST /clinics/{id}/patients` | `{name, phone, dob, sex}` | |
| `GET /clinics/{id}/patients/{pid}` | | For receptionists `notes` is null and timeline details are blank; alerts (allergies) are shown |
| `POST /clinics/{id}/patients/{pid}/notes` | `{text}` | Owners and dentists only (403) |
| `GET`/`POST /clinics/{id}/tasks`, `PATCH .../{tid}` | `{title}`, `{done}` | |

A patient's FMD booking with a dentist of the clinic appears in the clinic's calendar; the clinic's status
changes are what the patient sees.

Not built: FMD Manager (AI), billing and collections, reports, branches, treatment plans, dental chart, files,
messaging. Before real patient data: consent, access history and retention rules (DPDP Act).
