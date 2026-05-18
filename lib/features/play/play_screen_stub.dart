import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/painters/paper_texture.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';

/// Stub for the play screen. Replaced by the real maze in T5.
///
/// Reads the `id` path parameter and displays "Playing level: {id}".
class PlayScreenStub extends StatelessWidget {
  const PlayScreenStub({super.key, required this.levelId});

  final String levelId;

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
                    'The Maze',
                    style: AppText.display,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  CodexCard(
                    child: Text(
                      'Playing level: $levelId',
                      style: AppText.body,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 48),
                  Center(
                    child: BrassButton(
                      label: 'Back to Codex',
                      // Use go() instead of pop() so a cold start to /play/:id
                      // never leaves an empty back-stack.
                      onPressed: () => context.go('/codex'),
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
