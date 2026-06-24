# Play Console — Data Safety answers

Where to enter: **Play Console → App content → Data safety**. Below is a
recommended, defensible set of answers for the **current build** (Google sign-in
optional + embedded YouTube lessons). Read the notes — a couple depend on
choices you make.

> **Tip to simplify everything:** for the research run, have students use
> **"Continue as Guest."** Then no Google account data is collected at all. The
> Google option still ships, so it must still be declared below, but guest use
> keeps real data collection to essentially nothing.

---

## Section 1 — Overview

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all user data encrypted in transit? | **Yes** (HTTPS) |
| Do you provide a way for users to request data deletion? | **Yes** — via the contact email in the privacy policy |

## Section 2 — Data types collected

Declare these. "Collected" = leaves the device. Everything stored only on the
device (scores, practice log, the name you type) is **on-device only** and is
**not** declared as collected.

| Data type | Collected? | Why | Notes |
|---|---|---|---|
| **Personal info → Email address** | Yes (optional) | App functionality, Account management | Only if the user taps "Sign in with Google" |
| **Personal info → Name** | Yes (optional) | App functionality, Account management | Google display name |
| **Personal info → Other (profile photo URL)** | Yes (optional) | App functionality | Avatar shown after sign-in |
| **App activity → App interactions** | Yes | App functionality | Conservative declaration for the embedded YouTube player |
| **Device or other IDs** | Yes | App functionality | Conservative declaration for the embedded YouTube player |

For **each** "Yes" above, set:
- **Collected**: Yes. **Processed ephemerally**: No.
- **Required or optional**: **Optional** for the Google ones; the YouTube ones are tied to viewing a lesson.
- **Shared** with third parties:
  - Email / Name / Photo → shared with **Supabase** (service provider) and **Google** (sign-in). In the form, "sharing" means transfer to a third party; mark **Yes** and the purpose **App functionality**, **not** advertising.
  - App interactions / Device IDs → shared with **Google (YouTube)**, purpose **App functionality**.

## Section 3 — Security practices

| Question | Answer |
|---|---|
| Data encrypted in transit | **Yes** |
| Users can request deletion | **Yes** |
| Committed to Play Families Policy | **No** (not a child-directed / Families app — target audience 13+) |
| Independent security review | No (leave unchecked) |

---

## If you want the simplest possible Data Safety form

Ask me to switch the lesson from the **embedded** YouTube player to **"open in
the YouTube app/browser"** (a small `url_launcher` change). Then the video data
collection moves entirely to YouTube's own app, and — combined with guest-mode
use — you could declare **"No data collected, no data shared,"** which is the
cleanest possible answer for a school app. The trade-off: the lesson opens
outside Numetrail instead of inside it.
