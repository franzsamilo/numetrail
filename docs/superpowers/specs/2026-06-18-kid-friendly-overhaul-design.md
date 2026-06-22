# Numetrail — Kid-Friendly Overhaul Design

**Date:** 2026-06-18
**Status:** Draft for approval
**Scope:** Visual restyle, gameplay rewrite, content refresh, audio, character marker, pause control, lesson→exercise IA.

---

## 1. Why this design exists

Stakeholder request (Kerah, ANSC research team) refines the prototype on six fronts:

1. The app must read as a kids' cartoon, not a research console.
2. A wrong answer must **not** restart the level — it pushes the player back to the junction centre and they retry the same equation.
3. Equations are the new ERUNT integer set (10 each of +, −, ×, ÷ — Kerah's list). Existing word problems stay.
4. Player marker must be a 2D animated character, not the geometric compass diamond.
5. Lessons grouped: one video → A&S exercises (easy → hard); one video → M&D exercises (easy → hard).
6. A pause/back control during play, upbeat public-domain background music, and overall liveliness.

This spec covers ONE coherent pass — visuals + mechanics + content + audio + IA — because the gameplay change cannot ship without the visuals and the visuals do not work without the new IA. It does NOT introduce new mechanics beyond the maze (matching/sprint games stay in the "Multiple games" backlog from `product_erunt_target.md`).

---

## 2. Visual identity — "Crayon Quest"

Replaces the current "Sky / Editorial" minimalist look with a hand-drawn-storybook cartoon style. The change is **additive on the existing layout primitives** (cards, buttons, blocks) — we keep IA bones, swap the paint.

### 2.1 Palette (`lib/design/colors.dart`)

Repoint the canonical slots, keep the back-compat aliases so existing call-sites keep compiling.

| Slot | New value | Use |
|---|---|---|
| `canvas` | `#BFE3FF` sky | Primary screen background (gradient to `#A8D5FA` at bottom) |
| `canvasMuted` | `#9CC8E8` | Cloud shadows, sky band behind HUD |
| `canvasLine` | `#4E6A88` | Heavy cartoon outlines (3px borders) |
| `paper` | `#FFF6E0` | Card / page surface (warm cream) |
| `paperMuted` | `#FFEDC8` | Inset fields |
| `coral` | `#FF6B5C` | Primary CTA (warm cartoon red-coral) |
| `coralMid` | `#E64C3F` | Pressed CTA |
| `coralDeep` | `#B22F25` | Outline / shadow of CTA |
| `saffron` | `#FFD24A` | Sun, coins, score sparkles |
| `saffronDeep` | `#E0A60C` | Saffron outline |
| `wave` | `#3CC4D8` | Water, info chips, A&S theme |
| `success` (grass) | `#5BC25B` | Correct flash, grass hills, M&D theme |
| `error` (wax) | `#D63A3A` | Wrong flash (used briefly, not for game-over) |

Back-compat aliases (`leather*`, `parchment*`, `ink*`, `cream*`, `brass*`, `wax`, `moss`, `fog`) keep their slot mappings — no code outside `colors.dart` needs to change palette names.

### 2.2 Typography

Keep the existing four families bundled — only the **defaults** shift toward a friendlier register:

- `display` / `headline` → switch from Crimson Pro bold-900 to **IM Fell English** at 36pt (already bundled, never used after the editorial pass) for hand-drawn warmth on titles. Use Crimson Pro Bold only for the cartoon-comic dialogue inside the problem popup.
- `body` → Crimson Pro Regular, unchanged.
- `numeral` → DM Mono with `fontWeight: w700` (the chunky calc-display look kids associate with "score").
- `monoLabel` → keep — survives as the tiny "LEVEL 1 / EASY" kicker on tiles.

The existing `AppText` constants stay; we add `AppText.cartoonTitle` (IM Fell, 38pt, with a 3px outline drawn via `Stack(stroke + fill)` in a new `OutlinedText` widget).

### 2.3 Background — `CartoonBackdrop` widget

Replaces `PaperTexture` on play / home / lesson screens (the editorial flat backdrop stays only on About / Profile / Test result screens to keep them readable).

A single `CustomPainter` paints:

1. Vertical sky gradient (`canvas` top → `canvasMuted` bottom).
2. A friendly sun in the upper-right at ~12% of the canvas, with three short rays.
3. Three layered cloud silhouettes (parallax-friendly, but static for v1) drawn as overlapping circles with `paper` fill + 2px `canvasLine` outline.
4. Two rolling green hills along the bottom 28% (`success` fill, darker outline). The HUD bar / pause button sit above these.
5. Optional `MediaQuery.disableAnimationsOf` skips a tiny cloud-drift animation (off by default for v1 — static is fine on cheap phones).

Cost budget: one painter, all primitives, no images. No bitmap shaders. Should hold 60fps on Snapdragon-4 even at high DPI.

### 2.4 Surfaces

- **`CodexCard`** — keep the hard rectangle but bump corner radius to **18px**, swap shadow for a chunky **4px offset, 0 blur** drop in `canvasLine` (cartoon shadow). Outline stays 2px. Optional **3° rotation** on tiles when they're a level select pin.
- **`BrassButton`** — keep the coral block, give it a **20px radius**, **4px canvasLine outline**, and a chunky 6px offset shadow that snaps to 0 on press (the "stamp" feel kids' games use). Letter-spacing drops back to 1.5 (the 2.5-spaced mono editorial label reads cold for kids).
- **`PaperTexture`** stays exported for screens that opt out of `CartoonBackdrop`.

### 2.5 Motion

We're at the **"Medium-high motion, no scroll choreo"** dial position from `motion-system`:

- Springs / elastic curves replace the editorial `easeOutCubic` on entrances. The new `Motion.bounce = Curves.elasticOut` is added; default for cards, buttons, the character marker, and confetti.
- Page transitions stay paper-turn but the duration drops to 280ms and we add a tiny 2° wobble at the end.
- Wrong-answer push-back is dramatic: character squashes against an animated wall barrier, screen shakes 6px for 220ms, then the character bounces back to the room centre with an elastic curve.
- Background music ducks 60% during the popup and 100% during the wrong-answer sting.

---

## 3. Character — `Numi`, redesigned

The compass-diamond `NumiMascot` was deliberately geometric/editorial. We replace it with a **chunky-cartoon character**, still in `CustomPainter` (no PNG assets) so the APK stays under budget.

### 3.1 Character spec

- **Form factor:** a round-bodied fox-cub silhouette. Big head (60% of total height), small body, two short legs.
  - Head: warm orange (`coral`), oval, ~1.2× wider than tall, with two perked ears.
  - Cheek-blush dot: two `saffron` ovals on the cheeks.
  - Eyes: two large round whites with `ink100` pupils that follow movement direction.
  - Mouth: a thin smile (correct/idle), straight line (focused), down-curve (wrong), open "oh!" (game-end).
  - Body: same `coral` with a `paper` belly patch. Tiny tail behind.
- **Outlined:** 3px `canvasLine` outline over every part — the chunky-cartoon read.
- **Variants by mood:**
  - `idle` — gentle bob (`sin` 2400ms), occasional tail wag every ~6s.
  - `thinking` — head tilts 8° left, eyes glance up-left.
  - `walking` — legs swing alternately, head bobs in step with stride.
  - `correct` — quick squash-stretch + jump (translateY -10 then back, 380ms `elasticOut`), tail wags fast for 600ms.
  - `wrong` — squash horizontally (kinda "bonked"), eyes briefly become "X", recovers in 500ms.
  - `celebrating` — both arms (yes, we draw stubby arms in this state) raised, confetti emitter on top.

### 3.2 File layout

- Replace `lib/ui/widgets/numi_mascot.dart` (compass diamond) with a redesigned widget at the same path so existing call-sites keep working: home screen, complete overlay, test results.
- Add a `NumiCharacter` (same widget, different default size) used as the player marker inside the maze (drawn by the painter, not as a widget — actually let's keep the widget and let `MazeView` position it via `Stack + Positioned` instead of having the painter draw it).
- Old `NumiMood` enum stays (`happy, neutral, thinking, sad, celebrating`) plus new `walking, wrong` values.

### 3.3 The character inside the maze

`MazePainter` currently draws Numi inline. We split that out: the painter draws everything *except* the player, and `MazeView` positions a `NumiCharacter` widget at `playerPos` (transformed by the camera/zoom). This gives us Flutter-level animation hooks for the walk cycle, blink, mood without re-driving the painter.

The `NumiCharacter` widget receives:
- `pos` (logical) — for `Positioned`.
- `facingDir` — left/right (flips horizontally).
- `mood` — drives expression.
- `walking` — drives the leg cycle.
- All animation controllers live inside the widget; the play screen just toggles props.

---

## 4. Gameplay rewrite — push-back instead of sudden-death

### 4.1 New invariants

- A junction has up to three corridors (correct, altExit, decoy), unchanged.
- A **wrong answer no longer ends the run.** The player is "pushed back to the centre by the wall," they re-attempt the **same equation** until they get it right. This matches the user's spec verbatim: "you will only restart with the same equation and not go all the way back from the start."
- A correct answer on a real exit advances forward; on the decoy the character walks to the dead-end and back, exactly as today.
- The level can still be exited via the new **pause menu** (go to codex), which we treat as a *give-up* not a *game-over* (stats still log per attempt; no completion glyph).
- The **insight overlay** fires immediately on a wrong answer (explanation + dismiss). On dismiss the same popup re-opens with the answer field cleared so the player retries.

### 4.2 Detailed flow

```
player taps corridor
  → popup opens with that door's problem
    → submit
        ├─ correct on real exit → confetti, walk-forward
        ├─ correct on decoy → walk to dead-end, walk back, mark consumed
        └─ wrong (any door)
              → record AttemptLog (correct=false)
              → record Echo (for review chamber)
              → screen shake 6px, brief red flash on the chosen corridor
              → character animates push-back to centre (squash + bounce)
              → InsightOverlay fades in over the popup with explanation
                  • dismiss → popup re-opens (same problem, blank input)
                  • the door's problem does NOT change
```

The **same problem ID** stays bound to that door until correctly answered. The recent-id deduper is unchanged — when the player finally answers correctly, the next junction picks fresh problems.

### 4.3 Decoy on wrong

Currently wrong-on-decoy is sudden death. New behaviour: **same as wrong-on-correct** — push back, retry. The decoy is still a "wasted time" path on a correct answer; the difference is the wrong route is no longer punitive.

### 4.4 Game-over surface

We delete `_gameOver` plumbing in `play_screen.dart` and `game_over_overlay.dart` (or keep the file as it gets re-purposed for the pause menu — see §5). The `recordWrong` notifier call **stays** — stats still need wrong-attempt counts for the CSV deliverable.

### 4.5 Tests

- `play_screen` widget tests pivoted from "wrong → game over" to "wrong → insight fires + popup re-opens with same problem".
- New `responsive_audit` cases for the pause overlay (4 sizes × 6 screens stays 24, plus the new pause overlay smoke test).

---

## 5. Pause / back control

A `PauseButton` widget pins to the top-left of `play_screen.dart` inside `SafeArea`. Round 56dp button, `paper` fill, `canvasLine` outline, drawn `||` glyph. Tap opens the **PauseOverlay**:

- Dim the background to 65% canvas overlay.
- Centred `CodexCard` with three options:
  1. **Resume** — closes the overlay; gameplay continues from the same state.
  2. **Restart Level** — confirms (one tap), resets to checkpoint 1 of *this* level only.
  3. **Exit to Levels** — `context.go('/codex')`. Progress on this level so far is preserved (recent-id deduper resets — fresh run next time).
- A "Music: ON / OFF" toggle row at the bottom.
- A small "Sounds: ON / OFF" row.

While the overlay is open, the music ducks 70%, the timer pauses (HUD freezes), and corridor taps are gated by `_canPickCorridor` returning false.

### 5.1 HUD changes

The current HUD already shows level name + checkpoint dots + timer. We add an inline "❤️" indicator (just a `saffron` star icon + count) only if we end up gating retries — but per spec we do NOT gate retries, so the icon is omitted. The HUD stays as-is plus the pause button on the leading edge.

---

## 6. Content — the new ERUNT integer set

### 6.1 Pool layout

We add Kerah's 40 integer-arithmetic problems into the existing pools, **without removing** the current word problems (the user said "word problems are fixed"):

- `assets/content/problems/basic_ops_grade7.json` — keep existing 6 add + 6 sub (positive + word problems), **append** Kerah's 10 add + 10 sub (signed integers) → 32 total.
- `assets/content/problems/multiplication_grade7.json` — keep existing 20, append Kerah's 10 signed-integer multiplications → 30.
- `assets/content/problems/division_grade7.json` — keep existing 20, append Kerah's 10 signed-integer divisions → 30.

Problem IDs use a `-erunt-N` suffix to disambiguate from the existing IDs (`ops-add-erunt-01` through `ops-add-erunt-10`, etc.).

**Plain-language explanation for each new integer problem**, conforming to the existing style (sari-sari context, lola Nina, fingers, marbles). Each new problem MUST have a `hint`, `explanation`, and difficulty tier. Per Kerah's signed-integer focus, all 40 new entries are tagged `difficulty: 2` (medium) — they're harder than single-digit positive (`d1`) but easier than the existing double-digit word problems (`d3`).

Multiple-choice variants where useful (the prompt is short enough numerical that some can be MC for accessibility; others stay numeric).

### 6.2 Problem-engine ramp

The `difficultyForCheckpoint(int)` helper stays. We retune the level → difficulty band per level (§7), and the integer pool is the only d2 source.

### 6.3 Pre/post test pool

`assets/content/problems/erunt_test.json` already exists as the test screen pool. We rewrite it to contain **all 40 Kerah problems shuffled**, then trim/pick to 15 for the pre/post test (5 per operation roughly). Same equations in test and in game, **different shuffle**:
- Test order: deterministic shuffle on a fixed seed so pre and post show the same 15 in the same order.
- Game order: live picker is random + difficulty-biased — different every run.

This matches Kerah's note: "this is the new set of equations, same mn igamit sa game exercise but diffrent order sa game lng po."

---

## 7. Level IA — two groups, three difficulties each

### 7.1 New structure

Goodbye to "Counting Hall does all four ops." The two groups:

| Group | Level id | Name | Difficulty | Content |
|---|---|---|---|---|
| Add & Subtract | 11 | Sunny Steps | Easy | Positive single-digit add/sub from existing pool, d1 only |
| Add & Subtract | 12 | River Rapids | Medium | Kerah's signed-integer + and − (the 20 new items), mix |
| Add & Subtract | 13 | Cloud Climb | Hard | Existing double-digit add/sub + word problems, d3 |
| Multiply & Divide | 21 | Forest Trail | Easy | Single-digit × ÷ from existing pool, d1 |
| Multiply & Divide | 22 | Cave Crystals | Medium | Kerah's signed-integer × and ÷ (the 20 new items), mix |
| Multiply & Divide | 23 | Mountain Peak | Hard | Existing double-digit × ÷ + word problems, d3 |

Level IDs are intentionally `1X` / `2X` so they sort visually as "Group 1 / Group 2" and leave room for future expansion.

Each level is the same 5-checkpoint zig-zag maze — we author one new `level_NN.json` per row above. The painter / view code does not care about ID range.

### 7.2 Filtering inside each level

Problem pools are shared, so each level needs a way to filter. Two options:

1. Tag the level JSON with `difficulty: 1|2|3` and have the picker constrain to that tier (and only d2 for medium = the ERUNT integer subset).
2. Tag the level JSON with `skillTags: [opsAdd, opsSubtract]` and have the picker filter by skill.

We do **both**:
- `level.skillFilter: ['ops.add','ops.subtract']` to scope to A&S.
- `level.difficultyMin / difficultyMax` ints to scope to a band, **and** an optional `level.idPrefix: 'erunt'` to restrict to the new integer items inside the medium levels.

`ContentLoader.problemPool` returns the full pool; the play screen calls a new `pickNextProblem(... skillFilter: …, difficultyBand: …, idPrefix: …)` extension. Backward-compat: when filters are null the picker behaves exactly as today.

### 7.3 Routing

Add per-group hubs:
- `/codex` shows the **two group cards**: "Add & Subtract" / "Multiply & Divide".
- `/codex/group/as` shows the three A&S sub-levels.
- `/codex/group/md` shows the three M&D sub-levels.
- `/play/:id` unchanged.

The Sets bonus (`/play/1`) tucks under a small "Bonus chapters" link at the bottom of `/codex`. The original Levels 2/3/4 quietly redirect to their closest new sibling (2 → 13 Cloud Climb / mixed-ops home; 3 → 23 Mountain Peak; 4 → 23 Mountain Peak) so any deep link / shortcut doesn't 404.

### 7.4 Lesson gate

`lesson_videos.dart` currently has `2 → 'O6bRgxVRoZ4'`. We rewrite to map by **group**:

```dart
const kGroupLessons = {
  'as': 'O6bRgxVRoZ4',   // existing (Kerah said this is A&S placeholder)
  'md': null,            // null = no video yet; gate is bypassed
};
```

The `/lesson/:group` route plays the group video; on watch-completion the player gets `lessonsWatched.contains('as')`. The play-screen gate becomes "you watched the group's lesson, you may play any sub-level in that group." Existing `lessonsWatched: List<int>` field stays for compat (we add `List<String> groupsLessonsWatched`).

Per Kerah: video lessons follow her team's plan ("watch video about add and subtract, game exercise diff levels"). When no video is yet supplied (M&D for now), the gate is bypassed.

---

## 8. Audio — public-domain upbeat music

### 8.1 Dependency

Add `audioplayers: ^6.1.0` to `pubspec.yaml`. We do NOT add Firebase or any analytics SDK (per CLAUDE.md §2).

### 8.2 Service

`lib/core/audio/audio_service.dart` — singleton wrapping two `AudioPlayer` instances:

- **Music player** — loops a single track, gain controllable (duck for popups), can crossfade between tracks (lobby ↔ gameplay).
- **SFX player** — short one-shots: tap, correct chime, wrong buzz, walk step.

```dart
class AudioService {
  Future<void> init();                                  // preload, set loop
  Future<void> playMusic(MusicTrack track);             // crossfade if different
  Future<void> setMusicVolume(double v);                // 0..1
  Future<void> duck(Duration d, {double level = 0.4});  // temporary attenuation
  Future<void> sfx(SfxId id);                           // one-shot
  Future<void> setMusicEnabled(bool on);                // persisted
  Future<void> setSfxEnabled(bool on);                  // persisted
}
```

Enabled flags persist in the same `player` Hive box under `audio_music` / `audio_sfx` (default both ON).

### 8.3 Tracks

We ship a small CC0-licensed loop. Storage budget: ≤ 600KB total audio to keep the APK under 25MB. Public-domain options short-listed:

- **OpenGameArt CC0 tracks** (zero attribution, true public-domain alternative).
- **Kevin MacLeod CC-BY 4.0** (free with attribution — name in About).

For v1 we author the asset list, **add the file paths**, and put the actual OGG drop in a follow-up if licensing review isn't already done. The service no-ops gracefully when the file is absent (logs once in debug). This ships the code now and unblocks Kerah on track choice.

Asset layout:
- `assets/audio/music/lobby_loop.ogg` (lobby + codex)
- `assets/audio/music/play_loop.ogg`  (during gameplay)
- `assets/audio/sfx/tap.wav`
- `assets/audio/sfx/correct.wav`
- `assets/audio/sfx/wrong.wav`
- `assets/audio/sfx/walk.wav`

`pubspec.yaml` adds `assets/audio/`. Asset paths are constants in `lib/design/assets.dart` (per CLAUDE.md §16).

### 8.4 Mixing rules

- Music starts at 55% on app launch (kid-friendly, not loud).
- Ducks to 25% during the problem popup so the equation reads without audio competition.
- Ducks to 0% during the wrong-answer sting (200ms) then restores.
- Music crossfades 600ms between lobby/play tracks on `/play/*` enter/exit.

### 8.5 Attribution

About screen gains a "Music" credit row: "Music: <track-name> (CC0 / Public Domain)" — populated from a constants file once the track is chosen.

---

## 9. Files we will touch

(Just the high-impact set; tests + small follow-ons in §11.)

| File | Action |
|---|---|
| `lib/design/colors.dart` | Repoint slots to Crayon Quest palette; keep all back-compat aliases |
| `lib/design/typography.dart` | Add `cartoonTitle` + `OutlinedText` widget; tweak default headline to IM Fell |
| `lib/design/motion.dart` | Add `Motion.bounce` (elasticOut), `Motion.spring` |
| `lib/ui/painters/paper_texture.dart` | Keep — only About / Test results call it now |
| `lib/ui/painters/cartoon_backdrop.dart` | NEW — sky / sun / clouds / hills painter |
| `lib/ui/widgets/codex_card.dart` | 18px radius, chunky shadow |
| `lib/ui/widgets/brass_button.dart` | 20px radius, 4px outline, stamp-press shadow |
| `lib/ui/widgets/numi_mascot.dart` | REPLACE — cartoon fox-cub character, all-CustomPaint, mood + walking + facing |
| `lib/features/play/play_screen.dart` | Push-back-on-wrong; pause overlay; mascot drawn as widget; ducking audio |
| `lib/features/play/maze_painter.dart` | Drop player marker (now widget); paint nicer cartoon corridors (brown earth) |
| `lib/features/play/maze_view.dart` | Position `NumiCharacter` widget on top; expose facing direction |
| `lib/features/play/game_over_overlay.dart` | REPURPOSE as `PauseOverlay` (resume / restart / exit / music / sfx) — file renamed in a follow-up |
| `lib/features/play/insight_overlay.dart` | NEW — explanation card with dismiss → re-open popup |
| `lib/features/play/pause_button.dart` | NEW — 56dp round button |
| `lib/features/home/home_screen.dart` | Group structure: "01 ADD & SUBTRACT", "02 MULTIPLY & DIVIDE" |
| `lib/features/codex/codex_hub_stub.dart` | Two group cards + sub-level pickers via new sub-route |
| `lib/features/codex/group_screen.dart` | NEW — sub-level list for one group |
| `lib/app/router.dart` | New `/codex/group/:group` route; group-level lesson gate |
| `lib/core/content/lesson_videos.dart` | Group-keyed map + back-compat per-level helper |
| `lib/core/game/problem_engine.dart` | `skillFilter`, `idPrefix`, `difficultyBand` filter params |
| `lib/core/types/level.dart` | `skillFilter`, `difficultyMin`/`Max`, `idPrefix`, `groupId` fields |
| `lib/core/audio/audio_service.dart` | NEW — audioplayers wrapper |
| `lib/state/audio_provider.dart` | NEW — Riverpod gate over the service |
| `lib/state/player_provider.dart` | Add `audioMusic`, `audioSfx`, `groupsLessonsWatched` persisted fields |
| `lib/design/assets.dart` | NEW — string constants for audio + glyph paths |
| `pubspec.yaml` | Add `audioplayers`; register `assets/audio/` |
| `assets/content/levels/level_11.json` … `level_23.json` | NEW level JSONs (6 files) |
| `assets/content/problems/basic_ops_grade7.json` | Append 20 ERUNT integer items |
| `assets/content/problems/multiplication_grade7.json` | Append 10 ERUNT integer items |
| `assets/content/problems/division_grade7.json` | Append 10 ERUNT integer items |
| `assets/content/problems/erunt_test.json` | Rewrite to 15-item deterministic shuffle of Kerah set |

---

## 10. Decisions explicitly made (no further questions)

| Decision | Choice | Reason |
|---|---|---|
| Background image attached by user | Synthesize a cartoon sky/sun/clouds/hills painter | The user said "similar to image attached" but the attachment didn't reach this session; the description "cartoonish, intended for kids" gives enough direction. Easy to swap to a bundled PNG later. |
| Game-over surface | Deleted for wrong-on-anything; pause menu serves as the only exit path | Spec says wrong = retry same equation, full stop. |
| Music track | Code + asset slot ships; OGG file is a follow-up | Cannot legally pick the track for the user; infrastructure unblocks them. |
| Mascot art | All `CustomPaint`, zero bitmap | Keeps APK under 25MB and matches existing zero-PNG pattern. |
| Word problems | Stay in existing pools; new Kerah set is appended | User said "word problems are fixed." |
| Difficulty granularity | 3 tiers per group (easy / medium / hard) | "Gradually becomes harder" + the user only explicitly named easy + hard; medium gives a smooth ramp. |
| Sets bonus | Demoted to a small link on `/codex`, still playable | Cohort focus is ERUNT; sets stays available without competing for attention. |

---

## 11. Tests

All existing tests stay green or are pivoted, not deleted.

- `test/features/play/play_screen_test.dart` — new test: wrong submit fires insight, popup re-opens, same problem id.
- `test/features/play/pause_test.dart` — NEW: pause button opens overlay, resume restores state, exit navigates to `/codex`.
- `test/core/content_loader_test.dart` — assert new pool lengths (32 / 30 / 30) and that erunt_test pool = 15.
- `test/core/game/problem_engine_test.dart` — new tests for `skillFilter` + `idPrefix` + `difficultyBand` combinations.
- `test/core/audio/audio_service_test.dart` — NEW: enable/disable toggle persists, duck restores, missing-asset path silently no-ops.
- `test/responsive_audit_test.dart` — add the 6 new levels (4 sizes × 6 levels = 24 new smoke cases) and the new group screen.
- `test/app/router_test.dart` — assert `/codex/group/as` and `/codex/group/md` mount; legacy `/play/2` redirects to `/play/13` (Cloud Climb).

Total expected suite size: ~210 tests (currently 163).

---

## 12. What's NOT in scope

- New mechanic types (matching, drag-to-answer, timed sprint). The "Multiple games" ask is parked.
- Vernacular translations of new ERUNT explanations. We author plain-English baseline; the team supplies Hiligaynon / Karay-a per `product_erunt_target.md`.
- iOS-specific polish.
- New screens beyond Group Screen + Pause Overlay + Insight Overlay.
- Bundling the actual public-domain music file (infrastructure ships; track drop is a follow-up).
- A redesign of `Profile`, `About`, `Reflection`, `Journal` screens — those keep the editorial look; only marquee surfaces (Home, Codex, Group, Play, Lesson) switch to Crayon Quest.

---

## 13. Risk register

- **Audio latency on cheap Android.** Mitigation: SFX preloaded; first cold-start gets a tap-warmup; if it lags we drop SFX to opt-in.
- **APK size.** Music files are the swing factor. Spec budgets 600KB; we ship the code path + measure when the OGG drops.
- **Cartoon character read on low-DPI.** Mitigation: 3px outline scales with size; minimum recommended player-marker size is 56dp.
- **Player frustration on long wrong-answer chains.** Mitigation: insight overlay shows the explanation every time and the answer field is cleared, not pre-filled. After 3 consecutive wrong on the **same problem** we surface a "Need help?" hint that reveals the explanation tab inline. (Optional polish — not required for v1 ship.)

---

## 14. Open questions intentionally answered inline

The user explicitly asked not to be paused for clarifying questions. Every decision above is the reasonable call I've made; redirect any of them and I'll fold the change in before implementation.
