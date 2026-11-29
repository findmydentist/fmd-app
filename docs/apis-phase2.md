# Phase 2 APIs (proposed: the backend does not have these)

Booking is built in the app against these proposed endpoints. Only the demo backend answers them, and the
booking screens appear only in demo builds (`FMD_DATA=demo`). Agree the shapes with the backend team before
wiring them to the real API.

| Method and path | Body | Answer |
|---|---|---|
| `GET /providers/{public_id}/slots` | | `{days: [{date: "yyyy-mm-dd", slots: ["10:00", …]}]}`, India time |
| `GET /me/appointments` | | `[Appointment]` |
| `POST /me/appointments` | `{public_id, date, time, reason, note}` | 201 `Appointment`; 409 "That time isn't open any more. Please pick another." |
| `POST /me/appointments/{id}/cancel` | | `Appointment` |
| `POST /me/appointments/{id}/reschedule` | `{date, time}` | `Appointment` (back to `requested`) |
| `GET /providers/{public_id}/clinic` | | `{name, address, area, city, pincode, hours}`; 404 when none |
| `GET /clinics/{id}/schedule` | | Same fields (members) |
| `PUT /clinics/{id}/schedule` | `{address, area, city, pincode, hours}` | Same (owner only) |
| `GET /reference/areas` | | `[area]` |
| `GET /providers?area=&available=today` | | Search cards also carry `clinic {name, area, city}`, `next_slot {date, time}`, `treatments[]` |

`hours`: ISO weekday `"1"`–`"7"` → `["HH:MM", "HH:MM"]` or null (closed). Open times are half-hour slots inside them.

`Appointment`: `{id, public_id, dentist_name, date, time, reason, note, status, created_at}`.
`reason`: `consultation | cleaning | followup | treatment`. `status`: `requested | confirmed | cancelled`.

Rules, from the website's demo (`fmd-website/web/src/sample`): Monday to Saturday, seven days ahead, at least
2 hours' notice, pay at the clinic. Demo only: a request is confirmed after 20 s.

Not built: the clinic's side of bookings (calendar, accepting requests: Phase 3), several branches per clinic,
reminders (Phase 5).
