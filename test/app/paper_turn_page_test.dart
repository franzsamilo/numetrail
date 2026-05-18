import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:numetrail/app/paper_turn_page.dart';
import 'package:numetrail/app/theme.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Builds a minimal two-route app that exercises [paperTurnPage].
/// Each route's `pageBuilder` delegates to `paperTurnPage`.
Widget buildTransitionApp({bool disableAnimations = false}) {
  final router = GoRouter(
    initialLocation: '/a',
    routes: [
      GoRoute(
        path: '/a',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: GestureDetector(
            onTap: () => context.go('/b'),
            child: const Center(child: Text('Screen A')),
          ),
        ),
      ),
      GoRoute(
        path: '/b',
        pageBuilder: (context, state) => paperTurnPage(
          state: state,
          child: const Center(child: Text('Screen B')),
        ),
      ),
    ],
  );

  final app = MaterialApp.router(
    routerConfig: router,
    theme: buildCodexTheme(),
  );

  if (disableAnimations) {
    return MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: app,
    );
  }
  return app;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  testWidgets('initial route shows Screen A', (tester) async {
    await tester.pumpWidget(buildTransitionApp());
    await tester.pumpAndSettle();
    expect(find.text('Screen A'), findsOneWidget);
    expect(find.text('Screen B'), findsNothing);
  });

  testWidgets('transition keeps both screens in the tree partway through',
      (tester) async {
    await tester.pumpWidget(buildTransitionApp());
    await tester.pumpAndSettle();

    // Trigger navigation to /b.
    await tester.tap(find.text('Screen A'));
    // One frame to process the tap/navigation before the transition starts.
    await tester.pump();
    // Now pump partway into the 350 ms transition.
    await tester.pump(const Duration(milliseconds: 100));

    // Both screens are in the widget tree during the transition.
    expect(find.text('Screen A'), findsOneWidget);
    expect(find.text('Screen B'), findsOneWidget);

    // Let the transition finish.
    await tester.pumpAndSettle();
    expect(find.text('Screen A'), findsNothing);
    expect(find.text('Screen B'), findsOneWidget);
  });

  testWidgets(
    'reduce-motion: destination appears immediately — no held-back rotation',
    (tester) async {
      await tester.pumpWidget(buildTransitionApp(disableAnimations: true));
      await tester.pumpAndSettle();

      // With reduce-motion the transition is a plain FadeTransition.
      // Pump once to process the tap, then 1 ms — Screen B should be in the
      // tree immediately because opacity jumps rather than holding back
      // the widget.
      await tester.tap(find.text('Screen A'));
      await tester.pump(); // process gesture + navigation
      await tester.pump(const Duration(milliseconds: 1));

      expect(find.text('Screen B'), findsOneWidget);
    },
  );

  testWidgets(
    'reduce-motion: no Transform with non-identity matrix is applied',
    (tester) async {
      await tester.pumpWidget(buildTransitionApp(disableAnimations: true));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Screen A'));
      await tester.pump(const Duration(milliseconds: 1));

      // In reduce-motion mode the transition builder returns a FadeTransition
      // directly — no wrapping Transform widget should exist.
      // We check that there are no Transform widgets whose matrix is not
      // the identity (i.e., no perspective / rotateY applied).
      final transforms = tester
          .widgetList<Transform>(find.byType(Transform))
          .toList();

      final hasNonIdentityTransform = transforms.any((t) {
        final m = t.transform;
        // Identity matrix: diagonal 1s, off-diagonal 0s.
        // setEntry(3,2) and rotateY produce non-zero off-diagonal entries.
        return m.storage[2] != 0 || m.storage[9] != 0 || m.storage[11] != 0;
      });

      expect(hasNonIdentityTransform, isFalse);
    },
  );
}
