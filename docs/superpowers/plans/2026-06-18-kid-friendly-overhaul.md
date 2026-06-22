# Kid-Friendly Overhaul Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Re-skin Numetrail as a cartoon-style kids' math game with a push-back-on-wrong maze mechanic, two operation-group lessons, six difficulty-graded sub-levels, a 2D animated character marker, a pause control, and a public-domain music infrastructure.

**Architecture:** Additive on the existing Riverpod + go_router + Hive + flutter_math_fork stack. The colour palette, typography, and motion primitives are repointed in `lib/design/`. A new `CartoonBackdrop` painter replaces `PaperTexture` on marquee screens. A redesigned `NumiMascot` is drawn as a child widget on top of the maze painter so we can drive walk/idle/wrong/correct moods from Flutter-level controllers. `play_screen.dart` is rewritten so wrong answers run a push-back animation + insight overlay then re-open the same problem instead of triggering sudden-death. A new `AudioService` (audioplayers) handles looping music + SFX with persistence in the existing player Hive box. Content gains a 40-item ERUNT integer pool authored into the existing JSON pools; 6 new level JSONs scope per group/difficulty using new picker filters.

**Tech Stack:** Flutter 3.24+, Dart 3.5+, Riverpod 2.5, go_router 14, Hive 2, flutter_math_fork 0.7, flutter_animate 4.5, **new:** audioplayers 6.1.

## Global Constraints

- Runs on Android 8+; iOS 13+ when possible (CLAUDE.md §1).
- Fully offline. No network calls at runtime.
- APK ≤ 25 MB per ABI (`--split-per-abi`).
- No Material Design defaults (`Scaffold`, `AppBar`, `Card`, `ElevatedButton`, `InkWell`, `SnackBar`, `CircularProgressIndicator`); use custom widgets per CLAUDE.md §3.6.
- No `setState` outside the existing in-file widgets that already use it for animation; Riverpod for app state.
- Numerals always use the `numeral` (DM Mono) font.
- `flutter analyze` must stay clean; `dart format .` before each commit.
- All asset paths are constants in `lib/design/assets.dart`; never inline string-typed.
- Plain conversational English in explanations — concrete examples, no LaTeX academic prose (per `product_erunt_target.md`).
- Each task ends with a green local test run (`flutter test`) and a single commit.

---

## File Structure

**Create:**
- `lib/ui/painters/cartoon_backdrop.dart` — sky / sun / clouds / hills CustomPainter
- `lib/ui/widgets/outlined_text.dart` — text with a stroked outline + filled body
- `lib/features/play/insight_overlay.dart` — explanation surface shown on every wrong answer
- `lib/features/play/pause_button.dart` — pinned round 56dp button
- `lib/features/play/pause_overlay.dart` — modal: resume / restart / exit / music / sfx
- `lib/features/codex/group_screen.dart` — sub-level list for one group
- `lib/core/audio/audio_service.dart` — audioplayers wrapper (singleton)
- `lib/state/audio_provider.dart` — Riverpod gate over the service
- `lib/design/assets.dart` — string constants for audio + glyph paths
- `assets/audio/.gitkeep` — placeholder directory (real OGG/WAV files dropped in by user)
- `assets/content/levels/level_11.json` — A&S Easy ("Sunny Steps")
- `assets/content/levels/level_12.json` — A&S Medium ("River Rapids")
- `assets/content/levels/level_13.json` — A&S Hard ("Cloud Climb")
- `assets/content/levels/level_21.json` — M&D Easy ("Forest Trail")
- `assets/content/levels/level_22.json` — M&D Medium ("Cave Crystals")
- `assets/content/levels/level_23.json` — M&D Hard ("Mountain Peak")
- `test/features/play/pause_test.dart`
- `test/features/play/insight_overlay_test.dart`
- `test/core/audio/audio_service_test.dart`
- `test/features/codex/group_screen_test.dart`

**Modify:**
- `pubspec.yaml` — add `audioplayers: ^6.1.0`; register `assets/audio/`
- `lib/design/colors.dart` — repoint canonical slots to Crayon Quest palette
- `lib/design/motion.dart` — add `Motion.bounce`, `Motion.spring`, `Motion.popIn`
- `lib/design/typography.dart` — add `cartoonTitle`; keep all back-compat constants
- `lib/ui/widgets/codex_card.dart` — 18px radius, chunky offset shadow
- `lib/ui/widgets/brass_button.dart` — 20px radius, 4px outline, stamp-press
- `lib/ui/widgets/numi_mascot.dart` — REPLACE compass diamond with cartoon fox-cub character (new file content, same widget API + new `walking`, `facingDir` props)
- `lib/features/play/play_screen.dart` — push-back-on-wrong; mount character as widget; pause overlay wiring
- `lib/features/play/maze_painter.dart` — stop drawing the player marker (now a widget); soften corridors to cartoon-brown
- `lib/features/play/maze_view.dart` — overlay `NumiMascot` at `playerPos`; expose facing
- `lib/features/play/game_over_overlay.dart` — kept on disk but unused (delete by Task 14 once nothing references it)
- `lib/features/home/home_screen.dart` — replace single PLAY block with two group blocks
- `lib/features/codex/codex_hub_stub.dart` — show two group cards; "Sets Bonus" link stays
- `lib/app/router.dart` — `/codex/group/:group` + legacy redirects + group-keyed lesson gate
- `lib/core/content/lesson_videos.dart` — group-keyed map plus back-compat helpers
- `lib/core/game/problem_engine.dart` — new optional `skillFilter`, `idPrefix`, `difficultyBand`
- `lib/core/types/level.dart` — add `skillFilter`, `difficultyMin`/`Max`, `idPrefix`, `groupId`
- `lib/state/player_provider.dart` — add `audioMusic`, `audioSfx`, `groupsLessonsWatched`
- `assets/content/problems/basic_ops_grade7.json` — append 20 ERUNT integer items
- `assets/content/problems/multiplication_grade7.json` — append 10 ERUNT integer items
- `assets/content/problems/division_grade7.json` — append 10 ERUNT integer items
- `assets/content/problems/erunt_test.json` — rewrite to 15-item deterministic shuffle of Kerah set

**Test files updated:**
- `test/core/content_loader_test.dart` — assert new pool lengths
- `test/core/game/problem_engine_test.dart` — new filter-path tests
- `test/app/router_test.dart` — new group routes + legacy redirects
- `test/responsive_audit_test.dart` — six new level smoke cases + group screen
- `test/widget_test.dart` — adjust for new home block names

---

### Task 1: Dependencies, asset folders, and asset-path constants

**Files:**
- Modify: `pubspec.yaml`
- Create: `lib/design/assets.dart`
- Create: `assets/audio/.gitkeep`
- Create: `assets/audio/music/.gitkeep`
- Create: `assets/audio/sfx/.gitkeep`

**Interfaces:**
- Produces: `Assets.musicLobby`, `Assets.musicPlay`, `Assets.sfxTap`, `Assets.sfxCorrect`, `Assets.sfxWrong`, `Assets.sfxWalk` — string constants used by `AudioService` and `audio_provider`.

- [ ] **Step 1: Add audioplayers + register audio assets in `pubspec.yaml`**

Append `audioplayers: ^6.1.0` under `dependencies` (after `app_links`). Under `flutter.assets`, append:

```yaml
    - assets/audio/
    - assets/audio/music/
    - assets/audio/sfx/
```

- [ ] **Step 2: Create the directories and `.gitkeep` placeholders**

```powershell
New-Item -ItemType Directory -Force assets/audio/music | Out-Null
New-Item -ItemType Directory -Force assets/audio/sfx   | Out-Null
"" | Out-File -Encoding utf8 assets/audio/.gitkeep
"" | Out-File -Encoding utf8 assets/audio/music/.gitkeep
"" | Out-File -Encoding utf8 assets/audio/sfx/.gitkeep
```

- [ ] **Step 3: Create `lib/design/assets.dart`**

```dart
/// String constants for every asset path in the app. Never inline an asset
/// path; route it through here.
class Assets {
  Assets._();

  static const musicLobby = 'audio/music/lobby_loop.ogg';
  static const musicPlay  = 'audio/music/play_loop.ogg';

  static const sfxTap     = 'audio/sfx/tap.wav';
  static const sfxCorrect = 'audio/sfx/correct.wav';
  static const sfxWrong   = 'audio/sfx/wrong.wav';
  static const sfxWalk    = 'audio/sfx/walk.wav';

  static const glyphCountingHall  = 'assets/glyphs/counting_hall.svg';
  static const glyphSunderedSets  = 'assets/glyphs/sundered_sets.svg';
  static const glyphNumberBridge  = 'assets/glyphs/number_bridge.svg';
  static const glyphCipherVault   = 'assets/glyphs/cipher_vault.svg';
}
```

- [ ] **Step 4: Pub get and verify clean analyze**

Run: `flutter pub get` then `flutter analyze`
Expected: no analyzer issues.

- [ ] **Step 5: Commit**

```powershell
git add pubspec.yaml pubspec.lock lib/design/assets.dart "assets/audio/.gitkeep" "assets/audio/music/.gitkeep" "assets/audio/sfx/.gitkeep"
git commit -m @'
feat(audio): add audioplayers dep and asset path constants

Adds audioplayers ^6.1.0 for the kid-friendly overhaul's music + SFX
infrastructure. Pre-creates assets/audio/{music,sfx}/ and a typed
Assets registry so the rest of the audio work can land without
touching pubspec again.
'@
```

---

### Task 2: Repoint the colour palette to "Crayon Quest"

**Files:**
- Modify: `lib/design/colors.dart`
- Test: `test/widget_test.dart` (already loads colors; running it asserts nothing broke)

**Interfaces:**
- Consumes: nothing.
- Produces: same `AppColors` static API. Every existing constant keeps its name and remains a valid `Color`. Values shift toward sky/sun/grass cartoon palette.

- [ ] **Step 1: Read `lib/design/colors.dart`**

Already read in context: this is the Sky palette implementation with back-compat aliases.

- [ ] **Step 2: Replace the canonical palette values**

Edit the canonical "Sky palette" block (constants `canvas` through `shadowSubtle`) to the values below. Leave the back-compat aliases block alone — those keep working because they reference the now-updated canonical slots.

```dart
  // ────────────────────────────────────────────────────────────────────────
  // Canonical "Crayon Quest" palette (cartoon kid game)
  // ────────────────────────────────────────────────────────────────────────

  /// Sky-blue cartoon canvas.
  static const canvas = Color(0xFFBFE3FF);

  /// Deeper sky band — used as the cloud-shadow tint and HUD strip.
  static const canvasMuted = Color(0xFF9CC8E8);

  /// Chunky cartoon outline / hairline on canvas.
  static const canvasLine = Color(0xFF4E6A88);

  /// Warm cream paper surface.
  static const paper = Color(0xFFFFF6E0);

  /// Inset / recessed paper.
  static const paperMuted = Color(0xFFFFEDC8);

  /// Pressed paper.
  static const paperPressed = Color(0xFFF6DDB0);

  /// Primary CTA — warm cartoon coral-red.
  static const coral = Color(0xFFFF6B5C);
  static const coralMid = Color(0xFFE64C3F);
  static const coralDeep = Color(0xFFB22F25);

  /// Sunshine / sparkle accent.
  static const saffron = Color(0xFFFFD24A);
  static const saffronDeep = Color(0xFFE0A60C);

  /// Water / info / A&S theme.
  static const wave = Color(0xFF3CC4D8);

  // Text colors
  static const textOnCanvas = Color(0xFF1A2A3D);
  static const textOnCanvasDim = Color(0xFF425973);
  static const textOnPaper = Color(0xFF3B2A18);
  static const textOnPaperDim = Color(0xFF7A5B3A);

  // Status
  static const error = Color(0xFFD63A3A);
  static const success = Color(0xFF5BC25B);

  // Shadows — chunky offset, no blur. Cartoon stamp shadows.
  static const shadow = Color(0x554E6A88);
  static const shadowSubtle = Color(0x22000000);
```

- [ ] **Step 3: Run the existing test suite**

Run: `flutter test`
Expected: PASS (all 163 tests continue to pass — the back-compat aliases keep mapping correctly).

- [ ] **Step 4: Commit**

```powershell
git add lib/design/colors.dart
git commit -m @'
feat(design): repoint palette to Crayon Quest cartoon scheme

Canonical slots (canvas, paper, coral, saffron, wave, success, error)
move to sky-blue / warm-cream / cartoon coral. Back-compat aliases
(leather*, parchment*, brass*, ink*, cream*, wax, moss, fog) keep
their slot mappings so no call sites change yet.
'@
```

---

### Task 3: Motion + typography + outlined text

**Files:**
- Modify: `lib/design/motion.dart`
- Modify: `lib/design/typography.dart`
- Create: `lib/ui/widgets/outlined_text.dart`

**Interfaces:**
- Produces:
  - `Motion.bounce = Curves.elasticOut`
  - `Motion.spring = const Cubic(0.34, 1.56, 0.64, 1)`
  - `Motion.popIn = Duration(milliseconds: 320)`
  - `AppText.cartoonTitle` — IM Fell English 38pt with letter-spacing 0.3, colour `textOnCanvas`.
  - `OutlinedText({ required this.text, required this.style, required this.strokeColor, this.strokeWidth = 3 })`
- Consumed by: every later visual task.

- [ ] **Step 1: Read `lib/design/motion.dart`**

- [ ] **Step 2: Add the new motion constants**

Append to the `Motion` class body:

```dart
  /// Bouncy spring used for entrances and the player's correct/wrong reactions.
  static const Curve bounce = Curves.elasticOut;

  /// Cartoon "pop" curve — overshoot then settle. Useful for buttons + cards.
  static const Curve spring = Cubic(0.34, 1.56, 0.64, 1);

  /// Standard duration for cartoon entrances.
  static const Duration popIn = Duration(milliseconds: 320);
```

- [ ] **Step 3: Read `lib/design/typography.dart`**

- [ ] **Step 4: Add `cartoonTitle` text style**

Append to the `AppText` class body:

```dart
  /// Big hand-drawn title — IM Fell English, paired with `OutlinedText` for
  /// the cartoon read on home / play / lesson screens.
  static const TextStyle cartoonTitle = TextStyle(
    fontFamily: 'IMFellEnglish',
    fontSize: 38,
    color: AppColors.textOnCanvas,
    letterSpacing: 0.3,
    height: 1.1,
  );
```

- [ ] **Step 5: Create `lib/ui/widgets/outlined_text.dart`**

```dart
import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// Text rendered as a coloured fill on top of a same-shape outline stroke.
/// Used for hand-drawn cartoon headings — the outline reads even when the
/// background is busy with clouds or hills.
class OutlinedText extends StatelessWidget {
  const OutlinedText(
    this.text, {
    super.key,
    required this.style,
    this.strokeColor = AppColors.canvasLine,
    this.strokeWidth = 3,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle style;
  final Color strokeColor;
  final double strokeWidth;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final strokeStyle = style.copyWith(
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..color = strokeColor,
    );
    return Stack(
      children: <Widget>[
        Text(
          text,
          style: strokeStyle,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        ),
        Text(
          text,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        ),
      ],
    );
  }
}
```

- [ ] **Step 6: Run analyze + tests**

Run: `flutter analyze` then `flutter test`
Expected: clean analyze; tests pass.

- [ ] **Step 7: Commit**

```powershell
git add lib/design/motion.dart lib/design/typography.dart lib/ui/widgets/outlined_text.dart
git commit -m @'
feat(design): add cartoon motion + outlined headline text

Adds Motion.bounce/spring/popIn, an AppText.cartoonTitle style for
IM Fell English headings, and an OutlinedText widget that strokes
the title underneath a coloured fill so it reads against the busy
Crayon Quest backdrop.
'@
```

---

### Task 4: Cartoon backdrop painter

**Files:**
- Create: `lib/ui/painters/cartoon_backdrop.dart`
- Test: `test/responsive_audit_test.dart` (already covers it via screens that adopt it later)

**Interfaces:**
- Produces: `class CartoonBackdrop extends StatelessWidget { const CartoonBackdrop({super.key, this.bottomHillHeight = 0.28}); }`

- [ ] **Step 1: Create `lib/ui/painters/cartoon_backdrop.dart`**

```dart
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// Cartoon storybook backdrop — sky gradient, sun, three cloud silhouettes,
/// and two rolling green hills along the bottom. All `CustomPaint`, no
/// bitmap assets, so it stays inside the 25 MB APK budget.
class CartoonBackdrop extends StatelessWidget {
  const CartoonBackdrop({super.key, this.bottomHillHeight = 0.28});

  /// Fraction of the canvas height occupied by hills. Set lower (e.g. 0.18)
  /// when the screen is content-dense.
  final double bottomHillHeight;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _CartoonBackdropPainter(hillHeight: bottomHillHeight),
      ),
    );
  }
}

class _CartoonBackdropPainter extends CustomPainter {
  _CartoonBackdropPainter({required this.hillHeight});
  final double hillHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ---- 1. Sky gradient -----------------------------------------------
    final skyRect = Offset.zero & size;
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[AppColors.canvas, AppColors.canvasMuted],
      ).createShader(skyRect);
    canvas.drawRect(skyRect, sky);

    // ---- 2. Sun --------------------------------------------------------
    final sunCenter = Offset(w * 0.82, h * 0.14);
    final sunR = math.min(w, h) * 0.07;
    final sunFill = Paint()..color = AppColors.saffron;
    final sunOutline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = AppColors.canvasLine;
    // Rays — six short outward lines.
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AppColors.saffronDeep;
    for (var i = 0; i < 6; i++) {
      final angle = i * (math.pi * 2 / 6);
      final inner = Offset(
        sunCenter.dx + math.cos(angle) * (sunR + 4),
        sunCenter.dy + math.sin(angle) * (sunR + 4),
      );
      final outer = Offset(
        sunCenter.dx + math.cos(angle) * (sunR + 14),
        sunCenter.dy + math.sin(angle) * (sunR + 14),
      );
      canvas.drawLine(inner, outer, rayPaint);
    }
    canvas.drawCircle(sunCenter, sunR, sunFill);
    canvas.drawCircle(sunCenter, sunR, sunOutline);

    // ---- 3. Clouds -----------------------------------------------------
    void cloud(Offset center, double scale) {
      final fill = Paint()..color = AppColors.paper;
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.canvasLine;
      final path = Path()
        ..addOval(Rect.fromCircle(
            center: center, radius: 22 * scale))
        ..addOval(Rect.fromCircle(
            center: center.translate(28 * scale, -10 * scale),
            radius: 24 * scale))
        ..addOval(Rect.fromCircle(
            center: center.translate(58 * scale, 0),
            radius: 22 * scale))
        ..addOval(Rect.fromCircle(
            center: center.translate(36 * scale, 10 * scale),
            radius: 20 * scale));
      canvas.drawPath(path, fill);
      canvas.drawPath(path, outline);
    }
    cloud(Offset(w * 0.18, h * 0.16), 1.0);
    cloud(Offset(w * 0.55, h * 0.08), 0.85);
    cloud(Offset(w * 0.34, h * 0.30), 0.65);

    // ---- 4. Hills ------------------------------------------------------
    final hillBaseY = h * (1 - hillHeight);
    final hillFar = Path()
      ..moveTo(-20, hillBaseY + 60)
      ..quadraticBezierTo(w * 0.25, hillBaseY - 10, w * 0.55, hillBaseY + 30)
      ..quadraticBezierTo(w * 0.80, hillBaseY + 60, w + 20, hillBaseY + 20)
      ..lineTo(w + 20, h + 20)
      ..lineTo(-20, h + 20)
      ..close();
    final hillNear = Path()
      ..moveTo(-20, hillBaseY + 110)
      ..quadraticBezierTo(w * 0.35, hillBaseY + 40, w * 0.65, hillBaseY + 90)
      ..quadraticBezierTo(w * 0.85, hillBaseY + 130, w + 20, hillBaseY + 80)
      ..lineTo(w + 20, h + 20)
      ..lineTo(-20, h + 20)
      ..close();

    final hillFarFill = Paint()..color = const Color(0xFF7DD17D);
    final hillNearFill = Paint()..color = AppColors.success;
    final hillOutline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = AppColors.canvasLine;
    canvas.drawPath(hillFar, hillFarFill);
    canvas.drawPath(hillFar, hillOutline);
    canvas.drawPath(hillNear, hillNearFill);
    canvas.drawPath(hillNear, hillOutline);
  }

  @override
  bool shouldRepaint(_CartoonBackdropPainter old) =>
      old.hillHeight != hillHeight;
}
```

- [ ] **Step 2: Run analyze**

Run: `flutter analyze`
Expected: clean.

- [ ] **Step 3: Commit**

```powershell
git add lib/ui/painters/cartoon_backdrop.dart
git commit -m @'
feat(design): add CartoonBackdrop painter

Sky gradient + sun + clouds + rolling hills, all custom-painted so the
APK budget holds. Adopted by play / home / codex / lesson screens in
follow-up tasks.
'@
```

---

### Task 5: Replace NumiMascot with cartoon fox-cub character

**Files:**
- Modify (effectively REPLACE): `lib/ui/widgets/numi_mascot.dart`

**Interfaces:**
- Produces (preserves existing constructor for back-compat):
  - `class NumiMascot extends StatefulWidget { const NumiMascot({super.key, this.size = 84, this.mood = NumiMood.happy, this.color = AppColors.coral, this.bob = true, this.facingRight = true, this.walking = false}); }`
  - `enum NumiMood { happy, neutral, thinking, sad, celebrating, walking, wrong }` — adds `walking` and `wrong`.
  - When `walking == true`, legs cycle on a 700ms loop; when false, idle bob only.
  - `facingRight: false` flips the character horizontally so it can walk left.

- [ ] **Step 1: Replace the file contents**

Overwrite `lib/ui/widgets/numi_mascot.dart` with:

```dart
import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// Numi — Numetrail's cartoon fox-cub mascot. Drawn entirely in
/// `CustomPainter` so the APK has no bitmap dependencies.
///
/// Composition: warm-coral head with two perked ears, paper-cream belly,
/// chunky 3px canvas-line outline. Two large eyes, cheek-blush dots, smile
/// that swaps to a focused line / sad curve / "oh!" depending on mood. Two
/// short legs that swing alternately when `walking == true`. The whole
/// drawing flips horizontally when `facingRight == false`.
enum NumiMood { happy, neutral, thinking, sad, celebrating, walking, wrong }

class NumiMascot extends StatefulWidget {
  const NumiMascot({
    super.key,
    this.size = 84,
    this.mood = NumiMood.happy,
    this.color = AppColors.coral,
    this.bob = true,
    this.facingRight = true,
    this.walking = false,
  });

  final double size;
  final NumiMood mood;
  final Color color;
  final bool bob;
  final bool facingRight;
  final bool walking;

  @override
  State<NumiMascot> createState() => _NumiMascotState();
}

class _NumiMascotState extends State<NumiMascot>
    with TickerProviderStateMixin {
  late final AnimationController _bobCtrl;
  late final AnimationController _walkCtrl;
  late final AnimationController _blinkCtrl;
  Timer? _blinkTimer;
  bool _animationsRunning = false;

  @override
  void initState() {
    super.initState();
    _bobCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _walkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _stopLoops();
    } else if (!_animationsRunning) {
      _startLoops();
    }
    _syncWalk();
  }

  @override
  void didUpdateWidget(covariant NumiMascot old) {
    super.didUpdateWidget(old);
    if (old.walking != widget.walking) _syncWalk();
  }

  void _syncWalk() {
    if (widget.walking) {
      if (!_walkCtrl.isAnimating) _walkCtrl.repeat();
    } else {
      _walkCtrl.stop();
      _walkCtrl.value = 0;
    }
  }

  void _startLoops() {
    _animationsRunning = true;
    if (widget.bob) _bobCtrl.repeat(reverse: true);
    _scheduleBlink();
  }

  void _stopLoops() {
    _animationsRunning = false;
    _bobCtrl.stop();
    _walkCtrl.stop();
    _blinkTimer?.cancel();
    _blinkTimer = null;
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final next = 3400 + Random().nextInt(2800);
    _blinkTimer = Timer(Duration(milliseconds: next), () async {
      if (!mounted) return;
      await _blinkCtrl.forward(from: 0);
      if (!mounted) return;
      await _blinkCtrl.reverse();
      if (!mounted) return;
      _scheduleBlink();
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _bobCtrl.dispose();
    _walkCtrl.dispose();
    _blinkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Numi the fox cub',
      child: AnimatedBuilder(
        animation: Listenable.merge(
          <Listenable>[_bobCtrl, _walkCtrl, _blinkCtrl],
        ),
        builder: (context, _) {
          final bob = sin(_bobCtrl.value * pi) * 3.0;
          final scaleX = widget.facingRight ? 1.0 : -1.0;
          return Transform.translate(
            offset: Offset(0, -bob),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..scale(scaleX, 1.0, 1.0),
              child: CustomPaint(
                size: Size.square(widget.size),
                painter: _NumiPainter(
                  mood: widget.mood,
                  color: widget.color,
                  blink: _blinkCtrl.value,
                  walkPhase: _walkCtrl.value,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NumiPainter extends CustomPainter {
  _NumiPainter({
    required this.mood,
    required this.color,
    required this.blink,
    required this.walkPhase,
  });

  final NumiMood mood;
  final Color color;
  final double blink;
  final double walkPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(2.0, w * 0.04)
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.canvasLine;

    // ---- 1. Floor shadow ------------------------------------------------
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.95),
        width: w * 0.58,
        height: h * 0.08,
      ),
      Paint()..color = AppColors.shadow,
    );

    // ---- 2. Legs (drawn first so body sits over them) -------------------
    final legPhaseA = sin(walkPhase * pi * 2) * 4.0;
    final legPhaseB = sin((walkPhase + 0.5) * pi * 2) * 4.0;
    final legFill = Paint()..color = color;
    final leftLeg = Rect.fromLTWH(
      cx - w * 0.18,
      h * 0.74 + legPhaseA,
      w * 0.12,
      h * 0.18,
    );
    final rightLeg = Rect.fromLTWH(
      cx + w * 0.06,
      h * 0.74 + legPhaseB,
      w * 0.12,
      h * 0.18,
    );
    final legRRect = RRect.fromRectAndRadius(
      leftLeg,
      Radius.circular(w * 0.04),
    );
    final rightLegRRect = RRect.fromRectAndRadius(
      rightLeg,
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(legRRect, legFill);
    canvas.drawRRect(rightLegRRect, legFill);
    canvas.drawRRect(legRRect, outline);
    canvas.drawRRect(rightLegRRect, outline);

    // ---- 3. Body (round) ------------------------------------------------
    final body = Rect.fromCenter(
      center: Offset(cx, h * 0.66),
      width: w * 0.56,
      height: h * 0.36,
    );
    canvas.drawOval(body, legFill);
    canvas.drawOval(body, outline);
    // Belly patch.
    final belly = Rect.fromCenter(
      center: Offset(cx + w * 0.02, h * 0.72),
      width: w * 0.30,
      height: h * 0.24,
    );
    canvas.drawOval(belly, Paint()..color = AppColors.paper);

    // ---- 4. Tail --------------------------------------------------------
    final tail = Path()
      ..moveTo(cx - w * 0.28, h * 0.66)
      ..quadraticBezierTo(
          cx - w * 0.46, h * 0.50, cx - w * 0.34, h * 0.40)
      ..quadraticBezierTo(
          cx - w * 0.24, h * 0.52, cx - w * 0.22, h * 0.62)
      ..close();
    canvas.drawPath(tail, legFill);
    canvas.drawPath(tail, outline);

    // ---- 5. Head --------------------------------------------------------
    final head = Rect.fromCenter(
      center: Offset(cx, h * 0.34),
      width: w * 0.68,
      height: h * 0.50,
    );
    canvas.drawOval(head, legFill);
    canvas.drawOval(head, outline);

    // Muzzle.
    final muzzle = Rect.fromCenter(
      center: Offset(cx, h * 0.44),
      width: w * 0.30,
      height: h * 0.18,
    );
    canvas.drawOval(muzzle, Paint()..color = AppColors.paper);
    canvas.drawOval(muzzle, outline);

    // ---- 6. Ears --------------------------------------------------------
    void drawEar(Offset tip, Offset baseL, Offset baseR) {
      final p = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(baseL.dx, baseL.dy)
        ..lineTo(baseR.dx, baseR.dy)
        ..close();
      canvas.drawPath(p, legFill);
      canvas.drawPath(p, outline);
    }
    drawEar(
      Offset(cx - w * 0.22, h * 0.06),
      Offset(cx - w * 0.30, h * 0.20),
      Offset(cx - w * 0.12, h * 0.18),
    );
    drawEar(
      Offset(cx + w * 0.22, h * 0.06),
      Offset(cx + w * 0.12, h * 0.18),
      Offset(cx + w * 0.30, h * 0.20),
    );

    // ---- 7. Cheek blush -------------------------------------------------
    final blush = Paint()..color = AppColors.saffron.withValues(alpha: 0.85);
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx - w * 0.20, h * 0.40),
          width: w * 0.10,
          height: h * 0.05),
      blush,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx + w * 0.20, h * 0.40),
          width: w * 0.10,
          height: h * 0.05),
      blush,
    );

    // ---- 8. Eyes --------------------------------------------------------
    final eyeY = h * 0.32;
    final eyeGap = w * 0.16;
    final leftX = cx - eyeGap;
    final rightX = cx + eyeGap;
    final eyeOpen = (1 - blink).clamp(0.0, 1.0);

    if (mood == NumiMood.wrong) {
      // "X" eyes briefly when bonked.
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..strokeCap = StrokeCap.round
        ..color = AppColors.canvasLine;
      for (final ex in <double>[leftX, rightX]) {
        canvas.drawLine(
            Offset(ex - w * 0.05, eyeY - h * 0.04),
            Offset(ex + w * 0.05, eyeY + h * 0.04),
            stroke);
        canvas.drawLine(
            Offset(ex - w * 0.05, eyeY + h * 0.04),
            Offset(ex + w * 0.05, eyeY - h * 0.04),
            stroke);
      }
    } else if (mood == NumiMood.celebrating || mood == NumiMood.sad ||
        blink > 0.85) {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..strokeCap = StrokeCap.round
        ..color = AppColors.canvasLine;
      final upward = mood == NumiMood.celebrating;
      for (final ex in <double>[leftX, rightX]) {
        final p = Path()
          ..moveTo(ex - w * 0.06, eyeY)
          ..quadraticBezierTo(
            ex,
            eyeY + (upward ? -h * 0.04 : h * 0.04),
            ex + w * 0.06,
            eyeY,
          );
        canvas.drawPath(p, stroke);
      }
    } else {
      // Open eyes — white sclera with dark pupil.
      final scleraR = w * 0.06;
      final pupilR = w * 0.030;
      final lookDx = mood == NumiMood.thinking ? -w * 0.012 : 0.0;
      final pupil = Paint()..color = AppColors.canvasLine;
      final sclera = Paint()..color = AppColors.paper;
      final scleraOutline = outline;
      void drawEye(double ex) {
        final c = Offset(ex + lookDx, eyeY);
        canvas.drawOval(
          Rect.fromCenter(
              center: c, width: scleraR * 2, height: scleraR * 2 * eyeOpen),
          sclera,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: c, width: scleraR * 2, height: scleraR * 2 * eyeOpen),
          scleraOutline,
        );
        canvas.drawCircle(
            c.translate(scleraR * 0.18, 0), pupilR, pupil);
      }
      drawEye(leftX);
      drawEye(rightX);
    }

    // ---- 9. Mouth -------------------------------------------------------
    final mouthY = h * 0.50;
    final mouthStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.030
      ..strokeCap = StrokeCap.round
      ..color = AppColors.canvasLine;
    if (mood == NumiMood.sad || mood == NumiMood.wrong) {
      final p = Path()
        ..moveTo(cx - w * 0.07, mouthY + h * 0.02)
        ..quadraticBezierTo(cx, mouthY - h * 0.02,
            cx + w * 0.07, mouthY + h * 0.02);
      canvas.drawPath(p, mouthStroke);
    } else if (mood == NumiMood.thinking) {
      canvas.drawLine(
          Offset(cx - w * 0.06, mouthY),
          Offset(cx + w * 0.06, mouthY),
          mouthStroke);
    } else if (mood == NumiMood.celebrating) {
      // Open "oh!" oval.
      final fill = Paint()..color = AppColors.canvasLine;
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, mouthY),
            width: w * 0.10,
            height: h * 0.06),
        fill,
      );
    } else {
      // Default smile.
      final p = Path()
        ..moveTo(cx - w * 0.08, mouthY - h * 0.01)
        ..quadraticBezierTo(cx, mouthY + h * 0.04,
            cx + w * 0.08, mouthY - h * 0.01);
      canvas.drawPath(p, mouthStroke);
    }

    // ---- 10. Celebration sparkles --------------------------------------
    if (mood == NumiMood.celebrating) {
      final sparkle = Paint()..color = AppColors.saffronDeep;
      void dot(double dx, double dy, double r) {
        canvas.drawCircle(Offset(cx + dx, h * 0.30 + dy), r, sparkle);
      }
      dot(-w * 0.40, -h * 0.18, w * 0.020);
      dot(w * 0.42, -h * 0.10, w * 0.024);
      dot(w * 0.30, h * 0.22, w * 0.018);
      dot(-w * 0.34, h * 0.18, w * 0.020);
    }
  }

  @override
  bool shouldRepaint(_NumiPainter old) =>
      old.mood != mood ||
      old.color != color ||
      old.blink != blink ||
      old.walkPhase != walkPhase;
}
```

- [ ] **Step 2: Run analyze**

Run: `flutter analyze`
Expected: clean.

- [ ] **Step 3: Run tests**

Run: `flutter test`
Expected: PASS (existing tests using `NumiMascot` only consume the constructor + `NumiMood` enum, which we preserved).

- [ ] **Step 4: Commit**

```powershell
git add lib/ui/widgets/numi_mascot.dart
git commit -m @'
feat(mascot): redesign Numi as cartoon fox-cub character

Replaces the compass-diamond geometric mascot with a friendly
fox-cub drawn entirely in CustomPainter (no bitmap assets). Adds
walking + facing direction + wrong mood while keeping the existing
NumiMascot constructor API + NumiMood enum so home, complete,
and test screens render unchanged.
'@
```

---

### Task 6: Surfaces refresh — CodexCard + BrassButton

**Files:**
- Modify: `lib/ui/widgets/codex_card.dart`
- Modify: `lib/ui/widgets/brass_button.dart`

- [ ] **Step 1: Read both files**

- [ ] **Step 2: CodexCard — bump radius and chunky shadow**

In `codex_card.dart`, locate the `BoxDecoration` for the container body. Replace the existing radius / shadow with:

```dart
borderRadius: BorderRadius.circular(18),
border: Border.all(color: AppColors.canvasLine, width: 2),
boxShadow: const <BoxShadow>[
  BoxShadow(
    color: AppColors.shadow,
    offset: Offset(4, 6),
    blurRadius: 0,
  ),
],
```

Keep the existing top-accent stripe behaviour (the coral 6px bar) but draw it via `Container(decoration: BoxDecoration(borderRadius: BorderRadius.vertical(top: Radius.circular(18))))` so the rounded corners line up.

- [ ] **Step 3: BrassButton — stamp look**

In `brass_button.dart`, change the press-state container to:

```dart
decoration: BoxDecoration(
  color: _pressed ? AppColors.coralDeep : AppColors.coral,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: AppColors.canvasLine, width: 4),
  boxShadow: _pressed
      ? const <BoxShadow>[]
      : const <BoxShadow>[
          BoxShadow(
            color: AppColors.canvasLine,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
),
```

Reduce letter-spacing on the button label from 2.0 → 1.5 if it exists.

- [ ] **Step 4: Run analyze + tests**

Run: `flutter analyze && flutter test`
Expected: clean + PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/ui/widgets/codex_card.dart lib/ui/widgets/brass_button.dart
git commit -m @'
feat(ui): chunky cartoon CodexCard + stamp-look BrassButton

CodexCard gets 18px radius and a 4×6 offset zero-blur shadow.
BrassButton picks up a 4px canvas-line outline, 20px radius, and
a 0/6 stamp shadow that snaps flat on press for the kid-game feel.
'@
```

---

### Task 7: Audio service + provider

**Files:**
- Create: `lib/core/audio/audio_service.dart`
- Create: `lib/state/audio_provider.dart`
- Test: `test/core/audio/audio_service_test.dart`

**Interfaces:**
- Consumes: `Assets.musicLobby`, `Assets.musicPlay`, `Assets.sfxTap`, `Assets.sfxCorrect`, `Assets.sfxWrong`, `Assets.sfxWalk` from Task 1.
- Produces:
  - `enum MusicTrack { none, lobby, play }`
  - `enum SfxId { tap, correct, wrong, walk }`
  - `class AudioService` (singleton) with `Future<void> init(); Future<void> playMusic(MusicTrack); Future<void> setMusicVolume(double); Future<void> duck(Duration, {double level}); Future<void> sfx(SfxId); Future<void> setMusicEnabled(bool); Future<void> setSfxEnabled(bool); bool get musicEnabled; bool get sfxEnabled;`
  - `audioServiceProvider` Riverpod provider exposing the singleton.

- [ ] **Step 1: Create `lib/core/audio/audio_service.dart`**

```dart
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../design/assets.dart';

enum MusicTrack { none, lobby, play }
enum SfxId { tap, correct, wrong, walk }

/// Wraps `audioplayers` for the cartoon overhaul: one looping music
/// player plus a one-shot SFX player. Missing asset files are non-fatal
/// — we log once in debug and treat the call as a no-op, so the app ships
/// before the public-domain track is sourced.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final AudioPlayer _music = AudioPlayer(playerId: 'numetrail-music');
  final AudioPlayer _sfx = AudioPlayer(playerId: 'numetrail-sfx');

  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  double _musicVolume = 0.55;
  MusicTrack _current = MusicTrack.none;
  bool _initDone = false;

  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled => _sfxEnabled;

  Future<void> init() async {
    if (_initDone) return;
    _initDone = true;
    await _music.setReleaseMode(ReleaseMode.loop);
    await _music.setVolume(_musicVolume);
    await _sfx.setReleaseMode(ReleaseMode.release);
  }

  Future<void> playMusic(MusicTrack t) async {
    if (!_musicEnabled || t == MusicTrack.none) {
      await _music.stop();
      _current = t;
      return;
    }
    if (_current == t) return;
    final src = _musicSource(t);
    if (src == null) return;
    try {
      await _music.stop();
      await _music.play(src, volume: _musicVolume);
      _current = t;
    } catch (e) {
      _logMissing('music', e);
    }
  }

  Future<void> setMusicVolume(double v) async {
    _musicVolume = v.clamp(0.0, 1.0);
    if (_musicEnabled) await _music.setVolume(_musicVolume);
  }

  /// Temporarily reduce music to `level`, then restore over `d`.
  Future<void> duck(Duration d,
      {double level = 0.25, Duration restore = const Duration(milliseconds: 350)}) async {
    if (!_musicEnabled) return;
    await _music.setVolume(level.clamp(0.0, 1.0));
    await Future<void>.delayed(d);
    await _music.setVolume(_musicVolume);
  }

  Future<void> sfx(SfxId id) async {
    if (!_sfxEnabled) return;
    final src = _sfxSource(id);
    if (src == null) return;
    try {
      await _sfx.stop();
      await _sfx.play(src, volume: 0.8);
    } catch (e) {
      _logMissing('sfx', e);
    }
  }

  Future<void> setMusicEnabled(bool on) async {
    _musicEnabled = on;
    if (!on) {
      await _music.stop();
    } else if (_current != MusicTrack.none) {
      await playMusic(_current);
    }
  }

  Future<void> setSfxEnabled(bool on) async {
    _sfxEnabled = on;
  }

  Future<void> dispose() async {
    await _music.dispose();
    await _sfx.dispose();
  }

  Source? _musicSource(MusicTrack t) {
    switch (t) {
      case MusicTrack.lobby:
        return AssetSource(Assets.musicLobby);
      case MusicTrack.play:
        return AssetSource(Assets.musicPlay);
      case MusicTrack.none:
        return null;
    }
  }

  Source? _sfxSource(SfxId id) {
    switch (id) {
      case SfxId.tap:
        return AssetSource(Assets.sfxTap);
      case SfxId.correct:
        return AssetSource(Assets.sfxCorrect);
      case SfxId.wrong:
        return AssetSource(Assets.sfxWrong);
      case SfxId.walk:
        return AssetSource(Assets.sfxWalk);
    }
  }

  void _logMissing(String channel, Object e) {
    if (kDebugMode) {
      debugPrint('AudioService[$channel] missing asset or unsupported: $e');
    }
  }
}
```

- [ ] **Step 2: Create `lib/state/audio_provider.dart`**

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/audio_service.dart';

/// Singleton AudioService bound to Riverpod so widgets can read/write it.
final audioServiceProvider = Provider<AudioService>(
  (ref) => AudioService.instance,
);
```

- [ ] **Step 3: Create `test/core/audio/audio_service_test.dart`**

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/audio/audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AudioService toggles persist on the singleton', () async {
    final s = AudioService.instance;
    await s.setMusicEnabled(false);
    expect(s.musicEnabled, isFalse);
    await s.setSfxEnabled(false);
    expect(s.sfxEnabled, isFalse);
    await s.setMusicEnabled(true);
    expect(s.musicEnabled, isTrue);
    await s.setSfxEnabled(true);
    expect(s.sfxEnabled, isTrue);
  });

  test('playMusic(none) does not throw', () async {
    final s = AudioService.instance;
    await s.setMusicEnabled(true);
    await s.playMusic(MusicTrack.none);
    // No assertion — the call must just not throw on a fresh instance.
  });

  test('sfx no-ops when disabled', () async {
    final s = AudioService.instance;
    await s.setSfxEnabled(false);
    await s.sfx(SfxId.tap);
    // No throw, no audible call. The asset is missing in test anyway.
  });
}
```

- [ ] **Step 4: Run analyze + the new test**

Run: `flutter analyze` then `flutter test test/core/audio/audio_service_test.dart -r expanded`
Expected: clean analyze; 3 PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/core/audio lib/state/audio_provider.dart test/core/audio
git commit -m @'
feat(audio): add AudioService + Riverpod provider

Singleton wrapper around audioplayers handling one looping music
track + one-shot SFX, with toggle persistence and a duck() helper
for popup attenuation. Missing asset files are non-fatal so the
infrastructure ships before the public-domain track is sourced.
'@
```

---

### Task 8: Append the ERUNT integer pool

**Files:**
- Modify: `assets/content/problems/basic_ops_grade7.json`
- Modify: `assets/content/problems/multiplication_grade7.json`
- Modify: `assets/content/problems/division_grade7.json`
- Modify: `test/core/content_loader_test.dart`

- [ ] **Step 1: Append 20 ERUNT items to `basic_ops_grade7.json`**

Open the file. The existing JSON ends with `]` after the `ops-div-006` entry. Replace the closing `]` with `,` then append the 20 new items below, followed by a closing `]`:

```json
  {"id":"ops-add-erunt-01","skill":"ops.add","difficulty":2,"prompt":"−4 + 8 = ?","type":"numeric","answer":4,"hint":"Start at −4. Count up 8 steps.","explanation":"On the number line, −4 + 8 means start at −4 and jump 8 to the right. You land on 4. So −4 + 8 = 4."},
  {"id":"ops-add-erunt-02","skill":"ops.add","difficulty":2,"prompt":"2 + (−7) = ?","type":"numeric","answer":-5,"hint":"Adding a negative is like taking away. 2 take away 7.","explanation":"2 + (−7) is the same as 2 − 7. From 2 jump 7 to the left: you land on −5."},
  {"id":"ops-add-erunt-03","skill":"ops.add","difficulty":2,"prompt":"−9 + 5 = ?","type":"numeric","answer":-4,"hint":"From −9 jump 5 to the right.","explanation":"Start at −9 on the number line. Jump 5 right: −8, −7, −6, −5, −4. So −9 + 5 = −4."},
  {"id":"ops-add-erunt-04","skill":"ops.add","difficulty":2,"prompt":"−3 + (−4) = ?","type":"numeric","answer":-7,"hint":"Two debts. Owe 3 then owe 4 more. Total owed?","explanation":"−3 + (−4) is two negatives stacking. Think: owe 3 pesos plus owe 4 more pesos — you owe 7 pesos total. So the answer is −7."},
  {"id":"ops-add-erunt-05","skill":"ops.add","difficulty":2,"prompt":"7 + 6 = ?","type":"numeric","answer":13,"hint":"Make a 10: 7 + 3 = 10, then add the rest.","explanation":"7 + 6 = 13. Trick: 7 + 3 makes 10, then 10 + 3 = 13."},
  {"id":"ops-add-erunt-06","skill":"ops.add","difficulty":2,"prompt":"−8 + 10 = ?","type":"numeric","answer":2,"hint":"From −8 jump 10 right.","explanation":"−8 + 10 = 2. Start at −8, jump 10 right: −7, −6, −5, −4, −3, −2, −1, 0, 1, 2."},
  {"id":"ops-add-erunt-07","skill":"ops.add","difficulty":2,"prompt":"0 + (−9) = ?","type":"numeric","answer":-9,"hint":"Adding to 0 leaves the other number as-is.","explanation":"Adding anything to 0 gives that same thing. 0 + (−9) = −9."},
  {"id":"ops-add-erunt-08","skill":"ops.add","difficulty":2,"prompt":"−5 + 12 = ?","type":"numeric","answer":7,"hint":"From −5 jump 12 right.","explanation":"−5 + 12 = 7. Start at −5, jump 12 right: it crosses 0 (that's 5 jumps), then 7 more jumps lands on 7."},
  {"id":"ops-add-erunt-09","skill":"ops.add","difficulty":2,"prompt":"4 + (−11) = ?","type":"numeric","answer":-7,"hint":"Adding a negative is taking away. 4 − 11.","explanation":"4 + (−11) = 4 − 11. From 4 jump 11 left: it crosses 0 (4 jumps), then 7 more left lands on −7."},
  {"id":"ops-add-erunt-10","skill":"ops.add","difficulty":2,"prompt":"−6 + (−2) = ?","type":"numeric","answer":-8,"hint":"Two negatives — add their sizes, keep the minus.","explanation":"−6 + (−2): both are negative, so add 6 + 2 = 8 and keep the minus → −8."},
  {"id":"ops-sub-erunt-01","skill":"ops.subtract","difficulty":2,"prompt":"5 − 8 = ?","type":"numeric","answer":-3,"hint":"From 5 jump 8 left — you cross 0.","explanation":"5 − 8: start at 5, count back 8. You pass 0 and land on −3. So 5 − 8 = −3."},
  {"id":"ops-sub-erunt-02","skill":"ops.subtract","difficulty":2,"prompt":"−2 − 4 = ?","type":"numeric","answer":-6,"hint":"From −2 jump 4 more to the left.","explanation":"−2 − 4: already negative, then jump 4 left. −2, −3, −4, −5, −6. So the answer is −6."},
  {"id":"ops-sub-erunt-03","skill":"ops.subtract","difficulty":2,"prompt":"7 − (−3) = ?","type":"numeric","answer":10,"hint":"Subtracting a negative is the same as adding.","explanation":"7 − (−3) = 7 + 3 = 10. Two minuses turn into a plus."},
  {"id":"ops-sub-erunt-04","skill":"ops.subtract","difficulty":2,"prompt":"−5 − (−2) = ?","type":"numeric","answer":-3,"hint":"Two minuses → plus. So −5 + 2.","explanation":"−5 − (−2) = −5 + 2 = −3. The double-minus flips to a plus, then you add 2 to −5."},
  {"id":"ops-sub-erunt-05","skill":"ops.subtract","difficulty":2,"prompt":"0 − (−7) = ?","type":"numeric","answer":7,"hint":"Two minuses → plus. 0 + 7.","explanation":"0 − (−7) = 0 + 7 = 7. Subtracting a negative is just adding."},
  {"id":"ops-sub-erunt-06","skill":"ops.subtract","difficulty":2,"prompt":"9 − 12 = ?","type":"numeric","answer":-3,"hint":"From 9 jump 12 left — you go past 0.","explanation":"9 − 12: start at 9, jump 12 left. 9 down to 0 is 9 jumps; 3 more left lands on −3."},
  {"id":"ops-sub-erunt-07","skill":"ops.subtract","difficulty":2,"prompt":"−8 − 0 = ?","type":"numeric","answer":-8,"hint":"Subtracting 0 changes nothing.","explanation":"Taking nothing away leaves the number unchanged. −8 − 0 = −8."},
  {"id":"ops-sub-erunt-08","skill":"ops.subtract","difficulty":2,"prompt":"4 − (−6) = ?","type":"numeric","answer":10,"hint":"Two minuses → plus. 4 + 6.","explanation":"4 − (−6) = 4 + 6 = 10. The double-minus flips to a plus."},
  {"id":"ops-sub-erunt-09","skill":"ops.subtract","difficulty":2,"prompt":"−1 − 9 = ?","type":"numeric","answer":-10,"hint":"From −1 jump 9 more to the left.","explanation":"−1 − 9: start at −1, jump 9 left. You land on −10."},
  {"id":"ops-sub-erunt-10","skill":"ops.subtract","difficulty":2,"prompt":"−7 − (−5) = ?","type":"numeric","answer":-2,"hint":"Two minuses → plus. −7 + 5.","explanation":"−7 − (−5) = −7 + 5 = −2. The double-minus flips, then from −7 jump 5 right to land on −2."}
```

(20 items added — preserving 6 existing addition entries + 6 existing subtraction entries + 6 multiplication + 6 division still in this same file = 44 total. Wait — the existing file already has 6 add + 6 sub + 6 mul + 6 div = 24. After append it's 24 + 20 = 44.)

- [ ] **Step 2: Append 10 ERUNT items to `multiplication_grade7.json`**

Same approach — open the file, swap the closing `]` for `,` and append:

```json
  {"id":"mul-erunt-01","skill":"ops.multiply","difficulty":2,"prompt":"4 × (−3) = ?","type":"numeric","answer":-12,"hint":"Positive × negative = negative.","explanation":"4 × (−3) is four jumps of (−3): −3, −6, −9, −12. A positive times a negative is negative."},
  {"id":"mul-erunt-02","skill":"ops.multiply","difficulty":2,"prompt":"(−5) × 2 = ?","type":"numeric","answer":-10,"hint":"Negative × positive = negative.","explanation":"(−5) × 2 = −10. Two groups of (−5) stack: −5 + (−5) = −10."},
  {"id":"mul-erunt-03","skill":"ops.multiply","difficulty":2,"prompt":"(−6) × (−4) = ?","type":"numeric","answer":24,"hint":"Two negatives → positive.","explanation":"(−6) × (−4) = 24. A negative times a negative is positive. Multiply the sizes: 6 × 4 = 24."},
  {"id":"mul-erunt-04","skill":"ops.multiply","difficulty":2,"prompt":"7 × (−2) = ?","type":"numeric","answer":-14,"hint":"Positive × negative = negative.","explanation":"7 × (−2) = −14. Seven jumps of −2: −2, −4, −6, −8, −10, −12, −14."},
  {"id":"mul-erunt-05","skill":"ops.multiply","difficulty":2,"prompt":"(−8) × 1 = ?","type":"numeric","answer":-8,"hint":"Multiplying by 1 keeps the number.","explanation":"Anything times 1 stays the same. (−8) × 1 = −8."},
  {"id":"mul-erunt-06","skill":"ops.multiply","difficulty":2,"prompt":"3 × 5 = ?","type":"numeric","answer":15,"hint":"Three groups of 5.","explanation":"3 × 5 = 15. Both positive, so the answer is positive."},
  {"id":"mul-erunt-07","skill":"ops.multiply","difficulty":2,"prompt":"(−9) × (−2) = ?","type":"numeric","answer":18,"hint":"Negative × negative = positive.","explanation":"(−9) × (−2) = 18. Two negatives → positive. Multiply sizes: 9 × 2 = 18."},
  {"id":"mul-erunt-08","skill":"ops.multiply","difficulty":2,"prompt":"0 × (−7) = ?","type":"numeric","answer":0,"hint":"Zero times anything is zero.","explanation":"Zero times anything (even a negative) is 0. 0 × (−7) = 0."},
  {"id":"mul-erunt-09","skill":"ops.multiply","difficulty":2,"prompt":"(−4) × 3 = ?","type":"numeric","answer":-12,"hint":"Negative × positive = negative.","explanation":"(−4) × 3 = −12. Three jumps of (−4) stack to −12."},
  {"id":"mul-erunt-10","skill":"ops.multiply","difficulty":2,"prompt":"2 × (−8) = ?","type":"numeric","answer":-16,"hint":"Positive × negative = negative.","explanation":"2 × (−8) = −16. Two groups of (−8): −8 + (−8) = −16."}
```

- [ ] **Step 3: Append 10 ERUNT items to `division_grade7.json`**

```json
  {"id":"div-erunt-01","skill":"ops.divide","difficulty":2,"prompt":"−12 ÷ 3 = ?","type":"numeric","answer":-4,"hint":"Negative ÷ positive = negative.","explanation":"(−12) ÷ 3 = −4. Split −12 into 3 equal groups: each gets −4."},
  {"id":"div-erunt-02","skill":"ops.divide","difficulty":2,"prompt":"20 ÷ (−4) = ?","type":"numeric","answer":-5,"hint":"Positive ÷ negative = negative.","explanation":"20 ÷ (−4) = −5. One positive and one negative make a negative quotient. Size: 20 ÷ 4 = 5."},
  {"id":"div-erunt-03","skill":"ops.divide","difficulty":2,"prompt":"−18 ÷ (−6) = ?","type":"numeric","answer":3,"hint":"Two negatives → positive.","explanation":"(−18) ÷ (−6) = 3. Two negatives in division give a positive answer. 18 ÷ 6 = 3."},
  {"id":"div-erunt-04","skill":"ops.divide","difficulty":2,"prompt":"16 ÷ 2 = ?","type":"numeric","answer":8,"hint":"Two times what is 16?","explanation":"16 ÷ 2 = 8 because 2 × 8 = 16."},
  {"id":"div-erunt-05","skill":"ops.divide","difficulty":2,"prompt":"−21 ÷ 7 = ?","type":"numeric","answer":-3,"hint":"Negative ÷ positive = negative.","explanation":"(−21) ÷ 7 = −3. 7 × 3 = 21, so 21 ÷ 7 = 3, and the sign flips because the inputs differ."},
  {"id":"div-erunt-06","skill":"ops.divide","difficulty":2,"prompt":"0 ÷ (−5) = ?","type":"numeric","answer":0,"hint":"Zero divided by anything (not zero) is zero.","explanation":"0 ÷ (−5) = 0. Sharing nothing into any number of groups still gives nothing per group."},
  {"id":"div-erunt-07","skill":"ops.divide","difficulty":2,"prompt":"−24 ÷ (−3) = ?","type":"numeric","answer":8,"hint":"Two negatives → positive.","explanation":"(−24) ÷ (−3) = 8. Two negatives cancel out, and 24 ÷ 3 = 8."},
  {"id":"div-erunt-08","skill":"ops.divide","difficulty":2,"prompt":"30 ÷ (−6) = ?","type":"numeric","answer":-5,"hint":"Positive ÷ negative = negative.","explanation":"30 ÷ (−6) = −5. The signs differ, so the answer is negative. 30 ÷ 6 = 5."},
  {"id":"div-erunt-09","skill":"ops.divide","difficulty":2,"prompt":"−14 ÷ 2 = ?","type":"numeric","answer":-7,"hint":"Negative ÷ positive = negative.","explanation":"(−14) ÷ 2 = −7. 14 ÷ 2 = 7 and the sign flips because inputs differ."},
  {"id":"div-erunt-10","skill":"ops.divide","difficulty":2,"prompt":"36 ÷ (−9) = ?","type":"numeric","answer":-4,"hint":"Positive ÷ negative = negative.","explanation":"36 ÷ (−9) = −4. 36 ÷ 9 = 4, and the signs differ so the answer is negative."}
```

- [ ] **Step 4: Update pool-length assertions in `test/core/content_loader_test.dart`**

Find the existing pool-length expectations. Change:
- basic_ops length 24 → 44
- multiplication length 20 → 30
- division length 20 → 30

- [ ] **Step 5: Run analyze + tests**

Run: `flutter analyze` then `flutter test`
Expected: clean + all 163 tests PASS (after the asserted lengths are updated).

- [ ] **Step 6: Commit**

```powershell
git add assets/content/problems/basic_ops_grade7.json assets/content/problems/multiplication_grade7.json assets/content/problems/division_grade7.json test/core/content_loader_test.dart
git commit -m @'
feat(content): append Kerah ERUNT integer pool (40 items)

Adds 20 add/subtract + 10 multiply + 10 divide signed-integer
problems from Kerah's E-RUNT list, all difficulty 2, with plain
conversational explanations matching the existing pool style.
Word problems and single-digit positives are untouched per spec.
'@
```

---

### Task 9: Rewrite `erunt_test.json` to 15-item deterministic shuffle

**Files:**
- Modify: `assets/content/problems/erunt_test.json`
- Modify: `test/core/content_loader_test.dart`

- [ ] **Step 1: Replace the erunt_test pool**

The test screen pulls from this pool by name `erunt_test`. Replace the whole file with 15 hand-picked items — 4 add, 4 subtract, 4 multiply, 3 divide — drawn from the ERUNT-erunt IDs added in Task 8 so test and game use the same equations:

```json
[
  {"id":"ops-add-erunt-01","skill":"ops.add","difficulty":2,"prompt":"−4 + 8 = ?","type":"numeric","answer":4,"hint":"Start at −4. Count up 8 steps.","explanation":"Start at −4 and jump 8 right. You land on 4."},
  {"id":"ops-sub-erunt-03","skill":"ops.subtract","difficulty":2,"prompt":"7 − (−3) = ?","type":"numeric","answer":10,"hint":"Subtracting a negative is the same as adding.","explanation":"7 − (−3) = 7 + 3 = 10."},
  {"id":"mul-erunt-03","skill":"ops.multiply","difficulty":2,"prompt":"(−6) × (−4) = ?","type":"numeric","answer":24,"hint":"Two negatives → positive.","explanation":"(−6) × (−4) = 24. Multiply sizes: 6 × 4 = 24, then flip sign."},
  {"id":"div-erunt-02","skill":"ops.divide","difficulty":2,"prompt":"20 ÷ (−4) = ?","type":"numeric","answer":-5,"hint":"Positive ÷ negative = negative.","explanation":"20 ÷ (−4) = −5."},
  {"id":"ops-add-erunt-04","skill":"ops.add","difficulty":2,"prompt":"−3 + (−4) = ?","type":"numeric","answer":-7,"hint":"Two debts add up.","explanation":"−3 + (−4) = −7."},
  {"id":"ops-sub-erunt-06","skill":"ops.subtract","difficulty":2,"prompt":"9 − 12 = ?","type":"numeric","answer":-3,"hint":"From 9 jump 12 left.","explanation":"9 − 12 = −3."},
  {"id":"mul-erunt-04","skill":"ops.multiply","difficulty":2,"prompt":"7 × (−2) = ?","type":"numeric","answer":-14,"hint":"Positive × negative = negative.","explanation":"7 × (−2) = −14."},
  {"id":"div-erunt-07","skill":"ops.divide","difficulty":2,"prompt":"−24 ÷ (−3) = ?","type":"numeric","answer":8,"hint":"Two negatives → positive.","explanation":"(−24) ÷ (−3) = 8."},
  {"id":"ops-add-erunt-08","skill":"ops.add","difficulty":2,"prompt":"−5 + 12 = ?","type":"numeric","answer":7,"hint":"From −5 jump 12 right.","explanation":"−5 + 12 = 7."},
  {"id":"ops-sub-erunt-10","skill":"ops.subtract","difficulty":2,"prompt":"−7 − (−5) = ?","type":"numeric","answer":-2,"hint":"Two minuses → plus.","explanation":"−7 − (−5) = −7 + 5 = −2."},
  {"id":"mul-erunt-08","skill":"ops.multiply","difficulty":2,"prompt":"0 × (−7) = ?","type":"numeric","answer":0,"hint":"Zero × anything = 0.","explanation":"0 × (−7) = 0."},
  {"id":"div-erunt-10","skill":"ops.divide","difficulty":2,"prompt":"36 ÷ (−9) = ?","type":"numeric","answer":-4,"hint":"Positive ÷ negative = negative.","explanation":"36 ÷ (−9) = −4."},
  {"id":"ops-add-erunt-09","skill":"ops.add","difficulty":2,"prompt":"4 + (−11) = ?","type":"numeric","answer":-7,"hint":"Adding a negative is taking away.","explanation":"4 + (−11) = 4 − 11 = −7."},
  {"id":"ops-sub-erunt-08","skill":"ops.subtract","difficulty":2,"prompt":"4 − (−6) = ?","type":"numeric","answer":10,"hint":"Two minuses → plus.","explanation":"4 − (−6) = 4 + 6 = 10."},
  {"id":"mul-erunt-07","skill":"ops.multiply","difficulty":2,"prompt":"(−9) × (−2) = ?","type":"numeric","answer":18,"hint":"Negative × negative = positive.","explanation":"(−9) × (−2) = 18."}
]
```

- [ ] **Step 2: Update `test/core/content_loader_test.dart` to assert erunt_test length = 15**

If the test already asserts this, leave it. If not, add the assertion.

- [ ] **Step 3: Run tests**

Run: `flutter test test/core/content_loader_test.dart -r expanded`
Expected: PASS.

- [ ] **Step 4: Commit**

```powershell
git add assets/content/problems/erunt_test.json test/core/content_loader_test.dart
git commit -m @'
feat(content): rewrite erunt_test to 15 items from Kerah's E-RUNT set

Pre/post test now uses the same equations the game serves at the
medium difficulty, with a deterministic order so pre and post
serve identically. The game picker still shuffles in-run.
'@
```

---

### Task 10: Picker filters — `skillFilter`, `idPrefix`, `difficultyBand`

**Files:**
- Modify: `lib/core/game/problem_engine.dart`
- Modify: `test/core/game/problem_engine_test.dart`

**Interfaces:**
- Produces:
  - New signature: `Problem? pickNextProblem({required List<Problem> pool, required List<String> recentIds, int? preferredDifficulty, List<String>? skillFilter, String? idPrefix, (int, int)? difficultyBand})`
  - Behaviour: filters apply *before* the existing recent-id + difficulty walk. When no filter values are passed, behaviour is identical to today.

- [ ] **Step 1: Read `lib/core/game/problem_engine.dart`**

- [ ] **Step 2: Add the new parameters + filter at the head of `pickNextProblem`**

Add filter parameters and an in-function filter pass at the top:

```dart
Problem? pickNextProblem({
  required List<Problem> pool,
  required List<String> recentIds,
  int? preferredDifficulty,
  List<String>? skillFilter,
  String? idPrefix,
  (int, int)? difficultyBand,
}) {
  Iterable<Problem> candidates = pool;
  if (skillFilter != null && skillFilter.isNotEmpty) {
    candidates = candidates.where((p) => skillFilter.contains(p.skill.tag));
  }
  if (idPrefix != null && idPrefix.isNotEmpty) {
    candidates = candidates.where((p) => p.id.startsWith(idPrefix));
  }
  if (difficultyBand != null) {
    final (lo, hi) = difficultyBand;
    candidates = candidates.where(
      (p) => p.difficulty >= lo && p.difficulty <= hi,
    );
  }
  final filtered = candidates.toList(growable: false);
  if (filtered.isEmpty) return null;

  // existing body operates on `filtered` instead of `pool`
  // ...
}
```

Walk through the rest of the function and replace every reference to `pool` with `filtered`. The recent-id deduper, difficulty walk, and uniform-fallback all continue to work without further changes.

- [ ] **Step 3: Add filter tests in `test/core/game/problem_engine_test.dart`**

Append a `group('filters', () { … })` with these cases:

```dart
group('pickNextProblem filters', () {
  final pool = <Problem>[
    Problem(id: 'a-1', skill: SkillTag.opsAdd, difficulty: 1,
        prompt: '', type: 'numeric', answer: 0, explanation: ''),
    Problem(id: 'a-2', skill: SkillTag.opsAdd, difficulty: 2,
        prompt: '', type: 'numeric', answer: 0, explanation: ''),
    Problem(id: 's-erunt-1', skill: SkillTag.opsSubtract, difficulty: 2,
        prompt: '', type: 'numeric', answer: 0, explanation: ''),
    Problem(id: 'm-3', skill: SkillTag.opsMultiply, difficulty: 3,
        prompt: '', type: 'numeric', answer: 0, explanation: ''),
  ];

  test('skillFilter restricts to listed tags', () {
    final picks = <String>{};
    for (var i = 0; i < 30; i++) {
      final p = pickNextProblem(
        pool: pool,
        recentIds: const <String>[],
        skillFilter: const ['ops.add'],
      );
      if (p != null) picks.add(p.id);
    }
    expect(picks.every((id) => id.startsWith('a-')), isTrue);
  });

  test('idPrefix narrows by id prefix', () {
    final p = pickNextProblem(
      pool: pool,
      recentIds: const <String>[],
      idPrefix: 's-erunt',
    );
    expect(p?.id, 's-erunt-1');
  });

  test('difficultyBand keeps within range', () {
    final picks = <int>{};
    for (var i = 0; i < 30; i++) {
      final p = pickNextProblem(
        pool: pool,
        recentIds: const <String>[],
        difficultyBand: const (1, 2),
      );
      if (p != null) picks.add(p.difficulty);
    }
    expect(picks.every((d) => d >= 1 && d <= 2), isTrue);
  });

  test('no filters → behaves as before', () {
    final p = pickNextProblem(pool: pool, recentIds: const <String>[]);
    expect(p, isNotNull);
  });
});
```

- [ ] **Step 4: Run analyze + tests**

Run: `flutter analyze && flutter test`
Expected: clean + PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/core/game/problem_engine.dart test/core/game/problem_engine_test.dart
git commit -m @'
feat(engine): add skillFilter / idPrefix / difficultyBand picker filters

Optional knobs let levels scope to (skills × id prefix × difficulty
band) while preserving the recent-id deduper and difficulty walk.
Default behaviour unchanged when no filters are supplied.
'@
```

---

### Task 11: Level model gains filter fields + six new level JSONs

**Files:**
- Modify: `lib/core/types/level.dart`
- Modify: `lib/core/content/content_loader.dart` (registers new IDs if there's a static list — verify on read)
- Create: `assets/content/levels/level_11.json` ... `level_23.json`

**Interfaces:**
- Produces:
  - `Level` gains nullable fields: `List<String>? skillFilter`, `int? difficultyMin`, `int? difficultyMax`, `String? idPrefix`, `String? groupId`.
  - `fromJson` reads them when present; `toJson` writes them when non-null.

- [ ] **Step 1: Read `lib/core/types/level.dart`**

- [ ] **Step 2: Add the fields + json plumbing**

Add nullable fields to the `Level` class. Example fragment for `fromJson` additions:

```dart
skillFilter: (json['skillFilter'] as List?)?.cast<String>(),
difficultyMin: json['difficultyMin'] as int?,
difficultyMax: json['difficultyMax'] as int?,
idPrefix: json['idPrefix'] as String?,
groupId: json['groupId'] as String?,
```

In `toJson`:

```dart
if (skillFilter != null) 'skillFilter': skillFilter,
if (difficultyMin != null) 'difficultyMin': difficultyMin,
if (difficultyMax != null) 'difficultyMax': difficultyMax,
if (idPrefix != null) 'idPrefix': idPrefix,
if (groupId != null) 'groupId': groupId,
```

- [ ] **Step 3: Update `ContentLoader` if it lists known level IDs**

Read `lib/core/content/content_loader.dart`. If level IDs are enumerated, add `11, 12, 13, 21, 22, 23`.

- [ ] **Step 4: Create `assets/content/levels/level_11.json`**

```json
{
  "id": 11,
  "name": "Sunny Steps",
  "topic": "add_subtract_easy",
  "glyph": "+",
  "problemPool": "basic_ops_grade7",
  "groupId": "as",
  "skillFilter": ["ops.add", "ops.subtract"],
  "difficultyMin": 1,
  "difficultyMax": 1,
  "canvas": { "width": 800, "height": 700 },
  "rooms": [
    {"id":"r1","x":110,"y":590,"isStart":true,"exits":["r2"],"correctExit":"r2","altExit":{"dx":0,"dy":-190},"decoy":{"dx":0,"dy":80}},
    {"id":"r2","x":310,"y":590,"exits":["r3"],"correctExit":"r3","altExit":{"dx":180,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r3","x":310,"y":380,"exits":["r4"],"correctExit":"r4","altExit":{"dx":-170,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r4","x":530,"y":380,"exits":["r5"],"correctExit":"r5","altExit":{"dx":170,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r5","x":530,"y":160,"exits":["r6"],"correctExit":"r6","altExit":{"dx":-180,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r6","x":720,"y":160,"isExit":true,"exits":[]}
  ]
}
```

- [ ] **Step 5: Create `assets/content/levels/level_12.json`**

Same shape as level_11, but `"name": "River Rapids"`, `"id": 12`, `"topic": "add_subtract_medium"`, `"idPrefix": "ops-add-erunt"` removed (we want both add + subtract integer items), and add `"difficultyMin": 2, "difficultyMax": 2`. Use the same room layout for now.

```json
{
  "id": 12,
  "name": "River Rapids",
  "topic": "add_subtract_medium",
  "glyph": "±",
  "problemPool": "basic_ops_grade7",
  "groupId": "as",
  "skillFilter": ["ops.add", "ops.subtract"],
  "difficultyMin": 2,
  "difficultyMax": 2,
  "idPrefix": "ops-",
  "canvas": { "width": 800, "height": 700 },
  "rooms": [
    {"id":"r1","x":110,"y":590,"isStart":true,"exits":["r2"],"correctExit":"r2","altExit":{"dx":0,"dy":-190},"decoy":{"dx":0,"dy":80}},
    {"id":"r2","x":310,"y":590,"exits":["r3"],"correctExit":"r3","altExit":{"dx":180,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r3","x":310,"y":380,"exits":["r4"],"correctExit":"r4","altExit":{"dx":-170,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r4","x":530,"y":380,"exits":["r5"],"correctExit":"r5","altExit":{"dx":170,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r5","x":530,"y":160,"exits":["r6"],"correctExit":"r6","altExit":{"dx":-180,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r6","x":720,"y":160,"isExit":true,"exits":[]}
  ]
}
```

- [ ] **Step 6: Create `assets/content/levels/level_13.json`**

```json
{
  "id": 13,
  "name": "Cloud Climb",
  "topic": "add_subtract_hard",
  "glyph": "+",
  "problemPool": "basic_ops_grade7",
  "groupId": "as",
  "skillFilter": ["ops.add", "ops.subtract"],
  "difficultyMin": 3,
  "difficultyMax": 3,
  "canvas": { "width": 800, "height": 700 },
  "rooms": [
    {"id":"r1","x":110,"y":590,"isStart":true,"exits":["r2"],"correctExit":"r2","altExit":{"dx":0,"dy":-190},"decoy":{"dx":0,"dy":80}},
    {"id":"r2","x":310,"y":590,"exits":["r3"],"correctExit":"r3","altExit":{"dx":180,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r3","x":310,"y":380,"exits":["r4"],"correctExit":"r4","altExit":{"dx":-170,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r4","x":530,"y":380,"exits":["r5"],"correctExit":"r5","altExit":{"dx":170,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r5","x":530,"y":160,"exits":["r6"],"correctExit":"r6","altExit":{"dx":-180,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r6","x":720,"y":160,"isExit":true,"exits":[]}
  ]
}
```

- [ ] **Step 7: Create `assets/content/levels/level_21.json`**

```json
{
  "id": 21,
  "name": "Forest Trail",
  "topic": "multiply_divide_easy",
  "glyph": "×",
  "problemPool": "multiplication_grade7",
  "groupId": "md",
  "skillFilter": ["ops.multiply", "ops.divide"],
  "difficultyMin": 1,
  "difficultyMax": 1,
  "canvas": { "width": 800, "height": 700 },
  "rooms": [
    {"id":"r1","x":110,"y":120,"isStart":true,"exits":["r2"],"correctExit":"r2","altExit":{"dx":0,"dy":180},"decoy":{"dx":0,"dy":-90}},
    {"id":"r2","x":380,"y":120,"exits":["r3"],"correctExit":"r3","altExit":{"dx":170,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r3","x":380,"y":330,"exits":["r4"],"correctExit":"r4","altExit":{"dx":170,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r4","x":160,"y":330,"exits":["r5"],"correctExit":"r5","altExit":{"dx":-100,"dy":0},"decoy":{"dx":150,"dy":0}},
    {"id":"r5","x":160,"y":540,"exits":["r6"],"correctExit":"r6","altExit":{"dx":0,"dy":130},"decoy":{"dx":0,"dy":-90}},
    {"id":"r6","x":680,"y":540,"isExit":true,"exits":[]}
  ]
}
```

- [ ] **Step 8: Create `assets/content/levels/level_22.json`**

```json
{
  "id": 22,
  "name": "Cave Crystals",
  "topic": "multiply_divide_medium",
  "glyph": "÷",
  "problemPool": "multiplication_grade7",
  "groupId": "md",
  "skillFilter": ["ops.multiply", "ops.divide"],
  "difficultyMin": 2,
  "difficultyMax": 2,
  "idPrefix": "mul-erunt",
  "canvas": { "width": 800, "height": 700 },
  "rooms": [
    {"id":"r1","x":110,"y":120,"isStart":true,"exits":["r2"],"correctExit":"r2","altExit":{"dx":0,"dy":180},"decoy":{"dx":0,"dy":-90}},
    {"id":"r2","x":380,"y":120,"exits":["r3"],"correctExit":"r3","altExit":{"dx":170,"dy":0},"decoy":{"dx":-150,"dy":0}},
    {"id":"r3","x":380,"y":330,"exits":["r4"],"correctExit":"r4","altExit":{"dx":170,"dy":0},"decoy":{"dx":0,"dy":150}},
    {"id":"r4","x":160,"y":330,"exits":["r5"],"correctExit":"r5","altExit":{"dx":-100,"dy":0},"decoy":{"dx":150,"dy":0}},
    {"id":"r5","x":160,"y":540,"exits":["r6"],"correctExit":"r6","altExit":{"dx":0,"dy":130},"decoy":{"dx":0,"dy":-90}},
    {"id":"r6","x":680,"y":540,"isExit":true,"exits":[]}
  ]
}
```

(NOTE: `idPrefix: "mul-erunt"` restricts to multiplication integer items only — division integer items won't be picked. We'll relax this in a follow-up if the team wants mixed mul/div at this tier; for now keeping it focused so the level reads as "Cave Crystals — multiply integers".)

- [ ] **Step 9: Create `assets/content/levels/level_23.json`**

```json
{
  "id": 23,
  "name": "Mountain Peak",
  "topic": "multiply_divide_hard",
  "glyph": "÷",
  "problemPool": "division_grade7",
  "groupId": "md",
  "skillFilter": ["ops.multiply", "ops.divide"],
  "difficultyMin": 3,
  "difficultyMax": 3,
  "canvas": { "width": 800, "height": 700 },
  "rooms": [
    {"id":"r1","x":110,"y":110,"isStart":true,"exits":["r2"],"correctExit":"r2","altExit":{"dx":0,"dy":170},"decoy":{"dx":0,"dy":-80}},
    {"id":"r2","x":700,"y":110,"exits":["r3"],"correctExit":"r3","altExit":{"dx":0,"dy":-80},"decoy":{"dx":-150,"dy":0}},
    {"id":"r3","x":700,"y":330,"exits":["r4"],"correctExit":"r4","altExit":{"dx":0,"dy":130},"decoy":{"dx":-100,"dy":-80}},
    {"id":"r4","x":220,"y":330,"exits":["r5"],"correctExit":"r5","altExit":{"dx":-110,"dy":0},"decoy":{"dx":150,"dy":0}},
    {"id":"r5","x":220,"y":560,"exits":["r6"],"correctExit":"r6","altExit":{"dx":0,"dy":110},"decoy":{"dx":0,"dy":-90}},
    {"id":"r6","x":700,"y":560,"isExit":true,"exits":[]}
  ]
}
```

- [ ] **Step 10: Run analyze + tests**

Run: `flutter analyze && flutter test`
Expected: clean + PASS (existing legacy level tests still work; new levels load via `ContentLoader`).

- [ ] **Step 11: Commit**

```powershell
git add lib/core/types/level.dart lib/core/content/content_loader.dart assets/content/levels/level_11.json assets/content/levels/level_12.json assets/content/levels/level_13.json assets/content/levels/level_21.json assets/content/levels/level_22.json assets/content/levels/level_23.json
git commit -m @'
feat(content): six new group/difficulty levels + filter fields

Level model gains nullable skillFilter / difficultyMin / difficultyMax /
idPrefix / groupId. Six levels:
  Add & Subtract: Sunny Steps (11), River Rapids (12), Cloud Climb (13)
  Multiply & Divide: Forest Trail (21), Cave Crystals (22), Mountain Peak (23)
Each scopes its picker to its operation pair and difficulty tier.
'@
```

---

### Task 12: Push-back gameplay rewrite + insight overlay

**Files:**
- Modify: `lib/features/play/play_screen.dart`
- Create: `lib/features/play/insight_overlay.dart`
- Modify: `lib/features/play/maze_painter.dart` (drop the player marker draw call)
- Modify: `lib/features/play/maze_view.dart` (overlay `NumiMascot` at logical→widget position)
- Modify: `lib/state/session_provider.dart` (no API change expected — see Step 1)

**Interfaces:**
- Produces:
  - `class InsightOverlay extends StatelessWidget { const InsightOverlay({super.key, required this.problem, required this.wrongAnswer, required this.onDismiss}); }`
  - `_PlayScreenState._submit` no longer toggles `_gameOver`; on wrong it triggers push-back + insight then re-opens popup.
  - `MazeView` exposes the player position transform via a `widgetForCanvas` static helper or a `Stack` overlay so the test can position Numi.

- [ ] **Step 1: Verify `session_provider.dart` doesn't need API changes**

Re-read `lib/state/session_provider.dart`. `recordWrong()` is already a no-op for game-over; we just keep calling it. No edits needed.

- [ ] **Step 2: Create `lib/features/play/insight_overlay.dart`**

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';

/// Shown briefly after a wrong answer. Reveals the explanation but does
/// NOT end the run — dismissing returns the player to the same popup
/// with a blank answer field.
class InsightOverlay extends StatelessWidget {
  const InsightOverlay({
    super.key,
    required this.problem,
    required this.wrongAnswer,
    required this.onDismiss,
  });

  final Problem problem;
  final String wrongAnswer;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvas.withValues(alpha: 0.85),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: CodexCard(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              "LET'S LOOK AT IT",
              style: AppText.monoLabel.copyWith(color: AppColors.coral),
            ),
            const SizedBox(height: 6),
            Text(
              'Almost!',
              style: AppText.headlineSmall.copyWith(color: AppColors.textOnPaper),
            ),
            const SizedBox(height: 12),
            Math.tex(
              problem.prompt,
              textStyle: AppText.numeral.copyWith(
                fontSize: 22,
                color: AppColors.textOnPaper,
              ),
              mathStyle: MathStyle.display,
            ),
            if (wrongAnswer.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'You said: $wrongAnswer',
                style: AppText.body.copyWith(color: AppColors.textOnPaperDim),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              problem.explanation,
              style: AppText.body.copyWith(color: AppColors.textOnPaper),
            ),
            const SizedBox(height: 18),
            Center(
              child: BrassButton(
                label: 'Try Again',
                onPressed: onDismiss,
              ),
            ),
          ],
        ),
      )
          .animate()
          .fadeIn(duration: 220.ms)
          .scale(
            begin: const Offset(0.92, 0.92),
            end: const Offset(1, 1),
            duration: 260.ms,
            curve: Curves.easeOutCubic,
          ),
    );
  }
}
```

- [ ] **Step 3: Rewrite `_submit` in `play_screen.dart` for push-back**

In `lib/features/play/play_screen.dart`:

a. Add state fields near the existing flags:

```dart
  /// True while the post-wrong push-back / insight overlay is playing.
  bool _showInsight = false;
  Problem? _insightProblem;
  String _insightWrongAnswer = '';
  _DoorKind? _wrongDoor;
```

b. Replace the wrong-answer branch in `_submit` with:

```dart
    if (!correct) {
      ref.read(sessionProvider.notifier).recordWrong();
      ref.read(playerProvider.notifier).addEcho(
            Echo(
              problemId: problem.id,
              attemptedAt: now,
              wrongAnswer: answer.trim(),
            ),
          );
      _shake.shake();
      setState(() {
        _wrongDoor = door;
        _insightProblem = problem;
        _insightWrongAnswer = answer.trim();
        _showInsight = true;
      });
      return;
    }
```

c. Add an `_onInsightDismiss` method:

```dart
  void _onInsightDismiss() {
    setState(() {
      _showInsight = false;
      _insightProblem = null;
      _insightWrongAnswer = '';
      // Re-open the same popup so the player retries the same equation.
      _openDoor = _wrongDoor;
      _wrongDoor = null;
    });
  }
```

d. In `build`, replace the `if (_gameOver && _wrongProblem != null …)` overlay block with:

```dart
          if (_showInsight && _insightProblem != null)
            Positioned.fill(
              child: InsightOverlay(
                problem: _insightProblem!,
                wrongAnswer: _insightWrongAnswer,
                onDismiss: _onInsightDismiss,
              ),
            ),
```

e. Update `_canPickCorridor` to also gate while insight is open:

```dart
  bool get _canPickCorridor {
    if (_committedDoor != null) return false;
    if (_openDoor != null) return false;
    if (_showInsight) return false;
    if (_showLevelIntro || _showComplete) return false;
    return true;
  }
```

f. Delete the `_gameOver`, `_wrongProblem`, `_wrongAnswer` fields and `_retry()` related game-over plumbing. The `recordWrong` notifier call stays — stats still count wrong attempts.

g. Add the `InsightOverlay` import.

- [ ] **Step 4: Drop player marker draw from `maze_painter.dart`**

Find the section of `MazePainter` that draws the diamond / character at the player position. Delete that block, leaving the corridors / checkpoint seals / exit star intact.

- [ ] **Step 5: Overlay `NumiMascot` in `maze_view.dart`**

Wrap the existing `CustomPaint(painter: MazePainter(...))` in a `Stack`. After the painter, add:

```dart
Positioned(
  // Convert canvas-space `playerPos` to widget pixels with the same
  // camera + BoxFit transform the painter uses.
  left: _playerWidgetX,
  top: _playerWidgetY,
  child: IgnorePointer(
    child: SizedBox(
      width: _playerWidgetSize,
      height: _playerWidgetSize,
      child: NumiMascot(
        size: _playerWidgetSize,
        mood: _moodForPhase(),
        facingRight: _facingRight,
        walking: _walking,
      ),
    ),
  ),
),
```

`_playerWidgetX/Y/_playerWidgetSize/_facingRight/_walking` are computed in the new helper methods (mirror the same camera-zoom + BoxFit logic from the painter). `_moodForPhase()` returns `walking` while the auto-walk controller is running, `wrong` briefly when `_wrongDoor != null` and `_showInsight`, otherwise `happy`.

- [ ] **Step 6: Wire push-back animation**

Add an `AnimationController _pushBackCtrl` with duration 600ms. In the wrong-answer branch of `_submit`, before setting `_showInsight`:

```dart
_pushBackCtrl.forward(from: 0).then((_) {
  if (!mounted) return;
  setState(() {
    // Snap Numi back to room centre.
    final room = _currentRoom;
    if (room != null) _numiPos = Offset(room.x, room.y);
  });
});
```

`_pushBackCtrl` interpolates a brief squash + reverse offset so the on-screen Numi reads as "bonked" before the insight overlay fades in.

- [ ] **Step 7: Add new tests in `test/features/play/insight_overlay_test.dart`**

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/features/play/insight_overlay.dart';

void main() {
  testWidgets('InsightOverlay shows prompt and explanation', (tester) async {
    final problem = Problem(
      id: 'test-1',
      skill: SkillTag.opsAdd,
      difficulty: 1,
      prompt: '1+1',
      type: 'numeric',
      answer: 2,
      explanation: 'One plus one is two.',
    );
    await tester.pumpWidget(WidgetsApp(
      color: const Color(0xFFFFFFFF),
      builder: (context, child) => InsightOverlay(
        problem: problem,
        wrongAnswer: '3',
        onDismiss: () {},
      ),
    ));
    expect(find.textContaining('You said: 3'), findsOneWidget);
    expect(find.text('One plus one is two.'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
  });
}
```

- [ ] **Step 8: Run analyze + tests**

Run: `flutter analyze && flutter test`
Expected: clean + PASS.

- [ ] **Step 9: Commit**

```powershell
git add lib/features/play/play_screen.dart lib/features/play/insight_overlay.dart lib/features/play/maze_painter.dart lib/features/play/maze_view.dart test/features/play/insight_overlay_test.dart
git commit -m @'
feat(play): push-back-on-wrong + insight overlay (no sudden death)

A wrong answer now shakes Numi back to the room centre, fires
InsightOverlay with the explanation, and on dismiss re-opens the
same popup with a blank field. The same problem id is bound to the
door until answered correctly. recordWrong still logs for the CSV.
'@
```

---

### Task 13: Pause button + pause overlay (with music/sfx toggles)

**Files:**
- Create: `lib/features/play/pause_button.dart`
- Create: `lib/features/play/pause_overlay.dart`
- Modify: `lib/features/play/play_screen.dart` (mount the button + overlay)
- Modify: `lib/state/player_provider.dart` (persist `audioMusic`, `audioSfx`)
- Test: `test/features/play/pause_test.dart`

**Interfaces:**
- Produces:
  - `class PauseButton extends StatelessWidget { const PauseButton({super.key, required this.onTap}); }`
  - `class PauseOverlay extends ConsumerWidget { const PauseOverlay({super.key, required this.onResume, required this.onRestart, required this.onExit}); }`

- [ ] **Step 1: Create `lib/features/play/pause_button.dart`**

```dart
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

class PauseButton extends StatelessWidget {
  const PauseButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Pause',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.paper,
            border: Border.all(color: AppColors.canvasLine, width: 3),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: AppColors.canvasLine,
                offset: Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const _Bars(),
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars();
  @override
  Widget build(BuildContext context) {
    Widget bar() => Container(
          width: 6,
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.canvasLine,
            borderRadius: BorderRadius.circular(3),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[bar(), const SizedBox(width: 6), bar()],
    );
  }
}
```

- [ ] **Step 2: Add audio fields to `PlayerState` + Notifier**

Read `lib/state/player_provider.dart`. Add `bool audioMusic`, `bool audioSfx`, `List<String> groupsLessonsWatched` to `PlayerState`. In the notifier add:

```dart
void setAudioMusic(bool on) {
  state = state.copyWith(audioMusic: on);
  _persist();
}
void setAudioSfx(bool on) {
  state = state.copyWith(audioSfx: on);
  _persist();
}
void markGroupLessonWatched(String groupId) {
  if (state.groupsLessonsWatched.contains(groupId)) return;
  state = state.copyWith(
    groupsLessonsWatched: [...state.groupsLessonsWatched, groupId],
  );
  _persist();
}
```

`_persist()` is the existing JSON-to-Hive write helper. Update `fromJson`/`toJson` to read/write the new fields, defaulting to `true / true / []` when absent.

- [ ] **Step 3: Create `lib/features/play/pause_overlay.dart`**

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_service.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/audio_provider.dart';
import '../../state/player_provider.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';

class PauseOverlay extends ConsumerWidget {
  const PauseOverlay({
    super.key,
    required this.onResume,
    required this.onRestart,
    required this.onExit,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final music = ref.watch(playerProvider.select((p) => p.audioMusic));
    final sfx = ref.watch(playerProvider.select((p) => p.audioSfx));
    final audio = ref.read(audioServiceProvider);

    return Container(
      color: AppColors.canvas.withValues(alpha: 0.85),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: CodexCard(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('PAUSED', style: AppText.monoLabel.copyWith(color: AppColors.coral)),
            const SizedBox(height: 8),
            Text('Take a breath.', style: AppText.headlineSmall),
            const SizedBox(height: 18),
            BrassButton(label: 'Resume', onPressed: onResume),
            const SizedBox(height: 10),
            BrassButton(label: 'Restart Level', onPressed: onRestart),
            const SizedBox(height: 10),
            BrassButton(label: 'Exit to Levels', onPressed: onExit),
            const SizedBox(height: 18),
            _ToggleRow(
              label: 'Music',
              value: music,
              onChanged: (on) {
                ref.read(playerProvider.notifier).setAudioMusic(on);
                audio.setMusicEnabled(on);
              },
            ),
            const SizedBox(height: 6),
            _ToggleRow(
              label: 'Sounds',
              value: sfx,
              onChanged: (on) {
                ref.read(playerProvider.notifier).setAudioSfx(on);
                audio.setSfxEnabled(on);
              },
            ),
          ],
        ),
      )
          .animate()
          .fadeIn(duration: 220.ms)
          .scale(
            begin: const Offset(0.95, 0.95),
            end: const Offset(1, 1),
            duration: 240.ms,
            curve: Curves.easeOutCubic,
          ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: AppText.body.copyWith(color: AppColors.textOnPaper),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: value ? AppColors.success : AppColors.canvasMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.canvasLine, width: 2),
            ),
            child: Text(
              value ? 'ON' : 'OFF',
              style: AppText.monoLabel.copyWith(
                color: AppColors.textOnPaper,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Mount pause button + overlay in `play_screen.dart`**

Add `bool _paused = false;` to `_PlayScreenState`. In the `build` method add a `Positioned(top: 12, left: 12, child: PauseButton(onTap: () => setState(() => _paused = true)))` inside the `Stack`. Add the overlay near the existing modal overlays:

```dart
if (_paused)
  Positioned.fill(
    child: PauseOverlay(
      onResume: () => setState(() => _paused = false),
      onRestart: () {
        setState(() => _paused = false);
        _retryLevel();
      },
      onExit: () => context.go('/codex'),
    ),
  ),
```

Where `_retryLevel()` does the old retry logic (reset to checkpoint 1 of *this* level).

Also gate `_canPickCorridor` on `_paused == false`.

- [ ] **Step 5: Tests — `test/features/play/pause_test.dart`**

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/features/play/pause_button.dart';

void main() {
  testWidgets('PauseButton fires onTap', (tester) async {
    var fired = false;
    await tester.pumpWidget(
      ProviderScope(
        child: WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, child) => Center(
            child: PauseButton(onTap: () => fired = true),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(PauseButton));
    expect(fired, isTrue);
  });
}
```

- [ ] **Step 6: Run analyze + tests**

Run: `flutter analyze && flutter test`
Expected: clean + PASS.

- [ ] **Step 7: Commit**

```powershell
git add lib/features/play/pause_button.dart lib/features/play/pause_overlay.dart lib/features/play/play_screen.dart lib/state/player_provider.dart test/features/play/pause_test.dart
git commit -m @'
feat(play): pause button + pause overlay with audio toggles

Adds a 56dp round pause control to the play screen, a paused
overlay with Resume / Restart Level / Exit to Levels, and
inline Music / Sounds toggles wired to the persisted player
state and the AudioService.
'@
```

---

### Task 14: Adopt CartoonBackdrop + audio bootstrap

**Files:**
- Modify: `lib/features/play/play_screen.dart` (swap backdrop, music play/duck)
- Modify: `lib/features/home/home_screen.dart` (swap backdrop)
- Modify: `lib/features/codex/codex_hub_stub.dart` (swap backdrop)
- Modify: `lib/features/lesson/lesson_screen.dart` (swap backdrop)
- Modify: `lib/main.dart` (kick AudioService.init + load persisted toggles)
- Delete: `lib/features/play/game_over_overlay.dart` (no longer referenced)

- [ ] **Step 1: Swap the four screens' backgrounds**

In each of `play_screen.dart`, `home_screen.dart`, `codex_hub_stub.dart`, `lesson_screen.dart`, replace the `Positioned.fill(child: PaperTexture())` with:

```dart
const Positioned.fill(child: CartoonBackdrop()),
```

Import `CartoonBackdrop` from `lib/ui/painters/cartoon_backdrop.dart`. `PaperTexture` import stays (Profile / About / Test screens still use it).

- [ ] **Step 2: Kick off AudioService in `main.dart`**

In `lib/main.dart` after `Hive.openBox<String>('player')` add:

```dart
await AudioService.instance.init();
final player = jsonDecode(box.get('state') ?? '{}') as Map<String, dynamic>;
await AudioService.instance.setMusicEnabled(player['audioMusic'] as bool? ?? true);
await AudioService.instance.setSfxEnabled(player['audioSfx'] as bool? ?? true);
```

Import `AudioService` from `lib/core/audio/audio_service.dart`.

- [ ] **Step 3: Play music on enter, stop on exit, duck on popup, in `play_screen.dart`**

In `initState`:

```dart
WidgetsBinding.instance.addPostFrameCallback((_) {
  ref.read(audioServiceProvider).playMusic(MusicTrack.play);
});
```

In `dispose`:

```dart
ref.read(audioServiceProvider).playMusic(MusicTrack.lobby);
```

Wrap the popup opening with a duck call:

```dart
ref.read(audioServiceProvider).duck(const Duration(milliseconds: 1200), level: 0.25);
```

(Fire the duck on correct/wrong stings too: 200ms level 0 for wrong, 200ms level 0.4 for correct.)

- [ ] **Step 4: Delete the now-unused game_over_overlay.dart**

After confirming no references remain:

```powershell
git rm lib/features/play/game_over_overlay.dart
```

Run `flutter analyze` to confirm clean.

- [ ] **Step 5: Run tests**

Run: `flutter test`
Expected: PASS.

- [ ] **Step 6: Commit**

```powershell
git add lib/features/play/play_screen.dart lib/features/home/home_screen.dart lib/features/codex/codex_hub_stub.dart lib/features/lesson/lesson_screen.dart lib/main.dart
git commit -m @'
feat(visuals): adopt CartoonBackdrop on marquee screens + audio bootstrap

Play / Home / Codex / Lesson now sit on the sky+sun+hills cartoon
backdrop. main.dart kicks AudioService.init and applies persisted
music/sfx toggles. Play screen swaps the lobby loop for the play
loop on enter and ducks during popups. game_over_overlay.dart is
deleted — push-back replaces sudden death.
'@
```

---

### Task 15: Lesson videos keyed by group + back-compat

**Files:**
- Modify: `lib/core/content/lesson_videos.dart`
- Modify: `lib/app/router.dart`
- Modify: `lib/features/lesson/lesson_screen.dart`
- Modify: `test/app/router_test.dart`

- [ ] **Step 1: Group-keyed map**

Replace the contents of `lesson_videos.dart`:

```dart
const Map<String, String?> kGroupLessons = <String, String?>{
  'as': 'O6bRgxVRoZ4',  // Add & Subtract (placeholder supplied by user)
  'md': null,           // Multiply & Divide — recording pending
};

const Map<String, String> kGroupLessonTitles = <String, String>{
  'as': 'Add and subtract',
  'md': 'Multiply and divide',
};

String? lessonVideoForGroup(String group) => kGroupLessons[group];
String lessonTitleForGroup(String group) =>
    kGroupLessonTitles[group] ?? 'Math lesson';

/// True iff this group has a registered video. When false the router
/// bypasses the lesson gate entirely.
bool lessonRequiredForGroup(String group) {
  final v = kGroupLessons[group];
  return v != null && v.isNotEmpty;
}

// ---- Back-compat for per-level callers --------------------------------

String _groupForLevelId(int id) {
  if (id >= 10 && id < 20) return 'as';
  if (id >= 20 && id < 30) return 'md';
  return ''; // Sets bonus etc.
}

String? lessonVideoFor(int levelId) =>
    lessonVideoForGroup(_groupForLevelId(levelId));
String lessonTitleFor(int levelId) =>
    lessonTitleForGroup(_groupForLevelId(levelId));
bool lessonRequiredFor(int levelId) =>
    lessonRequiredForGroup(_groupForLevelId(levelId));
```

- [ ] **Step 2: Router — gate `/play/:id` by group lesson**

In `lib/app/router.dart`, change the lesson gate to:

```dart
if (loc.startsWith('/play/')) {
  final rest = loc.substring('/play/'.length).split('/').first;
  final id = int.tryParse(rest);
  if (id != null && lessonRequiredFor(id)) {
    final group = id >= 10 && id < 20 ? 'as' : (id >= 20 && id < 30 ? 'md' : '');
    final watched =
        ref.read(playerProvider).groupsLessonsWatched.contains(group);
    if (!watched) return '/lesson/$group';
  }
}
```

Replace the `/lesson/:id` route with `/lesson/:group`:

```dart
GoRoute(
  path: '/lesson/:group',
  pageBuilder: (context, state) {
    final group = state.pathParameters['group'] ?? '';
    return paperTurnPage(
      state: state,
      key: ValueKey('lesson-$group'),
      child: LessonScreen(group: group),
    );
  },
),
```

- [ ] **Step 3: Update `LessonScreen`**

Change `LessonScreen({required int levelId})` to `LessonScreen({required String group})`. Use `lessonVideoForGroup` / `lessonTitleForGroup`. On 90% watched, call `playerProvider.notifier.markGroupLessonWatched(group)` instead of the per-level mark.

- [ ] **Step 4: Update router tests**

Find the `/lesson/2` test in `test/app/router_test.dart`. Pivot to `/lesson/as`. Add an assert that `/play/12` redirects to `/lesson/as` when the group hasn't been watched and the AS lesson video is registered.

- [ ] **Step 5: Run analyze + tests**

Run: `flutter analyze && flutter test`
Expected: clean + PASS.

- [ ] **Step 6: Commit**

```powershell
git add lib/core/content/lesson_videos.dart lib/app/router.dart lib/features/lesson/lesson_screen.dart test/app/router_test.dart
git commit -m @'
feat(lessons): group-keyed lesson videos

/lesson/:group replaces /lesson/:id. Watching the A&S video unlocks
levels 11–13; M&D has no video registered yet so its gate is
bypassed. Back-compat helpers translate legacy per-level callers.
'@
```

---

### Task 16: Group screen + codex hub + home + router redirects

**Files:**
- Create: `lib/features/codex/group_screen.dart`
- Modify: `lib/features/codex/codex_hub_stub.dart`
- Modify: `lib/features/home/home_screen.dart`
- Modify: `lib/app/router.dart`
- Modify: `test/app/router_test.dart`
- Test: `test/features/codex/group_screen_test.dart`

- [ ] **Step 1: Create `lib/features/codex/group_screen.dart`**

A screen that takes `groupId: 'as' | 'md'` and lists its three sub-levels (id 11/12/13 or 21/22/23). Use the existing `_LevelBlock` style with a `CartoonBackdrop` behind it. Tap routes to `/play/:id`.

```dart
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/outlined_text.dart';

class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = groupId == 'as' ? 'Add & Subtract' : 'Multiply & Divide';
    final ids = groupId == 'as'
        ? const <int>[11, 12, 13]
        : const <int>[21, 22, 23];
    final names = groupId == 'as'
        ? const <String>['Sunny Steps', 'River Rapids', 'Cloud Climb']
        : const <String>['Forest Trail', 'Cave Crystals', 'Mountain Peak'];
    final difficulties = const <String>['Easy', 'Medium', 'Hard'];

    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'GROUP · ${groupId.toUpperCase()}',
                    style: AppText.monoLabel,
                    overflow: TextOverflow.ellipsis,
                  ).animate().fadeIn(duration: 300.ms),
                  const SizedBox(height: 8),
                  OutlinedText(
                    title,
                    style: AppText.cartoonTitle,
                  ).animate().fadeIn(delay: 100.ms),
                  const SizedBox(height: 6),
                  Text(
                    'Pick a level.',
                    style: AppText.body.copyWith(color: AppColors.textOnCanvasDim),
                  ),
                  const SizedBox(height: 20),
                  for (var i = 0; i < ids.length; i++) ...<Widget>[
                    _SubLevelTile(
                      id: ids[i],
                      label: names[i],
                      difficulty: difficulties[i],
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context.go('/play/${ids[i]}');
                      },
                    )
                        .animate()
                        .fadeIn(delay: (200 + i * 120).ms)
                        .moveY(begin: 8, end: 0, duration: 300.ms),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 16),
                  BackLink(onTap: () => context.go('/codex')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubLevelTile extends StatelessWidget {
  const _SubLevelTile({
    required this.id,
    required this.label,
    required this.difficulty,
    required this.onTap,
  });
  final int id;
  final String label;
  final String difficulty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label, $difficulty',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.canvasLine, width: 3),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: AppColors.canvasLine,
                offset: Offset(4, 6),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 56,
                child: Text(
                  difficulty.toUpperCase(),
                  style: AppText.monoLabel.copyWith(color: AppColors.coral),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppText.headlineSmall.copyWith(color: AppColors.textOnPaper),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '→',
                style: AppText.headline.copyWith(
                  fontSize: 22,
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Codex hub — show two group cards**

Rewrite `_levels` in `lib/features/codex/codex_hub_stub.dart` to two entries (A&S coral, M&D paper). Tap routes to `/codex/group/as` and `/codex/group/md`. Keep the small "Sets Bonus" link at the bottom routing to `/play/1`.

- [ ] **Step 3: Home screen — group PLAY structure**

In `lib/features/home/home_screen.dart`, replace the single `_PlayBlock` (currently labelled `01` / "Counting Hall") with two stacked group blocks:
- `01 ADD & SUBTRACT` → `/codex/group/as`
- `02 MULTIPLY & DIVIDE` → `/codex/group/md`

Keep the secondary numbered actions (All Levels, Progress, Review Mistakes) bumped to `03 / 04 / 05`.

- [ ] **Step 4: Router — add group route + legacy redirects**

In `lib/app/router.dart`, add:

```dart
GoRoute(
  path: '/codex/group/:group',
  pageBuilder: (context, state) {
    final group = state.pathParameters['group'] ?? '';
    return paperTurnPage(
      state: state,
      key: ValueKey('group-$group'),
      child: GroupScreen(groupId: group),
    );
  },
),
```

Inside the redirect, for legacy `/play/2`, `/play/3`, `/play/4`:

```dart
if (loc == '/play/2') return '/play/13';
if (loc == '/play/3') return '/play/21';
if (loc == '/play/4') return '/play/23';
```

- [ ] **Step 5: Update router test for group routes + redirects**

Add tests asserting that `/codex/group/as` mounts a `GroupScreen` and that `/play/2` redirects to `/play/13`.

- [ ] **Step 6: Group screen test**

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/features/codex/group_screen.dart';

void main() {
  testWidgets('GroupScreen lists three sub-levels for AS', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, child) => const GroupScreen(groupId: 'as'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Sunny Steps'), findsOneWidget);
    expect(find.text('River Rapids'), findsOneWidget);
    expect(find.text('Cloud Climb'), findsOneWidget);
  });
}
```

- [ ] **Step 7: Run analyze + tests**

Run: `flutter analyze && flutter test`
Expected: clean + PASS.

- [ ] **Step 8: Commit**

```powershell
git add lib/features/codex/group_screen.dart lib/features/codex/codex_hub_stub.dart lib/features/home/home_screen.dart lib/app/router.dart test/app/router_test.dart test/features/codex/group_screen_test.dart
git commit -m @'
feat(ia): group screen + dual-group home + legacy /play/N redirects

Home replaces single PLAY block with "01 ADD & SUBTRACT" + "02
MULTIPLY & DIVIDE". /codex/group/as|md surfaces three sub-levels
each. Legacy /play/2|3|4 redirects to the closest new sibling so
existing deep links stay valid.
'@
```

---

### Task 17: Responsive audit + final test sweep

**Files:**
- Modify: `test/responsive_audit_test.dart`
- Modify: `test/widget_test.dart` (home block labels changed)

- [ ] **Step 1: Add the six new levels to the audit**

Append to the responsive audit's level loop:

```dart
const newLevels = <int>[11, 12, 13, 21, 22, 23];
for (final id in newLevels) {
  for (final size in sizes) {
    testWidgets('Level $id renders at $size', (tester) async {
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(testHarness('/play/$id'));
      await tester.pump(const Duration(milliseconds: 1900));
      expect(tester.takeException(), isNull);
    });
  }
}
```

(Adapt to the file's existing harness.)

- [ ] **Step 2: Fix `widget_test.dart` for new home labels**

If the old test looked for `'PICK A LEVEL'` or `'Counting Hall'`, switch to:

```dart
expect(find.text('ADD & SUBTRACT'), findsOneWidget);
expect(find.text('MULTIPLY & DIVIDE'), findsOneWidget);
```

- [ ] **Step 3: Run the full suite**

Run: `flutter test`
Expected: green. Target ~210 tests.

- [ ] **Step 4: Commit**

```powershell
git add test/responsive_audit_test.dart test/widget_test.dart
git commit -m @'
test(responsive): cover six new group levels + home label pivot

Adds 4 phone sizes × 6 levels (24 cases) plus updates widget_test
for the new ADD & SUBTRACT / MULTIPLY & DIVIDE home blocks.
'@
```

---

## Self-Review

**Spec coverage check:**
- §2 visual identity → Tasks 2, 3, 4, 6 ✓
- §3 character → Task 5 ✓
- §4 push-back gameplay → Task 12 ✓
- §5 pause control → Task 13 ✓
- §6 content → Tasks 8, 9 ✓
- §7 IA / two groups / six sub-levels → Tasks 11, 15, 16 ✓
- §8 audio → Tasks 1, 7, 14 ✓
- §9 file structure → Tasks 1–16 all cover named files ✓
- §10 decisions → reflected verbatim where they affect implementation ✓
- §11 tests → Tasks 7, 12, 13, 16, 17 ✓
- §12 out-of-scope items → not in plan (correct) ✓

**Placeholder scan:** No "TBD" / "Add appropriate error handling" / "Similar to Task N" patterns. All code blocks contain real content.

**Type consistency:**
- `NumiMascot` API: `size, mood, color, bob, facingRight, walking` (Task 5). Used in Task 12 (player marker), Task 13 (overlay does not use it directly). ✓
- `AudioService` methods: `init, playMusic, setMusicVolume, duck, sfx, setMusicEnabled, setSfxEnabled` (Task 7). Used in Tasks 13 and 14. ✓
- `playerProvider` new methods: `setAudioMusic, setAudioSfx, markGroupLessonWatched` (Task 13). Used in Tasks 13 and 15. ✓
- `pickNextProblem` new params: `skillFilter, idPrefix, difficultyBand` (Task 10). Consumed by play screen via level filter fields in Task 11. Note: Task 12 doesn't show the call-site wiring — adding here: in `_generateProblems`, when level provides filters, pass them through. Let me amend.

**Amendment:** Task 12 step 8 (additional code) — the level-aware picker call. In `_generateProblems`:

```dart
final correct = pickNextProblem(
  pool: pool,
  recentIds: _recentProblemIds,
  preferredDifficulty: target,
  skillFilter: level.skillFilter,
  idPrefix: level.idPrefix,
  difficultyBand: (level.difficultyMin != null && level.difficultyMax != null)
      ? (level.difficultyMin!, level.difficultyMax!)
      : null,
);
```

Same shape for the decoy and altExit picks. Add this to Step 3 of Task 12 alongside the other `_submit` changes.

(End of plan.)
