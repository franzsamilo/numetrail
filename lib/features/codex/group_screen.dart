import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/numi_mascot.dart';
import '../../ui/widgets/outlined_text.dart';

/// Sub-level picker for one operation group. Lists the three difficulty
/// rungs (Easy / Medium / Hard) for `groupId ∈ {'as', 'md'}`. Same look
/// as the home screen — cartoon backdrop + chunky paper tiles.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId, this.game = 'maze'});

  final String groupId;

  /// `'maze'` (default) or `'run'`. Run uses the same level names but maze
  /// id + 100 for ids, routes to `/run/...`, and backs out to `/run`.
  final String game;

  bool get _isRun => game == 'run';

  static const Map<String, List<int>> _ids = <String, List<int>>{
    'as': <int>[11, 12, 13],
    'md': <int>[21, 22, 23],
  };

  static const Map<String, List<String>> _names = <String, List<String>>{
    'as': <String>['Sunny Steps', 'River Rapids', 'Cloud Climb'],
    'md': <String>['Forest Trail', 'Cave Crystals', 'Mountain Peak'],
  };

  static const List<String> _difficulties = <String>['EASY', 'MEDIUM', 'HARD'];

  String get _title => groupId == 'as' ? 'Add & Subtract' : 'Multiply & Divide';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mazeIds = _ids[groupId] ?? const <int>[];
    // Run ids share the level list but live in the 110–129 band (maze + 100),
    // so completion + best-time bookkeeping stays in the same player state.
    final ids = _isRun
        ? mazeIds.map((id) => id + 100).toList(growable: false)
        : mazeIds;
    final names = _names[groupId] ?? const <String>[];
    final done = ref.watch(playerProvider.select((p) => p.levelsCompleted));
    final clearedCount = ids.where(done.contains).length;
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
                  // Kicker + mascot
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  _isRun
                                      ? 'TRAIL RUN · ${groupId.toUpperCase()}'
                                      : 'GROUP · ${groupId.toUpperCase()}',
                                  style: AppText.monoLabel,
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.saffron
                                        .withValues(alpha: 0.30),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: AppColors.saffronDeep
                                          .withValues(alpha: 0.55),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    '$clearedCount / ${ids.length}',
                                    style: AppText.monoLabel.copyWith(
                                      color: AppColors.textOnPaper,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ).animate().fadeIn(duration: 240.ms),
                            const SizedBox(height: 8),
                            OutlinedText(
                              _title,
                              style: AppText.cartoonTitle,
                              maxLines: 2,
                            )
                                .animate()
                                .fadeIn(delay: 80.ms, duration: 400.ms)
                                .moveY(begin: -4, end: 0, duration: 400.ms),
                            const SizedBox(height: 6),
                            Text(
                              'Pick your level.',
                              style: AppText.body.copyWith(
                                color: AppColors.textOnCanvasDim,
                              ),
                            ).animate().fadeIn(delay: 180.ms, duration: 400.ms),
                          ],
                        ),
                      ),
                      const NumiMascot(size: 84),
                    ],
                  ),
                  const SizedBox(height: 22),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'LEVELS',
                        style: AppText.monoLabel,
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          context.go('/lesson/$groupId');
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.paper,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.canvasLine, width: 1),
                          ),
                          child: Text(
                            '🎬  Replay Lesson',
                            style: AppText.monoLabel.copyWith(
                              color: AppColors.coral,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 14),

                  for (var i = 0; i < ids.length; i++) ...<Widget>[
                    _SubLevelTile(
                      id: ids[i],
                      label: names[i],
                      difficulty: _difficulties[i],
                      cleared: done.contains(ids[i]),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context
                            .go(_isRun ? '/run/${ids[i]}' : '/play/${ids[i]}');
                      },
                    )
                        .animate()
                        .fadeIn(delay: (240 + i * 140).ms, duration: 360.ms)
                        .moveY(begin: 10, end: 0, duration: 360.ms),
                    const SizedBox(height: 14),
                  ],

                  const SizedBox(height: 12),
                  BackLink(onTap: () => context.go(_isRun ? '/run' : '/codex')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubLevelTile extends StatefulWidget {
  const _SubLevelTile({
    required this.id,
    required this.label,
    required this.difficulty,
    required this.cleared,
    required this.onTap,
  });

  final int id;
  final String label;
  final String difficulty;
  final bool cleared;
  final VoidCallback onTap;

  @override
  State<_SubLevelTile> createState() => _SubLevelTileState();
}

class _SubLevelTileState extends State<_SubLevelTile> {
  bool _pressed = false;

  Color _difficultyBadge() {
    switch (widget.difficulty) {
      case 'EASY':
        return AppColors.success;
      case 'MEDIUM':
        return AppColors.saffron;
      case 'HARD':
      default:
        return AppColors.coral;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.label}, ${widget.difficulty}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.canvasLine, width: 3),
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
          child: Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _difficultyBadge(),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.canvasLine, width: 2),
                ),
                child: Text(
                  widget.difficulty,
                  style: AppText.monoLabel.copyWith(
                    color: AppColors.paper,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.label,
                  style: AppText.headlineSmall
                      .copyWith(color: AppColors.textOnPaper, fontSize: 22),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (widget.cleared)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.canvasLine, width: 2),
                  ),
                  child: Text(
                    '✓ DONE',
                    style: AppText.monoLabel.copyWith(
                      color: AppColors.paper,
                      fontSize: 10,
                    ),
                  ),
                )
              else
                Text(
                  '→',
                  style: AppText.headline.copyWith(
                    fontSize: 24,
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
