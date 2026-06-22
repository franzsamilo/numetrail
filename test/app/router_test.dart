import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:numetrail/app/router.dart';
import 'package:numetrail/app/theme.dart';
import 'package:numetrail/state/auth_provider.dart';

/// Stand-in for the real `AuthNotifier` whose `build()` reaches into
/// `Supabase.instance` — that singleton is unavailable in tests. This fake
/// starts in `signedOut` so we can exercise the `/login` gate, then flips
/// to a signed-in session to simulate the OAuth deep-link landing.
class _FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => AuthState.signedOut();

  void simulateOAuthComplete() {
    state = const AuthState(
      isReady: true,
      hasSession: true,
      userId: 'test-user',
      displayName: 'Test',
    );
  }
}

Widget buildTestApp() {
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: goRouter,
      theme: buildCodexTheme(),
      // Mirror the responsive audit: disable infinite animations so
      // pumpAndSettle can converge.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

void main() {
  late Directory tmpDir;

  setUpAll(() async {
    tmpDir = await Directory.systemTemp.createTemp('numetrail_router_test_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('player');
    await Hive.openBox<String>('stats');
    await Hive.openBox<String>('session');
    // Pre-populate the player box so the lesson gate (added in Phase B) lets
    // /play/:id route through. Without this, navigation tests bounce to
    // /lesson/:id and assertions on the final URI fail.
    await Hive.box<String>('player').put(
      'state',
      jsonEncode(<String, dynamic>{
        'name': 'TestUser',
        'glyphsCollected': <String>[],
        'levelsCompleted': <int>[],
        'preTestScore': null,
        'postTestScore': null,
        'echoes': <Map<String, dynamic>>[],
        'lessonsWatched': <int>[1, 2, 3, 4, 5],
        // Pre-mark both group lessons so navigation tests don't bounce to
        // /lesson/:group.
        'groupsLessonsWatched': <String>['as', 'md'],
        'audioMusic': true,
        'audioSfx': true,
      }),
    );
  });

  tearDown(() async {
    // Reset router state between tests.
    goRouter.go('/');
  });

  tearDownAll(() async {
    // Both ops are wrapped: on Windows, Hive's file handles can outlive
    // Hive.close() briefly, which causes tmpDir.delete to wait on a lock.
    try {
      await Hive.close().timeout(const Duration(seconds: 5));
    } catch (_) {}
    try {
      if (await tmpDir.exists()) {
        await tmpDir
            .delete(recursive: true)
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {}
  });

  testWidgets('initial route shows the two game blocks', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    // Home now leads with a game picker: The Maze + Trail Run.
    expect(find.text('THE MAZE'), findsOneWidget);
    expect(find.text('TRAIL RUN'), findsOneWidget);
    expect(find.text('Numetrail'), findsOneWidget);
  });

  testWidgets('tapping THE MAZE navigates to /codex', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    final t = find.text('THE MAZE');
    await tester.ensureVisible(t);
    await tester.pumpAndSettle();
    await tester.tap(t);
    await tester.pumpAndSettle();
    expect(
        goRouter.routerDelegate.currentConfiguration.uri.toString(), '/codex');
    goRouter.go('/');
    await tester.pumpAndSettle();
  });

  testWidgets('tapping TRAIL RUN navigates to the run hub', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    final t = find.text('TRAIL RUN');
    await tester.ensureVisible(t);
    await tester.pumpAndSettle();
    await tester.tap(t);
    await tester.pumpAndSettle();
    expect(goRouter.routerDelegate.currentConfiguration.uri.toString(), '/run');
    expect(find.text('Pick a Group'), findsOneWidget);
    goRouter.go('/');
    await tester.pumpAndSettle();
  });

  testWidgets('/run/group/md shows the Trail Run level picker', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/run/group/md');
    await tester.pumpAndSettle();
    expect(find.text('Forest Trail'), findsOneWidget);
    goRouter.go('/');
    await tester.pumpAndSettle();
  });

  testWidgets('/run/<maze-id> is rejected as not a run level', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/run/11'); // a maze id, not a sprint id
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    goRouter.go('/');
    await tester.pumpAndSettle();
  });

  testWidgets('tapping "All Levels" row navigates to /codex', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    // Editorial home uses a numbered "03 ─ All Levels →" row in the new IA.
    // The home is now tall enough that "All Levels" lives below the fold
    // at 800×600 — scroll it into view before tapping.
    final target = find.text('All Levels');
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.text('Pick a Group'), findsOneWidget);
  });

  testWidgets(
      'from /codex, tapping "Add & Subtract" tile lands on '
      '/codex/group/as', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/codex');
    await tester.pumpAndSettle();
    // The Add & Subtract group tile is fully tappable.
    await tester.tap(find.text('Add & Subtract'));
    await tester.pump();
    expect(goRouter.routerDelegate.currentConfiguration.uri.toString(),
        '/codex/group/as');
    // Navigate away so any pending timers from the GroupScreen clean up
    // before flutter_test's "no-pending-timer" assertion runs.
    goRouter.go('/');
    await tester.pumpAndSettle();
  });

  testWidgets('/play/non-int redirects to the error screen', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/play/not-a-number');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
  });

  testWidgets('/demo route shows "Cartographer\'s Codex" header',
      (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/demo');
    await tester.pumpAndSettle();
    // The primitives demo screen has "Cartographer's Codex" in the header.
    expect(find.textContaining("Cartographer"), findsWidgets);
  });

  testWidgets('bogus route shows "Page not found" error screen',
      (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/nowhere-route');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
  });

  testWidgets(
    'OAuth deep-link: auth flipping from signedOut→signedIn redirects '
    '/login → /',
    (tester) async {
      // Custom container so we can override `authProvider`. The shim
      // `goRouter` is wired to its own container and can't be overridden.
      final container = ProviderContainer(overrides: <Override>[
        authProvider.overrideWith(_FakeAuthNotifier.new),
      ]);
      addTearDown(container.dispose);

      final router = container.read(goRouterProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            theme: buildCodexTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Auth gate kicks the initial `/` to `/login`.
      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        '/login',
      );

      // Simulate the OAuth callback landing: the auth notifier flips to
      // a real session in the background, with no in-app navigation.
      // Without the `refreshListenable` bridge, the router would never
      // notice and the user would loop on the login screen forever.
      (container.read(authProvider.notifier) as _FakeAuthNotifier)
          .simulateOAuthComplete();
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        '/',
      );
    },
  );
}
