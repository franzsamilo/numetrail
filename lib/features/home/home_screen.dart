import 'package:flutter/material.dart'
    show Colors, Dialog, Icons, Navigator, showDialog;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/motion.dart';
import '../../design/spacing.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/numi_mascot.dart';
import '../../ui/widgets/profile_chip.dart';

/// Editorial home screen.
///
/// Layout reads as a magazine cover: hairline kicker, large bold serif
/// title, a coral PLAY block as the single dominant element, then a
/// numbered list of secondary actions in mono. A teacher panel sits below
/// a `02 ─ FOR TEACHERS` divider. The intent is "this looks designed",
/// not "this looks like a worksheet."
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _nameCtrl;
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    final stored = ref.read(playerProvider).name;
    _nameCtrl = TextEditingController(text: stored);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commitName() {
    final n = _nameCtrl.text.trim();
    if (n.isEmpty) return;
    if (ref.read(playerProvider).name == n) return;
    ref.read(playerProvider.notifier).setName(n);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // -------- Profile chip header --------
                  Align(
                    alignment: Alignment.centerRight,
                    child: const ProfileChip()
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .moveX(begin: 8, end: 0, duration: 400.ms),
                  ),
                  const SizedBox(height: AppSpace.md),

                  // -------- Magazine kicker + title with Numi --------
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'NUMETRAIL · ISSUE 01',
                              style: AppText.monoLabel,
                              overflow: TextOverflow.ellipsis,
                            ).animate().fadeIn(duration: 400.ms),
                            const SizedBox(height: AppSpace.xs),
                            Text('Numetrail', style: AppText.headline)
                                .animate()
                                .fadeIn(delay: 120.ms, duration: 500.ms)
                                .moveY(begin: -6, end: 0, duration: 500.ms),
                            const SizedBox(height: 6),
                            Text(
                              'A math game for grade 7.',
                              style: AppText.body.copyWith(
                                color: AppColors.textOnCanvasDim,
                              ),
                            ).animate().fadeIn(
                                  delay: 200.ms,
                                  duration: 500.ms,
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const NumiMascot(size: 76)
                          .animate()
                          .fadeIn(delay: 80.ms, duration: 500.ms)
                          .scale(
                            begin: const Offset(0.6, 0.6),
                            end: const Offset(1, 1),
                            delay: 80.ms,
                            duration: 600.ms,
                            curve: Curves.elasticOut,
                          ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xl),

                  // -------- Name field as an editorial block --------
                  _NameBlock(
                    controller: _nameCtrl,
                    focus: _focus,
                    onSubmit: _commitName,
                  ).animate().fadeIn(delay: 280.ms, duration: 500.ms),
                  const SizedBox(height: AppSpace.xxl),

                  // -------- Primary actions: two big game blocks --------
                  _GroupPlayBlock(
                    order: '01',
                    title: 'THE MAZE',
                    subtitle: 'Explore the map',
                    backgroundColor: AppColors.coral,
                    textColor: AppColors.paper,
                    onTap: () {
                      _commitName();
                      context.go('/codex');
                    },
                  )
                      .animate()
                      .fadeIn(delay: 360.ms, duration: 500.ms)
                      .moveY(begin: 12, end: 0, duration: 500.ms),
                  const SizedBox(height: AppSpace.md),
                  _GroupPlayBlock(
                    order: '02',
                    title: 'TRAIL RUN',
                    subtitle: 'Race the clock',
                    backgroundColor: AppColors.saffron,
                    textColor: AppColors.textOnPaper,
                    onTap: () {
                      _commitName();
                      context.go('/run');
                    },
                  )
                      .animate()
                      .fadeIn(delay: 440.ms, duration: 500.ms)
                      .moveY(begin: 12, end: 0, duration: 500.ms),
                  const SizedBox(height: AppSpace.xl),

                  // -------- Progress trophy strip --------
                  const _ProgressStrip()
                      .animate()
                      .fadeIn(delay: 500.ms, duration: 400.ms),
                  const SizedBox(height: AppSpace.xl),

                  // -------- Numbered secondary actions --------
                  _NumberedAction(
                    number: '03',
                    label: 'All Levels',
                    onTap: () {
                      _commitName();
                      context.go('/codex');
                    },
                  ).animate().fadeIn(delay: 520.ms, duration: 400.ms),
                  const SizedBox(height: AppSpace.xxs),
                  _NumberedAction(
                    number: '04',
                    label: 'Progress',
                    onTap: () {
                      _commitName();
                      context.go('/journal');
                    },
                  ).animate().fadeIn(delay: 580.ms, duration: 400.ms),
                  const SizedBox(height: AppSpace.xxs),
                  _NumberedAction(
                    number: '05',
                    label: 'Review Mistakes',
                    onTap: () => context.go('/reflection'),
                  ).animate().fadeIn(delay: 640.ms, duration: 400.ms),
                  const SizedBox(height: AppSpace.xxs),
                  _NumberedAction(
                    number: '06',
                    label: 'Replay Lesson Videos',
                    onTap: () => _showReplayDialog(context),
                  ).animate().fadeIn(delay: 700.ms, duration: 400.ms),
                  const SizedBox(height: AppSpace.xxs),

                  // -------- Teacher section divider --------
                  const SizedBox(height: AppSpace.xxl),
                  const _SectionDivider(label: 'For Teachers')
                      .animate()
                      .fadeIn(delay: 640.ms, duration: 400.ms),
                  const SizedBox(height: AppSpace.md),
                  _TestRow(commitName: _commitName)
                      .animate()
                      .fadeIn(delay: 700.ms, duration: 400.ms),
                  const SizedBox(height: AppSpace.xxl),

                  // -------- Tiny footer --------
                  Center(
                    child: Text(
                      'NUMETRAIL  v1.0.0  ·  ANSC RESEARCH',
                      style: AppText.monoLabel.copyWith(
                        color: AppColors.cream300,
                        fontSize: 11,
                      ),
                    ),
                  ).animate().fadeIn(delay: 820.ms),
                  const SizedBox(height: AppSpace.xs),
                  Center(
                    child: GestureDetector(
                      onTap: () => context.go('/about'),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 18),
                        child: Text(
                          'about →',
                          style: AppText.body.copyWith(
                            color: AppColors.textOnCanvasDim,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 880.ms),
                  const SizedBox(height: AppSpace.sm),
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
// Name field as a flat editorial block — paper surface, mono label.
// ---------------------------------------------------------------------------

class _NameBlock extends StatelessWidget {
  const _NameBlock({
    required this.controller,
    required this.focus,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(
          left: BorderSide(color: AppColors.coral, width: 6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'YOUR NAME',
            style: AppText.monoLabel.copyWith(color: AppColors.textOnPaperDim),
          ),
          const SizedBox(height: AppSpace.xxs),
          EditableText(
            controller: controller,
            focusNode: focus,
            style: AppText.numeralLarge.copyWith(
              fontSize: 22,
              color: AppColors.textOnPaper,
              fontWeight: FontWeight.w700,
            ),
            cursorColor: AppColors.coral,
            backgroundCursorColor: AppColors.paperMuted,
            onSubmitted: (_) => onSubmit(),
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(40),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Group PLAY block — chunky cartoon tile with a big number, title, and
// subtitle. One tile per operation group (A&S, M&D) on the home screen.
// ---------------------------------------------------------------------------

class _GroupPlayBlock extends StatefulWidget {
  const _GroupPlayBlock({
    required this.order,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.textColor,
    required this.onTap,
  });

  final String order;
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  State<_GroupPlayBlock> createState() => _GroupPlayBlockState();
}

class _GroupPlayBlockState extends State<_GroupPlayBlock> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Play — ${widget.title.replaceAll('\n', ' ')}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.ease,
          // Press depresses the block into the page: it slides down by the
          // shadow's 6px as the shadow drops, instead of just losing its
          // shadow in place. Reads like a real chunky storybook button.
          transform: _pressed
              ? Matrix4.translationValues(0, 6, 0)
              : Matrix4.identity(),
          transformAlignment: Alignment.center,
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(AppSpace.radiusMd),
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 62,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: Text(
                    widget.order,
                    style: AppText.sectionNumber.copyWith(
                      color: widget.textColor.withValues(alpha: 0.42),
                      fontSize: 72,
                      height: 0.9,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      widget.title,
                      style: AppText.cartoonTitle.copyWith(
                        color: widget.textColor,
                        fontSize: 26,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      widget.subtitle,
                      style: AppText.body.copyWith(
                        color: widget.textColor.withValues(alpha: 0.85),
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '→',
                style: AppText.headline.copyWith(
                  fontSize: 26,
                  color: widget.textColor,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Numbered list row — "02 ─ Progress →"
// ---------------------------------------------------------------------------

class _NumberedAction extends StatefulWidget {
  const _NumberedAction({
    required this.number,
    required this.label,
    required this.onTap,
  });

  final String number;
  final String label;
  final VoidCallback onTap;

  @override
  State<_NumberedAction> createState() => _NumberedActionState();
}

class _NumberedActionState extends State<_NumberedAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.ease,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
          color: _pressed
              ? AppColors.canvasMuted
              : AppColors.canvas.withValues(alpha: 0),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 36,
                child: Text(
                  widget.number,
                  style: AppText.sectionNumberSmall,
                ),
              ),
              Container(width: 18, height: 2, color: AppColors.canvasLine),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.label,
                  style: AppText.headline.copyWith(
                    fontSize: 20,
                    color: AppColors.textOnCanvas,
                  ),
                ),
              ),
              Text(
                '→',
                style: AppText.headline.copyWith(
                  fontSize: 20,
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

// ---------------------------------------------------------------------------
// For Teachers — section divider + Pre/Post test row
// ---------------------------------------------------------------------------

class _SectionDivider extends StatelessWidget {
  const _SectionDivider({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppText.monoLabel.copyWith(color: AppColors.saffron),
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _TestRow extends ConsumerWidget {
  const _TestRow({required this.commitName});
  final VoidCallback commitName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pre = ref.watch(playerProvider.select((p) => p.preTestScore));
    final post = ref.watch(playerProvider.select((p) => p.postTestScore));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: BrassButton(
            label: pre == null ? 'Take Pre-Test' : 'Pre-Test ✓ ($pre / 16)',
            onPressed: () {
              commitName();
              context.go('/test/pre');
            },
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Center(
          child: BrassButton(
            label: post == null ? 'Take Post-Test' : 'Post-Test ✓ ($post / 16)',
            onPressed: () {
              commitName();
              context.go('/test/post');
            },
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Center(
          child: BrassButton(
            label: 'Open Journal',
            onPressed: () {
              commitName();
              context.go('/journal');
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Progress trophy strip — shows the six group sub-levels as a chunky row
// of cards. Each card lights up when the player has completed that level.
// ---------------------------------------------------------------------------

class _ProgressStrip extends ConsumerWidget {
  const _ProgressStrip();

  static const List<(int, String, String)> _slots = <(int, String, String)>[
    (11, 'A&S', 'EASY'),
    (12, 'A&S', 'MED'),
    (13, 'A&S', 'HARD'),
    (21, 'M&D', 'EASY'),
    (22, 'M&D', 'MED'),
    (23, 'M&D', 'HARD'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completed =
        ref.watch(playerProvider.select((p) => p.levelsCompleted));
    // Each level can be mastered twice — once in the maze, once in Trail Run
    // (run id = maze id + 100) — so total progress is out of 12.
    int masteryOf(int id) =>
        (completed.contains(id) ? 1 : 0) +
        (completed.contains(id + 100) ? 1 : 0);
    final cleared = _slots.fold<int>(0, (sum, s) => sum + masteryOf(s.$1));
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'PROGRESS',
                style: AppText.monoLabel.copyWith(color: AppColors.coral),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.saffronWash,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color: AppColors.saffronDeep.withValues(alpha: 0.5),
                      width: 1),
                ),
                child: Text(
                  '$cleared / 12',
                  style: AppText.monoLabel.copyWith(
                    color: AppColors.textOnPaper,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              for (var i = 0; i < _slots.length; i++) ...<Widget>[
                Expanded(
                  child: _TrophySlot(
                    slot: _slots[i],
                    mastery: masteryOf(_slots[i].$1),
                  ),
                ),
                if (i < _slots.length - 1) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _TrophySlot extends StatelessWidget {
  const _TrophySlot({required this.slot, required this.mastery});

  final (int, String, String) slot;
  final int mastery; // 0 = none, 1 = one game cleared, 2 = both games

  @override
  Widget build(BuildContext context) {
    final fill = switch (mastery) {
      2 => AppColors.success,
      1 => AppColors.saffron,
      _ => AppColors.canvasMuted,
    };
    final fg = switch (mastery) {
      2 => AppColors.paper,
      1 => AppColors.textOnPaper,
      _ => AppColors.textOnPaperDim,
    };
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: mastery == 1 ? AppColors.saffronDeep : AppColors.canvasLine,
          width: mastery >= 1 ? 2.5 : 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            slot.$2,
            style: AppText.monoLabel.copyWith(
              color: fg,
              fontSize: 9,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            slot.$3,
            style: AppText.monoLabel.copyWith(
              color: fg,
              fontSize: 11,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

void _showReplayDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.canvasLine, width: 2),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x261A1410),
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'REPLAY LESSONS',
                    style: AppText.monoLabel,
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(dialogContext).pop(),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.close,
                          color: AppColors.textOnCanvasDim, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Select a Video Lesson',
                style: AppText.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Rewatch concept videos anytime. Replaying will not lock out your completed levels.',
                style: AppText.body.copyWith(
                  color: AppColors.textOnCanvasDim,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              _ReplayOptionTile(
                title: 'Add & Subtract',
                subtitle: 'Single explainer for addition & subtraction',
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  context.go('/lesson/as');
                },
              ),
              const SizedBox(height: 12),
              _ReplayOptionTile(
                title: 'Multiply & Divide',
                subtitle: 'Single explainer for multiplication & division',
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  context.go('/lesson/md');
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ReplayOptionTile extends StatelessWidget {
  const _ReplayOptionTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.canvasLine, width: 1),
        ),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.coral.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.coral,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AppText.monoLabel.copyWith(
                      color: AppColors.textOnPaper,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppText.body.copyWith(
                      color: AppColors.textOnCanvasDim,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textOnCanvasDim,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
