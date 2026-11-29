# Phases 7 and 8 APIs (proposed: the backend does not have these)

Only the demo backend answers them; the screens appear only in demo builds.

## Phase 7: jobs, memberships, billing, reports

| Method and path | Who | Notes |
|---|---|---|
| `GET /jobs` | signed in | `{jobs, can_post, listings}`; `listings` (with applicants) for your own clinic or company |
| `POST /jobs` `{title, kind: dentist|team, type, city, pay, about, by?}` | clinic owners, companies | Free; never promoted |
| `POST /jobs/{id}/apply` `{note}` | anyone; dentist roles: verified dentists | 409 when already applied; notifies the poster |
| `GET /me/membership` | signed in | `{membership, kind, plans[{…, gst, total}], payments}` |
| `POST /me/membership/checkout` `{plan}` | the plan's account kind | Demo: no charge. Real: create an order, confirm by gateway webhook |
| `DELETE /me/membership` | member | Turns renewal off; stays active until its end date |
| `GET /clinics/{id}/bills`, `POST` same `{patient, items[{what, amount}], mode: UPI|Cash|Card}` | any member | `{today, month, bills, fees}` |
| `GET /clinics/{id}/reports` | owner | Last 7 days: revenue, visits, completed, no-show rate, patients, FMD bookings |

## Phase 8: students and companies

| Method and path | Who | Notes |
|---|---|---|
| `GET /scholar`, `GET /scholar/{topic}` | students with the student membership | 403 otherwise |
| `POST /scholar/{topic}/quiz` `{answers}` | same | Scored on the server; keeps the best score |
| `GET`/`PATCH /company`, `POST /company/products`, `POST /company/quotes/{id}/reply` | company accounts | |
| `GET /clinics/{id}/suppliers`, `POST /clinics/{id}/suppliers/quotes` `{company_id, product_id, quantity}` | clinic owner | Companies checked by FMD; nothing is an advert |

## Rules

- Prices: Dentist ₹550, Student ₹400, Company ₹2,000 a year, plus 18% GST shown before paying (the GST rate is
  the website's assumption; FMD's accountant to confirm). Patients are free.
- A membership or payment never changes search, Explore or job order.
- Real payments need a gateway, server-side order creation, webhook confirmation, idempotency keys, refunds and
  GST invoices. The app never handles card numbers.
