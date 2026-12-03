# Phase 4 APIs (proposed: the backend does not have these)

Health records, sharing and access history. Only the demo backend answers them; the screens appear only in demo
builds.

| Method and path | Body | Notes |
|---|---|---|
| `GET /me/records` | | The caller's records only, newest first, with `shared` |
| `POST /me/records` | multipart `file`, `title`, `type` | PDF/JPG/PNG/WebP, up to 5 MB |
| `GET /me/records/{id}` | | With `access`: every add, share, stop and view |
| `GET /me/records/{id}/file` | | |
| `DELETE /me/records/{id}` | | Own uploads only (403 for clinic records) |
| `GET /me/records/recipients?q=` | | Clinics and dentists to share with |
| `GET /me/shares`, `POST /me/shares`, `DELETE /me/shares/{id}` | `{recipient_kind, recipient_id, record_ids, days, note}` | `days` is 7 or 30; delete stops at once |
| `GET /clinics/{id}/shared` | | Active shares to the clinic or its dentists. Owners and dentists only |
| `GET /clinics/{id}/shared/{share}/records/{record}/file` | | Checked on each open (404 once stopped or expired) and written to the patient's history |

Rules: private by default; limited-time sharing; visible access history (07-roadmap.md). Before real data: signed
short-lived file links, encryption at rest, retention and deletion under the DPDP Act, virus scanning of uploads.

Not built (on the website): treatment journeys, warranty certificates, download everything, AI summaries.
