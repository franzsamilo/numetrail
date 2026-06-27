import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/audio/audio_service.dart';
import '../../core/content/content_loader.dart';
import '../../core/game/problem_engine.dart';
import '../../core/types/attempt_log.dart';
import '../../core/types/echo.dart';
import '../../core/types/level.dart';
import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/audio_provider.dart';
import '../../state/player_provider.dart';
import '../../state/session_provider.dart';
import '../../state/stats_provider.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/confetti_burst.dart';
import '../../ui/widgets/numi_mascot.dart';
import '../../ui/widgets/shake.dart';
import '../../ui/widgets/star_burst.dart';
import 'hud.dart';
import 'insight_overlay.dart';
import 'maze_ambience.dart';
import 'maze_view.dart';
import 'problem_popup.dart';
import 'pause_button.dart';
import 'pause_overlay.dart';
import 'zoom_button.dart';

/// Maze-mode gameplay screen.
///
/// Each junction has three corridors: the primary correct exit, an
/// alternate exit (also a real way forward), and a decoy dead-end. The
/// three are drawn identically so the player has to gamble. The player
/// taps a corridor — not anywhere on the maze — and a question popup
/// opens for that door. On submit:
///
///   • Correct on a real exit (correct / altExit) → Numi walks to the
///     next room.
///   • Correct on the decoy → Numi walks to the dead-end and back; the
///     decoy fades out for this room.
///   • Wrong on any door → sudden-death game over.
///
/// There is no free-roam walking. Tapping outside the three corridor
/// zones is a no-op. This eliminates the "I tapped over there but Numi
/// went the other way" failure mode of the proximity-based system.
class PlayScreen extends ConsumerStatefulWidget {
  const PlayScreen({super.key, required this.levelId});

  final int levelId;

  @override
  ConsumerState<PlayScreen> createState() => _PlayScreenState();
}

/// Which junction door the player picked. `correct` and `altExit` both
/// advance to the next room; `decoy` is a one-shot dead-end (turns the
/// player around on a correct answer, kills on a wrong one).
enum _DoorKind { correct, decoy, altExit }

class _PlayScreenState extends ConsumerState<PlayScreen>
    with TickerProviderStateMixin {
  // ---------------------------------------------------------------------------
  // Tunables
  // ---------------------------------------------------------------------------

  /// Half-width of the rectangular hit zone around each corridor (in
  /// logical canvas units). A tap within this many units of the corridor
  /// centerline — and within the corridor's length — counts as picking
  /// that door. Generous because Grade 7 thumbs at 2.2× camera zoom on a
  /// budget phone are not surgical.
  static const double _kCorridorHitHalfWidth = 50;

  /// Extra slop beyond the corridor's nominal length so taps near the
  /// end-cap (the visible door disc) still register.
  static const double _kCorridorHitOverrun = 40;

  // ---------------------------------------------------------------------------
  // Content
  // ---------------------------------------------------------------------------

  late final Future<void> _contentReady;

  Level? _level;

  /// The problem assigned to the correct exit at the current room.
  Problem? _correctProblem;

  /// The problem assigned to the decoy exit at the current room. Always
  /// distinct from [_correctProblem] so the popup actually feels different
  /// depending on which corridor the player approached.
  Problem? _decoyProblem;

  /// The problem assigned to the alternate exit at the current room (when
  /// the room has a second real exit). Distinct from both [_correctProblem]
  /// and [_decoyProblem] so the third door carries its own question — the
  /// player gets to pick which problem to attempt.
  Problem? _altExitProblem;

  int _problemStartMs = 0;
  final List<String> _recentProblemIds = <String>[];

  // ---------------------------------------------------------------------------
  // Movement state
  //
  // No free-roam ticker. Numi sits at the current room's center until the
  // player picks a corridor and submits. Auto-walk drives [_numiPos] only
  // during the commit / back-walk phases.
  // ---------------------------------------------------------------------------

  Offset _numiPos = Offset.zero;

  // ---------------------------------------------------------------------------
  // Popup + commit state
  // ---------------------------------------------------------------------------

  /// Which junction door's popup is currently open, if any. Set by a
  /// corridor tap; cleared on dismiss or successful submit.
  _DoorKind? _openDoor;

  /// Which door Numi has committed to (after a correct popup answer).
  /// When non-null the corridor hit-test is disabled and [_autoWalkCtrl]
  /// is driving the position.
  _DoorKind? _committedDoor;

  late final AnimationController _autoWalkCtrl;
  Offset _autoWalkStart = Offset.zero;
  Offset _autoWalkEnd = Offset.zero;
  bool _autoWalkOrthogonal = false;
  bool _autoWalkHorizontalFirst = false;

  /// When non-null the auto-walk is the first of a two-leg trip — Numi is
  /// walking from the room centre to this waypoint, and on completion a
  /// second walk is queued from the waypoint to the next room. Used for
  /// the altExit door so picking the "down" stub makes Numi visibly walk
  /// *down* before continuing to the next room, instead of cutting
  /// straight from the centre.
  Offset? _autoWalkLeg2Target;

  /// Long-running 0→1→0 breathing controller. Drives the door-disc halo
  /// pulse so the three corridor doors are visually obvious without any
  /// explicit "tap me" hint. Lives at PlayScreen scope (not in MazeView)
  /// so its repaint listener fires on the painter directly via the
  /// CustomPainter `repaint` plumbing — no widget tree rebuilds per
  /// frame.
  late final AnimationController _pulseCtrl;

  /// True while Numi is auto-walking *back* from a decoy to the room
  /// center. Distinguishes the recovery phase from the forward commit
  /// phase so [_onAutoWalkStatus] knows what to do when the controller
  /// finishes.
  bool _backWalking = false;

  /// Throttle for the footstep SFX during auto-walk.
  DateTime _lastStepSfx = DateTime.fromMillisecondsSinceEpoch(0);

  /// Set to true after Numi has explored this room's decoy and walked
  /// back. Future taps on the decoy corridor at this room are ignored.
  /// Resets when the player commits to a real exit (entering a new room).
  bool _decoyConsumed = false;

  /// Same idea for the altExit stub when this room's `altExitRoom` is null
  /// — i.e., the altExit corridor is a dead-end branch in the tree maze, not
  /// a real second forward path. Resets per-room when Numi advances.
  bool _altExitConsumed = false;

  // ---------------------------------------------------------------------------
  // Effects
  // ---------------------------------------------------------------------------

  final ConfettiBurstController _confetti = ConfettiBurstController();
  final StarBurstController _stars = StarBurstController();
  final GlobalKey _mazeKey = GlobalKey();

  /// Consecutive correct answers without a wrong in between. Resets on a
  /// wrong answer. Drives the star-burst count and the streak chip.
  int _streak = 0;

  /// Stars earned this session. Visible in the HUD.
  int _starsEarned = 0;
  final ShakeController _shake = ShakeController();

  // ---------------------------------------------------------------------------
  // Modal overlay states — only one can be active at a time.
  // ---------------------------------------------------------------------------

  bool _showComplete = false;

  /// True for the first ~2.8 s of a level — the camera starts at overview
  /// zoom (whole map visible) with a banner showing the level name and
  /// "Two ways out — pick a door." Tap anywhere to skip; after the timer
  /// fires the camera animates back to walking zoom.
  bool _showIntro = true;
  Timer? _introTimer;

  /// Push-back-on-wrong state. The player gets the explanation but the same
  /// problem stays bound to the door — the run continues.
  bool _showInsight = false;
  Problem? _insightProblem;
  String _insightWrongAnswer = '';
  _DoorKind? _wrongDoor;

  /// Numi's transient reaction mood (jump on correct, dizzy on wrong);
  /// resets to happy after a short window via [_moodTimer].
  NumiMood _numiMood = NumiMood.happy;
  Timer? _moodTimer;

  /// Pause / settings overlay open.
  bool _paused = false;

  /// True while the player has tapped the magnifying-glass button to see
  /// the whole map. Corridor taps are gated while overview is active so
  /// the player has to commit to walking-view before picking a door.
  bool _overviewMode = false;

  /// Drives the zoom interpolation between walking view and overview.
  /// Updated in `_setOverview`.
  late final AnimationController _zoomCtrl;

  /// Walking-view zoom is DERIVED from the level's canvas width so the
  /// visible window — and therefore Numi's on-screen size — stays constant
  /// regardless of how large a level's canvas is. ~379 canvas-units across
  /// reproduces the original 1100-wide / 2.9x camera feel, so spreading a
  /// level's geometry (bigger canvas + coords) widens the paths on screen
  /// without changing how the camera feels.
  static const double _kWalkWindowUnits = 379.0;
  double get _walkZoom => (_level?.canvas.width ?? 1100.0) / _kWalkWindowUnits;
  static const double _overviewZoom = 1.0;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    _autoWalkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _autoWalkCtrl.addListener(_onAutoWalkTick);
    _autoWalkCtrl.addStatusListener(_onAutoWalkStatus);
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _zoomCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _zoomCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    _contentReady = _bootstrap();
    // Crossfade from the lobby loop to the play loop.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(audioServiceProvider).playMusic(MusicTrack.play);
    });
    // Open the level at overview so the player sees the whole map first;
    // tap or wait to commit to walking view.
    _zoomCtrl.value = 1.0;
    _introTimer = Timer(const Duration(milliseconds: 2800), _endIntro);
  }

  void _endIntro() {
    if (!mounted || !_showIntro) return;
    _introTimer?.cancel();
    setState(() => _showIntro = false);
    if (MediaQuery.disableAnimationsOf(context)) {
      _zoomCtrl.value = 0.0;
    } else {
      _zoomCtrl.reverse();
    }
  }

  Future<void> _bootstrap() async {
    await ContentLoader.instance.load();
    final level = ContentLoader.instance.level(widget.levelId);
    if (level == null) return;
    _level = level;
    final start = level.rooms.firstWhere(
      (r) => r.isStart,
      orElse: () => level.rooms.first,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(sessionProvider.notifier).startLevel(widget.levelId, start.id);
      setState(() => _numiPos = Offset(start.x, start.y));
      _generateProblems();
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _moodTimer?.cancel();
    _autoWalkCtrl.dispose();
    _pulseCtrl.dispose();
    _zoomCtrl.dispose();
    // Switch back to the lobby loop on exit.
    AudioService.instance.playMusic(MusicTrack.lobby);
    super.dispose();
  }

  /// Animate camera zoom between walking view and overview. Snaps to the
  /// target when system reduce-motion is set.
  void _setOverview(bool on) {
    if (_overviewMode == on) return;
    setState(() => _overviewMode = on);
    if (MediaQuery.disableAnimationsOf(context)) {
      _zoomCtrl.value = on ? 1.0 : 0.0;
    } else if (on) {
      _zoomCtrl.forward();
    } else {
      _zoomCtrl.reverse();
    }
  }

  /// Briefly show a reaction sprite (jump on correct, dizzy on wrong),
  /// then settle back to idle.
  void _flashMood(NumiMood mood,
      {Duration hold = const Duration(milliseconds: 700)}) {
    _moodTimer?.cancel();
    setState(() => _numiMood = mood);
    _moodTimer = Timer(hold, () {
      if (mounted) setState(() => _numiMood = NumiMood.happy);
    });
  }

  double get _currentZoom {
    // 0 = walking, 1 = overview (1.0). Eased so the transition
    // feels organic, not snappy.
    final t = Curves.easeOutCubic.transform(_zoomCtrl.value);
    return _walkZoom + (_overviewZoom - _walkZoom) * t;
  }

  /// Fog depth scales with zoom — at overview you see the whole map; at
  /// walking view only current + next.
  int get _currentFogDepth => _overviewMode || _zoomCtrl.value > 0.5 ? 99 : 1;

  // ---------------------------------------------------------------------------
  // Room index helpers
  // ---------------------------------------------------------------------------

  int get _currentRoomIdx {
    final level = _level;
    final session = ref.read(sessionProvider);
    final id = session.currentRoomId;
    if (level == null || id == null) return 0;
    final idx = level.rooms.indexWhere((r) => r.id == id);
    return idx < 0 ? 0 : idx;
  }

  Room? get _currentRoom {
    final level = _level;
    if (level == null) return null;
    final idx = _currentRoomIdx;
    if (idx < 0 || idx >= level.rooms.length) return null;
    return level.rooms[idx];
  }

  // ---------------------------------------------------------------------------
  // Problem flow
  // ---------------------------------------------------------------------------

  /// Pick up to three distinct problems for the current junction — one each
  /// for the correct exit, the decoy dead-end, and (when present) the
  /// alternate exit. All picks are added to the recent-id deduper so they
  /// don't repeat at the next checkpoint. The session provider tracks the
  /// correct-path problem so existing stats infrastructure has a stable
  /// referent.
  ///
  /// Difficulty ramps with the checkpoint index: cp 1–2 warm up at d1, cp 3–4
  /// build at d2, cp 5 lands on d3. All doors at a junction use the same
  /// target difficulty so the player can't game the choice by skimming for
  /// the easier-looking problem.
  void _generateProblems() {
    final level = _level;
    if (level == null) return;
    final room = _currentRoom;
    final pool = ContentLoader.instance.problemPool(level.problemPool);
    final target = difficultyForCheckpoint(_currentRoomIdx);
    final correct = pickNextProblem(
      pool: pool,
      recentIds: _recentProblemIds,
      preferredDifficulty: target,
      skillFilter: level.skillFilter,
      idPrefix: level.idPrefix,
      difficultyBand: level.difficultyBand,
    );
    if (correct == null) return;
    final usedIds = <String>[..._recentProblemIds, correct.id];
    final decoy = pickNextProblem(
      pool: pool,
      recentIds: usedIds,
      preferredDifficulty: target,
      skillFilter: level.skillFilter,
      idPrefix: level.idPrefix,
      difficultyBand: level.difficultyBand,
    );
    if (decoy != null) usedIds.add(decoy.id);

    Problem? altExit;
    if (room?.altExit != null) {
      altExit = pickNextProblem(
        pool: pool,
        recentIds: usedIds,
        preferredDifficulty: target,
        skillFilter: level.skillFilter,
        idPrefix: level.idPrefix,
        difficultyBand: level.difficultyBand,
      );
    }

    setState(() {
      _correctProblem = correct;
      _decoyProblem = decoy ?? correct;
      _altExitProblem = altExit ?? decoy ?? correct;
      _problemStartMs = DateTime.now().millisecondsSinceEpoch;
      _recentProblemIds.add(correct.id);
      if (decoy != null && decoy.id != correct.id) {
        _recentProblemIds.add(decoy.id);
      }
      if (altExit != null &&
          altExit.id != correct.id &&
          altExit.id != decoy?.id) {
        _recentProblemIds.add(altExit.id);
      }
      // Five checkpoints × up to 3 picks each = 15 picks per full run. The
      // deduper at 15 keeps an entire run free of repeats when pools have at
      // least 15 problems (basic_ops, mul, div all do; sets has exactly 15,
      // which still satisfies the picker's fallback path).
      while (_recentProblemIds.length > 15) {
        _recentProblemIds.removeAt(0);
      }
    });
    ref.read(sessionProvider.notifier).setCurrentProblem(correct.id);
  }

  Problem? _problemForDoor(_DoorKind kind) {
    switch (kind) {
      case _DoorKind.correct:
        return _correctProblem;
      case _DoorKind.decoy:
        return _decoyProblem;
      case _DoorKind.altExit:
        return _altExitProblem;
    }
  }

  bool _checkAnswer(Problem problem, String answer) {
    if (problem.type == 'numeric') {
      final entered = num.tryParse(answer.trim());
      if (entered == null) return false;
      if (problem.answer is num) return entered == problem.answer;
      final expectedParsed = num.tryParse(problem.answer.toString().trim());
      return expectedParsed != null && entered == expectedParsed;
    }
    return answer.trim() == problem.answer.toString().trim();
  }

  // ---------------------------------------------------------------------------
  // Corridor hit-test — converts a tap on the maze into a door choice.
  // ---------------------------------------------------------------------------

  /// True when the player is allowed to pick a corridor — no popup open,
  /// no commit in progress, no modal overlay covering the maze.
  bool get _canPickCorridor {
    if (_committedDoor != null) return false;
    if (_openDoor != null) return false;
    if (_showInsight || _paused) return false;
    if (_overviewMode) return false;
    if (_showComplete) return false;
    if (_showIntro) return false;
    return true;
  }

  /// Called by [_GameLayout] when the player taps somewhere on the maze.
  /// `canvasPos` has already been converted from widget pixels to logical
  /// canvas coordinates (see [_widgetToCanvas]). We test the tap against
  /// each of the current room's three corridor zones; the first match
  /// opens that door's popup. Taps that land off any corridor are
  /// silently ignored — there is no free-roam walking anymore.
  void _onMazeTap(Offset canvasPos) {
    if (!_canPickCorridor) return;
    final room = _currentRoom;
    if (room == null) return;
    final picked = _pickCorridor(room, canvasPos);
    if (picked == null) return;
    ref.read(audioServiceProvider).sfx(SfxId.tap);
    setState(() {
      _openDoor = picked;
    });
  }

  /// A sparkle mote was tapped — cosmetic pop only (no score), so the
  /// research metric isn't inflated by idle tapping.
  void _onMotePopped(Offset globalPos) {
    _stars.burst(globalPos);
    ref.read(audioServiceProvider).sfx(SfxId.tap);
  }

  /// Return which corridor a tap landed in, or null if the tap is in
  /// empty space. Two earlier bugs are avoided here:
  ///   1. *Opposite-direction corridors*: when a room has e.g.
  ///      `correct = right` and `altExit = left`, an `along < -8` slack
  ///      let a tap *behind* the room match the forward-going corridor
  ///      while ALSO matching the backward-going one. First-match-wins
  ///      then picked the wrong direction. Now `along >= 0` is required,
  ///      so a corridor only claims taps that project onto it.
  ///   2. *Overlapping hit boxes near the room*: the 50-unit half-width
  ///      box makes adjacent corridors' hit zones overlap near the room.
  ///      When multiple corridors accept a tap we now pick the one whose
  ///      direction is most aligned with the tap's direction from the
  ///      room centre — so a tap *up* doesn't get assigned to the
  ///      *right*-going corridor just because its hit box happened to
  ///      catch it.
  /// Consumed decoys are also skipped so the player can't re-tap a known
  /// dead-end.
  _DoorKind? _pickCorridor(Room room, Offset canvasPos) {
    final origin = Offset(room.x, room.y);
    final rel = canvasPos - origin;
    final tapDist = rel.distance;

    // Tap effectively *on* the room — no clear direction. Don't pick a
    // door from this; let the player re-tap with intent.
    if (tapDist < 12) return null;

    final tapDir = Offset(rel.dx / tapDist, rel.dy / tapDist);

    _DoorKind? best;
    double bestAlignment = -2; // dot products live in [-1, 1].

    void evaluate(_DoorKind kind, Offset dir, double length) {
      final along = rel.dx * dir.dx + rel.dy * dir.dy;
      if (along <= 0) return; // must project forward onto the corridor
      if (along > length + _kCorridorHitOverrun) return;
      final perpVec = rel - dir * along;
      if (perpVec.distance > _kCorridorHitHalfWidth) return;
      final alignment = tapDir.dx * dir.dx + tapDir.dy * dir.dy;
      if (alignment > bestAlignment) {
        bestAlignment = alignment;
        best = kind;
      }
    }

    // Correct exit — projected onto the first leg of the orthogonal
    // path toward the next room. Matches the painter's stub direction.
    final correctDir = _correctDirection();
    if (correctDir != Offset.zero) {
      evaluate(_DoorKind.correct, correctDir, _correctStubLength(room));
    }

    // Alternate exit — a straight stub along its offset. When the room
    // has no altExitRoom, altExit is a dead-end stub and can be consumed
    // just like a decoy. Skip it once explored so the kid can't keep
    // re-tapping a known-wrong door.
    final alt = room.altExit;
    final altIsConsumedStub = room.altExitRoom == null && _altExitConsumed;
    if (alt != null && !altIsConsumedStub) {
      final altLen = math.sqrt(alt.dx * alt.dx + alt.dy * alt.dy);
      if (altLen > 0) {
        evaluate(
          _DoorKind.altExit,
          Offset(alt.dx / altLen, alt.dy / altLen),
          altLen,
        );
      }
    }

    // Decoy — same shape as altExit but consumed-aware.
    final decoy = room.decoy;
    if (decoy != null && !_decoyConsumed) {
      final decoyLen = math.sqrt(decoy.dx * decoy.dx + decoy.dy * decoy.dy);
      if (decoyLen > 0) {
        evaluate(
          _DoorKind.decoy,
          Offset(decoy.dx / decoyLen, decoy.dy / decoyLen),
          decoyLen,
        );
      }
    }

    return best;
  }

  /// Length of the visible stub for the correct corridor — matches the
  /// painter's stub length so the hit zone lines up with what the player
  /// sees. Capped at the actual distance to the next room so we don't
  /// over-extend into other geometry when rooms are close together.
  double _correctStubLength(Room room) {
    final next = _destinationRoomForDoor(_DoorKind.correct);
    if (next == null) return 0;
    final dx = (next.x - room.x).abs();
    final dy = (next.y - room.y).abs();
    const stubLen = 140.0;
    if (room.x == next.x) return math.min(stubLen, dy);
    if (room.y == next.y) return math.min(stubLen, dx);
    return math.min(stubLen,
        _horizontalFirstFor(next.x - room.x, next.y - room.y) ? dx : dy);
  }

  /// Unit vector pointing along the first leg of the corridor toward the
  /// correct-exit room — mirrors MazePainter's elbow-choice logic so taps
  /// land in the same place the painter draws the stub.
  Offset _correctDirection() {
    final cur = _currentRoom;
    final next = _destinationRoomForDoor(_DoorKind.correct);
    if (cur == null || next == null) return Offset.zero;
    if (cur.x == next.x) {
      final s = (next.y - cur.y).sign;
      return Offset(0, s.toDouble());
    }
    if (cur.y == next.y) {
      final s = (next.x - cur.x).sign;
      return Offset(s.toDouble(), 0);
    }
    if (_horizontalFirstFor(next.x - cur.x, next.y - cur.y)) {
      final s = (next.x - cur.x).sign;
      return Offset(s.toDouble(), 0);
    }
    final s = (next.y - cur.y).sign;
    return Offset(0, s.toDouble());
  }

  /// Whether the orthogonal corridor between two rooms should bend along
  /// the horizontal axis first. Mirrors `MazePainter._horizontalFirstFor`
  /// so the hit-test geometry stays in lock-step with what the painter
  /// (and sprite baker) draws.
  static bool _horizontalFirstFor(double dx, double dy) {
    return dx.abs() >= dy.abs();
  }

  // ---------------------------------------------------------------------------
  // Popup dismiss / submit
  // ---------------------------------------------------------------------------

  void _closeProblemPopup() {
    if (_openDoor == null) return;
    setState(() => _openDoor = null);
  }

  void _submit(String answer) {
    final door = _openDoor;
    if (door == null) return;
    final problem = _problemForDoor(door);
    if (problem == null) return;
    if (_committedDoor != null || _showInsight) return;

    final correct = _checkAnswer(problem, answer);
    final session = ref.read(sessionProvider);
    final now = DateTime.now().millisecondsSinceEpoch;

    setState(() => _openDoor = null);

    ref.read(statsProvider.notifier).append(
          AttemptLog(
            levelId: widget.levelId,
            problemId: problem.id,
            skill: problem.skill,
            correct: correct,
            timeMs: now - _problemStartMs,
            rankAtTime: session.rank,
            timestamp: now,
          ),
        );

    if (!correct) {
      // Push-back-on-wrong: the player is pushed back to the room centre by
      // the wall, the insight overlay shows the explanation, and on dismiss
      // the same problem re-opens. The run is NOT ended.
      ref.read(sessionProvider.notifier).recordWrong();
      ref.read(playerProvider.notifier).addEcho(
            Echo(
              problemId: problem.id,
              attemptedAt: now,
              wrongAnswer: answer.trim(),
            ),
          );
      _shake.shake();
      _resetStreakOnWrong();
      ref.read(audioServiceProvider).sfx(SfxId.wrong);
      _flashMood(NumiMood.wrong, hold: const Duration(milliseconds: 900));
      setState(() {
        _wrongDoor = door;
        _insightProblem = problem;
        _insightWrongAnswer = answer.trim();
        _showInsight = true;
      });
      return;
    }

    ref.read(sessionProvider.notifier).recordCorrect();
    _flashMood(NumiMood.jump);

    final room = _currentRoom;
    final altIsForwardExit =
        door == _DoorKind.altExit && room?.altExitRoom != null;

    if (door == _DoorKind.correct || altIsForwardExit) {
      _confetti.burst();
      _onCorrectReward();
      ref.read(audioServiceProvider).sfx(SfxId.correct);
      _commitToAdvance(door);
    } else if (door == _DoorKind.altExit) {
      // altExit without altExitRoom is a dead-end branch in the tree
      // maze — walk down the stub, walk back, mark consumed. The math
      // problem was answered correctly so the reward still fires; the
      // kid just doesn't make forward progress.
      _onCorrectReward();
      ref.read(audioServiceProvider).sfx(SfxId.correct);
      _commitToDeadEndStub(_DoorKind.altExit);
    } else {
      _commitToDecoy();
    }
  }

  /// Bump streak + star count, fire a star burst from roughly Numi's
  /// on-screen position. The screen-space position is sampled from the
  /// maze key's render box so the burst follows the camera zoom.
  void _onCorrectReward() {
    _streak += 1;
    final bonus = 1 + (_streak >= 3 ? 1 : 0) + (_streak >= 5 ? 1 : 0);
    _starsEarned += bonus;
    final box = _mazeKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final size = box.size;
      // Numi is camera-followed and sits roughly in the centre of the
      // maze widget; convert that to global so StarBurst (which paints
      // in the root overlay coordinate space) places its origin there.
      final centerLocal = Offset(size.width / 2, size.height / 2);
      final centerGlobal = box.localToGlobal(centerLocal);
      _stars.burst(centerGlobal);
    }
    if (mounted) setState(() {});
  }

  /// Wrong answer resets the streak. Stars already earned aren't taken
  /// back — the run still feels rewarding for the work done.
  void _resetStreakOnWrong() {
    if (_streak == 0) return;
    _streak = 0;
    if (mounted) setState(() {});
  }

  /// Player closed the insight overlay — re-open the same problem so they
  /// can try again. The problem id stays bound to the door until correctly
  /// answered.
  void _onInsightDismiss() {
    if (!_showInsight) return;
    setState(() {
      _showInsight = false;
      _insightProblem = null;
      _insightWrongAnswer = '';
      _openDoor = _wrongDoor;
      _wrongDoor = null;
      _problemStartMs = DateTime.now().millisecondsSinceEpoch;
    });
  }

  // ---------------------------------------------------------------------------
  // Path commitment — auto-walk Numi from current pos to a destination.
  // ---------------------------------------------------------------------------

  /// Look up which room a given door leads to. The correct door follows
  /// [Room.correctExit] (or the next room in JSON order as a back-compat
  /// fallback); the altExit door follows [Room.altExitRoom] when set, else
  /// reuses the correct destination so legacy levels still advance. Returns
  /// null when there's nowhere to go (e.g., we're already at an exit).
  Room? _destinationRoomForDoor(_DoorKind door) {
    final level = _level;
    final room = _currentRoom;
    if (level == null || room == null) return null;

    String? targetId;
    if (door == _DoorKind.altExit && room.altExitRoom != null) {
      targetId = room.altExitRoom;
    } else if (room.correctExit != null) {
      targetId = room.correctExit;
    } else {
      // Legacy back-compat: rooms without correctExit fall through to
      // exits.first; rooms without exits use the next index slot.
      if (room.exits.isNotEmpty) {
        targetId = room.exits.first;
      } else {
        final idx = _currentRoomIdx;
        if (idx + 1 < level.rooms.length) {
          return level.rooms[idx + 1];
        }
        return null;
      }
    }

    return level.rooms.firstWhere(
      (r) => r.id == targetId,
      orElse: () => room,
    );
  }

  /// Auto-walk Numi from his current position to the destination room.
  ///
  /// For [_DoorKind.correct] this is a single orthogonal leg straight to
  /// the next checkpoint.
  ///
  /// For [_DoorKind.altExit] the trip is broken into two legs: Numi first
  /// walks along the alt-exit stub direction (so the motion visibly
  /// matches the door the player tapped), then continues from that
  /// endpoint to the alt destination room. Without this split the player
  /// taps e.g. the *down*-going alt door, answers right, and then sees
  /// Numi cut straight *up-right* — the wrong-direction glitch the
  /// playtester reported.
  void _commitToAdvance(_DoorKind door) {
    final dest = _destinationRoomForDoor(door);
    if (dest == null) return;
    final destPos = Offset(dest.x, dest.y);

    if (door == _DoorKind.altExit) {
      final room = _currentRoom;
      final alt = room?.altExit;
      if (room != null && alt != null) {
        final waypoint = Offset(room.x + alt.dx, room.y + alt.dy);
        setState(() {
          _committedDoor = door;
          _autoWalkStart = _numiPos;
          _autoWalkEnd = waypoint;
          _autoWalkOrthogonal = false;
          _autoWalkLeg2Target = destPos;
        });
        _autoWalkCtrl.duration = const Duration(milliseconds: 1350);
        if (MediaQuery.disableAnimationsOf(context)) {
          _autoWalkCtrl.value = 1.0;
          _onAutoWalkStatus(AnimationStatus.completed);
        } else {
          _autoWalkCtrl.forward(from: 0);
        }
        return;
      }
    }

    setState(() {
      _committedDoor = door;
      _autoWalkStart = _numiPos;
      _autoWalkEnd = destPos;
      _autoWalkOrthogonal = true;
      _autoWalkHorizontalFirst = _horizontalFirstFor(
        destPos.dx - _autoWalkStart.dx,
        destPos.dy - _autoWalkStart.dy,
      );
      _autoWalkLeg2Target = null;
    });
    _autoWalkCtrl.duration = const Duration(milliseconds: 2400);
    if (MediaQuery.disableAnimationsOf(context)) {
      _autoWalkCtrl.value = 1.0;
      _onAutoWalkStatus(AnimationStatus.completed);
    } else {
      _autoWalkCtrl.forward(from: 0);
    }
  }

  void _commitToDecoy() {
    final room = _currentRoom;
    if (room == null || room.decoy == null) return;
    setState(() {
      _committedDoor = _DoorKind.decoy;
      _autoWalkStart = _numiPos;
      _autoWalkEnd = Offset(room.x + room.decoy!.dx, room.y + room.decoy!.dy);
      _autoWalkOrthogonal = false;
    });
    _autoWalkCtrl.duration = const Duration(milliseconds: 1800);
    if (MediaQuery.disableAnimationsOf(context)) {
      _autoWalkCtrl.value = 1.0;
      _onAutoWalkStatus(AnimationStatus.completed);
    } else {
      _autoWalkCtrl.forward(from: 0);
    }
  }

  /// Walk Numi down a non-decoy dead-end stub (currently only altExit when
  /// `altExitRoom == null`). Mirrors `_commitToDecoy` but uses the altExit
  /// direction. The back-walk handler in `_onAutoWalkStatus` will return
  /// Numi to the room center and mark the stub consumed.
  void _commitToDeadEndStub(_DoorKind kind) {
    final room = _currentRoom;
    if (room == null) return;
    final offset = kind == _DoorKind.altExit ? room.altExit : null;
    if (offset == null) return;
    setState(() {
      _committedDoor = kind;
      _autoWalkStart = _numiPos;
      _autoWalkEnd = Offset(room.x + offset.dx, room.y + offset.dy);
      _autoWalkOrthogonal = false;
    });
    _autoWalkCtrl.duration = const Duration(milliseconds: 1800);
    if (MediaQuery.disableAnimationsOf(context)) {
      _autoWalkCtrl.value = 1.0;
      _onAutoWalkStatus(AnimationStatus.completed);
    } else {
      _autoWalkCtrl.forward(from: 0);
    }
  }

  void _onAutoWalkTick() {
    final t = Curves.easeOutCubic.transform(_autoWalkCtrl.value);
    Offset pos;
    if (_autoWalkOrthogonal) {
      pos = _walkOrthogonal(
        _autoWalkStart,
        _autoWalkEnd,
        t,
        horizontalFirst: _autoWalkHorizontalFirst,
      );
    } else {
      pos = Offset.lerp(_autoWalkStart, _autoWalkEnd, t)!;
    }
    // Footstep cadence while Numi is moving.
    final now = DateTime.now();
    if (now.difference(_lastStepSfx).inMilliseconds > 320) {
      _lastStepSfx = now;
      ref.read(audioServiceProvider).sfx(SfxId.walk);
    }
    if (mounted) setState(() => _numiPos = pos);
  }

  void _onAutoWalkStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final door = _committedDoor;
    if (door == null) return;

    // The back-walk just finished — Numi is back at the room center and the
    // player gets control again. Mark the explored stub consumed so it
    // stops accepting taps on subsequent passes through this room.
    if (_backWalking) {
      setState(() {
        _backWalking = false;
        _committedDoor = null;
        if (door == _DoorKind.decoy) _decoyConsumed = true;
        if (door == _DoorKind.altExit) _altExitConsumed = true;
      });
      return;
    }

    // altExit when the room has no `altExitRoom` is a dead-end stub in
    // the tree maze — Numi has reached the end, now walk back.
    if (door == _DoorKind.altExit && _currentRoom?.altExitRoom == null) {
      _startBackWalk();
      return;
    }

    if (door == _DoorKind.correct || door == _DoorKind.altExit) {
      // Leg 1 of an altExit two-leg walk just finished — kick off leg 2
      // from the alt endpoint to the destination room.
      final leg2 = _autoWalkLeg2Target;
      if (leg2 != null) {
        setState(() {
          _autoWalkStart = _numiPos;
          _autoWalkEnd = leg2;
          _autoWalkOrthogonal = true;
          _autoWalkHorizontalFirst = _horizontalFirstFor(
            leg2.dx - _numiPos.dx,
            leg2.dy - _numiPos.dy,
          );
          _autoWalkLeg2Target = null;
        });
        _autoWalkCtrl.duration = const Duration(milliseconds: 1650);
        if (MediaQuery.disableAnimationsOf(context)) {
          _autoWalkCtrl.value = 1.0;
          _onAutoWalkStatus(AnimationStatus.completed);
        } else {
          _autoWalkCtrl.forward(from: 0);
        }
        return;
      }

      final level = _level!;
      final dest = _destinationRoomForDoor(door);
      if (dest == null) return;
      ref.read(sessionProvider.notifier).enterRoom(dest.id);
      setState(() {
        _committedDoor = null;
        _numiPos = Offset(dest.x, dest.y);
        _correctProblem = null;
        _decoyProblem = null;
        _altExitProblem = null;
        // Fresh room → fresh exploration state.
        _decoyConsumed = false;
        _altExitConsumed = false;
      });
      if (dest.isExit) {
        ref.read(playerProvider.notifier).addGlyph(level.glyph);
        ref.read(playerProvider.notifier).markLevelComplete(level.id);
        if (mounted) setState(() => _showComplete = true);
      } else {
        _generateProblems();
      }
      return;
    }

    // Decoy forward-walk finished — Numi is at the dead-end. Kick off
    // the recovery walk back to the room center.
    if (door == _DoorKind.decoy) {
      _startBackWalk();
    }
  }

  /// Auto-walk Numi from his current position back to the room center after
  /// hitting a dead-end. Keeps [_committedDoor] set so corridor taps stay
  /// disabled, and flips [_backWalking] so [_onAutoWalkStatus] knows we're
  /// in the recovery phase.
  void _startBackWalk() {
    final room = _currentRoom;
    if (room == null) return;
    setState(() {
      _backWalking = true;
      _autoWalkStart = _numiPos;
      _autoWalkEnd = Offset(room.x, room.y);
      _autoWalkOrthogonal = false;
    });
    _autoWalkCtrl.duration = const Duration(milliseconds: 1650);
    if (MediaQuery.disableAnimationsOf(context)) {
      _autoWalkCtrl.value = 1.0;
      _onAutoWalkStatus(AnimationStatus.completed);
    } else {
      _autoWalkCtrl.forward(from: 0);
    }
  }

  /// Walk Numi along the orthogonal (Manhattan) path from `a` to `b`, but
  /// round the elbow so the motion no longer pivots on a hard right angle.
  /// The corner is replaced by a quadratic-bezier arc of radius
  /// [_cornerRadius] logical units, which keeps Numi visually aligned with
  /// the painted corridor while removing the cardboard-cutout snap that
  /// made the previous step-then-turn motion look artificial.
  Offset _walkOrthogonal(
    Offset a,
    Offset b,
    double t, {
    required bool horizontalFirst,
  }) {
    if (a.dx == b.dx || a.dy == b.dy) {
      return Offset.lerp(a, b, t)!;
    }
    final dxAbs = (b.dx - a.dx).abs();
    final dyAbs = (b.dy - a.dy).abs();
    if (dxAbs == 0 && dyAbs == 0) return a;
    final elbow = horizontalFirst ? Offset(b.dx, a.dy) : Offset(a.dx, b.dy);

    // Clip the corner radius so it never eats more than 40 % of either
    // leg. Long corridors get the full storybook curve; short ones taper
    // off so the curve doesn't extend past `a` or `b`.
    final maxR = math.min(dxAbs, dyAbs) * 0.40;
    final r = math.min(_cornerRadius, maxR);

    final dirToA = (a - elbow) / (a - elbow).distance;
    final dirToB = (b - elbow) / (b - elbow).distance;
    final pStart = elbow + dirToA * r;
    final pEnd = elbow + dirToB * r;

    final leg1 = (a - pStart).distance;
    final curveLen = r * math.pi / 2;
    final leg2 = (pEnd - b).distance;
    final total = leg1 + curveLen + leg2;
    if (total == 0) return a;
    final dist = t * total;

    if (dist <= leg1) {
      final local = leg1 == 0 ? 0.0 : dist / leg1;
      return Offset.lerp(a, pStart, local)!;
    }
    if (dist <= leg1 + curveLen) {
      final local = curveLen == 0 ? 0.0 : (dist - leg1) / curveLen;
      // Quadratic bezier: pStart → elbow (control) → pEnd.
      final mt = 1 - local;
      return Offset(
        mt * mt * pStart.dx +
            2 * mt * local * elbow.dx +
            local * local * pEnd.dx,
        mt * mt * pStart.dy +
            2 * mt * local * elbow.dy +
            local * local * pEnd.dy,
      );
    }
    final local = leg2 == 0 ? 1.0 : (dist - leg1 - curveLen) / leg2;
    return Offset.lerp(pEnd, b, local)!;
  }

  /// Logical-canvas radius for the rounded corner in [_walkOrthogonal].
  /// Around 40 reads as "Numi banks into the turn" without cutting the
  /// corner visibly off the painted path.
  static const double _cornerRadius = 40;

  // ---------------------------------------------------------------------------
  // Visual progress for painter tints.
  // ---------------------------------------------------------------------------

  double get _decoyPathProgress {
    if (_committedDoor != _DoorKind.decoy) return 0.0;
    return _autoWalkCtrl.value;
  }

  double get _altExitPathProgress {
    if (_committedDoor != _DoorKind.altExit) return 0.0;
    return _autoWalkCtrl.value;
  }

  /// Show the full correct corridor + next-room disc only after the player
  /// commits to a real exit (correct or altExit). Until then all three
  /// corridors look like stubs heading into fog so the player can't tell
  /// the real exits from the decoy by sight.
  bool get _revealNext =>
      _committedDoor == _DoorKind.correct ||
      _committedDoor == _DoorKind.altExit;

  // ---------------------------------------------------------------------------
  // Game over → Retry / Home
  // ---------------------------------------------------------------------------

  /// Restart the current level from checkpoint 1. Invoked from the pause
  /// overlay's "Restart Level" button. Other levels' progress is untouched.
  void _retryLevel() {
    final level = _level;
    if (level == null) return;
    final start = level.rooms.firstWhere(
      (r) => r.isStart,
      orElse: () => level.rooms.first,
    );
    _autoWalkCtrl.reset();
    setState(() {
      _showInsight = false;
      _insightProblem = null;
      _insightWrongAnswer = '';
      _wrongDoor = null;
      _committedDoor = null;
      _openDoor = null;
      _backWalking = false;
      _decoyConsumed = false;
      _altExitConsumed = false;
      _correctProblem = null;
      _decoyProblem = null;
      _altExitProblem = null;
      _recentProblemIds.clear();
      _numiPos = Offset(start.x, start.y);
      _streak = 0;
      _starsEarned = 0;
    });
    ref.read(sessionProvider.notifier).startLevel(widget.levelId, start.id);
    _generateProblems();
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          SafeArea(
            child: FutureBuilder<void>(
              future: _contentReady,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const _PaperLoading();
                }
                final level = _level;
                if (level == null) {
                  return _LevelMissing(levelId: widget.levelId);
                }
                return _GameLayout(
                  mazeKey: _mazeKey,
                  level: level,
                  currentRoomIdx: _currentRoomIdx,
                  numiPos: _numiPos,
                  numiMood: _numiMood,
                  decoyPathProgress: _decoyPathProgress,
                  altExitPathProgress: _altExitPathProgress,
                  revealNext: _revealNext,
                  decoyConsumed: _decoyConsumed,
                  altExitConsumed: _altExitConsumed,
                  shakeController: _shake,
                  tapEnabled: _canPickCorridor,
                  onMazeTap: _onMazeTap,
                  pulse: _pulseCtrl,
                  cameraZoom: _currentZoom,
                  fogDepth: _currentFogDepth,
                  starsEarned: _starsEarned,
                  streak: _streak,
                  traversedRoomIds: ref.watch(sessionProvider).traversedRoomIds,
                );
              },
            ),
          ),
          Positioned.fill(
            child: MazeAmbience(onMotePop: _onMotePopped),
          ),
          Positioned.fill(
            child: ConfettiBurst(controller: _confetti),
          ),
          Positioned.fill(
            child: StarBurst(controller: _stars),
          ),
          if (_openDoor != null &&
              _problemForDoor(_openDoor!) != null &&
              !_showInsight &&
              !_showComplete &&
              _committedDoor == null)
            Positioned.fill(
              child: ProblemPopup(
                problem: _problemForDoor(_openDoor!)!,
                onSubmit: _submit,
                onClose: _closeProblemPopup,
              ),
            ),
          if (_showInsight && _insightProblem != null)
            Positioned.fill(
              child: InsightOverlay(
                problem: _insightProblem!,
                wrongAnswer: _insightWrongAnswer,
                onDismiss: _onInsightDismiss,
              ),
            ),
          if (_showIntro && _level != null)
            Positioned.fill(
              child: _IntroBanner(
                level: _level!,
                onSkip: _endIntro,
              ),
            ),
          // Pinned pause button in the top-left.
          if (!_showComplete)
            Positioned(
              top: 8,
              left: 12,
              child: SafeArea(
                child: PauseButton(
                  onTap: () => setState(() => _paused = true),
                ),
              ),
            ),
          // Pinned zoom toggle in the top-right.
          if (!_showComplete)
            Positioned(
              top: 8,
              right: 12,
              child: SafeArea(
                child: ZoomButton(
                  overview: _overviewMode,
                  onTap: () => _setOverview(!_overviewMode),
                ),
              ),
            ),
          if (_paused)
            Positioned.fill(
              child: PauseOverlay(
                onResume: () => setState(() => _paused = false),
                onRestart: () {
                  setState(() => _paused = false);
                  _retryLevel();
                },
                onExit: () {
                  setState(() => _paused = false);
                  context.go('/codex');
                },
              ),
            ),
          if (_showComplete && _level != null)
            Positioned.fill(
              child: _CompleteOverlay(
                level: _level!,
                playerPos: _numiPos,
                traversedRoomIds: ref.watch(sessionProvider).traversedRoomIds,
                onClose: () {
                  setState(() => _showComplete = false);
                  context.go('/codex');
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Game layout — HUD + corridor-tap maze.
//
// The maze is wrapped in a [LayoutBuilder] + [GestureDetector] so taps in
// widget coordinates can be reverse-transformed back to canvas coordinates
// (undoing the BoxFit.contain + camera-follow transform applied by the
// painter) and reported to the play screen for corridor hit-testing.
// ---------------------------------------------------------------------------

class _GameLayout extends ConsumerWidget {
  const _GameLayout({
    required this.mazeKey,
    required this.level,
    required this.currentRoomIdx,
    required this.numiPos,
    required this.numiMood,
    required this.decoyPathProgress,
    required this.altExitPathProgress,
    required this.revealNext,
    required this.decoyConsumed,
    required this.altExitConsumed,
    required this.shakeController,
    required this.tapEnabled,
    required this.onMazeTap,
    required this.pulse,
    required this.cameraZoom,
    required this.fogDepth,
    required this.starsEarned,
    required this.streak,
    required this.traversedRoomIds,
  });

  final GlobalKey mazeKey;
  final Level level;
  final int currentRoomIdx;
  final Offset numiPos;
  final NumiMood numiMood;
  final double decoyPathProgress;
  final double altExitPathProgress;
  final bool revealNext;
  final bool decoyConsumed;
  final bool altExitConsumed;
  final ShakeController shakeController;
  final bool tapEnabled;
  final ValueChanged<Offset> onMazeTap;
  final Animation<double> pulse;
  final double cameraZoom;
  final int fogDepth;
  final int starsEarned;
  final int streak;
  final List<String> traversedRoomIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: <Widget>[
        // Full-screen maze — no padding, no card frame. The world sprite
        // covers the entire viewport so the play surface reads as one
        // continuous environment instead of a window in a chrome.
        Positioned.fill(
          child: Shake(
            controller: shakeController,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: tapEnabled
                      ? (details) {
                          final canvasPos = _widgetToCanvas(
                            widgetPoint: details.localPosition,
                            widgetSize: size,
                            canvasW: level.canvas.width,
                            canvasH: level.canvas.height,
                            playerPos: numiPos,
                            cameraZoom: cameraZoom,
                          );
                          onMazeTap(canvasPos);
                        }
                      : null,
                  child: SizedBox(
                    key: mazeKey,
                    child: MazeView(
                      level: level,
                      currentRoomIdx: currentRoomIdx,
                      playerPos: numiPos,
                      numiMood: numiMood,
                      decoyPathProgress: decoyPathProgress,
                      altExitPathProgress: altExitPathProgress,
                      revealNext: revealNext,
                      decoyConsumed: decoyConsumed,
                      altExitConsumed: altExitConsumed,
                      fogDepth: fogDepth,
                      cameraZoom: cameraZoom,
                      pulse: pulse,
                      traversedRoomIds: traversedRoomIds,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // HUD as a floating translucent strip at the top. Sits over the
        // maze instead of eating vertical space.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: false,
            child: Hud(
              level: level,
              starsEarned: starsEarned,
              streak: streak,
              floating: true,
            ),
          ),
        ),
      ],
    );
  }
}

/// Reverse of MazePainter's camera + BoxFit.contain transform. Given a tap
/// point in widget pixels, returns the corresponding canvas-logical point so
/// PlayScreen can hit-test it against the corridor zones.
Offset _widgetToCanvas({
  required Offset widgetPoint,
  required Size widgetSize,
  required double canvasW,
  required double canvasH,
  required Offset playerPos,
  required double cameraZoom,
}) {
  final zoom = cameraZoom <= 0 ? 1.0 : cameraZoom;
  final boxFitScale =
      (widgetSize.width / canvasW) < (widgetSize.height / canvasH)
          ? widgetSize.width / canvasW
          : widgetSize.height / canvasH;
  final boxFitDx = (widgetSize.width - canvasW * boxFitScale) / 2;
  final boxFitDy = (widgetSize.height - canvasH * boxFitScale) / 2;

  // Inverse BoxFit: widget → camera-space (pre-camera, post-BoxFit).
  final cameraX = (widgetPoint.dx - boxFitDx) / boxFitScale;
  final cameraY = (widgetPoint.dy - boxFitDy) / boxFitScale;

  // Camera-follow clamps the camera position so the view never reveals
  // empty space outside the canvas — match that here so tap coords don't
  // diverge from where the painter would have drawn.
  final halfW = canvasW / (2 * zoom);
  final halfH = canvasH / (2 * zoom);
  final camX = playerPos.dx.clamp(halfW, canvasW - halfW);
  final camY = playerPos.dy.clamp(halfH, canvasH - halfH);

  // Inverse camera: camera-space → canvas coordinates.
  final canvasX = (cameraX - canvasW / 2) / zoom + camX;
  final canvasY = (cameraY - canvasH / 2) / zoom + camY;
  return Offset(canvasX, canvasY);
}

// ---------------------------------------------------------------------------
// Level intro banner — top card showing the level name and "two exits" hint
// over the overview camera view of the whole map.
// ---------------------------------------------------------------------------

class _IntroBanner extends StatelessWidget {
  const _IntroBanner({required this.level, required this.onSkip});

  final Level level;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSkip,
      child: SafeArea(
        child: Stack(
          children: <Widget>[
            // Bottom-anchored card so the player sees the whole map first
            // and the banner doesn't cover the level. Glyph + name + the
            // "two ways out" hint, with a pulsing tap-to-start CTA.
            Positioned(
              left: 24,
              right: 24,
              bottom: 32,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: CodexCard(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.coral.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.coral.withValues(alpha: 0.45),
                            width: 2,
                          ),
                        ),
                        child: Text(
                          level.glyph,
                          style: AppText.headline.copyWith(
                            fontSize: 28,
                            color: AppColors.coral,
                            height: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              level.name,
                              style: AppText.headlineSmall.copyWith(
                                color: AppColors.textOnPaper,
                                fontSize: 22,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Two ways out — pick a door',
                              style: AppText.body.copyWith(
                                color: AppColors.textOnPaperDim,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'TAP TO START',
                              style: AppText.monoLabel.copyWith(
                                color: AppColors.coral,
                              ),
                            )
                                .animate(
                                  onPlay: (c) => c.repeat(reverse: true),
                                )
                                .fadeIn(duration: 800.ms),
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 320.ms).moveY(
                      begin: 16,
                      end: 0,
                      duration: 360.ms,
                      curve: Curves.easeOutCubic,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Level complete overlay
// ---------------------------------------------------------------------------

class _CompleteOverlay extends StatelessWidget {
  const _CompleteOverlay({
    required this.level,
    required this.playerPos,
    required this.traversedRoomIds,
    required this.onClose,
  });

  final Level level;
  final Offset playerPos;
  final List<String> traversedRoomIds;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    // Vista mode: the *whole map* fills the background at overview zoom
    // with the kid's inked-in path glowing across the world. The
    // celebration card sits compact at the bottom so the look-back is
    // the hero. Maze's fourth beat — "I see the whole now."
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: MazeView(
            level: level,
            currentRoomIdx: level.rooms.length - 1,
            playerPos: playerPos,
            cameraZoom: 1.0,
            fogDepth: 99,
            revealNext: false,
            traversedRoomIds: traversedRoomIds,
          ),
        ),
        // Soft parchment scrim toward the bottom so the card has a
        // readable surface without hiding the map.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    const Color(0x00000000),
                    AppColors.canvas.withValues(alpha: 0.0),
                    AppColors.canvas.withValues(alpha: 0.55),
                    AppColors.canvas.withValues(alpha: 0.85),
                  ],
                  stops: const <double>[0.0, 0.45, 0.72, 1.0],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: CodexCard(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'YOU FOUND THE WAY',
                        style:
                            AppText.monoLabel.copyWith(color: AppColors.coral),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        level.name,
                        style: AppText.headlineSmall.copyWith(
                          color: AppColors.textOnPaper,
                          fontSize: 22,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Look back at the trail.',
                        style: AppText.body.copyWith(
                          color: AppColors.textOnPaperDim,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          // Earned-glyph medal — a tangible saffron "coin"
                          // with a chunky ink rim and offset shadow, so
                          // clearing the chapter hands the kid a reward that
                          // reads as a prize, not a faint outline.
                          Container(
                            width: 60,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.saffron,
                              shape: BoxShape.circle,
                              border: Border.fromBorderSide(
                                BorderSide(
                                    color: AppColors.canvasLine, width: 3),
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.canvasLine,
                                  offset: Offset(0, 4),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Text(
                              level.glyph,
                              style: AppText.headline.copyWith(
                                fontSize: 30,
                                color: AppColors.textOnPaper,
                                height: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          const NumiMascot(
                            size: 60,
                            mood: NumiMood.celebrating,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      BrassButton(label: 'Return', onPressed: onClose),
                    ],
                  ),
                ).animate().fadeIn(delay: 320.ms, duration: 380.ms).moveY(
                      begin: 18,
                      end: 0,
                      delay: 320.ms,
                      duration: 380.ms,
                      curve: Curves.easeOutCubic,
                    ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Loading / missing-level fallbacks
// ---------------------------------------------------------------------------

class _PaperLoading extends StatelessWidget {
  const _PaperLoading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Text(
          'Loading…',
          style: AppText.body.copyWith(color: AppColors.textOnCanvasDim),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _LevelMissing extends StatelessWidget {
  const _LevelMissing({required this.levelId});

  final int levelId;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('CHAPTER · MISSING', style: AppText.monoLabel),
          const SizedBox(height: 8),
          Text('Level not found', style: AppText.headline),
          const SizedBox(height: 6),
          Text(
            'Level $levelId does not exist.',
            style: AppText.body.copyWith(color: AppColors.textOnCanvasDim),
          ),
          const SizedBox(height: 28),
          BrassButton(
            label: 'Pick another level',
            onPressed: () => context.go('/codex'),
          ),
        ],
      ),
    );
  }
}
