# Numetrail — Google Play **private link** runbook

This takes Numetrail from this repo to a **private Internal-testing link** on Google
Play: a single opt-in URL you send to the school, the judges, and up to **100
testers**. They tap the link, install from the Play Store like any normal app, and
nobody else can find or download it. **This is the route the client chose.**

**Why this route is the easy one:**

- **No D-U-N-S number, no company paperwork** — a **personal** developer account is enough.
- **No "12 testers for 14 days" wait.** That gate only applies to *production* on new
  personal accounts. **Internal testing is exempt** — it goes live within minutes of upload.
- The only real lead time is the one-time **$25** fee + **identity check** on the
  account (usually a few days).

Companion files in this folder (fill these into the console as Play asks for them):
- [`PRIVACY_POLICY.md`](./PRIVACY_POLICY.md) — the privacy policy text (required, because the app embeds YouTube lessons + optional Google sign-in). **Already published as a web page** — see [Privacy-policy hosting](#privacy-policy-hosting) below.
- [`data-safety.md`](./data-safety.md) — Data Safety form answers
- [`content-rating.md`](./content-rating.md) — IARC content-rating answers
- [`store-listing.md`](./store-listing.md) — title / descriptions / graphics (**only needed if you later go fully public** — not required for a private link)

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

## Step 1 — Create a Google Play developer account ($25, one-time)

For the private link, a **Personal** account is all you need:

- Identity is verified with a **government ID** — **no D-U-N-S, no business registration**.
- Pay the **$25** one-time fee.
- Expect identity verification to take **a few days**. This is the only real wait in
  the whole process, so start it now.

> You do **not** need an Organization account or a D-U-N-S number for a private
> link. (Those only matter if the school later wants a *public* listing without the
> 12-tester/14-day gate — see the optional section at the end.)

---

## Step 2 — Create the app

Play Console → **Create app**:
- **App name:** `Numetrail` (or `Numetrail: Math Adventure`)
- **Default language:** English
- **App or game:** Game  ·  **Free or paid:** Free
- Accept the developer program & US export declarations.

---

## Step 3 — Fill the "App content" forms Play asks for

Even a private test track needs a few declarations. Play will show a checklist and
tell you exactly which items block your release — work that list. The one that
always blocks is the **privacy policy URL**, because the app embeds YouTube and
offers Google sign-in.

| Item | What to do |
|---|---|
| **Privacy policy** | Paste this URL: **`https://franzsamilo.github.io/numetrail/`** (already published — see [Privacy-policy hosting](#privacy-policy-hosting); needs a one-time Pages toggle). |
| **App access** | "All functionality available without special access," + a note: **"On the sign-in screen, tap *Continue as Guest* — no account needed."** |
| **Ads** | **No** — the app has no ads |
| **Content rating** | Run the questionnaire using [`content-rating.md`](./content-rating.md) |
| **Target audience & content** | Age bands **13–15, 16–17, 18+**. "Designed for children" → **No**. |
| **Data safety** | Enter the answers from [`data-safety.md`](./data-safety.md) |

You do **not** need the full store listing, description, or screenshots for a
private link — those are only required to go public (optional section below).

---

## Step 4 — Upload the build to Internal testing (this is the destination)

1. Play Console → **Testing → Internal testing → Create new release**.
2. On first upload, **accept Play App Signing**.
3. Upload **`app-release.aab`** from `build/app/outputs/bundle/release/`.
4. Add a short release note (e.g. *"First build — two math games, guided lessons, progress journal."*).
5. **Save → Review release → Start rollout to Internal testing.** It's live within minutes.

---

## Step 5 — Add testers and copy the private link

1. On the **Internal testing** page → **Testers** tab.
2. Add tester emails (each person's **Google-account email**) — up to **100** — or
   create a Google Group and add that group.
3. Click **Copy link** to get the opt-in URL. **That URL is your private
   distribution** — send it to the school / judges.
4. Each tester, on their phone:
   - opens the link, taps **Become a tester / Accept**,
   - then taps the **"Download it on Google Play"** link to install.

> Gotchas: a tester must be signed into their phone with the **same Google account**
> you added, and the very first opt-in can take a few minutes to propagate before
> the Play listing appears for them.

---

## Step 6 — Smoke-test on a real phone

Install via the link yourself first and confirm, on a real device:
- **Continue as Guest** works (no account needed),
- a **lesson video plays and its controls render** (the play/pause/fullscreen
  buttons — this was the last bug fixed; the rebuilt bundle includes the fix),
- **both games** (Maze + Trail Run) are playable,
- **CSV export** opens the Android share sheet from the Journal.

If all of that works, the private link is ready to hand out.

---

## (Optional, later) Going fully public on the Play Store

Only if the school later wants the app **searchable** by anyone:

1. Complete the full **Main store listing** + graphics from [`store-listing.md`](./store-listing.md)
   (icon and feature graphic are already provided in this folder).
2. Clear production access:
   - **Personal account** → run a **Closed testing** track with **≥12 testers opted
     in for 14 continuous days**, then **Apply for production access**; **or**
   - register the school as an **Organization** (needs a free **D-U-N-S** number) to
     **skip** that gate.
3. Play Console → **Production → Create new release** → promote the same bundle →
   choose countries → **roll out**. First review can take a few days to ~2 weeks.

---

## Updating the app later

1. Bump the version in `pubspec.yaml` — **`versionCode` (the `+N`) must increase
   every upload**. Example: `1.0.0+2` → `1.0.1+3`.
2. **Always `flutter clean` before a release build** (avoids a stale asset bundle
   that ships an app with missing levels/fonts).
3. Rebuild the bundle: `flutter build appbundle --release`
   _(on this build machine, use the documented no-space-SDK + local SSL truststore
   workarounds from the local environment notes — not committed)._
4. Upload the new `app-release.aab` to the Internal testing track and roll out.
   Existing testers get the update automatically.

---

## Privacy-policy hosting

The privacy policy is published as a self-contained web page on the repo's
**`gh-pages`** branch. (Source of truth stays in
[`PRIVACY_POLICY.md`](./PRIVACY_POLICY.md); the page is a hand-built `index.html`
on that branch, with no external requests.)

**Public URL:** `https://franzsamilo.github.io/numetrail/`

**One-time step to make it live** (it could not be toggled from the CLI here):

1. GitHub → the repo → **Settings → Pages**.
2. **Build and deployment → Source:** *Deploy from a branch*.
3. **Branch:** `gh-pages`  ·  **Folder:** `/ (root)`  →  **Save**.
4. Wait ~1 minute, then open the URL above to confirm it loads.

To update the policy later: edit `PRIVACY_POLICY.md`, mirror the change into the
`index.html` on the `gh-pages` branch, and push that branch.

---

## Current build facts

- **Application ID:** `ph.school.numetrail` (permanent)
- **Version:** `1.0.0+2` (versionCode **2**)
- **Built from commit:** `eb09894` — includes the MaterialIcons fix so the lesson
  video controls render (the previous bundle predated it).
- **Format:** Android App Bundle (`.aab`) — required for new Play apps. Split-per-ABI
  APKs are also built as an offline **sideload fallback** (not used by the Play link).
- **Signing:** upload keystore via `android/key.properties` (git-ignored).
