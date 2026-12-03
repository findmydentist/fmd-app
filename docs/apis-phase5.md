# Phase 5 APIs (proposed: the backend does not have these)

In-app notifications. Only the demo backend answers them; the bell appears only in demo builds.

| Method and path | Body | Notes |
|---|---|---|
| `GET /me/notifications` | | `[{id, kind, title, body, link, at, read}]`, newest first |
| `POST /me/notifications/read` | `{id?}` | All when no id |
| `GET`/`PUT /me/notifications/preferences` | `{appointments, records, verification, clinic}` | `security` is always on |

`kind`: `appointments | records | verification | clinic | security`.

Rule: a notification never carries health details (no record titles, visit reasons or notes), because it can
show on a lock screen.

**Push is not built.** It needs a Firebase project (Android) and an APNs key (iOS), a device-token endpoint
(`POST /me/devices {token, platform}`, removed on sign-out), the backend sending messages, the notification
permission prompt, and SMS/email/WhatsApp choices. Until then the app checks the inbox every 20 seconds while
open.
