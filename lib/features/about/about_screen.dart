import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/painters/paper_texture.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/codex_card.dart';

/// Research and attribution screen. Reachable from the home screen footer.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                    'CHAPTER · ABOUT',
                    style: AppText.monoLabel,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text('About Numetrail', style: AppText.headline),
                  const SizedBox(height: 4),
                  Text(
                    'A math game for grade 7.',
                    style: AppText.body.copyWith(
                      color: AppColors.textOnCanvasDim,
                    ),
                  ),
                  const SizedBox(height: 24),
                  CodexCard(
                    seed: 43,
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: const <Widget>[
                        Text(
                          'RESEARCH',
                          style: AppText.monoLabel,
                        ),
                        SizedBox(height: 8),
                        Text(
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
                      children: const <Widget>[
                        Text(
                          'TEAM',
                          style: AppText.monoLabel,
                        ),
                        SizedBox(height: 8),
                        Text('Kerah Juanico Reginio', style: AppText.body),
                        Text('Mary Claire Sicorsicor Villabeto',
                            style: AppText.body),
                        Text('Iah Nicole Singabor Roquero',
                            style: AppText.body),
                        Text('Richmae Montaigne Oraca Relota',
                            style: AppText.body),
                        Text('Valeign Danelle Cabrera Zapanza',
                            style: AppText.body),
                        SizedBox(height: 10),
                        Text('Adviser: Wyeth V. Ardenio',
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
                      children: const <Widget>[
                        Text(
                          'THEORETICAL BASIS',
                          style: AppText.monoLabel,
                        ),
                        SizedBox(height: 8),
                        Text(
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
                      children: const <Widget>[
                        Text(
                          'VERSION',
                          style: AppText.monoLabel,
                        ),
                        SizedBox(height: 6),
                        Text('Numetrail v0.1', style: AppText.body),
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
