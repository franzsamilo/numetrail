# Play Store release — design & decisions (2026-06-24)

## Goal

Publish Numetrail to **Google Play, public production**, as a general
**13+ / non-Families** app.

## Decisions (locked with the user)

| Decision | Choice | Rationale |
|---|---|---|
| Keep online features? | **Yes** — embedded YouTube lessons + optional Google login stay | Internet is available at point of use; the team chose the online lesson |
| Store category | **General / 13+**, not "Designed for Families" | Avoids strict Families-SDK rules that would threaten the YouTube embed; honest for a 13+ secondary-school audience |
| Distribution | **Public production** | User's stated intent |
| Account type | **Organization** (school) recommended; personal is the fallback | Org accounts skip the 12-tester / 14-day gate |
| Application ID | `ph.school.numetrail` (was doubled `…numetrail.numetrail`) | Cleaner permanent identity; last chance to change is before first publish |
| Version | `1.0.0+1` | First public release |

## Key finding

The app had drifted from its original "fully offline" spec (CLAUDE.md §1). The
router forces a sign-in screen and **gates every main level behind a YouTube
video** (`router.dart` → `/lesson/:group`), so it no longer runs offline. A
"Continue as Guest" path exists and bypasses login. For a child/teen app this
matters for Play policy (Data Safety + privacy policy required) and for the
research run (venue Wi-Fi dependency). The team accepted the online dependency.

## Work completed in-repo

- **Release signing**: `android/app/build.gradle.kts` loads an upload key from
  git-ignored `android/key.properties`; falls back to debug signing when absent.
- **Upload keystore** generated at `C:\Users\Franz Samilo\keystores\numetrail-upload.jks`
  (alias `upload`, 10000-day validity). Not committed.
- **`applicationId`** → `ph.school.numetrail`. **Version** → `1.0.0+1`.
- **Signed `.aab`** built via `flutter build appbundle --release`.
- **Play paperwork** drafted in `docs/play-store/`: runbook (`README.md`),
  `PRIVACY_POLICY.md`, `store-listing.md`, `data-safety.md`, `content-rating.md`.

## User-owned actions (cannot be done from code)

1. Create + verify the Play developer account ($25, identity check — the long pole).
2. Host `PRIVACY_POLICY.md` at a public URL.
3. Capture phone screenshots + provide a 1024×500 feature graphic + 512² icon.
4. Fill the App content forms (privacy, data safety, content rating, target audience).
5. Upload the `.aab`, run the test track, (if personal) the 12-tester/14-day gate,
   then production rollout.

## Risks / notes

- **Data Safety accuracy**: embedded YouTube + optional Google login mean the app
  must declare some collected data. Simplest mitigation offered: default the
  cohort to **guest mode**, and optionally switch the lesson to open in the
  external YouTube app (a small `url_launcher` change) to reach a clean
  "no data collected" declaration.
- **Child-data nuance**: actual users are ~12–13; declared audience is 13+. Guest
  mode (no Google identity collected) keeps this low-risk.
- **APK/AAB size**: the maze world-sprite art keeps the build large; Play's
  per-device delivery from the AAB makes the effective download smaller than the
  old per-ABI APKs.
