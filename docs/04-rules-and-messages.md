# Rules and messages

`reference/rules.js` is every rule below as runnable code, ported from the backend and the backend team's
client, and tested against real API answers (9,360 checks in the prototype's `tests/test-p1.mjs`). Port it to
Dart and keep the same tests: `reference/api-recorded-session.json` holds the real responses to compare with.

The server always checks too; client checks only save a round trip. Show server messages as they come.

## Client-side checks (from the backend team's client)

| Check | Message |
|---|---|
| Mobile: strip non-digits, drop a leading 91 (12 digits) or 0 (11 digits); must be `[6-9]` + 9 digits | Enter a valid 10-digit Indian mobile number, e.g. 98765 43210. |
| Email (`x@y.z`) | Enter a valid email address. |
| Password: 8+ characters, a lowercase letter, an uppercase letter, a number, a special character | Password needs <the missing ones, comma separated>. |
| Confirm password | Passwords don't match |
| Address: empty, or flat/house + city + state + PIN | Add the <missing, e.g. city, state, PIN code> to complete your address, or clear it. |
| PIN (India) `[1-9]` + 5 digits / postal code elsewhere | Enter a valid 6-digit PIN code. / Enter a valid postal code. |
| Emergency contact | Add both a name and a mobile number for your emergency contact, or leave both empty. |
| Photo (JPG, PNG or WebP, ≤ 10 MB) | Choose a photo (JPG, PNG or WebP). / That photo is over 10 MB. Try a smaller one. |
| Verification upload ≤ 10 MB | That file is over 10 MB. Try a photo instead of a scan, or a smaller PDF. |

## Server messages (recorded from the real API)

| When | Message |
|---|---|
| Sign-up with a registered number | An account with this mobile number already exists. Sign in instead. |
| Code login / reset for an unknown number | No FMD account uses this mobile number. Register instead. |
| Wrong or expired code | That OTP is wrong or has expired. Request a new one. |
| Code requested within 30 s | Please wait 30 seconds before requesting another OTP. |
| Non-Indian number | We can only send OTPs to Indian mobile numbers for now. |
| Wrong login | Incorrect mobile number, email or password |
| Wrong current password (change password, turn off two-step) | Enter your current password to continue. |
| Email used by another account | This email is already in use by another account. |
| Registration year in the future | Registration year can't be in the future |
| Council not from the list | Choose your State Dental Council from the list |
| Changing registration during review | Your registration is being reviewed. You can change it once the review ends. |
| Number held by another account | This registration number is already verified or under review on another FMD account. If it's yours, contact FMD support and we'll look into it. |
| Editing after submit | Your documents are with our team. You can change them if we ask. |
| BDS after the registration year (permanent registration) | Your BDS (2017) can't be after the year you registered with the council (2016). Check both years. |
| MDS less than 3 years after BDS | Your MDS (2016) must be at least 3 years after your BDS (2015). Check both years of passing. |
| Same degree twice | You've already added this degree. |
| MDS without a specialty | Choose the specialty of your MDS |
| College shorter than 2 characters | Enter the name of your college |
| Year of passing in the future | The year of passing can't be in the future |
| Different name, no name given | Enter the name exactly as it appears on your certificates |
| Submit with items missing | Still needed: <labels> |
| Over 20 documents | That's a lot of files. Remove some before adding more. |
| Profile sections | `<Section>, entry <n>: <problem>` e.g. "Experience, entry 1: add the clinic, hospital or college"; "Treatments offered, entry 1: name the treatment in 3 to 100 characters"; "Areas of practice: add up to 10."; "… each one can only be added once."; "… the year can't be in the future"; "… the end year is before the start year"; "… add the year you started"; "… name the award" / "name the association" / "add your role, e.g. Consultant dentist" |
| Clinic without a verified email | Verify your email before registering a clinic on Clinic OS. |
| GSTIN taken | This GSTIN is already registered to another clinic |
| Removing the last owner | A clinic must keep at least one active owner |
| Inviting a member | This person is already a member of the clinic |
| Accepting with another verified email | This invite was sent to n***@gmail.com. Sign in with that email to accept it. |
| Accepting twice | You are already a member of this clinic |
| Unknown PIN | We don't know that PIN code. Check it, or fill in the address. |

Rejection reasons (shown to the dentist): couldn't find this registration on the council's register; registration
details don't match the certificate; registration has lapsed and hasn't been renewed; couldn't accept these
documents as genuine; identity check didn't match the registered dentist; registration already verified on another
FMD account (full sentences in `rules.js` → `REJECT_REASONS`).

## Computed values (don't trust the client; these mirror the server for display)

- **Verification requirements** (labels exactly): "Council, registration number and year", "Registration
  certificate", "BDS degree", "A certificate for every degree you listed", year problems, "Proof of name change"
  (name differs), "Registration renewal receipt" (valid-until passed), "Identity (our team will confirm it by
  hand)". Prefer the server's `requirements` list; it is returned on every verification call.
- **Profile strength**: 7 checks, each 1/7: Profile photo, Verified registration, About you (≥ 50 chars), Areas
  of practice, Treatments offered (≥ 3), Languages you speak, Experience. Returned as `completeness`.
- **Experience**: only once verified: this year − verified registration year; specialist years from the earliest
  verified MDS.
- **FMD Dentist ID**: `FMD-D-` + 8 digits, the last a Damm check digit. A typo never matches another dentist.
- **Registration numbers** are compared upper-case without spaces, `-`, `/`, `.`, `_`.
