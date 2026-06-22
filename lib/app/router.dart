import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/content/lesson_videos.dart';
import '../core/game/sprint_levels.dart';
import '../design/colors.dart';
import '../design/typography.dart';
import '../features/about/about_screen.dart';
import '../features/auth/login_screen.dart';
// codex_hub_stub.dart is the real hub file (filename retained for history).
import '../features/codex/codex_hub_stub.dart';
import '../features/codex/group_screen.dart';
import '../features/demo/primitives_demo_screen.dart';
import '../features/home/home_screen.dart';
import '../features/journal/journal_screen.dart';
import '../features/lesson/lesson_screen.dart';
import '../features/play/play_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reflection/reflection_screen.dart';
import '../features/sprint/sprint_screen.dart';
import '../features/test/test_screen.dart';
import '../state/auth_provider.dart';
import '../state/player_provider.dart';
import '../ui/painters/paper_texture.dart';
import '../ui/widgets/back_handler.dart';
import '../ui/widgets/back_link.dart';
import 'paper_turn_page.dart';

/// Routes that don't require a session. Everything else falls through to
/// `/login` until the player has signed in.
const Set<String> _publicRoutes = <String>{
  '/login',
  '/about',
};

bool _isPublic(String loc) {
  if (_publicRoutes.contains(loc)) return true;
  return false;
}

/// Back-compat shim: a singleton router for code paths that don't have a
/// `WidgetRef` handy (mostly tests). Production code uses `goRouterProvider`
/// via the `ProviderScope` in main.dart. The two routers share the same
/// Hive boxes, so progress/auth state is consistent between them.
final ProviderContainer _shimContainer = ProviderContainer();
GoRouter get goRouter => _shimContainer.read(goRouterProvider);

/// Provider-wrapped GoRouter so the redirect callback can read auth and
/// player state from Riverpod.
final goRouterProvider = Provider<GoRouter>((ref) {
  // GoRouter only re-evaluates `redirect` on navigation events. The OAuth
  // round-trip lands a session via a background deep link (supabase_flutter
  // catches `io.supabase.numetrail://login-callback/...` and updates the
  // auth stream) without triggering any in-app navigation. Without this
  // refresh bridge the router never notices the sign-in and the user gets
  // stuck on /login, looping back through Google each time they tap the
  // button.
  final authRefresh = ValueNotifier<int>(0);
  ref.listen<AuthState>(authProvider, (prev, next) {
    if (prev?.hasSession != next.hasSession) {
      authRefresh.value++;
    }
  });
  ref.onDispose(authRefresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: authRefresh,
    errorBuilder: (context, state) => ErrorScreen(error: state.error),
    redirect: (BuildContext context, GoRouterState state) {
      final loc = state.matchedLocation;

      // ---- Auth gate (Phase C) ----------------------------------------------
      final auth = ref.read(authProvider);
      if (!auth.hasSession && !_isPublic(loc)) {
        return '/login';
      }
      if (auth.hasSession && loc == '/login') {
        return '/';
      }

      // ---- Lesson gate (group-keyed in Phase D) ----------------------------
      // /play/:id requires the corresponding group's lesson to be watched.
      // Levels outside the new group range (id < 10) and groups without a
      // registered video bypass the gate.
      if (loc.startsWith('/play/')) {
        final rest = loc.substring('/play/'.length).split('/').first;
        final id = int.tryParse(rest);
        if (id != null && lessonRequiredFor(id)) {
          final group = groupForLevelId(id);
          final watched =
              ref.read(playerProvider).groupsLessonsWatched.contains(group);
          if (!watched) return '/lesson/$group';
        }
      }

      // /run/:id mirrors the /play/:id lesson gate. The group screen route
      // (/run/group/<as|md>) also starts with `/run/`, but its first segment
      // is 'group' so int.tryParse returns null and it is skipped. The bare
      // /run hub does not match `/run/`.
      if (loc.startsWith('/run/')) {
        final rest = loc.substring('/run/'.length).split('/').first;
        final id = int.tryParse(rest);
        if (id != null && lessonRequiredFor(id)) {
          final group = groupForLevelId(id);
          final watched =
              ref.read(playerProvider).groupsLessonsWatched.contains(group);
          if (!watched) return '/lesson/$group';
        }
      }

      // ---- Legacy redirects ------------------------------------------------
      // The original ERUNT levels 2/3/4 were collapsed into the group system.
      // Existing deep links / shortcuts redirect to the closest new sibling
      // instead of 404ing.
      if (loc == '/play/2') return '/play/13';
      if (loc == '/play/3') return '/play/21';
      if (loc == '/play/4') return '/play/23';

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const LoginScreen(),
        ),
      ),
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
          child: const BackHandler(
            fallbackRoute: '/',
            child: CodexHubScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/codex/group/:group',
        pageBuilder: (context, state) {
          final group = state.pathParameters['group'] ?? '';
          if (group != 'as' && group != 'md') {
            return paperTurnPage(
              state: state,
              key: ValueKey('group-error-$group'),
              child: const BackHandler(
                fallbackRoute: '/codex',
                child: ErrorScreen(),
              ),
            );
          }
          return paperTurnPage(
            state: state,
            key: ValueKey('group-$group'),
            child: BackHandler(
              fallbackRoute: '/codex',
              child: GroupScreen(groupId: group),
            ),
          );
        },
      ),
      GoRoute(
        path: '/lesson/:group',
        pageBuilder: (context, state) {
          final group = state.pathParameters['group'] ?? '';
          if (group != 'as' && group != 'md') {
            // Back-compat: older deep links used /lesson/<levelId>. Translate
            // a numeric id to the matching group.
            final id = int.tryParse(group);
            if (id != null) {
              final mapped = groupForLevelId(id);
              if (mapped.isNotEmpty) {
                return paperTurnPage(
                  state: state,
                  key: ValueKey('lesson-legacy-$id-$mapped'),
                  child: BackHandler(
                    fallbackRoute: '/codex',
                    child: LessonScreen(group: mapped),
                  ),
                );
              }
            }
            return paperTurnPage(
              state: state,
              key: ValueKey('lesson-error-$group'),
              child: const BackHandler(
                fallbackRoute: '/codex',
                child: ErrorScreen(),
              ),
            );
          }
          return paperTurnPage(
            state: state,
            key: ValueKey('lesson-$group'),
            child: BackHandler(
              fallbackRoute: '/codex',
              child: LessonScreen(group: group),
            ),
          );
        },
      ),
      GoRoute(
        path: '/play/:id',
        pageBuilder: (context, state) {
          final raw = state.pathParameters['id'] ?? '';
          final id = int.tryParse(raw);
          if (id == null) {
            return paperTurnPage(
              state: state,
              key: ValueKey('play-error-$raw'),
              child: const BackHandler(
                fallbackRoute: '/codex',
                child: ErrorScreen(),
              ),
            );
          }
          // Back from a level goes to that level's group screen when
          // available — otherwise the codex hub. Keeps the user inside
          // the chosen difficulty rung instead of bouncing all the way
          // out to /.
          final group = groupForLevelId(id);
          final fallback = group.isEmpty ? '/codex' : '/codex/group/$group';
          return paperTurnPage(
            state: state,
            key: ValueKey('play-$id'),
            child: BackHandler(
              fallbackRoute: fallback,
              child: PlayScreen(levelId: id),
            ),
          );
        },
      ),
      GoRoute(
        path: '/run',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const BackHandler(
            fallbackRoute: '/',
            child: CodexHubScreen(game: 'run'),
          ),
        ),
      ),
      GoRoute(
        path: '/run/group/:group',
        pageBuilder: (context, state) {
          final group = state.pathParameters['group'] ?? '';
          if (group != 'as' && group != 'md') {
            return paperTurnPage(
              state: state,
              key: ValueKey('run-group-error-$group'),
              child: const BackHandler(
                fallbackRoute: '/run',
                child: ErrorScreen(),
              ),
            );
          }
          return paperTurnPage(
            state: state,
            key: ValueKey('run-group-$group'),
            child: BackHandler(
              fallbackRoute: '/run',
              child: GroupScreen(groupId: group, game: 'run'),
            ),
          );
        },
      ),
      GoRoute(
        path: '/run/:id',
        pageBuilder: (context, state) {
          final raw = state.pathParameters['id'] ?? '';
          final id = int.tryParse(raw);
          if (id == null || !isSprintLevel(id)) {
            return paperTurnPage(
              state: state,
              key: ValueKey('run-error-$raw'),
              child: const BackHandler(
                fallbackRoute: '/run',
                child: ErrorScreen(),
              ),
            );
          }
          return paperTurnPage(
            state: state,
            key: ValueKey('run-$id'),
            child: BackHandler(
              fallbackRoute: '/run/group/${sprintGroup(id)}',
              child: SprintScreen(runId: id),
            ),
          );
        },
      ),
      GoRoute(
        path: '/demo',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const BackHandler(
            fallbackRoute: '/',
            child: PrimitivesDemoScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/journal',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const BackHandler(
            fallbackRoute: '/',
            child: JournalScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/reflection',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const BackHandler(
            fallbackRoute: '/',
            child: ReflectionScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/about',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const BackHandler(
            fallbackRoute: '/',
            child: AboutScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const BackHandler(
            fallbackRoute: '/',
            child: ProfileScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/test/:type',
        pageBuilder: (context, state) {
          final type = state.pathParameters['type'] ?? '';
          if (type != 'pre' && type != 'post') {
            return paperTurnPage(
              state: state,
              key: ValueKey('test-error-$type'),
              child: const BackHandler(
                fallbackRoute: '/',
                child: ErrorScreen(),
              ),
            );
          }
          return paperTurnPage(
            state: state,
            key: ValueKey('test-$type'),
            child: BackHandler(
              fallbackRoute: '/',
              child: TestScreen(type: type),
            ),
          );
        },
      ),
    ],
  );
});

/// Paper-styled error screen shown when a route is not found.
class ErrorScreen extends StatelessWidget {
  const ErrorScreen({super.key, this.error});

  final Exception? error;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.leather900,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: PaperTexture()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('CHAPTER · 404', style: AppText.monoLabel),
                  const SizedBox(height: 8),
                  Text('Page not found', style: AppText.headline),
                  const SizedBox(height: 6),
                  Text(
                    'That screen does not exist.',
                    style: AppText.body.copyWith(
                      color: AppColors.textOnCanvasDim,
                    ),
                  ),
                  const SizedBox(height: 24),
                  BackLink(
                    label: '←  back to home',
                    onTap: () => context.go('/'),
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
