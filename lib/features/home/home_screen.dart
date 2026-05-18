import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/painters/paper_texture.dart';
import '../../ui/widgets/brass_button.dart';

/// The root home screen. Full-bleed parchment texture, title, two primary
/// actions, and a small footer annotation.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.parchment100,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: PaperTexture()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: 48),
                  // Title block
                  const Text(
                    'Numetrail',
                    style: AppText.displayLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Cartographer's Codex",
                    style: AppText.script,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 64),
                  // Primary CTAs
                  Center(
                    child: BrassButton(
                      label: 'Open the Codex',
                      onPressed: () => context.go('/codex'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: BrassButton(
                      label: 'View Primitives Demo',
                      onPressed: () => context.go('/demo'),
                    ),
                  ),
                  const SizedBox(height: 80),
                  // Footer
                  const Text(
                    'v0.1 — visual lock-in',
                    style: AppText.script,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
