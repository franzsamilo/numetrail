import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/painters/paper_texture.dart';
import '../../ui/widgets/brass_button.dart';

/// Stub for the Codex hub. Replaced by the real hub in T4.
class CodexHubStubScreen extends StatelessWidget {
  const CodexHubStubScreen({super.key});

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
                  const Text(
                    'The Codex',
                    style: AppText.display,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 64),
                  Center(
                    child: BrassButton(
                      label: 'Open Level 1',
                      onPressed: () => context.go('/play/1'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: BrassButton(
                      label: 'Back to Home',
                      onPressed: () => context.go('/'),
                    ),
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
