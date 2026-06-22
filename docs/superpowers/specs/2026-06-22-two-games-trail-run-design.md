# Two Games + Trail Run — design

**Date:** 2026-06-22
**Status:** Adopted — building.

## Goal

Add a second *full* game — **Trail Run**, a count-up arithmetic sprint — and restructure the
information architecture so a kid picks **Game → Group → Level** in stages (never more than
~3 choices on a screen, so we don't overwhelm low-literacy Grade-7 players). Both games share
the same catalog: 2 groups (Add & Subtract, Multiply & Divide) × 3 difficulties (Easy/Medium/Hard).
Trail Run logs to the same research CSV and tracks completion + a best time per level.

## Information architecture (staged)

```
Home          →  [ The Maze ]        [ Trail Run ]
group hub      →  [ Add & Subtract ]  [ Multiply & Divide ]
level picker   →  [ Easy ]  [ Medium ]  [ Hard ]
play           →  that game, that group, that difficulty
```

- **Home**: two **game** cards — The Maze (`→ /codex`), Trail Run (`→ /run`). Keep the progress
  strip, numbered secondary actions, and teacher test row.
- **Maze (unchanged):** `/codex` → `/codex/group/:group` → `/play/:id`.
- **Trail Run (new):** `/run` → `/run/group/:group` → `/run/:id`.
- **Shared pickers:** `CodexHubScreen` and `GroupScreen` gain an optional `game` param
  (default `maze`, so existing routes/tests are untouched). When `game == run` they route to
  `/run/...` and read run-level ids / best times.

### Level id scheme (zero CSV schema change)

Trail Run level ids = **maze id + 100**, so they're distinct integers that still slot into the
existing `levelsCompleted: List<int>` and `AttemptLog.levelId: int`:

| Group | Easy | Medium | Hard |
|---|---|---|---|
| A&S maze | 11 | 12 | 13 |
| A&S run  | 111 | 112 | 113 |
| M&D maze | 21 | 22 | 23 |
| M&D run  | 121 | 122 | 123 |

`groupForLevelId` extended: `110–119 → as`, `120–129 → md`. This makes the existing lesson gate
(`lessonRequiredFor`) apply to run levels for free.

## Trail Run mechanic (`SprintScreen`, `/run/:id`)

- **10 problems**, difficulty ramps within the run (reuse `pickNextProblem` with the group's
  `skillFilter` + a per-position `preferredDifficulty` that walks up to the run's tier).
- **3 answer tiles**: correct answer + 2 distractors (`sprintChoicesFor`). MC items reuse their
  `choices`; numeric items get generated near-miss distractors (off-by-one, off-by-ten,
  sign-flip — distractors mirror real arithmetic mistakes).
- **One attempt per problem**, advance regardless:
  - Correct → tile flashes moss-green, `correct` sfx, Numi steps forward, next problem.
  - Wrong → tapped tile flashes rust, the correct tile pulses green ~0.8 s (micro-correction),
    `wrong` sfx, Numi stays, advance anyway.
- **Count-up timer** (DM Mono), always finishes, **no lockout, no penalty** (per CLAUDE.md §4.2
  "timer scores but never blocks").
- Every tap appends an `AttemptLog(levelId = runId, problemId, skill, correct,
  timeMs = per-problem elapsed, rankAtTime = 0, timestamp)` to `statsProvider` — uniform with the
  maze, so the CSV stays one shape.
- **Result screen**: finish time, `X / 10` correct, best time for this run, then a
  **missed-problems review** (each missed problem + its `explanation`, reusing the `InsightOverlay`
  look) — this is how we honor the client's "feedback/explanation on every wrong" rule without
  killing sprint tempo. Completing adds `runId` to `levelsCompleted`; `bestSprintMs[runId]` updates
  if improved. "Run again" / "Back".
- **Lesson gate**: `/run/:id` redirects to `/lesson/:group` when the group video is set and
  unwatched — same gate as the maze (and both group videos are now set).

## State changes (`PlayerState`)

- Add `Map<String,int> bestSprintMs` (key = `runId` as string), defaulted `{}` (back-compat
  `fromJson`/`copyWith`).
- Run completion reuses `levelsCompleted` (run ids 111–123 don't collide with maze 11–23).
- New `PlayerNotifier.recordSprintResult(int runId, int timeMs, {required bool completed})`.

## Files

**New**
- `lib/core/game/sprint_choices.dart` — `List<String> sprintChoicesFor(Problem, {Random})`.
- `lib/core/game/sprint_levels.dart` — run catalog: id ↔ (group, difficulty, name), skill filters.
- `lib/state/sprint_provider.dart` — `SprintSession` (queue, index, correct count, start/elapsed,
  missed list) as an autoDispose Notifier seeded by runId.
- `lib/features/sprint/sprint_screen.dart` — the game.
- `lib/features/sprint/sprint_result.dart` — result + missed review (or in-screen overlay).

**Modify**
- `lib/app/router.dart` — `/run`, `/run/group/:group`, `/run/:id` routes + run lesson gate + back routes.
- `lib/features/home/home_screen.dart` — two **game** cards in place of the two group cards.
- `lib/features/codex/codex_hub_stub.dart` — optional `game` param.
- `lib/features/codex/group_screen.dart` — optional `game` param (run ids, `/run/:id` taps, best-time badge).
- `lib/core/types/player_state.dart` — `bestSprintMs`.
- `lib/state/player_provider.dart` — `recordSprintResult`.
- `lib/core/content/lesson_videos.dart` — `groupForLevelId` maps 110–129.

**Tests**
- New: `test/core/game/sprint_choices_test.dart`, `test/state/sprint_provider_test.dart`,
  `test/features/sprint/sprint_screen_test.dart`.
- Update: `test/app/router_test.dart`, `test/widget_test.dart`, `test/responsive_audit_test.dart`,
  `test/core/player_state_test.dart`, `test/state/player_provider_test.dart`.

## Locked decisions

Length **10**; **one attempt** per problem; explanations in a **post-run review**; **full-game
parity** (completion + best time); **sentinel level ids** (no CSV schema change); **3 tiles** with
generated distractors for numeric items.

## Out of scope

No new problem content; no leaderboards/multiplayer; no new audio assets (reuse existing sfx +
music); no change to maze gameplay.
