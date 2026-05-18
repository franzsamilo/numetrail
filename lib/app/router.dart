import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../design/colors.dart';
import '../design/typography.dart';
import '../features/codex/codex_hub_stub.dart';
import '../features/demo/primitives_demo_screen.dart';
import '../features/home/home_screen.dart';
import '../features/play/play_screen_stub.dart';
import '../ui/painters/paper_texture.dart';
import '../ui/widgets/brass_button.dart';
import 'paper_turn_page.dart';

/// Top-level router for Numetrail. All routes use the [paperTurnPage]
/// transition. No auth redirects — those don't exist yet.
final goRouter = GoRouter(
  initialLocation: '/',
  errorBuilder: (context, state) => _ErrorScreen(error: state.error),
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => paperTurnPage(
        state: state,
        child: const HomeScreen(),
      ),
    ),
    GoRoute(
      path: '/codex',
      pageBuilder: (context, state) => paperTurnPage(
        state: state,
        child: const CodexHubStubScreen(),
      ),
    ),
    GoRoute(
      path: '/play/:id',
      pageBuilder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return paperTurnPage(
          state: state,
          child: PlayScreenStub(levelId: id),
        );
      },
    ),
    GoRoute(
      path: '/demo',
      pageBuilder: (context, state) => paperTurnPage(
        state: state,
        child: const PrimitivesDemoScreen(),
      ),
    ),
  ],
);

/// Paper-styled error screen shown when a route is not found.
class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({this.error});

  final Exception? error;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.parchment100,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: PaperTexture()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text(
                    'Lost in the woods',
                    style: AppText.display,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'The path you seek is not on any map.',
                    style: AppText.body,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  Center(
                    child: BrassButton(
                      label: 'Return to the Codex',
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
