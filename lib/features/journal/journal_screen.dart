import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../state/stats_provider.dart';
import '../../ui/painters/paper_texture.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/glyph_badge.dart';
import 'csv_export.dart';

/// Visible level collection — mirrors the six sub-levels the codex hub
/// surfaces (A&S easy/medium/hard + M&D easy/medium/hard). The Grade 7 sets
/// bonus chapter (id 1) and the legacy ERUNT levels (2/3/4, now redirected
/// at the router level) aren't tracked here so the "Chapters" counter
/// matches the playable lineup the cohort actually sees.
const List<({String glyph, String label, int levelId})> _glyphSlots =
    <({String glyph, String label, int levelId})>[
  (glyph: '+', label: 'Sunny Steps', levelId: 11),
  (glyph: '±', label: 'River Rapids', levelId: 12),
  (glyph: '+', label: 'Cloud Climb', levelId: 13),
  (glyph: '×', label: 'Forest Trail', levelId: 21),
  (glyph: '÷', label: 'Cave Crystals', levelId: 22),
  (glyph: '÷', label: 'Mountain Peak', levelId: 23),
];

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

    return Container(
      color: AppColors.leather900,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: PaperTexture()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'CHAPTER · PROGRESS',
                    style: AppText.monoLabel,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text('Your Progress', style: AppText.headline),
                  if (player.name.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      player.name,
                      style: AppText.body.copyWith(
                        color: AppColors.textOnCanvasDim,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),

                  // -------- Levels done --------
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
                          '${_glyphSlots.where((s) => player.levelsCompleted.contains(s.levelId)).length} of ${_glyphSlots.length}',
                          style: AppText.headlineSmall.copyWith(
                            color: AppColors.textOnPaper,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: <Widget>[
                            for (final slot in _glyphSlots)
                              GlyphBadge(
                                glyph: slot.glyph,
                                label: slot.label,
                                collected: player.levelsCompleted
                                    .contains(slot.levelId),
                              ),
                          ],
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
                        _StatLine(
                          label: 'Problems tried',
                          value: '$total',
                        ),
                        _StatLine(
                          label: 'Right answers',
                          value: total == 0
                              ? '—'
                              : '$correctCount  ·  $pctCorrect%',
                        ),
                        _StatLine(
                          label: 'Time per problem',
                          value: total == 0
                              ? '—'
                              : '${avgTimeSec.toStringAsFixed(1)}s',
                        ),
                        _StatLine(
                          label: 'Levels done',
                          value:
                              '${_glyphSlots.where((s) => player.levelsCompleted.contains(s.levelId)).length} / ${_glyphSlots.length}',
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
                      style: AppText.bodyOnLeather,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (_exportError != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      'Save failed: $_exportError',
                      style:
                          AppText.bodyOnLeather.copyWith(color: AppColors.wax),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (_exportDone) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      'Saved — pick where to send it.',
                      style: AppText.bodyOnLeather,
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
