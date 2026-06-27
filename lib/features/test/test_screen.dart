import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/content/content_loader.dart';
import '../../core/types/attempt_log.dart';
import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../state/stats_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/animated_counter.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/confetti_burst.dart';
import '../../ui/widgets/numi_mascot.dart';
import '../../ui/widgets/outlined_text.dart';
import '../play/problem_panel.dart';

const String _testPoolName = 'erunt_test';

/// Pre- and post-test screen — same 15 questions, different `type`.
///
/// Every answer is appended to the stats stream so the CSV captures per-
/// question data. We tag test attempts with `levelId = -1` (pre) or `-2`
/// (post) so researchers can filter them out of in-game stats.
class TestScreen extends ConsumerStatefulWidget {
  const TestScreen({super.key, required this.type});

  /// 'pre' or 'post'.
  final String type;

  bool get isPre => type == 'pre';
  bool get isPost => type == 'post';

  @override
  ConsumerState<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends ConsumerState<TestScreen> {
  late final Future<void> _ready;
  List<Problem> _pool = const <Problem>[];
  int _index = 0;
  int _correctCount = 0;
  int _problemStartMs = 0;
  bool _done = false;
  final ConfettiBurstController _confetti = ConfettiBurstController();

  @override
  void initState() {
    super.initState();
    _ready = _loadPool();
  }

  Future<void> _loadPool() async {
    await ContentLoader.instance.load();
    if (!mounted) return;
    setState(() {
      _pool = ContentLoader.instance.problemPool(_testPoolName);
      _problemStartMs = DateTime.now().millisecondsSinceEpoch;
    });
  }

  bool _isCorrect(Problem p, String ans) {
    if (p.type == 'numeric') {
      final entered = num.tryParse(ans.trim());
      if (entered == null) return false;
      if (p.answer is num) return entered == p.answer;
      final parsed = num.tryParse(p.answer.toString().trim());
      return parsed != null && entered == parsed;
    }
    return ans.trim() == p.answer.toString().trim();
  }

  void _submit(String ans) {
    if (_done || _pool.isEmpty) return;
    final problem = _pool[_index];
    final correct = _isCorrect(problem, ans);
    final now = DateTime.now().millisecondsSinceEpoch;

    ref.read(statsProvider.notifier).append(
          AttemptLog(
            levelId: widget.isPre ? -1 : -2,
            problemId: problem.id,
            skill: problem.skill,
            correct: correct,
            timeMs: now - _problemStartMs,
            rankAtTime: 0,
            timestamp: now,
          ),
        );

    final next = _index + 1;
    final newCorrect = _correctCount + (correct ? 1 : 0);
    if (correct) _confetti.burst();
    if (next >= _pool.length) {
      if (widget.isPre) {
        ref.read(playerProvider.notifier).recordPreTestScore(newCorrect);
      } else {
        ref.read(playerProvider.notifier).recordPostTestScore(newCorrect);
      }
      setState(() {
        _correctCount = newCorrect;
        _done = true;
      });
      // Big celebration on completion.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _confetti.burst();
      });
    } else {
      setState(() {
        _correctCount = newCorrect;
        _index = next;
        _problemStartMs = now;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!(widget.isPre || widget.isPost)) {
      return _InvalidType(type: widget.type);
    }
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: FutureBuilder<void>(
              future: _ready,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const _PaperLoading();
                }
                if (_pool.isEmpty) {
                  return _TestMissing(type: widget.type);
                }
                if (_done) {
                  return _TestResults(
                    type: widget.type,
                    correct: _correctCount,
                    total: _pool.length,
                  );
                }
                return _TestQuestion(
                  type: widget.type,
                  index: _index,
                  total: _pool.length,
                  problem: _pool[_index],
                  onSubmit: _submit,
                );
              },
            ),
          ),
          Positioned.fill(
            child: ConfettiBurst(controller: _confetti),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _TestQuestion extends StatelessWidget {
  const _TestQuestion({
    required this.type,
    required this.index,
    required this.total,
    required this.problem,
    required this.onSubmit,
  });

  final String type;
  final int index;
  final int total;
  final Problem problem;
  final void Function(String) onSubmit;

  @override
  Widget build(BuildContext context) {
    final label = type == 'pre' ? 'Pre-Test' : 'Post-Test';
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'CHAPTER · ${label.toUpperCase()}',
                style: AppText.monoLabel,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(label, style: AppText.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Question ${index + 1} of $total',
                style: AppText.monoLabel.copyWith(
                  fontSize: 11,
                  color: AppColors.textOnCanvasDim,
                ),
              ),
              const SizedBox(height: 12),
              _ProgressBar(progress: (index + 1) / total),
            ],
          ),
        ),
        const Expanded(child: SizedBox()),
        ProblemPanel(
          // Each question gets a fresh ProblemPanel — keys on the id force
          // the numeric controller to reset between questions.
          key: ValueKey('test-q-${problem.id}'),
          problem: problem,
          onSubmit: onSubmit,
          showMeta: false,
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Progress ${(progress * 100).round()}%',
      child: Container(
        height: 9,
        decoration: BoxDecoration(
          color: AppColors.paperMuted,
          border: Border.all(color: AppColors.canvasLine, width: 1),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: progress.clamp(0.0, 1.0),
            child: Container(color: AppColors.coral),
          ),
        ),
      ),
    );
  }
}

class _TestResults extends StatelessWidget {
  const _TestResults({
    required this.type,
    required this.correct,
    required this.total,
  });

  final String type;
  final int correct;
  final int total;

  @override
  Widget build(BuildContext context) {
    final label = type == 'pre' ? 'Pre-Test' : 'Post-Test';
    final pct = total == 0 ? 0 : (correct * 100 / total).round();
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: CodexCard(
          padding: const EdgeInsets.fromLTRB(26, 28, 26, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'CHAPTER · DONE',
                style: AppText.monoLabel.copyWith(color: AppColors.coral),
              ),
              const SizedBox(height: 8),
              Text(
                'Test Complete',
                style: AppText.headline.copyWith(color: AppColors.textOnPaper),
              ),
              const SizedBox(height: 4),
              Text(
                '$label score',
                style: AppText.body.copyWith(color: AppColors.textOnPaperDim),
              ),
              const SizedBox(height: 18),
              Center(
                child: NumiMascot(
                  size: 78,
                  mood: correct >= total / 2
                      ? NumiMood.celebrating
                      : NumiMood.happy,
                ).animate().fadeIn(delay: 100.ms, duration: 300.ms).scale(
                      begin: const Offset(0.5, 0.5),
                      end: const Offset(1, 1),
                      delay: 100.ms,
                      duration: 600.ms,
                      curve: Curves.elasticOut,
                    ),
              ),
              const SizedBox(height: 14),
              Center(
                child: AnimatedCounter(
                  value: correct,
                  duration: const Duration(milliseconds: 1100),
                  style: AppText.headline.copyWith(
                    fontSize: 80,
                    height: 1.0,
                    color: AppColors.coral,
                  ),
                ).animate().fadeIn(delay: 150.ms, duration: 500.ms),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'OF $total  ·  $pct%',
                  style: AppText.monoLabel.copyWith(
                    color: AppColors.textOnPaperDim,
                  ),
                ).animate().fadeIn(delay: 700.ms),
              ),
              const SizedBox(height: 26),
              Center(
                child: BrassButton(
                  label: 'Return Home',
                  onPressed: () => context.go('/'),
                ),
              ).animate().fadeIn(delay: 900.ms),
            ],
          ),
        ).animate().fadeIn(duration: 280.ms).scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1, 1),
              duration: 320.ms,
              curve: Curves.easeOutCubic,
            ),
      ),
    );
  }
}

class _PaperLoading extends StatelessWidget {
  const _PaperLoading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Text(
          'Loading…',
          style: AppText.body.copyWith(color: AppColors.textOnCanvas),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _TestMissing extends StatelessWidget {
  const _TestMissing({required this.type});
  final String type;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const OutlinedText(
            'No questions',
            style: AppText.cartoonTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            'No $type-test questions are bundled with this build.',
            style: AppText.body.copyWith(color: AppColors.textOnCanvasDim),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Center(
            child: BrassButton(
              label: 'Back',
              onPressed: () => context.go('/'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InvalidType extends StatelessWidget {
  const _InvalidType({required this.type});
  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const OutlinedText(
                    'Unknown test',
                    style: AppText.cartoonTitle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No test type called "$type".',
                    style: AppText.body.copyWith(color: AppColors.textOnCanvasDim),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: BrassButton(
                      label: 'Back to Home',
                      onPressed: () => context.go('/'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
