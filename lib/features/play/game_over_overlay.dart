import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/prompt_text.dart';
import '../../design/typography.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';

/// Sudden-death overlay shown when the player gets a maze checkpoint wrong.
///
/// Shows the problem, what they typed, the correct answer, and the
/// explanation. Two CTAs: Try Again (restart this level from checkpoint 1)
/// and Home (back to the codex).
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    super.key,
    required this.problem,
    required this.wrongAnswer,
    required this.elapsedSeconds,
    required this.checkpointsCleared,
    required this.totalCheckpoints,
    required this.onRetry,
    required this.onHome,
  });

  final Problem problem;
  final String wrongAnswer;
  final int elapsedSeconds;
  final int checkpointsCleared;
  final int totalCheckpoints;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  String get _elapsed {
    final mm = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  String _formattedCorrect() {
    final a = problem.answer;
    if (a == null) return '—';
    return a.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvas.withValues(alpha: 0.92),
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 640, maxWidth: 460),
          child: CodexCard(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'GAME OVER',
                      style: AppText.monoLabel.copyWith(
                        color: AppColors.error,
                        letterSpacing: 3.0,
                      ),
                    ),
                    Text(
                      _elapsed,
                      style: AppText.numeral.copyWith(
                        color: AppColors.textOnPaperDim,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'You took a wrong turn.',
                  style: AppText.headlineSmall.copyWith(
                    color: AppColors.textOnPaper,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$checkpointsCleared of $totalCheckpoints checkpoints cleared.',
                  style: AppText.body.copyWith(
                    color: AppColors.textOnPaperDim,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _SectionLabel(label: 'THE PROBLEM'),
                        const SizedBox(height: 6),
                        PromptText(problem.prompt, mathFontSize: 19),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: _AnswerBlock(
                                label: 'YOUR ANSWER',
                                value: wrongAnswer.isEmpty ? '—' : wrongAnswer,
                                accent: AppColors.error,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _AnswerBlock(
                                label: 'CORRECT',
                                value: _formattedCorrect(),
                                accent: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _SectionLabel(label: 'WHY'),
                        const SizedBox(height: 6),
                        PromptText(
                          problem.explanation,
                          mathFontSize: 17,
                          shortFontSize: 17,
                          longFontSize: 16,
                          textAlign: TextAlign.left,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BrassButton(
                        label: 'Try Again',
                        onPressed: onRetry,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BrassButton(
                        label: 'Home',
                        onPressed: onHome,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(duration: 260.ms).scale(
                begin: const Offset(0.92, 0.92),
                end: const Offset(1, 1),
                duration: 280.ms,
                curve: Curves.easeOutCubic,
              ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppText.monoLabel.copyWith(
        color: AppColors.textOnPaperDim,
        fontSize: 11,
        letterSpacing: 2.0,
      ),
    );
  }
}

class _AnswerBlock extends StatelessWidget {
  const _AnswerBlock({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.paperMuted,
        border: Border(
          left: BorderSide(color: accent, width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: AppText.monoLabel.copyWith(
              color: AppColors.textOnPaperDim,
              fontSize: 10,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 2),
          PromptText(
            value,
            mathFontSize: 18,
            shortFontSize: 18,
            longFontSize: 16,
            textAlign: TextAlign.left,
          ),
        ],
      ),
    );
  }
}
