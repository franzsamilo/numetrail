import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/spacing.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../state/stats_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/glyph_badge.dart';
import '../../ui/widgets/outlined_text.dart';
import 'csv_export.dart';

/// One chapter slot in the progress grid. Each playable level is mastered in
/// two games — the maze (`/play`) and Trail Run (`/run`, whose ids are the
/// maze id + 100) — so we list both. Completion for either is just
/// `player.levelsCompleted.contains(levelId)`.
typedef _Slot = ({String glyph, String label, int levelId});

/// The six maze sub-levels the codex hub surfaces (A&S easy/medium/hard +
/// M&D easy/medium/hard). The Grade 7 sets bonus chapter (id 1) and the
/// legacy ERUNT levels (2/3/4, redirected at the router level) aren't tracked
/// here so the counters match the playable lineup the cohort actually sees.
const List<_Slot> _mazeSlots = <_Slot>[
  (glyph: '+', label: 'Sunny Steps', levelId: 11),
  (glyph: '±', label: 'River Rapids', levelId: 12),
  (glyph: '+', label: 'Cloud Climb', levelId: 13),
  (glyph: '×', label: 'Forest Trail', levelId: 21),
  (glyph: '÷', label: 'Cave Crystals', levelId: 22),
  (glyph: '÷', label: 'Mountain Peak', levelId: 23),
];

/// The same six levels played as Trail Run (run id = maze id + 100). A&S runs
/// share the '+' glyph; M&D runs use '×' / '÷'.
const List<_Slot> _runSlots = <_Slot>[
  (glyph: '+', label: 'Sunny Steps', levelId: 111),
  (glyph: '+', label: 'River Rapids', levelId: 112),
  (glyph: '+', label: 'Cloud Climb', levelId: 113),
  (glyph: '×', label: 'Forest Trail', levelId: 121),
  (glyph: '×', label: 'Cave Crystals', levelId: 122),
  (glyph: '÷', label: 'Mountain Peak', levelId: 123),
];

/// All twelve chapter slots — both games — used for the aggregate counters.
const List<_Slot> _allSlots = <_Slot>[..._mazeSlots, ..._runSlots];

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  bool _exporting = false;
  String? _exportError;
  bool _exportDone = false;

  Future<void> _export() async {
    setState(() {
      _exporting = true;
      _exportError = null;
      _exportDone = false;
    });
    try {
      await CsvExport.writeAndShare(
        stats: ref.read(statsProvider),
        playerName: ref.read(playerProvider).name,
      );
      if (!mounted) return;
      setState(() => _exportDone = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _exportError = e.toString());
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    final stats = ref.watch(statsProvider);

    final total = stats.length;
    final correctCount = stats.where((s) => s.correct).length;
    final pctCorrect = total == 0 ? 0 : (correctCount * 100 / total).round();
    final avgTimeSec = total == 0
        ? 0.0
        : stats.map((s) => s.timeMs).reduce((a, b) => a + b) / total / 1000.0;

    final chaptersDone = _allSlots
        .where((s) => player.levelsCompleted.contains(s.levelId))
        .length;

    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'CHAPTER · PROGRESS',
                    style: AppText.monoLabel.copyWith(color: AppColors.coral),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  OutlinedText(
                    'Your Progress',
                    style: AppText.cartoonTitle,
                    maxLines: 1,
                  ),
                  if (player.name.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      player.name,
                      style: AppText.body.copyWith(
                        color: AppColors.textOnCanvasDim,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),

                  // -------- Chapters (both games) --------
                  CodexCard(
                    seed: 9,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'CHAPTERS',
                          style: AppText.monoLabel.copyWith(
                            color: AppColors.textOnPaperDim,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$chaptersDone of ${_allSlots.length}',
                          style: AppText.headlineSmall.copyWith(
                            color: AppColors.textOnPaper,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _GlyphSection(
                          title: 'THE MAZE',
                          slots: _mazeSlots,
                          completed: player.levelsCompleted,
                        ),
                        const SizedBox(height: 20),
                        _GlyphSection(
                          title: 'TRAIL RUN',
                          slots: _runSlots,
                          completed: player.levelsCompleted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // -------- Stats summary --------
                  CodexCard(
                    seed: 23,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'STATS',
                          style: AppText.monoLabel.copyWith(
                            color: AppColors.textOnPaperDim,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (total > 0) ...<Widget>[
                          _AccuracyHero(
                            correct: correctCount,
                            total: total,
                            pct: pctCorrect,
                          ),
                          const SizedBox(height: AppSpace.md),
                        ],
                        _StatLine(
                          label: 'Problems tried',
                          value: '$total',
                        ),
                        _StatLine(
                          label: 'Time per problem',
                          value: total == 0
                              ? '—'
                              : '${avgTimeSec.toStringAsFixed(1)}s',
                        ),
                        _StatLine(
                          label: 'Levels done',
                          value: '$chaptersDone / ${_allSlots.length}',
                        ),
                        _StatLine(
                          label: 'Mistakes to review',
                          value: '${player.echoes.length}',
                        ),
                        if (player.preTestScore != null)
                          _StatLine(
                            label: 'Pre-test',
                            value: '${player.preTestScore}',
                          ),
                        if (player.postTestScore != null)
                          _StatLine(
                            label: 'Post-test',
                            value: '${player.postTestScore}',
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  // -------- Export --------
                  Center(
                    child: BrassButton(
                      label: _exporting ? 'Saving…' : 'Save Data (CSV)',
                      enabled: !_exporting && total > 0,
                      onPressed: _exporting || total == 0 ? null : _export,
                    ),
                  ),
                  if (total == 0) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      'Play a level first to see your stats.',
                      style:
                          AppText.body.copyWith(color: AppColors.textOnCanvas),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (_exportError != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      'Save failed: $_exportError',
                      style: AppText.body.copyWith(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (_exportDone) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      'Saved — pick where to send it.',
                      style:
                          AppText.body.copyWith(color: AppColors.textOnCanvas),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 16),
                  BackLink(onTap: () => context.go('/')),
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

/// A labelled run of glyph badges — one game's six chapters.
class _GlyphSection extends StatelessWidget {
  const _GlyphSection({
    required this.title,
    required this.slots,
    required this.completed,
  });

  final String title;
  final List<_Slot> slots;
  final List<int> completed;

  @override
  Widget build(BuildContext context) {
    final done = slots.where((s) => completed.contains(s.levelId)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: AppText.monoLabel.copyWith(color: AppColors.coral),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$done / ${slots.length}',
              style: AppText.monoLabel.copyWith(
                color: AppColors.textOnPaperDim,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: <Widget>[
            for (final slot in slots)
              GlyphBadge(
                glyph: slot.glyph,
                label: slot.label,
                collected: completed.contains(slot.levelId),
              ),
          ],
        ),
      ],
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: AppText.monoLabel.copyWith(
                color: AppColors.textOnPaperDim,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            value,
            style: AppText.numeral.copyWith(
              color: AppColors.textOnPaper,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Headline accuracy block for the stats card: a big percentage and a banded
/// progress bar (coral → amber → green as it climbs). The single number a
/// teacher or judge glances at. Only rendered once there's data to show.
class _AccuracyHero extends StatelessWidget {
  const _AccuracyHero({
    required this.correct,
    required this.total,
    required this.pct,
  });

  final int correct;
  final int total;
  final int pct;

  @override
  Widget build(BuildContext context) {
    final band = pct >= 70
        ? AppColors.success
        : pct >= 40
            ? AppColors.saffronDeep
            : AppColors.coral;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Accuracy $pct percent, $correct of $total correct',
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: AppColors.paperMuted,
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
          border: Border.all(color: AppColors.hairline, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  '$pct',
                  style: AppText.numeralLarge.copyWith(
                    fontSize: 40,
                    height: 1,
                    color: band,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '%',
                  style: AppText.numeralLarge.copyWith(
                    fontSize: 20,
                    color: band,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'ACCURACY',
                      style: AppText.monoLabel.copyWith(
                        color: AppColors.textOnPaperDim,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      '$correct of $total correct',
                      style: AppText.body.copyWith(
                        color: AppColors.textOnPaperDim,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            _AccuracyBar(pct: pct, color: band),
          ],
        ),
      ),
    );
  }
}

/// Slim rounded progress bar — fills [pct]% in [color] over a muted track.
class _AccuracyBar extends StatelessWidget {
  const _AccuracyBar({required this.pct, required this.color});

  final int pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 10,
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: ColoredBox(color: AppColors.canvasMuted),
            ),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (pct / 100).clamp(0.0, 1.0),
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
