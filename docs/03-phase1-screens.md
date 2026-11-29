# Phase 1 screens

What to build first: only what the backend supports today. Wording comes from the backend team's own web apps
(wired to the real API); rules from the backend code. Open the prototype beside this file:
<https://fmd-app-prototype.vercel.app/?mode=phase1>. Its source, `../fmd-website/phone_prototype/p1-screens.js`,
is the clickable version of this spec.

Common to every form: inline error box above the main button showing the API's `message`; buttons show a busy
label while waiting ("Sending OTP…", "Saving…", "Verifying…", "Uploading…") and can't be pressed twice.

Tab bars:

| Role | Tabs |
|---|---|
| Patient | Home · Find · Account |
| Dentist | Home · Find · My profile · Verification · Account |
| Clinic OS (any clinic role) | Home · Staff · Settings |

A person switches role in-app (patient/dentist view comes from `GET /auth/me`; clinic view appears when
`workspaces` isn't empty).

---

## A. Signed out

### A1 Welcome
Logo; "Dental care you can trust, a tap away."; three points (their sign-in copy: "Find verified dentists and
clinics near you", "Book appointments and keep your records in one place", "Dentists: build your professional
profile"). Buttons: **Log in**, **Create account**; links "Are you a dentist? Register here", "Find a dentist"
(browse without an account). *Booking and records don't exist yet: ask the owner whether to keep that line.*

### A2 Log in
Tabs Login | Register. Title "Welcome back".
- **Code mode** (default): "We'll send a one-time password to your mobile or email." Field "Mobile Number / Email
  ID" (placeholder "98765 43210 or you@example.com"). Button **Send OTP** → A5 with title "Enter OTP to log in",
  button "Login". Link "Login with password".
- **Password mode**: "Sign in with your mobile number or email." Fields "Mobile Number / Email ID", "Password"
  (show/hide; link "Forgot password?"). Button **Login**. If the response is `mfa_required`, go to A5 with
  title "Two-factor verification", sent to "your mobile", button "Verify & log in" (`POST /auth/mfa/verify`).
  Link "Login with OTP instead".
- Footer: "New to FMD? Register".
- Identifier rule: contains `@` → email (lower-cased, must look like an email); else a 10-digit Indian mobile.

### A3 Register / A4 Register as a dentist
Title "Join FMD" (aside "Are you a dentist? Register here") or "Join FMD as a dentist" (aside "Not a dentist?
Register here"). Fields: Full Name (≤200), Mobile Number (+91 prefix, placeholder "98765 43210"), Create Password
(live checklist: 8+ characters, a lowercase letter, an uppercase letter, a number, a special character), Confirm
Password. Checkboxes: "Receive relevant offers and promotional communication from FMD" (unticked), "I confirm I
am 18 years or older" (required), "By signing up, I agree to the terms of use and privacy policy" (required).
Button **Send OTP** → A5 "Verify your mobile number", button "Verify & create account" → `POST /auth/register`
with `account_type` → signed in (patient Home, or dentist Home).

### A5 Code screen (shared)
Title per flow. "We've sent a 6-digit OTP to **<number or email>**. Change". Field "OTP" (6 digits, numeric,
autofill one-time code). Main button per flow. "Resend OTP in 30s" counting down, then "Resend OTP".

### A6 Forgot password
"Forgot password?" / "Enter your registered mobile number or email and we'll send you an OTP to reset it." Field,
**Send OTP** → A5 "Verify it's you" / "Continue" (`POST /auth/otp/verify` → proof) → "Set a new password" (New
Password + checklist, Confirm Password, **Save new password**) → "Password changed" / "For your security, you've
been signed out on all devices. Log in with your new password." / **Go to login**. Footer "Remembered it? Back
to login".

### A7 Clinic invite link
Opened from `https://clinic.findmydentist.io/invite/<token>`. Shows "FindMyDentist Clinic OS", "Join <clinic>",
"<city> · invited as **<Role>** · sent to <masked email, e.g. n***********@gmail.com>".
- Signed out: **Sign in to accept**, **Create account** (then come back to accept).
- Signed in: "Signed in as **<phone>**." **Accept invite** → Clinic OS Home.
- Invalid: "Invite not valid" / "This invite link is invalid, already used, or expired. Ask the clinic for a new
  one."

---

## B. Patient and dentist (FMD Main)

### B0 Verification banner (dentists only)
On Home, Find and Account (not on Verification or My profile). Content follows the case (rules in
`reference/rules.js` → `banner`):

| State | Eyebrow / title | Button |
|---|---|---|
| No progress | "Action required" / "Verify yourself as a dentist" + what to keep ready | Start verification |
| Draft with progress | "Verification in progress" / "Finish verifying your registration", "N of M steps complete" bar, up to 3 items "Still to do" | Continue verification (or Review and submit) |
| Submitted / in review | "Submitted" or "Under review" / "Your verification is being reviewed", "Submitted on <date>…" | View application |
| Needs info | "Action needed" / "Our verification team needs more information" + "Message from the verification team" | Update application |
| Rejected | "Not approved" / "We couldn't verify your registration" + the reason | Start a new application |
| Verified | no banner | |

Note: with production's manual identity check, the identity requirement is done from the start, so a new
dentist already sees "1 of 5 steps complete" (backend behaviour).

### B1 Home
"FMD Main" eyebrow, "Hello, <first name> 👋", one line (dentist: "Your FMD dentist account: your verification,
registration and clinics in one place."; patient: "Find trusted dentists, book visits and keep your dental
records in one place."), a pill with phone · email · city.
- Not a dentist: card "Are you a dentist?" → **Create dentist profile** (B9).
- Dentist: card "Dentist profile" + status badge (Not verified / In review / Registration verified / Not
  approved), council · reg. no. (or "Council registration not added yet"), verified specialties, the status hint,
  buttons "Verify yourself as a dentist" or "View verification", and "Edit registration".
- Member of a clinic: card "FMD Clinic OS", "You have access to N clinic workspace(s)." → Open Clinic OS,
  Register another clinic.

### B2 Find a dentist (public; visitors see Log in / Create account at the top)
"Find a dentist" / "Every dentist here has had their registration checked with their State Dental Council by
FMD." Search "What do you need help with?" (placeholder "A concern, treatment or dentist's name, e.g. “bleeding
gums”"), **Search**. Suggestions while typing (2+ characters, `/providers/suggest`): label · hint, with the kind
(Specialty, Concern, Treatment, Area of practice, Dentist). Filters: Specialty, Treatment (grouped), Language,
Sort by (Best match, Most experienced, Name (A–Z)). Active filters as removable chips + "Clear all".
Results:
- "Showing results for **<corrected>**. You typed “<q>”." when `corrected_query`.
- "N verified dentists" (+ " for <interpreted_as, first letter lower-cased>") and, when interpreted: "Suggestions
  are based on what you typed. They aren't a diagnosis; a dentist will advise you."
- Card: photo (or first initial), "Dr. <name>" (don't double "Dr"), "New on FMD" badge, specialties or "Dentist"
  · degrees, experience line ("18 years experience · 13 as specialist", "Less than a year experience"),
  "Registration verified with <council>", reasons (except "New on FMD"), up to 4 practice areas + "+N more",
  "Speaks <languages>".
- Pages: Previous / "Page X of Y" / Next.
- Footer: "No dentist can pay to appear higher. How FMD orders results".
- Nothing found: "No verified dentists match that yet", one link per `relax` item ("89 dentists without
  “hair transplant”", "… without the <name> filter"), tips: "Describe the problem in a few words, like “tooth
  pain” or “missing tooth”.", "Try a treatment instead of a specialty, or remove a filter.", "See every verified
  dentist". With no filters at all: "No verified dentists are listed yet" / "FMD is checking dentists'
  registrations now. Please check back soon."
- Too many searches (429): "Too many searches from your connection. Wait a minute and try again."

### B3 Public dentist profile
Header: photo, "Dr. <name>", specialties or "Dentist" · degrees, experience line, "Registration verified with
<council>", "Reg. no. <no> · registered <year> · FMD Dentist ID <id>", note "Online booking is coming soon.
Until then, contact the dentist's clinic directly." Sections (only when present): About ("Written by the
dentist"), Education ("Checked by FMD against the certificates"; "BDS · <college>, <year>", "MDS · <specialty>
· …"), Areas of practice, Treatments offered, Experience, Awards and recognitions, Memberships (all "As listed by
the dentist"), Languages. Footer: "FMD checks registrations and degrees. Everything marked “as listed by the
dentist” is their own description. FMD doesn't give medical advice."

### B4 How FMD orders results
Static page; copy it from the prototype (`p1-how`) or `main-websie/client/main/src/app/(app)/dentists/how-results-work/page.tsx`.
Must stay in step with `server/app/services/search/scoring.py`.

### B5 Account → "Your account" with two tabs: Account | Security & settings
**Account tab**
- Personal details: "Member since <Month YYYY>", "Clinics you book with see your name and mobile number on their
  bookings.", photo (Add/Change photo, Remove; "A square crop of a JPG, PNG or WebP, up to 10 MB."), rows Full
  name, Date of birth, Gender, Address, Emergency contact ("Not added" when empty), "Edit details" → B6.
- Dentists: "Professional registration" + badge: FMD Dentist ID, Council, Registration no. · since year,
  Verified degrees, Specialties (or "You haven't added your State Dental Council registration yet. It's the first
  step of verification."), Go to / View verification, "Edit your dentist profile".
- Clinic workspaces: each clinic + role, "Open in Clinic OS".
- **Sign out**.

**Security & settings tab**
- Sign-in details: Mobile number + Verified. Email: none → "Add an email to sign in with it and receive login
  codes by email." + Add email → code to that email ("Verify your email" / "Verify email"). Unverified → Verify
  now / Remove. Verified → Change (code to phone "Confirm your identity" → "New email" + Save & verify → code to
  new email) / Remove (code to phone "Confirm email removal" / "Remove email"). The old verified email stays
  until the new one is confirmed.
- Password: "Changing your password signs you out on every other device." Change → Current, New (+ checklist),
  Confirm → Save password.
- Two-step verification: "Asks for a second code when you sign in with your password." (+ " Strongly recommended
  for dentists and clinic staff."). Off: "Require a one-time code sent to your mobile each time you sign in with
  your password." → Turn on two-factor → code "Verify your phone" / "Turn on 2FA". On: "On · SMS code to your
  mobile at password login" → Turn off (current password).
- Devices & sessions: device name, "This device", "<method> · active <when> · signed in <when> · <ip>", Sign out
  per device; "Sign out of all devices" → confirm "This signs you out here too. Continue?" → Sign out everywhere.

### B6 Edit personal details
About you: Full name, Date of birth (optional), Gender (optional: Female, Male, Other, Prefer not to say).
Address (optional): "Use my current location" ("Your location is used once to fill the form and isn't
saved."; fills everything except the flat/house number: "Filled from your location. Add your flat / house number
and check the rest."), Country, PIN code (6 digits fill city and state and offer localities), "Flat, house no.,
building, apartment", "Area, street, sector, village" (optional), "Landmark" (optional), "Town / city", "State /
union territory" (list in India; free text elsewhere). Autofill never overwrites what the user typed.
Emergency contact: "Someone a clinic can call if something goes wrong during a visit." Name + Mobile (both or
neither). Save changes / Cancel.

### B7 Dentist: My profile
Header: photo, "Dr. <name>", degrees · specialties (or "Dentist"), experience line ("10 years experience (7 as
specialist)"), Add/Change photo (goes to Account), "FMD Dentist ID <id>" + Copy, "View your public profile →"
(verified, not suspended), **Profile strength N%** bar + "Still to add: …". Suspended: "FMD has suspended your
profile, so patients can't see it. Reason: …".
Sections, each marked **Verified by FMD** or **Provided by you**, each with Edit:
- Registration (Verified): Council, Registration no., Year, Status + link to verification. Edit → B8.
- Education and specialties (Verified): only verified degrees; "Add an MDS through verification."
- About (≤1500 chars, counter; "Don't include phone numbers, prices or offers. FMD may hide text that breaks these rules.").
- Areas of practice (pick up to 10; "Specialist titles come only from a verified MDS, shown under Education.").
- Treatments offered (up to 60, grouped list with search, plus "Not in the list" own entries of 3–100 chars).
- Experience (Role, Clinic/hospital/college, City, From, To or "I work here now"), Languages you speak (search any
  language by English or native name; "Common in India" quick picks; up to 15), Awards and recognitions (Award,
  Given by, Year), Memberships (Association, Member since). Rows can be reordered and removed; up to 30.
- Anything FMD hid shows "Hidden from patients by FMD: <reason>".

### B8 Registration form (also inside verification step 1, and B9)
State Dental Council (list), Registration number ("e.g. A-12345"), Year of registration. Help: "Type the number
exactly as it is printed on your council registration certificate, with any letters, dashes or slashes. Formats
differ between councils, for example: A-12345 · 12345 · MP/4567/2015 · KDC 9876. The year is the year on that
certificate, when you were first registered." When editing: "Changing your council or registration number resets
verification." Button "Save and continue" (first time) or "Save registration".

### B9 "Are you a dentist?" (patients)
"Add your council registration" / "Your State Dental Council and registration number. Our verification team
confirms them with the council before patients see a “Registration verified” badge." + B8 → becomes a dentist and
opens Verification.

### B10 Dentist: Verification
Header (not yet verified): "Complete your dentist verification" / "Welcome, <first name>. Before patients can find
and book you, our team confirms your registration with your State Dental Council. Four steps, about 10 minutes,
and your progress is saved as you go." + "Keep ready: …". Otherwise "Dentist verification".

Stepper "Step X of 4", four bars, "N of 3 steps complete". You can revisit steps but not skip past the first
unfinished one. Each step's footer: Back, "To continue: <missing items>", "Continue to <next step>".

1. **Registration** — "Your council registration". (1) Council, number and year (B8, or a summary + Change).
   (2) Registration details, saved automatically when a field is left ("Changes save automatically." / "Unsaved
   changes. They save when you leave the field." / "Saving…" / "✓ Saved"): Registration type (Permanent,
   Provisional (internship)), Valid until (if printed), HPR ID (optional, speeds up review), DCI ID (optional),
   "My name on my certificates is different from my FMD account name (e.g. after marriage)" → "Name exactly as on
   your certificates". (3) Upload: Registration certificate ("A clear photo of the whole certificate, or the PDF
   your council issued."); Renewal receipt when valid-until has passed; Proof of name change ("Marriage
   certificate, gazette notification or similar.") when the name differs.
2. **Degrees** — "Add your BDS, and an MDS for each specialty you want shown…". Cards: "BDS" or "MDS · <specialty>"
   + badge (Certificate needed / Certificate added / Verified earlier), "<college>, passed <year>", Edit/Remove,
   upload "<degree> degree certificate" ("The final degree certificate, not a mark sheet."). Add form: "Add your
   BDS" then "Add an MDS (optional)": Degree, Specialty (MDS), College (suggestions from `/reference/colleges`,
   "As written on your certificate"), Year of passing. Year rules in 04.
3. **Identity** — production (manual): "Nothing to do here: our team confirms your identity by hand when they
   review your documents. If we need anything else, we'll ask you here and by email."
4. **Review & submit** — each step's requirements with ✓ or ! "(still needed)", Edit per step; consent: "I agree
   that FMD may use these documents only to verify my registration and qualifications. Only FMD's verification
   team can see them. Certificates are kept while my profile is active, and I can ask for them to be deleted.";
   "Finish the items marked ! to submit." / "Tick the consent box to submit."; **Submit for review**.

Upload slot: tick or arrow, label, file name once added, "Upload photo or PDF" / "Replace". Use the camera or
a PDF. Before uploading a photo, warn if it looks blurry: "This photo looks blurry, so our team may not be able
to read it. Retake it in good light, holding the phone steady over the certificate." → Retake / Upload anyway.

After submit: "Your documents are with our team" / "Submitted on <date>. Reviews usually finish within 2 working
days." / "You'll see the decision here and on your dashboard. You can keep using FMD as normal." + "While you
wait: complete your profile". Needs info: "We need one more thing" + note + "Make that change in the steps below,
then submit again. Everything else is saved." Rejected: "We couldn't verify these details" + reason, "Apply again"
intro, **Start a new application**. Approved: "You're verified" / "Patients can now see what we confirmed on your
profile." + ✓ degrees + "Got a new specialty or renewed your registration? Send it for review. Your current badge
stays while we check." → **Add a specialty or update documents**.

---

## C. Clinic OS

Gate order: signed in → verified email (else C1) → no clinics (C2) → one clinic opens it; several → C3.

- **C1 Add your work email** — "Clinic OS uses a verified email as your work identity. Add and verify yours to
  continue." + the email settings from B5.
- **C2 Register your clinic** — "This creates your clinic's workspace in Clinic OS, and you become its owner. You
  can invite your dentists and front desk next. Branches and timings come later in settings." Clinic name, City,
  Clinic phone (prefilled with yours), Clinic email (optional), GSTIN (if registered; 15 characters, e.g.
  23ABCDE1234F1Z5). **Register clinic**.
- **C3 Choose a workspace** — clinics with your role; "Register another clinic". A switcher (top right) does the
  same from anywhere, with "+ Register a clinic".
- **C4 Home** — clinic initials, name, city · phone · email, your role badge. Owners: "Set up your clinic", "N of 3
  done": Register your clinic (done), Add your GSTIN (if registered) → Settings, Invite your dentists and front
  desk → Staff. Cards: Team (active members → Staff), Clinic details (GSTIN or "No GSTIN added" → Settings).
- **C5 Staff** — Team: name "(you)", phone · email; owners change Role (Owner, Dentist, Receptionist) and
  Deactivate/Reactivate; others see the role. Owners: "Invite staff" ("They sign in or create an FMD account, then
  accept. Links expire in 7 days." — the web says "this mobile number", which is wrong: invites go by email),
  Email address, Role (default Receptionist), **Create invite link** → "We've emailed this invite to <email>. You
  can also copy the link below — it is shown only once." + link + Copy; Pending invites (email · role · expires
  <date>) with Revoke.
- **C6 Settings** — Clinic details (owners edit; others read-only, "—" for empty); Login & security (email
  settings + Two-factor authentication); Sign out.

Roles: owner manages clinic, staff and invites; dentist and receptionist see Home, Staff (read-only) and Settings
(read-only). Nothing else in Clinic OS exists in the backend yet.

## States every screen needs

Loading (skeleton), error with retry, offline, empty, session expired (back to Log in), not allowed (404 from a
clinic route means "not a member").
