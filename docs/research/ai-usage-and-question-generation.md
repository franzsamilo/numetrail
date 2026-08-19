# Numetrail — How Math Questions Are Generated, and Where AI Was Used

**Prepared for:** the Numetrail research team, Antique National School
**Purpose:** to answer, on the record, whether the app uses AI to generate math problems — and to give the team verifiable code references for the research paper.
**App:** Numetrail (`ph.school.numetrail`), Flutter/Dart
**Repository:** `franzsamilo/numetrail`, branch `main`
**Documented at commit:** `bf235f6`
**Date:** August 19, 2026

---

## 1. The short answer

There are two separate questions here, and the paper should keep them separate because the answer is different for each.

| Question | Answer |
|---|---|
| **Does the app use AI to generate or randomize math problems while a student plays?** | **No.** No AI model runs in the app. Not at install, not at runtime, not ever. |
| **Was AI used while building the app?** | **Yes** — as a coding assistant that helped write the app's *source code*. It did not author the math content that ships to students. |

Said plainly: **the math problems in Numetrail are hand-authored, fixed, and bundled into the app.** The app picks which of those pre-written problems to show using an ordinary rule-based algorithm with pseudo-random sampling — the same kind of `Random()` call any program uses to shuffle a deck of cards. That is *randomization*, not *AI generation*.

This distinction matters for the paper. "The app randomly selects from a validated item bank" is accurate and defensible. "The app uses AI to generate questions" would be inaccurate and would invite a methodological objection the study does not deserve.

---

## 2. Where the questions actually come from

### 2.1 They are static JSON files bundled in the APK

All math content lives in `assets/content/problems/` as plain JSON. These files are written by hand, committed to git, and compiled into the app package. They do not change after the app is built.

| File | Problems | Used for |
|---|---|---|
| `assets/content/problems/basic_ops_grade7.json` | 44 | Addition & subtraction levels (11, 12, 13) |
| `assets/content/problems/multiplication_grade7.json` | 30 | Multiplication & division levels (21, 22) |
| `assets/content/problems/division_grade7.json` | 30 | Division-focused level (23) |
| `assets/content/problems/sets_grade7.json` | 20 | Bonus Grade 7 MELC sets level (1) |
| `assets/content/problems/erunt_test.json` | 16 | The standardized pre-test and post-test |
| **Total** | **140** | |

Every item has the same fixed shape. This is a real, unmodified entry — the first problem in the addition pool:

```json
{
  "id": "ops-add-001",
  "skill": "ops.add",
  "difficulty": 1,
  "prompt": "7 + 5 = ?",
  "type": "numeric",
  "answer": 12,
  "hint": "Start at 7 and count up 5 more.",
  "explanation": "Start at 7. Count up five times: 8, 9, 10, 11, 12. So 7 + 5 = 12. If you have 7 candies and a friend gives you 5 more, you have 12 candies."
}
```

The `prompt`, the `answer`, the `hint`, and the `explanation` are all written in advance by a person. Nothing about that text is produced by a model on the student's phone.

### 2.2 They are loaded once, from disk, at startup

`lib/core/content/content_loader.dart` reads those files out of the app bundle and caches them in memory. The list of files it will load is hard-coded — the app cannot pull in content from anywhere else:

```dart
// lib/core/content/content_loader.dart:31-37
static const List<String> _poolNames = [
  'sets_grade7',
  'basic_ops_grade7',
  'multiplication_grade7',
  'division_grade7',
  'erunt_test',
];
```

```dart
// lib/core/content/content_loader.dart:60-74
for (final poolName in _poolNames) {
  if (_pools.containsKey(poolName)) continue;
  final path = 'assets/content/problems/$poolName.json';
  try {
    final raw = await rootBundle.loadString(path);
    final list = jsonDecode(raw) as List<dynamic>;
    _pools[poolName] = list
        .map((e) => Problem.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (e) { /* logged */ }
}
```

`rootBundle.loadString` reads a file that was packaged inside the APK. There is no network call, no server, no API key.

### 2.3 Selection is a deterministic algorithm, not a model

The single function that decides which problem a student sees next is `pickNextProblem` in `lib/core/game/problem_engine.dart`. It is 68 lines of ordinary Dart. Its entire logic:

1. **Filter** the pool by the level's configured skills, id prefix, and difficulty range.
2. **Drop** any problem the student saw recently (a rolling window of the last 15 item IDs), so a run doesn't repeat questions — unless dropping them would empty the pool, in which case the filter is ignored rather than failing.
3. **Prefer** the target difficulty; if no item matches, walk outward ±1, then ±2.
4. **Pick uniformly at random** from whatever survives.

```dart
// lib/core/game/problem_engine.dart:50-68
final rng = random ?? math.Random();
final recent = recentIds.toSet();

final candidates = filtered.where((p) => !recent.contains(p.id)).toList();
final source = candidates.isEmpty ? filtered : candidates;

if (preferredDifficulty != null) {
  // Walk outward from the target — exact match first, then ±1, then ±2.
  for (final delta in const <int>[0, 1, -1, 2, -2]) {
    final d = preferredDifficulty + delta;
    if (d < 1 || d > 3) continue;
    final matching = source.where((p) => p.difficulty == d).toList();
    if (matching.isNotEmpty) {
      return matching[rng.nextInt(matching.length)];
    }
  }
}

return source[rng.nextInt(source.length)];
```

`math.Random()` is Dart's standard pseudo-random number generator. `rng.nextInt(n)` returns an index. The function then returns a problem **that already existed in the JSON file**. It never composes a new question, never invents numbers, never calls out to anything.

Note also the `random` parameter: the generator can be seeded, which is how the behavior is unit-tested deterministically (see §5.2). A system driven by an AI model could not be tested that way.

### 2.4 Difficulty ramps by position, on a fixed rule

Which difficulty is requested depends only on how far into the level the student is:

```dart
// lib/core/game/problem_engine.dart:82-86
int difficultyForCheckpoint(int checkpointIndex) {
  if (checkpointIndex <= 1) return 1;   // checkpoints 1–2: warm-up
  if (checkpointIndex <= 3) return 2;   // checkpoints 3–4: build
  return 3;                             // checkpoint 5: hardest
}
```

Each level's allowed skills and difficulty band are declared in its own JSON file, not decided by the app. From `assets/content/levels/level_11.json`:

```json
{
  "id": 11,
  "name": "Sunny Steps",
  "problemPool": "basic_ops_grade7",
  "skillFilter": ["ops.add", "ops.subtract"],
  "difficultyMin": 1,
  "difficultyMax": 2
}
```

So "Sunny Steps" can only ever serve addition and subtraction items of difficulty 1–2 from the 44-item basic-ops pool. The content boundary is authored, not inferred.

### 2.5 The one thing that *is* computed at runtime — and it still isn't AI

In **Trail Run** (the second game mode), numeric problems are shown as three tappable answer tiles. The two wrong tiles are computed from the correct answer by a fixed arithmetic rule — off-by-one, sign-flip, off-by-ten — because those mirror the mistakes students actually make:

```dart
// lib/core/game/sprint_choices.dart:42-50
final candidates = <int>[
  n + 1,
  n - 1,
  if (n != 0) -n,
  n + 2,
  n - 2,
  n + 10,
  n - 10,
];
```

This is procedural generation of *distractors* by a seven-line rule. It is fully deterministic given a seed, and it is worth one sentence in the paper's methodology — but it is arithmetic, not a model.

### 2.6 The pre-test and post-test are NOT randomized at all

This is the most important point for the study's validity, and it is worth stating explicitly in the paper.

The assessment screen serves `erunt_test.json` **in file order, with no shuffling and no random selection**:

```dart
// lib/features/test/test_screen.dart:22
const String _testPoolName = 'erunt_test';

// lib/features/test/test_screen.dart:61, 79
_pool = ContentLoader.instance.problemPool(_testPoolName);
final problem = _pool[_index];
```

`_pool[_index]` walks the list 0, 1, 2, … — there is no call to `pickNextProblem` anywhere in this screen. Every student, on every device, sees **the same 16 items in the same order**, in both the pre-test and the post-test:

```
erunt-add-01 … erunt-add-04   (4 addition)
erunt-sub-01 … erunt-sub-04   (4 subtraction)
erunt-mul-01 … erunt-mul-04   (4 multiplication)
erunt-div-01 … erunt-div-04   (4 division)
```

Randomization exists only in the *gameplay practice* portion. The *measurement instrument* is a fixed, standardized, balanced 16-item form. That is exactly what a pre-test/post-test design requires.

---

## 3. Proof that no AI runs inside the app

Four independent lines of evidence:

**1. There is no AI library in the dependency list.** The complete runtime dependency set from `pubspec.yaml`:

```yaml
flutter_riverpod: ^2.5.1      # state management
go_router: ^14.6.1            # navigation
hive / hive_flutter           # on-device storage
flutter_math_fork: ^0.7.4     # renders math notation
flutter_svg, flutter_animate  # graphics, animation
csv, share_plus, path_provider # research CSV export
youtube_player_flutter, url_launcher # lesson videos
supabase_flutter, app_links   # optional Google sign-in
audioplayers                  # music and sound effects
```

No `openai`, no `anthropic`, no `google_generative_ai`, no ML runtime, no on-device model file. A model cannot run without one of these.

**2. There is no AI model file in the app bundle.** `assets/` contains only fonts, PNG sprites, SVG glyphs, WAV audio, and the JSON content described above. No `.tflite`, `.onnx`, or weights of any kind.

**3. The app makes exactly three kinds of network call**, all unrelated to content:
- Supabase — optional Google sign-in only (`lib/core/auth/supabase_config.dart`); students can tap "Continue as Guest" and never touch it
- YouTube — the embedded lesson video player (`lib/features/lesson/lesson_screen.dart`)
- Profile avatar image loading after Google sign-in

Nothing fetches a question. Nothing sends a student's answer anywhere.

**4. The app works fully offline.** Put the phone in airplane mode and every level is still playable, because the questions are already on the device. If an AI service were generating them, that would be impossible. The privacy policy already states this: *"Numetrail is an offline-first educational math game… contains no analytics or tracking SDKs."*

---

## 4. Where AI *was* used — the honest disclosure

The app's **source code** was written with the help of an AI coding assistant (Claude Code), used the way a developer uses an IDE or a pair programmer. This is visible in the git history and was never hidden: **18 of the 19 commits carry a `Co-Authored-By: Claude …` trailer.**

```
$ git log --format='%b' | grep -c "Co-Authored-By"
18
```

What that does and does not mean:

- **It means:** AI assisted in writing Dart code — the maze renderer, the state management, the UI widgets, the CSV export.
- **It does not mean:** AI generates the math questions students answer. The 140 items are static JSON authored and reviewed by the team, and the git history shows that human review explicitly — e.g. commit `aa0d3c9`, *"fix(content): T4 review (sets-005 hint, sets-009 hint/explanation/difficulty)"*, is a person correcting item content by hand.
- **It does not mean:** AI is a component of the intervention being studied. The independent variable in this study is the game, not an AI tutor. `CLAUDE.md` lists "AI tutoring" explicitly under **non-goals** for v1.

### Suggested wording for the paper

For the methodology or limitations section — adapt as needed:

> The Numetrail application contains no artificial-intelligence component. All 140 mathematics items are hand-authored, aligned to DepEd MELC Grade 7 competencies, and bundled with the application as static data. During gameplay the application selects items from these fixed pools using a deterministic rule-based algorithm with pseudo-random sampling, constrained by skill tag and a difficulty band that ramps with progress through each level; a rolling exclusion window prevents item repetition within a session. The pre-test and post-test are not randomized: both administer the same 16-item instrument (four items each for addition, subtraction, multiplication, and division) in a fixed order to every participant. The application operates entirely offline and makes no network request related to item content.

And, if the paper discloses development tooling:

> An AI coding assistant was used during software development to help author the application's source code. It was not used to generate, select, or adapt the mathematics items presented to participants, and no AI model executes within the deployed application.

---

## 5. Code ownership — verification points

Every marker below is checkable by anyone with the repository.

### 5.1 Application identity

| Marker | Value | Location |
|---|---|---|
| Dart package name | `numetrail` | `pubspec.yaml:1` |
| Package description | `"Grade 7 numeracy maze — Cartographer's Codex. Antique National School research artifact."` | `pubspec.yaml:2` |
| Android application ID | `ph.school.numetrail` | `android/app/build.gradle.kts:39` |
| Android namespace | `ph.school.numetrail.numetrail` | `android/app/build.gradle.kts:23` |
| Kotlin source path | `android/app/src/main/kotlin/ph/school/numetrail/numetrail/MainActivity.kt` | — |
| Version | `1.0.0+2` | `pubspec.yaml:4` |

```kotlin
// android/app/src/main/kotlin/ph/school/numetrail/numetrail/MainActivity.kt
package ph.school.numetrail.numetrail

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()
```

`ph.school.numetrail` is a reverse-DNS identifier the team chose. It is globally unique on the Play Store and cannot be shared with any other app.

### 5.2 Every test file imports the project by name

All 32 test files reference `package:numetrail/...` — for example:

```dart
// test/core/game/problem_engine_test.dart:5-7
import 'package:numetrail/core/game/problem_engine.dart';
import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';
```

The problem-selection logic described in §2.3 is covered by unit tests that pin its behavior — empty pools, single-item pools, recent-ID avoidance, and fallback when the exclusion window covers everything:

```dart
// test/core/game/problem_engine_test.dart:34-42
test('avoids recent ids when other options exist', () {
  final pool = <Problem>[_p('a'), _p('b'), _p('c')];
  final rng = math.Random(0);
  for (var i = 0; i < 25; i++) {
    final out = pickNextProblem(
        pool: pool, recentIds: const <String>['a'], random: rng);
    expect(out!.id, isNot('a'));
  }
});
```

Note `math.Random(0)` — a **seeded** generator. The selection algorithm produces identical output for identical seeds. That reproducibility is itself proof that no model is involved.

### 5.3 Authored source, by module

```
lib/
├── core/
│   ├── content/content_loader.dart      ← loads the JSON pools
│   ├── game/problem_engine.dart         ← the selection algorithm
│   ├── game/sprint_choices.dart         ← rule-based distractors
│   ├── game/sprint_levels.dart          ← Trail Run catalog
│   ├── game/pathfinding.dart            ← Bezier maze paths
│   └── types/                           ← Problem, Level, AttemptLog, PlayerState…
├── features/
│   ├── play/          ← maze game (maze_painter.dart is a custom renderer)
│   ├── sprint/        ← Trail Run game
│   ├── test/          ← pre-test / post-test
│   ├── journal/       ← progress + CSV export
│   ├── lesson/        ← video lesson gate
│   └── reflection/    ← review of missed items
├── design/            ← color, typography, spacing tokens
└── ui/widgets/        ← custom widgets (no stock Material components)
```

74 Dart source files, 32 test files, 19 commits, all authored under the account `franzsamilo` for the Antique National School research team.

### 5.4 Design documentation predates and governs the code

`CLAUDE.md` at the repository root is the project's build specification — game mechanics, design system, data model, content plan, MELC alignment, and the research deliverables. It names the team in §19 and lists the theoretical basis (Plass, Homer & Kinzer, 2015; PISA 2018 / OECD). Additional design records live in `docs/superpowers/specs/`, dated from May 21 through June 24, 2026.

---

## 6. Bonus for the paper — the research data the app produces

Numetrail logs one row per attempt and exports it as CSV through the device's share sheet (`lib/features/journal/csv_export.dart`). The column set is stable:

| Column | Meaning |
|---|---|
| `playerName` | Name the student typed at first launch |
| `levelId` | Level or run identifier (maze 1–23; Trail Run 111–123) |
| `problemId` | Exact item, e.g. `ops-add-001` — traceable back to the JSON |
| `skill` | Competency tag, e.g. `ops.add` |
| `correct` | `true` / `false` |
| `timeMs` | Milliseconds spent on that item |
| `rankAtTime` | Cartographer Rank (1–5) when answered |
| `timestamp` | Unix epoch milliseconds |

Because `problemId` is a stable identifier into a fixed item bank, item-level analysis is possible: per-item difficulty, per-competency mastery, and response latency can all be computed directly from the export. That is only possible *because* the items are fixed rather than generated — a dynamically generated question would have no stable ID to analyze across students.

---

## 7. One-paragraph summary

Numetrail contains no AI. Its 140 math problems are hand-written JSON files packaged inside the app; the app chooses which one to show using a short, testable, seedable algorithm that filters by skill and difficulty and then picks at random from what remains. The pre-test and post-test are not randomized at all — every student gets the same 16 items in the same order. An AI coding assistant helped write the app's *source code*, which is disclosed in the git history, but no AI model runs on a student's phone and no AI authored the math content used in the study.

---

*Every file path, line number, and code excerpt in this document is quoted from the Numetrail repository at commit `bf235f6` and can be verified directly against the source.*
