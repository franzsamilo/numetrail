import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/numi_mascot.dart';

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
      color: AppColors.canvas.withValues(alpha: 0.86),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SingleChildScrollView(
        child: CodexCard(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const NumiMascot(size: 56, mood: NumiMood.sad, bob: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          "LET'S LOOK AT IT",
                          style: AppText.monoLabel
                              .copyWith(color: AppColors.coral),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Almost!',
                          style: AppText.headlineSmall
                              .copyWith(color: AppColors.textOnPaper),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.paperMuted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.canvasLine.withValues(alpha: 0.6),
                      width: 1),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Math.tex(
                    problem.prompt,
                    textStyle: AppText.numeral.copyWith(
                      fontSize: 22,
                      color: AppColors.textOnPaper,
                    ),
                    mathStyle: MathStyle.display,
                  ),
                ),
              ),
              if (wrongAnswer.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  'You said: $wrongAnswer',
                  style: AppText.body
                      .copyWith(color: AppColors.textOnPaperDim, fontSize: 14),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                problem.explanation,
                style: AppText.body.copyWith(
                  color: AppColors.textOnPaper,
                  fontSize: 15,
                  height: 1.45,
                ),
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
        ).animate().fadeIn(duration: 220.ms).scale(
              begin: const Offset(0.92, 0.92),
              end: const Offset(1, 1),
              duration: 260.ms,
              curve: Curves.easeOutCubic,
            ),
      ),
    );
  }
}
