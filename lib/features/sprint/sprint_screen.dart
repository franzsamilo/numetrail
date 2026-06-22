import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/audio/audio_service.dart';
import '../../core/content/content_loader.dart';
import '../../core/game/sprint_choices.dart';
import '../../core/game/sprint_levels.dart';
import '../../core/types/attempt_log.dart';
import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/prompt_text.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../state/sprint_provider.dart';
import '../../state/stats_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/numi_mascot.dart';
import '../../ui/widgets/outlined_text.dart';

/// `m:ss` for a run's elapsed / best time.
String formatSprintTime(int ms) {
  final totalSec = ms ~/ 1000;
  final m = totalSec ~/ 60;
  final s = totalSec % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Trail Run — the fast count-up fluency game. Pick a tile; Numi dashes a step
/// for every right answer. Ten problems, a clock that counts *up* (never down),
/// no lockout, no penalty. Wrong taps reveal the correct tile briefly, then the
/// run moves on; missed problems are reviewed at the end.
class SprintScreen extends StatefulWidget {
  const SprintScreen({super.key, required this.runId});

  final int runId;

  @override
  State<SprintScreen> createState() => _SprintScreenState();
}

class _SprintScreenState extends State<SprintScreen> {
  late final Future<void> _contentReady;

  @override
  void initState() {
    super.initState();
    _contentReady = ContentLoader.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop(worldMode: true)),
          SafeArea(
            child: FutureBuilder<void>(
              future: _contentReady,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: Text('Loading…', style: AppText.body),
                  );
                }
                return _SprintGame(runId: widget.runId);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SprintGame extends ConsumerStatefulWidget {
  const _SprintGame({required this.runId});

  final int runId;

  @override
  ConsumerState<_SprintGame> createState() => _SprintGameState();
}

class _SprintGameState extends ConsumerState<_SprintGame> {
  late List<List<String>> _tiles; // tiles per problem, computed once per run
  final Stopwatch _watch = Stopwatch();
  DateTime _shownAt = DateTime.now();
  Timer? _ticker;
  bool _tickerStarted = false;

  bool _locked = false;
  String? _flash; // the tile the player tapped
  bool _flashCorrect = false;
  NumiMood _numiMood = NumiMood.happy;
  bool _recorded = false;
  bool _isNewBest = false;

  String get _group => sprintGroup(widget.runId);

  @override
  void initState() {
    super.initState();
    _prepareRun();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The count-up clock is a periodic timer — only run it when animations are
    // enabled, so widget tests (which disable animations) never leave a pending
    // timer at teardown.
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (!reduce && !_tickerStarted) {
      _tickerStarted = true;
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _prepareRun() {
    final st = ref.read(sprintProvider(widget.runId));
    _tiles = <List<String>>[
      for (final p in st.problems) sprintChoicesFor(p),
    ];
    _watch
      ..reset()
      ..start();
    _shownAt = DateTime.now();
    _recorded = false;
    _isNewBest = false;
    _locked = false;
    _flash = null;
    _numiMood = NumiMood.happy;
    AudioService.instance.playMusic(MusicTrack.play);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _watch.stop();
    AudioService.instance.playMusic(MusicTrack.lobby);
    super.dispose();
  }

  void _onTile(String chosen) {
    if (_locked) return;
    final st = ref.read(sprintProvider(widget.runId));
    final p = st.current;
    if (p == null) return;

    final now = DateTime.now();
    final correct = chosen == p.answer.toString();
    final timeMs = now.difference(_shownAt).inMilliseconds;

    ref.read(statsProvider.notifier).append(
          AttemptLog(
            levelId: widget.runId,
            problemId: p.id,
            skill: p.skill,
            correct: correct,
            timeMs: timeMs,
            rankAtTime: 0, // not applicable to a sprint
            timestamp: now.millisecondsSinceEpoch,
          ),
        );
    HapticFeedback.selectionClick();
    AudioService.instance.sfx(correct ? SfxId.correct : SfxId.wrong);

    final wasLast = st.index >= st.total - 1;
    setState(() {
      _locked = true;
      _flash = chosen;
      _flashCorrect = correct;
      _numiMood = correct ? NumiMood.jump : NumiMood.wrong;
    });

    // Right answers flick by; wrong answers linger so the correct tile's
    // reveal registers. Under reduce-motion the reveal stays but is shortened.
    final reduce = MediaQuery.disableAnimationsOf(context);
    final delay = Duration(
      milliseconds: reduce ? (correct ? 120 : 400) : (correct ? 360 : 850),
    );
    Future<void>.delayed(delay, () {
      if (!mounted) return;
      ref.read(sprintProvider(widget.runId).notifier).answer(chosen);
      if (wasLast) _finish();
      setState(() {
        _locked = false;
        _flash = null;
        _numiMood = NumiMood.happy;
        _shownAt = DateTime.now();
      });
    });
  }

  void _finish() {
    if (_recorded) return;
    _recorded = true;
    _watch.stop();
    _ticker?.cancel();
    final elapsed = _watch.elapsedMilliseconds;
    final prevBest =
        ref.read(playerProvider).bestSprintMs[widget.runId.toString()];
    _isNewBest = prevBest == null || elapsed < prevBest;
    ref.read(playerProvider.notifier).recordSprintResult(
          widget.runId,
          elapsed,
          completed: true,
        );
  }

  void _runAgain() {
    ref.read(sprintProvider(widget.runId).notifier).restart();
    setState(_prepareRun);
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(sprintProvider(widget.runId));
    if (st.problems.isEmpty) {
      return _EmptyRun(group: _group);
    }
    if (st.isDone) {
      final best = ref.watch(
        playerProvider.select((p) => p.bestSprintMs[widget.runId.toString()]),
      );
      return _ResultView(
        runId: widget.runId,
        correct: st.correct,
        total: st.total,
        elapsedMs: _watch.elapsedMilliseconds,
        bestMs: best,
        isNewBest: _isNewBest,
        missed: st.missed,
        onRunAgain: _runAgain,
        onExit: () => context.go('/run/group/$_group'),
      );
    }
    return _buildPlay(st);
  }

  Widget _buildPlay(SprintState st) {
    final p = st.current!;
    final tiles = _tiles[st.index];
    final answer = p.answer.toString();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Kicker + clock
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'TRAIL RUN · ${sprintLevelName(widget.runId).toUpperCase()}',
                  style: AppText.monoLabel.copyWith(color: AppColors.coral),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _ClockChip(label: formatSprintTime(_watch.elapsedMilliseconds)),
            ],
          ),
          const SizedBox(height: 12),
          _ProgressDots(total: st.total, done: st.index),
          const SizedBox(height: 6),
          Center(
            child: Semantics(
              label: 'Problem ${st.index + 1} of ${st.total}',
              child: Text(
                '${st.index + 1} / ${st.total}',
                style: AppText.monoLabel.copyWith(
                  color: AppColors.textOnCanvasDim,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: NumiMascot(
              size: 76,
              mood: _numiMood,
              walking: !_locked,
            ),
          ),
          const SizedBox(height: 12),
          // Prompt card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.canvasLine, width: 3),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: AppColors.canvasLine,
                  offset: Offset(0, 6),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Semantics(
              label: p.prompt,
              child: PromptText(p.prompt, color: AppColors.textOnPaper),
            ),
          ),
          const SizedBox(height: 18),
          for (final tile in tiles) ...<Widget>[
            _SprintTile(
              label: tile,
              state: _tileState(tile, answer),
              enabled: !_locked,
              onTap: () => _onTile(tile),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          BackLink(
            label: '←  quit run',
            onTap: () => context.go('/run/group/$_group'),
          ),
        ],
      ),
    );
  }

  _TileState _tileState(String tile, String answer) {
    if (!_locked) return _TileState.idle;
    if (tile == _flash) {
      return _flashCorrect ? _TileState.correct : _TileState.wrong;
    }
    // On a wrong answer, light up the correct tile so the player sees it.
    if (!_flashCorrect && tile == answer) return _TileState.correct;
    return _TileState.idle;
  }
}

enum _TileState { idle, correct, wrong }

class _SprintTile extends StatefulWidget {
  const _SprintTile({
    required this.label,
    required this.state,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final _TileState state;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_SprintTile> createState() => _SprintTileState();
}

class _SprintTileState extends State<_SprintTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    Color fill;
    Color border;
    Color text;
    switch (widget.state) {
      case _TileState.correct:
        fill = AppColors.success;
        border = AppColors.canvasLine;
        text = AppColors.paper;
      case _TileState.wrong:
        fill = AppColors.error;
        border = AppColors.canvasLine;
        text = AppColors.paper;
      case _TileState.idle:
        fill = _pressed ? AppColors.paperPressed : AppColors.paper;
        border = AppColors.canvasLine;
        text = AppColors.textOnPaper;
    }
    // Display uses a typographic minus so a "-5" tile matches the "−5" prompt.
    final display = widget.label.replaceAll('-', '−');

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown:
            widget.enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel:
            widget.enabled ? () => setState(() => _pressed = false) : null,
        onTap: widget.enabled
            ? () {
                setState(() => _pressed = false);
                widget.onTap();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 3),
            boxShadow: (widget.state == _TileState.idle && !_pressed)
                ? const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.canvasLine,
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              display,
              style: AppText.numeralLarge.copyWith(
                fontSize: 24,
                color: text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClockChip extends StatelessWidget {
  const _ClockChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.canvasLine, width: 2),
      ),
      child: Semantics(
        label: 'Time $label',
        child: Text(
          label,
          style: AppText.numeral.copyWith(
            color: AppColors.textOnPaper,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.total, required this.done});
  final int total;
  final int done;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (var i = 0; i < total; i++) ...<Widget>[
          Expanded(
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: i < done ? AppColors.success : AppColors.canvasMuted,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: AppColors.canvasLine.withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
            ),
          ),
          if (i < total - 1) const SizedBox(width: 4),
        ],
      ],
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.runId,
    required this.correct,
    required this.total,
    required this.elapsedMs,
    required this.bestMs,
    required this.isNewBest,
    required this.missed,
    required this.onRunAgain,
    required this.onExit,
  });

  final int runId;
  final int correct;
  final int total;
  final int elapsedMs;
  final int? bestMs;
  final bool isNewBest;
  final List<Problem> missed;
  final VoidCallback onRunAgain;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: NumiMascot(size: 96, mood: NumiMood.celebrating)
                .animate()
                .scale(
                  begin: const Offset(0.6, 0.6),
                  end: const Offset(1, 1),
                  duration: 420.ms,
                  curve: Curves.easeOutCubic,
                )
                .fadeIn(duration: 300.ms),
          ),
          const SizedBox(height: 12),
          Center(
            child: OutlinedText(
              'Trail cleared!',
              style: AppText.cartoonTitle,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _StatTile(
                  label: 'CORRECT',
                  value: '$correct / $total',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'TIME',
                  value: formatSprintTime(elapsedMs),
                ),
              ),
            ],
          ),
          if (isNewBest) ...<Widget>[
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.canvasLine, width: 2),
                ),
                child: Text(
                  '★ NEW BEST!',
                  style: AppText.monoLabel.copyWith(color: AppColors.paper),
                ),
              ),
            ),
          ],
          if (bestMs != null) ...<Widget>[
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Best time: ${formatSprintTime(bestMs!)}',
                style: AppText.monoLabel.copyWith(
                  color: AppColors.textOnCanvasDim,
                ),
              ),
            ),
          ],
          if (missed.isNotEmpty) ...<Widget>[
            const SizedBox(height: 22),
            Text(
              "LET'S CHECK THESE",
              style: AppText.monoLabel.copyWith(color: AppColors.coral),
            ),
            const SizedBox(height: 10),
            for (final p in missed) ...<Widget>[
              CodexCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    PromptText(
                      p.prompt,
                      color: AppColors.textOnPaper,
                      textAlign: TextAlign.left,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p.explanation,
                      style: AppText.body.copyWith(
                        color: AppColors.textOnPaper,
                        fontSize: 14,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          const SizedBox(height: 18),
          Center(child: BrassButton(label: 'Run Again', onPressed: onRunAgain)),
          const SizedBox(height: 14),
          BackLink(label: '←  back to levels', onTap: onExit),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.canvasLine, width: 2.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.canvasLine,
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Text(
            label,
            style: AppText.monoLabel.copyWith(
              color: AppColors.textOnPaperDim,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppText.numeralLarge.copyWith(
              color: AppColors.textOnPaper,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRun extends StatelessWidget {
  const _EmptyRun({required this.group});
  final String group;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('No problems available.', style: AppText.body),
            const SizedBox(height: 16),
            BackLink(
              label: '←  back to levels',
              onTap: () => context.go('/run/group/$group'),
            ),
          ],
        ),
      ),
    );
  }
}
