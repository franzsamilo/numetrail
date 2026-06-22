  # CLAUDE.md — Numetrail (Flutter)

> One-day build spec for a Grade 7 numeracy maze app on Flutter. Read this entire file before writing code. Do not deviate from the design language or game mechanics without asking.

---

## 1. Project Overview

**Numetrail** is a mobile maze app where Grade 7 students escape hand-drawn map-mazes by solving math problems at junctions. It is a research artifact for an Antique National School science project — must feel polished enough to demo, work offline, produce measurable pre-test / post-test data, and run on cheap hardware.

**Hard constraints:**
- Runs on Android 8+ (the bulk of Philippine school devices), iOS 13+ when possible
- Fully offline (no servers, no accounts, no internet sync, no analytics)
- APK ≤ 25MB per ABI (use `--split-per-abi`)
- Build deadline: one day. If anything blocks, cut per §15.

**Non-goals for v1:** multiplayer, cloud leaderboards, backend, teacher dashboard, AI tutoring, push notifications, account systems. Do not build these even as stubs.

**Why Flutter:** This is a render-heavy game with custom aesthetics. Skia + `CustomPainter` is exactly the right tool for hand-drawn ink animations on cheap Android phones. `flutter_math_fork` renders LaTeX natively — no WebView. APKs stay small.

---

## 2. Tech Stack (locked)

| Concern | Choice | Reason |
|---|---|---|
| Framework | **Flutter 3.24+** (stable channel) | Skia rendering, mature animation API |
| Language | **Dart 3.5+** | Sound null safety, records, sealed classes |
| State | **Riverpod 2.5+** (`flutter_riverpod`) | Compile-time safety, the modern Flutter standard |
| Routing | **go_router 14+** | Declarative, deep-linkable, mirrors App Router shape |
| Storage | **Hive 2.x** (`hive_flutter`) | Fast, simple, no codegen if we store JSON strings |
| Math rendering | **flutter_math_fork** | Native LaTeX, no WebView |
| SVG (glyphs only) | **flutter_svg** | The maze itself uses `CustomPainter`, not SVG |
| Animation helper | **flutter_animate** | Declarative wrapper for common cases; raw `AnimationController` for the maze |
| CSV export | **csv** + **share_plus** + **path_provider** | Writes to app dir, shares via system sheet |
| Haptics | `HapticFeedback` from `flutter/services` | No plugin needed |

**Do not add:** GetX, Provider (use Riverpod), Bloc, Material `Scaffold`/`AppBar` chrome (see §3.6), Firebase, any analytics SDK, any auth library, any backend client.

**Avoid code generation** for v1. Hive box stores JSON strings; `freezed`/`build_runner` adds 30+ seconds per change and slows the day's pace. We sacrifice some boilerplate to save iteration time.

---

## 3. Design System — "Cartographer's Codex"

The aesthetic is an **18th-century explorer's field journal**. Aged paper, brown ink, brass instruments, wax seals. **Zero Material Design defaults. Zero rounded purple gradients. Zero glassmorphism. Zero neon.** If a screen looks like a Material 3 demo, redo it.

### 3.1 Palette (`lib/design/colors.dart`)

```dart
import 'package:flutter/material.dart' show Color;

class AppColors {
  // Parchment — backgrounds
  static const parchment50  = Color(0xFFFBF6E9);
  static const parchment100 = Color(0xFFF4E8D0);
  static const parchment200 = Color(0xFFE8D5A8);
  static const parchment300 = Color(0xFFD4BC85);
  static const parchment400 = Color(0xFFB89968);

  // Ink — text and outlines
  static const ink50  = Color(0xFF5A4A3A);
  static const ink100 = Color(0xFF3D3024);
  static const ink200 = Color(0xFF2D2419);
  static const ink900 = Color(0xFF1A1410);

  // Accents — use sparingly
  static const brass400 = Color(0xFFD4A547);
  static const brass500 = Color(0xFFB8860B);  // primary CTA, compass
  static const brass600 = Color(0xFF8B6508);
  static const wax  = Color(0xFF8B2C24);      // errors, locked seals, player marker
  static const moss = Color(0xFF4A5D3A);      // correct, completed paths
  static const fog  = Color(0xFF6B8CAE);      // hints, secondary info
}
```

**Rules:**
- `parchment100` is default background. Never pure white.
- Body text is `ink100`, never `Colors.black`.
- `wax` only for: errors, locked seals, the player avatar marker.
- `moss` only for correct answers and completed paths.
- `brass500` for primary CTAs and the compass.

### 3.2 Typography (`lib/design/typography.dart`)

Self-host all fonts in `assets/fonts/`. No Google Fonts at runtime (offline requirement).

| Token | Font | Use |
|---|---|---|
| `display` | **IM Fell English** | Hero titles, level names |
| `body` | **Crimson Pro** | Paragraphs, instructions |
| `numeral` | **DM Mono** | All math, scores, timers |
| `script` | **Caveat** | Handwritten annotations, hints |

```dart
class AppText {
  static const display = TextStyle(
    fontFamily: 'IMFellEnglish',
    fontSize: 32,
    color: AppColors.ink900,
    height: 1.2,
  );
  static const body = TextStyle(
    fontFamily: 'CrimsonPro',
    fontSize: 16,
    color: AppColors.ink100,
    height: 1.5,
  );
  static const numeral = TextStyle(
    fontFamily: 'DMMono',
    fontSize: 18,
    color: AppColors.ink100,
  );
  static const script = TextStyle(
    fontFamily: 'Caveat',
    fontSize: 18,
    color: AppColors.fog,
  );
}
```

Register fonts in `pubspec.yaml`:
```yaml
flutter:
  fonts:
    - family: IMFellEnglish
      fonts: [{ asset: assets/fonts/IMFellEnglish-Regular.ttf }]
    - family: CrimsonPro
      fonts:
        - asset: assets/fonts/CrimsonPro-Regular.ttf
        - asset: assets/fonts/CrimsonPro-Bold.ttf
          weight: 700
    - family: DMMono
      fonts: [{ asset: assets/fonts/DMMono-Regular.ttf }]
    - family: Caveat
      fonts: [{ asset: assets/fonts/Caveat-Regular.ttf }]
```

**Numerals are always `numeral` font, even inline.** This is the rule that sells the journal feel.

### 3.3 Motion Principles (`lib/design/motion.dart`)

- **Ink reveal**: An SVG path draws from 0 → 1 over 600–900ms using `Path.computeMetrics()` + `extractPath()` inside a `CustomPainter` driven by an `AnimationController`. Curve: `Curves.easeOutCubic`.
- **Paper turn**: Route transitions use a subtle 3D `Transform` (rotateY ±0.07 rad) + opacity over 350ms. Build a custom `PageRoute<T>` and reuse.
- **Compass jitter**: A `Timer.periodic` every 8–12s rotates the needle ±2° for 200ms.
- **No bouncy springs.** Use `Curves.easeOutCubic` / `Curves.easeInOutCubic`. Paper and brass, not rubber.
- **Reduced motion**: Check `MediaQuery.disableAnimationsOf(context)`. If true, replace ink-reveal with an instant opacity fade.

```dart
class Motion {
  static const Duration ink = Duration(milliseconds: 800);
  static const Duration pageTurn = Duration(milliseconds: 350);
  static const Cubic ease = Curves.easeOutCubic;
}
```

### 3.4 Texture Strategy

Skia gives us consistent rendering across devices, but Flutter has no CSS — every effect is a widget or a painter.

| Effect | Approach |
|---|---|
| Paper grain | `Stack` with a `Positioned.fill` `Image.asset('assets/textures/paper-grain.png', repeat: ImageRepeat.repeat, opacity: ...)` behind the root |
| Deckled edges | `ClipPath` with a custom `CustomClipper<Path>` that generates a 5–7 point irregular polygon with ±2px jitter (seed once per widget) |
| Ink-bleed wobble | Inside `CustomPainter`, jitter each stroke point by `Random(seed).nextDouble() * 0.8` before drawing. Keeps paths from looking laser-cut. |
| Brass gradient | `Container(decoration: BoxDecoration(gradient: LinearGradient(begin: topLeft, end: bottomRight, colors: [brass400, brass500, brass600])))` |
| Wax seal | `Container(decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(...)))` rotated `Transform.rotate(angle: -0.05)` |

### 3.5 Component Tokens

Build these in `lib/ui/widgets/` early. Lock the visual direction with a demo screen before touching gameplay.

- **`CodexCard`** — `Container` with `parchment200` background, deckled edges via `ClipPath`, slight rotation `Transform.rotate(angle: -0.007)`, `BoxShadow` offset by (0, 3) with warm tint `Color(0x26 1A1410)`, 1px `ink100` border. **Do not use Material `Card`.**
- **`BrassButton`** — `Container` with brass gradient, `ink900` text in `AppText.display.copyWith(fontSize: 16, letterSpacing: 1.5)`, 4px `ink900` border, **no border radius**. On press: invert shadow + `HapticFeedback.selectionClick()`.
- **`WaxSeal`** — Circular radial gradient with embossed icon, 24×24 minimum. Used as level "lock" indicator and the player avatar marker.
- **`InkPath`** — `CustomPaint` widget that animates a `Path` along its length via `AnimationController` + `PathMetric`.
- **`Compass`** — HUD element. `CustomPainter` drawing a brass compass face with a needle that points to the player's current Cartographer Rank (1–5).
- **`GlyphBadge`** — Display unit for collected glyphs in the journal. Uses `flutter_svg` to render from `assets/glyphs/*.svg`.

### 3.6 Material Avoidance (read this carefully)

Flutter ships Material widgets that fight our aesthetic. Avoid these:

| Don't use | Use instead |
|---|---|
| `Scaffold` + `AppBar` | Custom shell: `Container` with `SafeArea` + a row for the back button. The codex doesn't have a top bar. |
| `Card` | `CodexCard` (see §3.5) |
| `ElevatedButton`, `TextButton`, `OutlinedButton` | `BrassButton`, `GestureDetector` wrapping a custom `Container` |
| `InkWell` (Material ripple) | `GestureDetector` with manual press-state animation |
| `TextField` Material decoration | Custom `TextField` with `InputDecoration.collapsed` and our own underline |
| `CircularProgressIndicator` | Animated `CustomPaint` of a compass needle spinning |
| `SnackBar` | Custom toast at top: paper scroll sliding down |

Keep `MaterialApp.router` as the root (go_router needs it), but pass a `ThemeData` that nullifies Material chrome — explicitly null out `appBarTheme`, set `useMaterial3: false`, and route every visual decision through our design tokens.

---

## 4. Game System — "Glyph Compass"

The mechanic is **not** "answer question → door opens." Math fluency reveals the map.

### 4.1 Core Loop

1. Player sees a **partial map** — only their current room and dim outlines of adjacent ones.
2. Each room is a **junction** with 2–4 exits, each sealed by a different math problem.
3. Player **chooses which exit to attempt**. On answering:
   - **Correct** → the path inks in moss-green; player walks through; glyph awarded.
   - **Wrong** → path inks in wax-red briefly then fades. Player stays. The problem is **replaced** with another of the same skill.
4. After 3 wrong on the same junction, an **insight scroll** unlocks — a `flutter_math_fork`-rendered explanation. Then retry.
5. Reach the exit room → level complete.

### 4.2 What Makes This Different

- **Path choice matters**: longer routes hide easier problems; shortcuts gate harder ones. Strategy.
- **Glyph Codex**: each topic has a glyph (⊆, ℝ, ×, =, ⊿). Filling sets unlocks bonus levels.
- **Streak-based vision**: consecutive correct answers raise *Cartographer Rank* (1–5). Higher rank reveals more of the map ahead. Wrong drops one rank.
- **No lockout timer**: timer scores but never blocks. Research-friendly — we measure, not punish.
- **Echo rooms**: wrong answers spawn *echoes* saved to the journal. Player revisits them in the *Reflection Chamber* post-level. Practice is separated from navigation.

### 4.3 Maze Structure

Hand-authored levels. v1 ships with **5**:

| # | Name | Topic | Rooms | Glyph |
|---|---|---|---|---|
| 1 | The Sundered Sets | Sets & operations | 6 | ⊆ |
| 2 | The Numeric Spine | Real number system | 8 | ℝ |
| 3 | The Algebra Cloister | Algebraic expressions | 8 | × |
| 4 | The Equation Vault | Linear equations | 10 | = |
| 5 | The Measure Bridge | Measurement | 8 | ⊿ |

`assets/content/levels/level_1.json`:
```json
{
  "id": 1,
  "name": "The Sundered Sets",
  "topic": "sets",
  "glyph": "⊆",
  "rooms": [
    { "id": "r1", "x": 100, "y": 200, "isStart": true, "exits": ["r2","r3"] },
    { "id": "r2", "x": 240, "y": 180, "exits": ["r4"] }
  ],
  "problemPool": "sets-grade7"
}
```

Coordinates are in a 1000×700 logical canvas. Bezier paths between rooms are computed in `MazePainter` with a deterministic per-edge seed so curves look "hand-drawn" but stable across rebuilds.

### 4.4 Scoring (`lib/core/game/scoring.dart`)

```dart
int score({
  required int correctAnswers,
  required int glyphsCollected,
  required int secondsElapsed,
  required int maxRankReached,
}) {
  return correctAnswers * 100
       + glyphsCollected * 50
       + math.max(0, 600 - secondsElapsed)
       + maxRankReached * 75;
  // Echoes never penalize.
}
```

Logged per attempt: `levelId, problemId, skill, attempts, correct, timeMs, rankAtTime, timestamp`.

---

## 5. Routes (`lib/app/router.dart`)

go_router config mirrors the original IA. No login. First launch shows the name prompt as a modal over splash.

```
/                  → Splash + "Open the Codex"
/codex             → Level hub (map with pins)
/codex/level/:id   → Briefing → "Enter"
/play/:id          → Maze game
/play/:id/complete → Results scroll
/reflection        → Echo rooms
/journal           → Glyph codex, stats, CSV export
/test/:type        → pre or post assessment
/about             → Research info + version
```

Use a custom `PageRoute` for the paper-turn transition globally.

---

## 6. Data Models (`lib/core/types/`)

Plain Dart classes with `fromJson` / `toJson`. No freezed/codegen for v1.

```dart
enum SkillTag {
  setsUnion, setsIntersection, setsDifference, setsSubset,
  realsIntegers, realsRationals, realsOrder,
  algebraSimplify, algebraEvaluate, algebraLikeTerms,
  equationsSolve, equationsTranslate,
  measurementConvert, measurementArea, measurementPerimeter;

  String get tag => switch (this) {
    SkillTag.setsUnion => 'sets.union',
    // ... map each to dotted string for JSON
  };

  static SkillTag fromTag(String t) => /* reverse lookup */;
}

class Problem {
  final String id;
  final SkillTag skill;
  final int difficulty;       // 1 | 2 | 3
  final String prompt;        // LaTeX-compatible
  final String type;          // 'numeric' | 'multiple-choice'
  final dynamic answer;       // String or num
  final List<String>? choices;
  final String? hint;
  final String explanation;
  // fromJson / toJson
}

class Room {
  final String id;
  final double x, y;
  final bool isStart, isExit;
  final List<String> exits;
}

class Level {
  final int id;
  final String name, topic, glyph, problemPool;
  final List<Room> rooms;
}

class Echo {
  final String problemId;
  final int attemptedAt;
  final String wrongAnswer;
  bool reviewed;
}

class AttemptLog {
  final int levelId;
  final String problemId;
  final SkillTag skill;
  final bool correct;
  final int timeMs;
  final int rankAtTime;
  final int timestamp;
}

class PlayerState {
  final String name;
  final List<String> glyphsCollected;
  final List<int> levelsCompleted;
  final int? preTestScore;
  final int? postTestScore;
  final List<Echo> echoes;
  final List<AttemptLog> stats;
}
```

---

## 7. File Structure

```
numetrail/
├── android/                      # generated, edit carefully
├── ios/                          # optional
├── assets/
│   ├── fonts/                    # IM Fell English, Crimson Pro, DM Mono, Caveat
│   ├── textures/paper_grain.png
│   ├── glyphs/                   # SVG glyphs (⊆, ℝ, ×, =, ⊿, etc.)
│   └── content/
│       ├── levels/level_1.json … level_5.json
│       └── problems/
│           ├── sets_grade7.json
│           ├── reals_grade7.json
│           ├── algebra_grade7.json
│           ├── equations_grade7.json
│           └── measurement_grade7.json
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart              # MaterialApp.router with neutered Material theme
│   │   ├── router.dart           # go_router config + paper-turn transition
│   │   └── theme.dart            # ThemeData that nullifies Material chrome
│   ├── design/
│   │   ├── colors.dart
│   │   ├── typography.dart
│   │   └── motion.dart
│   ├── core/
│   │   ├── game/
│   │   │   ├── problem_engine.dart
│   │   │   ├── pathfinding.dart  # Bezier curves between rooms
│   │   │   └── scoring.dart
│   │   ├── content/
│   │   │   ├── content_loader.dart   # Loads JSON from assets
│   │   │   └── validator.dart        # Asserts schemas at startup in debug
│   │   ├── storage/
│   │   │   ├── hive_setup.dart
│   │   │   └── player_repo.dart      # CRUD over the player state box
│   │   └── types/
│   │       ├── problem.dart
│   │       ├── level.dart
│   │       ├── player_state.dart
│   │       └── skill_tag.dart
│   ├── state/
│   │   ├── player_provider.dart      # Riverpod NotifierProvider
│   │   ├── session_provider.dart     # Current level / room / problem
│   │   └── stats_provider.dart       # Append-only log
│   ├── features/
│   │   ├── splash/splash_screen.dart
│   │   ├── codex/
│   │   │   ├── codex_hub_screen.dart
│   │   │   └── level_briefing_screen.dart
│   │   ├── play/
│   │   │   ├── play_screen.dart
│   │   │   ├── maze_painter.dart     # The CustomPainter
│   │   │   ├── problem_panel.dart
│   │   │   ├── hud.dart
│   │   │   ├── insight_scroll.dart
│   │   │   └── complete_screen.dart
│   │   ├── reflection/reflection_screen.dart
│   │   ├── journal/
│   │   │   ├── journal_screen.dart
│   │   │   └── csv_export.dart
│   │   ├── test/test_screen.dart
│   │   └── about/about_screen.dart
│   └── ui/
│       ├── widgets/
│       │   ├── codex_card.dart
│       │   ├── brass_button.dart
│       │   ├── wax_seal.dart
│       │   ├── ink_path.dart
│       │   ├── compass.dart
│       │   └── glyph_badge.dart
│       └── painters/
│           ├── deckled_clipper.dart
│           └── paper_texture.dart
├── pubspec.yaml
└── CLAUDE.md
```

---

## 8. Math Content

JSON pools in `assets/content/problems/`. **Target 15 problems per skill tag, minimum 10.** With 15 skill tags that's 150–225 problems. If short on time, prioritize the 5 tags actually used by levels 1–3 and stub the rest.

Aligned to **DepEd MELC Grade 7 Mathematics**. Each problem tagged. Journal screen shows competency coverage.

Example:
```json
{
  "id": "sets-001",
  "skill": "sets.union",
  "difficulty": 1,
  "prompt": "If A = \\{1,2,3\\} and B = \\{3,4,5\\}, what is A \\cup B?",
  "type": "multiple-choice",
  "choices": ["{1,2,3}", "{3}", "{1,2,3,4,5}", "{4,5}"],
  "answer": "{1,2,3,4,5}",
  "hint": "Union combines all unique elements from both sets.",
  "explanation": "A \\cup B contains every element in A, in B, or in both. Duplicates appear once."
}
```

Render `prompt` and `explanation` with `Math.tex(...)` from `flutter_math_fork`.

`ContentLoader` reads JSON from assets at startup and caches in memory. Validate against a manual schema in debug builds — fail loud on malformed problems.

---

## 9. State Management

Riverpod 2 with `NotifierProvider`. Three slices:

- **`playerProvider`** — name, glyphs, completed levels, pre/post-test scores, echoes
- **`sessionProvider`** — current level, room, problem, rank, streak, timer
- **`statsProvider`** — append-only `AttemptLog` list, the research deliverable

Persistence: each Notifier writes to a Hive box on every mutation. Store the entire state as a JSON string under a single key per slice (`'player'`, `'stats'`). Skip codegen.

```dart
// lib/state/player_provider.dart
class PlayerNotifier extends Notifier<PlayerState> {
  late Box<String> _box;

  @override
  PlayerState build() {
    _box = Hive.box<String>('player');
    final raw = _box.get('state');
    return raw != null
      ? PlayerState.fromJson(jsonDecode(raw))
      : PlayerState.initial();
  }

  void addGlyph(String glyph) {
    state = state.copyWith(
      glyphsCollected: [...state.glyphsCollected, glyph],
    );
    _box.put('state', jsonEncode(state.toJson()));
  }
  // etc.
}

final playerProvider = NotifierProvider<PlayerNotifier, PlayerState>(
  PlayerNotifier.new,
);
```

**CSV export (`lib/features/journal/csv_export.dart`)** — converts the full `stats` list to CSV using the `csv` package, writes to `path_provider.getApplicationDocumentsDirectory()`, then `Share.shareXFiles([XFile(path)])` to surface the Android share sheet. **This is the research deliverable — verify it works on a real phone.**

---

## 10. Offline & Distribution

- All content (JSON, fonts, glyphs, textures) bundled in `assets/`
- Hive stores progress locally on device
- No network calls in v1 — the app is genuinely offline-first
- Verify by enabling airplane mode on a real device: every screen must work
- Distribution: `flutter build apk --release --split-per-abi` produces 3 ABI-specific APKs (~15–20MB each). Sideload to test devices.
- If iOS is in scope: TestFlight, but only after Android ships.

---

## 11. Audio (optional, default OFF)

Skip entirely if running short. If included:
- Quill scratch (correct), wax crack (wrong), page turn (route), compass tick (rank change)
- Use `audioplayers` package, source files in `assets/audio/`
- Behind a settings toggle in `/about`

---

## 12. Accessibility

- All interactive widgets wrapped in `Semantics` with descriptive labels
- `flutter_math_fork` exposes a `texStyle` and `mathStyle` — pair with a fallback `Semantics(label: plainTextEquivalent)` for screen readers
- Correct/wrong uses icon + color (moss check ✓, wax cross ✗) — never color alone
- Tap targets ≥ 48×48 dp (Grade 7 thumbs)
- Contrast: `ink100 on parchment100` ≈ 9:1, passes WCAG AAA
- Numeric input opens numeric keyboard: `keyboardType: TextInputType.number`
- Respect system reduce-motion via `MediaQuery.disableAnimationsOf(context)`

---

## 13. Performance Budgets

- APK ≤ 25MB per ABI (`--split-per-abi`)
- Cold start ≤ 2.5s on a budget Android (Snapdragon 4-series, 2GB RAM)
- 60fps during maze animation. The maze paints in `CustomPainter` — keep `paint()` allocations near zero. Cache `Paint` objects in fields, not locals.
- `Math.tex` widgets in the problem panel can be expensive on first render. Pre-warm by rendering one off-screen during splash.

---

## 14. Build Order (one-day plan)

### Hour 0–1: Foundation
- `flutter create numetrail --org ph.school.numetrail --platforms=android,ios`
- Add dependencies in `pubspec.yaml`: `flutter_riverpod`, `go_router`, `hive_flutter`, `flutter_math_fork`, `flutter_svg`, `flutter_animate`, `csv`, `share_plus`, `path_provider`
- Bundle fonts into `assets/fonts/`, register in `pubspec.yaml`
- Implement `lib/design/*` (colors, typography, motion)
- Implement neutered `theme.dart` (no Material defaults)
- Verify: splash screen with parchment background + display-font title renders correctly on a real device

### Hour 1–3: Shared core + UI primitives
- Models (`Problem`, `Room`, `Level`, `Echo`, `AttemptLog`, `PlayerState`) with JSON serializers
- `ContentLoader` reading JSON from assets
- Hive setup in `main.dart` (`await Hive.initFlutter()` before `runApp`)
- Riverpod providers (`playerProvider`, `sessionProvider`, `statsProvider`)
- UI widgets: `CodexCard`, `BrassButton`, `WaxSeal`, `InkPath`, `Compass`, `GlyphBadge`
- **Lock the visual direction**: a single demo screen showing every primitive. Stop here and verify it looks like an explorer's journal before continuing.

### Hour 3–6: Game screen
- `MazePainter` (`CustomPainter`) — renders rooms, paths between them with Bezier curves, fog-of-war for un-traversed areas
- `AnimationController` driving ink-reveal on path draws via `PathMetric.extractPath`
- `ProblemPanel` with `Math.tex` for prompts and a numeric/multi-choice input
- HUD: compass with rank indicator, glyph count, timer
- Wire `sessionProvider` to track current room/problem/rank
- Wrong-answer flow: replace problem, store echo, decrement rank
- Right-answer flow: ink path, advance room, award glyph if room contained one

### Hour 6–8: Content authoring
- 5 level JSONs (room layouts + exit graphs + xy coords)
- 150 problems (10 per skill tag) hand-authored. Prioritize tags used by levels 1–3 first.
- Validate at startup in debug mode

### Hour 8–9: Outer flows
- Splash with name prompt modal
- `/codex` hub (map with level pins, brass for unlocked, wax for locked)
- `/play/:id/complete` results scroll
- `/journal` with glyph grid + stats + CSV export
- `/test/:type` (pre and post) — 15 standardized questions, no maze
- `/about` with attribution and CSV re-export

### Hour 9–10: Ship
- `flutter build apk --release --split-per-abi`
- Install on a real low-end Android (not just emulator)
- Airplane-mode QA: every screen works offline
- Verify CSV export lands in the share sheet
- Fix the worst three things you notice

**If hour 8 hits and core isn't done: ship 3 levels well, not 5 broken. Drop the reflection chamber UI (echoes still log).**

---

## 15. Trim List (in order)

1. Audio (entirely)
2. Reflection chamber UI (echoes still stored)
3. Levels 4–5 (ship 3)
4. iOS build (Android-only is fine; the research plan never mentioned iOS)
5. Pre-test or post-test (ship one direction of measurement if absolutely necessary)
6. Animated ink-reveal (instant fade instead — keeps gameplay intact)
7. Compass jitter idle animation

**Do not cut:** Cartographer's Codex visual system, Glyph-Compass mechanic, CSV export, the pre/post-test pair if at all possible. Those are the differentiators and the research deliverables.

---

## 16. Code Conventions

- One widget per file, named after the file
- All shared logic in `lib/core/`, `lib/state/`, `lib/design/` — features only contain screen-specific code
- No `setState` — Riverpod everywhere
- No `BuildContext` stored in fields
- Run `dart format .` before commits
- Run `flutter analyze` — must be clean before commits
- No `print()` — use `debugPrint()` and gate behind `kDebugMode`
- All JSON content stays in `assets/content/` — never inline problem strings in Dart
- Commits: `feat(game): add ink-path reveal animation`, `fix(ui): codex card shadow on Android`
- Asset paths are constants (`lib/design/assets.dart`), never string-typed inline

**Material-avoidance is a constant code review concern.** When Claude Code reaches for `Card`, `Scaffold`, `AppBar`, `ElevatedButton`, `InkWell`, or `SnackBar`, replace with the custom equivalent before proceeding. See §3.6.

---

## 17. What "Done" Looks Like

A judge or teacher should be able to:
1. Receive the APK file via Bluetooth or USB
2. Sideload on a Grade 7 student's phone with no internet
3. Open the app, enter a name, take a pre-test
4. Play through 3+ levels of maze
5. See glyphs collected in their journal
6. Take a post-test
7. Export a CSV of every attempt via the Android share sheet
8. Show another student the app without explaining the UI

If any of those fail, it's not done.

**Visual check:** The app should not feel like Material Design with a brown palette. It should feel like a hand-drawn explorer's journal. If a screenshot looks indistinguishable from a generic Flutter tutorial, redo the screen.

---

## 18. Commands Reference

```bash
# Setup
flutter pub get
flutter pub upgrade

# Development
flutter run                              # debug build on connected device
flutter run --release                    # release-mode performance check

# Build
flutter build apk --release --split-per-abi
# → build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk (and arm64, x86_64)

flutter build appbundle                  # for Play Store later

# QA
flutter analyze
dart format .
flutter test                             # if any tests written

# Useful
flutter devices                          # list connected devices
flutter logs                             # tail device logs
flutter clean && flutter pub get         # nuclear reset
```

---

## 19. Attribution

Research credit: Antique National School — Kerah Juanico Reginio, Mary Claire Sicorsicor Villabeto, Iah Nicole Singabor Roquero, Richmae Montaigne Oraca Relota, Valeign Danelle Cabrera Zapanza. Adviser: Wyeth V. Ardenio.

Theoretical basis: Plass, Homer, & Kinzer (2015) on game-based learning. PISA 2018 (OECD).

---

**Final note to Claude Code:** When in doubt, choose the option that makes the app feel more like an explorer's journal and less like a Material Design demo. Hand-drawn, off-kilter, warm. The students should feel like they're discovering something, not filling out a form. If a widget feels too "default Flutter," it probably is — replace it.
