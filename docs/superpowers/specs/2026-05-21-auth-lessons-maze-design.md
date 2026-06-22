# Auth, Lessons, Maze Rewrite — Design

**Date:** 2026-05-21
**Author:** Claude Code (Opus 4.7) for franzsamilo
**Status:** Approved by user ("START ALL")

## Goal

Add three connected systems to Numetrail:

1. **Google login via Supabase** — gates the app
2. **Video lesson screen** — gates each level
3. **Maze rewrite** — replace linear station track with branching wall-corridor maze, 5 checkpoints, fog-of-war, sudden-death (game over on first wrong)

User flow: Login → Codex hub → Lesson (per level) → Maze → Result.

## Amendment to CLAUDE.md §10

CLAUDE.md declares the app **"Fully offline (no servers, no accounts, no internet sync, no analytics)"**. The user has explicitly directed otherwise:

- Login requires internet (Supabase + Google OAuth)
- Video lessons stream from YouTube (also internet)
- Per-player progress now binds to a Supabase user.id

The rest of the app (gameplay, journal, stats CSV) remains local-first. Hive boxes are still the source of truth for progress; Supabase only authenticates and identifies.

## Phase A — Maze

### Visual

- Coral ink walls on cream paper (matches "Tropical Editorial" palette)
- Orthogonal line segments only (no diagonals)
- Numi mascot as player marker
- 5 wax-seal numbered checkpoints at fixed positions
- "Trail" of moss/green ink behind player along correct path
- Fog: rooms beyond current+1 render at 0.15 opacity + slight blur

### Data model

`Room` gains:
- `correctExit: String?` — id of the next room on the correct path
- `trap: {dx, dy}?` — relative offset for the wrong-path animation
  (where Numi walks briefly before game over)

`Level` gains:
- `canvas: {width, height}` — logical canvas dimensions (default 900×700)

Existing branching exits in level JSONs get linearized: each intermediate
room has exactly one forward exit (the correct one) plus a `trap` offset.

### Game flow

1. Player enters level → starts at room 0 (start)
2. Walks to checkpoint 1 → problem panel shows
3. Correct → Numi animates along corridor to checkpoint 2
4. Wrong → Numi animates a short distance toward trap position → **Game Over overlay**
5. Game Over shows: problem, your answer, correct answer, explanation, [Try Again] [Home]
6. Try Again → reset to checkpoint 1 (level start); progress on other levels preserved
7. Reach checkpoint 5 → final correct → animate into exit → level complete

### Timer

- Counts up from level start (no upper limit, matches research framing)
- Resets on Try Again
- Recorded with each AttemptLog

### Files

- `lib/features/play/maze_painter.dart` — new
- `lib/features/play/maze_view.dart` — new
- `lib/features/play/game_over_overlay.dart` — new
- `lib/features/play/station_track.dart` — deleted
- `lib/features/play/play_screen.dart` — major rewrite
- `lib/features/play/hud.dart` — minor (timer keeps)
- `lib/state/session_provider.dart` — add `gameOver`, `checkpointIdx`
- `lib/core/types/level.dart` — extend Room + Level
- `assets/content/levels/level_*.json` — add canvas + traps + correctExit

## Phase B — Video lessons

### Visual

- Full-screen YouTube embed via `youtube_player_flutter`
- Below player: title + "Continue to Maze" button
- Continue button locked (greyed) until video is 90% watched OR `onEnded`
- Skip button NOT offered

### Data model

`PlayerState` gains:
- `lessonsWatched: List<int>` — level IDs whose lesson is done

### Routing

- New route: `/lesson/:id`
- `/play/:id` redirects to `/lesson/:id` if not yet in `lessonsWatched`
- After watching, "Continue" navigates to `/play/:id`

### Files

- `lib/features/lesson/lesson_screen.dart` — new
- `lib/core/content/lesson_videos.dart` — new, maps level id → YouTube ID
- `lib/app/router.dart` — add route + redirect
- `lib/core/types/player_state.dart` — add lessonsWatched
- `lib/state/player_provider.dart` — add markLessonWatched
- `pubspec.yaml` — add youtube_player_flutter

### Video IDs

- Level 2 (basic_ops): `O6bRgxVRoZ4` (user-provided)
- Level 3 (multiplication): TBD — placeholder same as L2 for now
- Level 4 (division): TBD — placeholder same as L2 for now

## Phase C — Supabase + Google login

### Approach

- Use `supabase_flutter` for session storage + identity
- Use `supabase_flutter.signInWithOAuth(OAuthProvider.google)` for the
  OAuth flow (browser-based; simpler than native — no google-services.json
  required for the demo)
- App-level redirect: any non-`/login` non-`/about` route requires session
- `PlayerState` storage in Hive keyed by `user.id` so each Google account
  has its own progress

### Required from user

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- Google provider enabled in Supabase Auth dashboard with OAuth redirect
  URLs configured for `io.supabase.numetrail://login-callback/`

### Scaffold without creds

Code lands with placeholder constants in `lib/core/auth/supabase_config.dart`.
User edits two strings and runs. Login is otherwise functionally complete.

### Files

- `lib/core/auth/supabase_config.dart` — new (constants user fills)
- `lib/state/auth_provider.dart` — new
- `lib/features/auth/login_screen.dart` — new
- `lib/main.dart` — add Supabase.initialize
- `lib/app/router.dart` — add /login + redirect
- `lib/core/storage/hive_setup.dart` — bind player box key to user.id
- `pubspec.yaml` — add supabase_flutter

## Test impact

~30 tests in `test/features/`, `test/core/`, `test/widget_test.dart` and
`test/app/router_test.dart` will need updates for the new flows. The bulk
of breakage is in `play_screen` tests because the wrong-answer flow
changes from "retry" to "game over".

## Trim list (if time runs out)

1. Drop Phase C scaffolding to a single placeholder login screen with a
   "Continue as Guest" that just navigates to /codex — user wires real
   Supabase later
2. Drop video gate, keep lesson screen as an opt-in
3. Ship maze in 3 levels with a single hand-authored layout reused

## Out of scope for this iteration

- Native Google sign-in (vs. OAuth browser flow)
- Multi-account switching UI
- Offline-cached video lessons
- Replacing maze on level 1 (kept as the sets bonus level for now)
