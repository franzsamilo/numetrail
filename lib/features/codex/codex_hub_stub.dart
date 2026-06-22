// Filename retained for git history; this is the level picker.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/motion.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';

class _GroupInfo {
  const _GroupInfo({
    required this.groupId,
    required this.order,
    required this.name,
    required this.subtitle,
    required this.tone,
    required this.levelIds,
  });

  final String groupId;
  final int order;
  final String name;
  final String subtitle;
  final _Tone tone;
  final List<int> levelIds;
}

enum _Tone { coral, paper, canvas }

const List<_GroupInfo> _groups = <_GroupInfo>[
  _GroupInfo(
    groupId: 'as',
    order: 1,
    name: 'Add & Subtract',
    subtitle: 'Three rungs: Easy, Medium, Hard.',
    tone: _Tone.coral,
    levelIds: <int>[11, 12, 13],
  ),
  _GroupInfo(
    groupId: 'md',
    order: 2,
    name: 'Multiply & Divide',
    subtitle: 'Three rungs: Easy, Medium, Hard.',
    tone: _Tone.paper,
    levelIds: <int>[21, 22, 23],
  ),
];

class CodexHubScreen extends ConsumerWidget {
  const CodexHubScreen({super.key, this.game = 'maze'});

  /// `'maze'` (default) or `'run'`. Switches the picker between the two games:
  /// run navigates to `/run/...` and counts run ids (maze id + 100).
  final String game;

  bool get _isRun => game == 'run';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  // Kicker
                  Text(
                    _isRun ? 'TRAIL RUN · LEVELS' : 'CHAPTER · LEVELS',
                    style: AppText.monoLabel,
                    overflow: TextOverflow.ellipsis,
                  ).animate().fadeIn(duration: 400.ms),
                  const SizedBox(height: 8),
                  Text(
                    'Pick a Group',
                    style: AppText.headline,
                  )
                      .animate()
                      .fadeIn(delay: 100.ms, duration: 500.ms)
                      .moveY(begin: -6, end: 0, duration: 500.ms),
                  const SizedBox(height: 6),
                  Text(
                    _isRun
                        ? 'Two groups. Three rungs each. Beat the clock.'
                        : 'Two chapters. Three rungs each.',
                    style: AppText.body.copyWith(
                      color: AppColors.textOnCanvasDim,
                    ),
                  ).animate().fadeIn(delay: 180.ms, duration: 500.ms),
                  const SizedBox(height: 22),

                  // Group blocks
                  for (var i = 0; i < _groups.length; i++) ...<Widget>[
                    Consumer(
                      builder: (context, ref, _) {
                        final done = ref.watch(
                            playerProvider.select((p) => p.levelsCompleted));
                        // Run completion lives in the same list under run ids
                        // (maze id + 100); the maze counts the raw maze ids.
                        final cleared = _groups[i]
                            .levelIds
                            .map((id) => _isRun ? id + 100 : id)
                            .where(done.contains)
                            .length;
                        return _GroupBlock(
                          info: _groups[i],
                          cleared: cleared,
                          game: game,
                        );
                      },
                    )
                        .animate()
                        .fadeIn(
                          delay: (260 + i * 130).ms,
                          duration: 500.ms,
                        )
                        .moveY(begin: 10, end: 0, duration: 500.ms),
                    const SizedBox(height: 14),
                  ],
                  const SizedBox(height: 20),

                  // Bonus link, small — Sets cohort (Grade 7 MELC track).
                  // Maze-only: it routes to /play/1 (a maze level).
                  if (!_isRun) ...<Widget>[
                    Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          context.go('/play/1');
                        },
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 14),
                          child: Text(
                            'BONUS · SETS  →',
                            style: AppText.monoLabel.copyWith(
                              color: AppColors.textOnCanvasDim,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ).animate().fadeIn(delay: 720.ms),
                    const SizedBox(height: 8),
                  ],

                  // Back link (shared widget — 48 dp tap target)
                  BackLink(onTap: () => context.go('/'))
                      .animate()
                      .fadeIn(delay: 780.ms),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Editorial level block — big number, headline, subtitle, arrow.
// Three tones (coral / paper / canvas) so the lineup has visual rhythm.
// ---------------------------------------------------------------------------

class _GroupBlock extends StatefulWidget {
  const _GroupBlock({
    required this.info,
    required this.cleared,
    required this.game,
  });

  final _GroupInfo info;
  final int cleared;
  final String game;

  @override
  State<_GroupBlock> createState() => _GroupBlockState();
}

class _GroupBlockState extends State<_GroupBlock> {
  bool _pressed = false;

  ({Color fill, Color text, Color number, Color accent}) _palette() {
    switch (widget.info.tone) {
      case _Tone.coral:
        return (
          fill: _pressed ? AppColors.coralDeep : AppColors.coral,
          text: AppColors.textOnPaper,
          number: AppColors.paper.withValues(alpha: 0.40),
          accent: AppColors.paper,
        );
      case _Tone.paper:
        return (
          fill: _pressed ? AppColors.paperPressed : AppColors.paper,
          text: AppColors.textOnPaper,
          number: AppColors.coral.withValues(alpha: 0.40),
          accent: AppColors.coral,
        );
      case _Tone.canvas:
        return (
          fill: _pressed ? AppColors.canvas : AppColors.canvasMuted,
          text: AppColors.textOnCanvas,
          number: AppColors.saffron.withValues(alpha: 0.55),
          accent: AppColors.saffron,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final palette = _palette();
    return Semantics(
      button: true,
      label: 'Play ${info.name}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _pressed = false);
          final base = widget.game == 'run' ? '/run/group' : '/codex/group';
          context.go('$base/${info.groupId}');
        },
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.ease,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            color: palette.fill,
            border: Border(
              left: BorderSide(color: palette.accent, width: 6),
            ),
            boxShadow: _pressed
                ? const <BoxShadow>[]
                : const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.shadow,
                      offset: Offset(0, 8),
                      blurRadius: 18,
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 60,
                child: Text(
                  '0${info.order}',
                  style: AppText.sectionNumber.copyWith(
                    color: palette.number,
                    fontSize: 56,
                    height: 0.9,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      info.name,
                      style: AppText.monoLabelLarge.copyWith(
                        color: palette.text,
                        fontSize: 18,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      info.subtitle,
                      style: AppText.body.copyWith(
                        color: palette.text.withValues(alpha: 0.75),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: <Widget>[
                        for (var i = 0; i < info.levelIds.length; i++)
                          Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: i < widget.cleared
                                  ? AppColors.success
                                  : palette.text.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette.text.withValues(alpha: 0.45),
                                width: 1.5,
                              ),
                            ),
                          ),
                        Text(
                          '${widget.cleared} / ${info.levelIds.length}',
                          style: AppText.monoLabel.copyWith(
                            color: palette.text.withValues(alpha: 0.75),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '→',
                style: AppText.headline.copyWith(
                  fontSize: 24,
                  color: palette.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
