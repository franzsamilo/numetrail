# Numetrail — Google Play release runbook

Everything needed to take Numetrail from this repo to a **public production**
listing on Google Play. Work top-to-bottom. The **developer account is the long
pole** — start Step 1 today; the app build and all paperwork are already done.

Companion files in this folder:
- [`PRIVACY_POLICY.md`](./PRIVACY_POLICY.md) — host this at a public URL
- [`store-listing.md`](./store-listing.md) — title, descriptions, graphics
- [`data-safety.md`](./data-safety.md) — Data Safety form answers
- [`content-rating.md`](./content-rating.md) — IARC questionnaire answers

---

## ⚠️ Step 0 — Back up the upload keystore (do this first)

Releases are signed with an **upload key** that was generated for this app. If
you lose it you cannot ship updates without a Play support reset.

- **Keystore file:** `C:\Users\Franz Samilo\keystores\numetrail-upload.jks`
- **Passwords / alias:** in `android/key.properties` (git-ignored, never committed)
- **Alias:** `upload`  ·  **Valid:** ~27 years

**Back up BOTH the `.jks` file and `key.properties`** to at least two safe places
(a password manager + private cloud storage). Do **not** commit them to git.

> Google uses **Play App Signing**: when you first upload, Google generates and
> safely holds the *app signing key* (so end users are always protected). Your
> `.jks` is only the *upload* key — but you still need it for every future update.

---

## Step 1 — Create the Google Play developer account ($25, one-time)

**Recommended: register as an _Organization_ (the school).**
- Developer name appears as *Antique National School*.
- Organizations are **exempt** from the "12 testers for 14 days" rule → you can
  go closer to straight-to-production.
- Requires a **D-U-N-S number** (free from Dun & Bradstreet, ~1–14 day lead time).
  Request it first if the school doesn't already have one.

**Alternative: a _Personal_ account.**
- Simpler identity verification (government ID), no D-U-N-S.
- **But** a new personal account must run **closed testing with ≥12 testers
  opted in for 14 continuous days** before it can apply for production access.

Either way, expect **identity verification** to take a few days. Pay the **$25**
one-time fee. This step gates everything — do it now.

---

## Step 2 — Create the app

Play Console → **Create app**:
- **App name:** `Numetrail` (or `Numetrail: Math Adventure`)
- **Default language:** English
- **App or game:** Game  ·  **Free or paid:** Free
- Accept the developer program & US export declarations.

---

## Step 3 — Complete "App content" (every item must be green)

Play Console → **App content**:

| Item | What to do |
|---|---|
| **Privacy policy** | Paste the public URL where you hosted `PRIVACY_POLICY.md` |
| **App access** | Choose "All functionality available without special access," and add a review note: **"On the sign-in screen, tap *Continue as Guest* — no account needed."** (This stops reviewers getting stuck on the login screen.) |
| **Ads** | **No**, the app has no ads |
| **Content rating** | Run the questionnaire → use [`content-rating.md`](./content-rating.md) |
| **Target audience & content** | Select age bands **13–15, 16–17, 18+**. "Designed for children" → **No**. (This keeps it out of the Families program, as agreed.) |
| **Data safety** | Enter the answers in [`data-safety.md`](./data-safety.md) |
| **Government apps / News / Health** | No to each |
| **Financial features** | None |
| **Data deletion** | Point to the contact email in the privacy policy |

---

## Step 4 — Store listing & graphics

Play Console → **Main store listing**: paste the copy from
[`store-listing.md`](./store-listing.md). Then upload the required graphics:

- **App icon** 512×512 — ✅ provided → `docs/play-store/app-icon-512.png`
- **Feature graphic** 1024×500 — ✅ provided → `docs/play-store/feature-graphic.png`
- **2–8 phone screenshots** — ✅ provided → `docs/play-store/screenshots/` (capture instructions in store-listing.md if you want to retake them)

App category: **Games → Educational**.

---

## Step 5 — Upload the build to a test track first

1. Play Console → **Testing → Internal testing → Create new release**.
2. On first upload, **accept Play App Signing**.
3. Upload **`app-release.aab`** (from `build/app/outputs/bundle/release/`).
4. Add your own email as a tester, open the opt-in link, install, and **smoke
   test on a real phone** — confirm sign-in/guest, a lesson video, both games,
   and CSV export all work.

This proves the signed bundle is good before any production push.

---

## Step 6 — Closed testing (only if you used a _personal_ account)

- Create a **Closed testing** track, add **≥12 testers**, keep them opted in for
  **14 continuous days**, then **Apply for production access**.
- **Organization accounts skip this** and can go straight to Step 7.

---

## Step 7 — Production release

1. Play Console → **Production → Create new release**.
2. Promote the tested bundle (or upload `app-release.aab` again).
3. Write release notes (e.g. *"First release — two math games, guided lessons,
   and a progress journal."*).
4. Choose countries (Philippines + any others) and **roll out**.
5. First review typically takes a few days (can stretch to ~2 weeks).

---

## Updating the app later

1. Bump the version in `pubspec.yaml` — **`versionCode` (the `+N`) must increase
   every upload**. Example: `1.0.0+1` → `1.0.1+2`.
2. Rebuild the bundle: `flutter build appbundle --release`
   _(on this build machine, use the documented no-space-SDK + local SSL
   truststore workarounds kept in your local environment notes — not committed)._
3. Always `flutter clean` before a release build (avoids a stale asset bundle).
4. Upload the new `app-release.aab` to a track and roll out.

---

## Current build facts

- **Application ID:** `ph.school.numetrail` (permanent)
- **Version:** `1.0.0+2`
- **Format:** Android App Bundle (`.aab`) — required for new Play apps
- **Signing:** upload keystore via `android/key.properties` (git-ignored)
