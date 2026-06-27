import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/content/content_loader.dart';
import '../../core/types/echo.dart';
import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/prompt_text.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/numi_mascot.dart';
import '../../ui/widgets/outlined_text.dart';

/// "Echo rooms" — every wrong answer the player produced surfaces here as
/// an [Echo] card with the problem prompt + explanation, ready for review.
class ReflectionScreen extends ConsumerStatefulWidget {
  const ReflectionScreen({super.key});

  @override
  ConsumerState<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends ConsumerState<ReflectionScreen> {
  late final Future<void> _contentReady;

  @override
  void initState() {
    super.initState();
    _contentReady = ContentLoader.instance.load();
  }

  /// Look the problem up across all loaded pools by id.
  Problem? _findProblem(String id) {
    for (final entry in ContentLoader.instance.poolNames) {
      for (final p in ContentLoader.instance.problemPool(entry)) {
        if (p.id == id) return p;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final echoes = ref.watch(playerProvider.select((p) => p.echoes));

    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: FutureBuilder<void>(
              future: _contentReady,
              builder: (context, snap) {
                final loaded = snap.connectionState == ConnectionState.done;
                return SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: 12),
                      Text(
                        'CHAPTER · MISTAKES',
                        style: AppText.monoLabel
                            .copyWith(color: AppColors.coral),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text('Review Mistakes', style: AppText.headline),
                      const SizedBox(height: 4),
                      Text(
                        '${echoes.length} ${echoes.length == 1 ? "mistake" : "mistakes"} to review',
                        style: AppText.body.copyWith(
                          color: AppColors.textOnCanvasDim,
                        ),
                      ),
                      const SizedBox(height: 22),
                      if (echoes.isEmpty)
                        const _EmptyState()
                      else if (!loaded)
                        const _Loading()
                      else
                        for (var i = 0; i < echoes.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _EchoCard(
                              order: echoes.length - i,
                              echo: echoes.reversed.toList()[i],
                              problem: _findProblem(
                                echoes.reversed.toList()[i].problemId,
                              ),
                              onMarkReviewed: () => ref
                                  .read(playerProvider.notifier)
                                  .markEchoReviewed(
                                    echoes.reversed.toList()[i].problemId,
                                  ),
                            ),
                          ),
                      const SizedBox(height: 18),
                      BackLink(onTap: () => context.go('/')),
                      const SizedBox(height: 8),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        'Loading…',
        style: AppText.body.copyWith(color: AppColors.textOnCanvas),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return CodexCard(
      seed: 31,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Column(
        children: <Widget>[
          const NumiMascot(size: 88, mood: NumiMood.thinking),
          const SizedBox(height: 12),
          OutlinedText(
            'No mistakes yet',
            style: AppText.cartoonTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'When you get one wrong, it will show up here so you can try it again.',
            style: AppText.body.copyWith(color: AppColors.textOnPaper),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _EchoCard extends StatelessWidget {
  const _EchoCard({
    required this.order,
    required this.echo,
    required this.problem,
    required this.onMarkReviewed,
  });

  final int order;
  final Echo echo;
  final Problem? problem;
  final VoidCallback onMarkReviewed;

  String _orderTwoDigits() => order.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final skillLabel =
        problem?.skill.tag.toUpperCase() ?? echo.problemId.toUpperCase();
    return CodexCard(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: Text(
                  'MISTAKE ${_orderTwoDigits()}  ·  $skillLabel',
                  style: AppText.monoLabel.copyWith(
                    color: AppColors.textOnPaperDim,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (echo.reviewed)
                Text(
                  'DONE ✓',
                  style: AppText.monoLabel.copyWith(
                    color: AppColors.success,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (problem != null) ...<Widget>[
            PromptText(
              problem!.prompt,
              mathFontSize: 18,
              shortFontSize: 18,
              longFontSize: 17,
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: 14),
            Text(
              'Your answer: ${echo.wrongAnswer}',
              style: AppText.numeral.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 12),
            PromptText(
              problem!.explanation,
              mathFontSize: 18,
              shortFontSize: 18,
              longFontSize: 17,
              textAlign: TextAlign.left,
            ),
          ] else
            Text(
              'Your answer: ${echo.wrongAnswer}',
              style: AppText.numeral.copyWith(color: AppColors.error),
            ),
          if (!echo.reviewed) ...<Widget>[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: BrassButton(
                label: 'Got it',
                minWidth: 120,
                height: 44,
                onPressed: onMarkReviewed,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
