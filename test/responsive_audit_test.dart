// Responsive audit — pumps each major screen at several device sizes and
// asserts no RenderFlex / paint overflows surface. `tester.takeException()`
// captures overflow errors Flutter would otherwise log as render warnings.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:numetrail/app/router.dart';
import 'package:numetrail/app/theme.dart';

/// Realistic Android / iOS sizes worth covering. (320×568 is the smallest
/// modern handset still in the wild; tablet covers iPad portrait.)
const List<(String, Size)> _sizes = <(String, Size)>[
  ('phone-tiny  320×568', Size(320, 568)),
  ('phone-android 360×800', Size(360, 800)),
  ('phone-typical 390×844', Size(390, 844)),
  ('tablet  768×1024', Size(768, 1024)),
];

Widget _buildApp() {
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: goRouter,
      theme: buildCodexTheme(),
      // Disable infinite/idle animations (Numi bob, math-symbol drift) so
      // pumpAndSettle can converge. These animations live behind a
      // MediaQuery.disableAnimationsOf(context) gate.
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
    TestWidgetsFlutterBinding.ensureInitialized();
    tmpDir = await Directory.systemTemp.createTemp('numetrail_responsive_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('player');
    await Hive.openBox<String>('stats');
    await Hive.openBox<String>('session');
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
        // Pre-mark both group lessons so the play screen tests don't
        // redirect to /lesson/:group.
        'groupsLessonsWatched': <String>['as', 'md'],
        'audioMusic': true,
        'audioSfx': true,
      }),
    );
  });

  tearDown(() {
    // Reset router state between cases so each test starts fresh.
    goRouter.go('/');
  });

  tearDownAll(() async {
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

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  Future<void> runAtSize(
    WidgetTester tester,
    Size size,
    Future<void> Function() body,
  ) async {
    final dpr = tester.view.devicePixelRatio;
    tester.view.physicalSize = size * dpr;
    // Zero out simulated system bar padding so overflows we detect are
    // genuinely from app layout, not from the test view's default 24 pt
    // top padding + ~5 pt bottom padding eating into safe-area height.
    tester.view.padding = const FakeViewPadding();
    tester.view.viewPadding = const FakeViewPadding();
    tester.view.viewInsets = const FakeViewPadding();
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
      tester.view.resetViewInsets();
    });
    await body();
  }

  // -------------------------------------------------------------------------
  // Home — initial route
  // -------------------------------------------------------------------------

  group('Home screen', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders cleanly at $label', (tester) async {
        await runAtSize(tester, size, () async {
          await tester.pumpWidget(_buildApp());
          await tester.pumpAndSettle();
          expect(find.text('THE MAZE'), findsOneWidget,
              reason: 'Maze game block missing at $label');
          expect(find.text('TRAIL RUN'), findsOneWidget,
              reason: 'Trail Run game block missing at $label');
          expect(find.text('Numetrail'), findsOneWidget,
              reason: 'Title missing at $label');
          expect(tester.takeException(), isNull,
              reason: 'Render overflow detected at $label');
        });
      });
    }
  });

  // -------------------------------------------------------------------------
  // Codex hub — /codex
  // -------------------------------------------------------------------------

  group('Codex hub', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders cleanly at $label', (tester) async {
        await runAtSize(tester, size, () async {
          await tester.pumpWidget(_buildApp());
          await tester.pumpAndSettle();
          goRouter.go('/codex');
          await tester.pumpAndSettle();
          expect(find.text('Pick a Group'), findsOneWidget,
              reason: 'Pick a Group header missing at $label');
          expect(find.text('Add & Subtract'), findsOneWidget,
              reason: 'A&S group tile missing at $label');
          expect(find.text('Multiply & Divide'), findsOneWidget,
              reason: 'M&D group tile missing at $label');
          expect(tester.takeException(), isNull,
              reason: 'Render overflow detected at $label');
        });
      });
    }
  });

  // -------------------------------------------------------------------------
  // Trail Run hub — /run
  // -------------------------------------------------------------------------

  group('Trail Run hub', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders cleanly at $label', (tester) async {
        await runAtSize(tester, size, () async {
          await tester.pumpWidget(_buildApp());
          await tester.pumpAndSettle();
          goRouter.go('/run');
          await tester.pumpAndSettle();
          expect(find.text('Pick a Group'), findsOneWidget,
              reason: 'Run hub header missing at $label');
          expect(find.text('Add & Subtract'), findsOneWidget,
              reason: 'A&S run group tile missing at $label');
          expect(tester.takeException(), isNull,
              reason: 'Render overflow detected at $label');
        });
      });
    }
  });

  // -------------------------------------------------------------------------
  // Journal — empty state (/journal)
  // -------------------------------------------------------------------------

  group('Journal (empty)', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders cleanly at $label', (tester) async {
        await runAtSize(tester, size, () async {
          await tester.pumpWidget(_buildApp());
          await tester.pumpAndSettle();
          goRouter.go('/journal');
          await tester.pumpAndSettle();
          // OutlinedText draws the title twice (stroke + fill), so >=1.
          expect(find.text('Your Progress'), findsWidgets,
              reason: 'Journal header missing at $label');
          expect(find.text('CHAPTERS'), findsOneWidget,
              reason: 'Chapters section missing at $label');
          expect(tester.takeException(), isNull,
              reason: 'Render overflow detected at $label');
        });
      });
    }
  });

  // -------------------------------------------------------------------------
  // Reflection — empty state (/reflection)
  // -------------------------------------------------------------------------

  group('Reflection (empty)', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders cleanly at $label', (tester) async {
        await runAtSize(tester, size, () async {
          await tester.pumpWidget(_buildApp());
          await tester.pumpAndSettle();
          goRouter.go('/reflection');
          await tester.pumpAndSettle();
          expect(find.text('Review Mistakes'), findsOneWidget,
              reason: 'Reflection header missing at $label');
          expect(tester.takeException(), isNull,
              reason: 'Render overflow detected at $label');
        });
      });
    }
  });

  // -------------------------------------------------------------------------
  // About — /about
  // -------------------------------------------------------------------------

  group('About', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders cleanly at $label', (tester) async {
        await runAtSize(tester, size, () async {
          await tester.pumpWidget(_buildApp());
          await tester.pumpAndSettle();
          goRouter.go('/about');
          await tester.pumpAndSettle();
          // OutlinedText draws the title twice (stroke + fill), so >=1.
          expect(find.text('About Numetrail'), findsWidgets,
              reason: 'About header missing at $label');
          expect(tester.takeException(), isNull,
              reason: 'Render overflow detected at $label');
        });
      });
    }
  });

  // -------------------------------------------------------------------------
  // Error screen — /nowhere
  // -------------------------------------------------------------------------

  group('Error screen', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders cleanly at $label', (tester) async {
        await runAtSize(tester, size, () async {
          await tester.pumpWidget(_buildApp());
          await tester.pumpAndSettle();
          goRouter.go('/this-route-does-not-exist');
          await tester.pumpAndSettle();
          expect(find.text('Page not found'), findsOneWidget,
              reason: 'Error screen missing at $label');
          expect(tester.takeException(), isNull,
              reason: 'Render overflow detected at $label');
        });
      });
    }
  });

  // -------------------------------------------------------------------------
  // Play screen — one test per (level, size). The maze view runs a Ticker
  // and an intro overlay that auto-hides after 1.8s; pumpAndSettle is
  // unsafe with the ticker live, so we pump a long fixed duration instead.
  // -------------------------------------------------------------------------

  group('Play screen', () {
    // Level 1 (sets bonus), legacy 2/3/4 (which redirect to 13/21/23 under
    // the group IA), and the six new group levels.
    for (final levelId in const <int>[1, 11, 12, 13, 21, 22, 23]) {
      for (final (label, size) in _sizes) {
        testWidgets('level $levelId renders cleanly at $label', (tester) async {
          await runAtSize(tester, size, () async {
            await tester.pumpWidget(_buildApp());
            await tester.pumpAndSettle();
            goRouter.go('/play/$levelId');
            // Drain a few frames to let the bootstrap future settle and the
            // intro overlay timer to fire. pumpAndSettle would deadlock
            // against the maze-view Ticker, so step the clock instead.
            for (var i = 0; i < 12; i++) {
              await tester.pump(const Duration(milliseconds: 200));
            }
            expect(tester.takeException(), isNull,
                reason: 'Play screen overflowed at $label (level $levelId)');
          });
        });
      }
    }
  });

  // -------------------------------------------------------------------------
  // Trail Run game screen — /run/:id (one run per operation group)
  // -------------------------------------------------------------------------

  group('Trail Run play', () {
    for (final runId in const <int>[111, 121]) {
      for (final (label, size) in _sizes) {
        testWidgets('run $runId renders cleanly at $label', (tester) async {
          await runAtSize(tester, size, () async {
            await tester.pumpWidget(_buildApp());
            await tester.pumpAndSettle();
            goRouter.go('/run/$runId');
            // Step the clock rather than pumpAndSettle — the sprint screen
            // gates its ticker off under disableAnimations and resolves a
            // content-load FutureBuilder first.
            for (var i = 0; i < 12; i++) {
              await tester.pump(const Duration(milliseconds: 200));
            }
            expect(tester.takeException(), isNull,
                reason: 'Trail Run overflowed at $label (run $runId)');
            // Leave the run so any timers settle before teardown.
            goRouter.go('/');
            await tester.pumpAndSettle();
          });
        });
      }
    }
  });
}
