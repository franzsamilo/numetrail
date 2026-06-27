import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/numi_mascot.dart';
import '../../ui/widgets/outlined_text.dart';

/// Research and attribution screen. Reachable from the home screen footer.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                  // Kicker + title with Numi for warmth.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'CHAPTER · ABOUT',
                              style: AppText.monoLabel
                                  .copyWith(color: AppColors.coral),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            OutlinedText(
                              'About Numetrail',
                              style: AppText.cartoonTitle,
                              maxLines: 2,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'A math game for grade 7.',
                              style: AppText.body.copyWith(
                                color: AppColors.textOnCanvasDim,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const NumiMascot(size: 76),
                    ],
                  ),
                  const SizedBox(height: 24),
                  CodexCard(
                    seed: 43,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'RESEARCH',
                          style: AppText.monoLabel
                              .copyWith(color: AppColors.coral),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'A research artifact for Antique National School. '
                          'The app records each problem attempt and exports '
                          'them via CSV (see the Journal) so pre- and post-'
                          'test scores can be compared against in-game data.',
                          style: AppText.body,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  CodexCard(
                    seed: 59,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'TEAM',
                          style: AppText.monoLabel
                              .copyWith(color: AppColors.coral),
                        ),
                        const SizedBox(height: 8),
                        const Text('Kerah Juanico Reginio', style: AppText.body),
                        const Text('Mary Claire Sicorsicor Villabeto',
                            style: AppText.body),
                        const Text('Iah Nicole Singabor Roquero',
                            style: AppText.body),
                        const Text('Richmae Montaigne Oraca Relota',
                            style: AppText.body),
                        const Text('Valeign Danelle Cabrera Zapanza',
                            style: AppText.body),
                        const SizedBox(height: 10),
                        const Text('Adviser: Wyeth V. Ardenio',
                            style: AppText.bodyBold),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  CodexCard(
                    seed: 71,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'THEORETICAL BASIS',
                          style: AppText.monoLabel
                              .copyWith(color: AppColors.coral),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Plass, Homer & Kinzer (2015) on game-based '
                          'learning; PISA 2018 (OECD).',
                          style: AppText.body,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  CodexCard(
                    seed: 89,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'VERSION',
                          style: AppText.monoLabel
                              .copyWith(color: AppColors.coral),
                        ),
                        const SizedBox(height: 6),
                        const Text('Numetrail v1.0.0', style: AppText.body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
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
