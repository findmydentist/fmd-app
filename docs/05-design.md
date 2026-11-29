# Design: Draft 01 "Obsidian Royal"

Chosen from the 12 drafts (`../fmd-website/index.html` + `drafts.js`, live in the prototype's "Design draft" menu).
The draft's own brief: *"FMD's own dark brand: near-black surfaces, one royal-blue accent, Plus Jakarta Sans. A
floating dock keeps the screen calm and the content edge to edge."* Best for: brand continuity with
findmydentist.io. Known risk: *dark first; needs a light twin for daytime outdoor use* (decide whether v1 ships a
light theme; the website has one).

## Tokens

| Token | Value | Use |
|---|---|---|
| `bg` | `#0B0E14` | Screen background |
| `surface` | `#141925` | Cards, inputs, dock |
| `surface2` | `#1C2333` | Chips, segmented controls, secondary fills |
| `fg` | `#F1F4FA` | Text |
| `muted` | `#9AA4B8` | Secondary text, labels |
| `border` | `rgba(255,255,255,.09)` | 1 px borders on cards, inputs, icon buttons |
| `accent` | `#3D7BFF` | Primary buttons, links, active tab, focus ring |
| `onAccent` | `#FFFFFF` | Text on accent |
| `soft` | `rgba(61,123,255,.16)` | Accent tint: selected tab pill, badges, focus halo |
| Status (Phase 1 prototype) | ok `#2FBF71`, error `#F0616D`, warning `#F5B14A`, info `#59A8FF` | Badges, alerts (use as text on a 14–16% tint) |

- **Radius**: 22 for cards and primary buttons; small radius ≈ 12 (0.55×); pills 999; inputs 14.
- **Style "border"**: flat cards on `surface` with a 1 px `border`; no heavy shadows except the dock.
- **Type**: Plus Jakarta Sans for everything (headings weight 700, letter-spacing −0.01 to −0.02em).
  Sizes from the prototype: screen title 26, big card title 19, title 15, body 13–14, small 12, eyebrow 11
  (uppercase, tracked). Respect the system text-size setting.
- **Icons**: 24-grid line icons, 1.75 stroke, round caps (the prototype's `icons.js`).

## Navigation

- **Floating dock**: inset 14 px from the sides, 20 px above the bottom, radius 26, `surface` with `border` and a
  soft drop shadow; icons only (labels for screen readers); the active tab gets a `soft` pill behind its icon.
  Tabs per role in 03-phase1-screens.md.
- Pushed screens hide the dock and show a round back button (40 px, `surface`, `border`) with the title.
- Primary actions: full-width 50 px accent button; smaller pill buttons 36–38 px; secondary buttons on `surface`
  with `border`.

## Components seen in Phase 1

Inputs with a label above (12.5/600) and optional "(optional)" in muted; +91 prefix box for mobiles; password
show/hide; live password checklist (2 columns, ✓ green when met); 6-box or wide OTP field; checkbox rows;
segmented tabs (Login | Register, Account | Security & settings); status badges (Not verified / In review /
Registration verified / Not approved); "Verified by FMD" vs "Provided by you" labels; upload slot (dashed border,
tick when done); stepper bars; dentist result card; banner card with a coloured left edge; profile-strength bar.

## Motion and quality bar

Screens push from the right and pop back; tab switches fade; small press feedback on taps; respect "reduce
motion". Loading = skeletons (not spinners) for lists and profiles. Touch targets ≥ 44 px. Text contrast ≥ 4.5:1.
No emoji as icons (the one 👋 in "Hello, <name> 👋" is the backend team's copy).

## Assets

Logo and mascot art are in `../fmd-website/phone_prototype/assets/img/` (logo-fmd.webp, mascot-*.webp) and the
website's `web/public/`. Font file: `phone_prototype/assets/font/PlusJakartaSans-latin.woff2` (or Google Fonts).
