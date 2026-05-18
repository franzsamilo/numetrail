import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:numetrail/app/router.dart';
import 'package:numetrail/app/theme.dart';

Widget buildTestApp() {
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: goRouter,
      theme: buildCodexTheme(),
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
  });

  tearDown(() async {
    // Reset router state between tests.
    goRouter.go('/');
  });

  tearDownAll(() async {
    await Hive.close();
    await tmpDir.delete(recursive: true);
  });

  testWidgets('initial route / shows "Open the Codex"', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    expect(find.text('OPEN THE CODEX'), findsOneWidget);
  });

  testWidgets('tapping "Open the Codex" navigates to /codex', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('OPEN THE CODEX'));
    await tester.pumpAndSettle();
    expect(find.text('The Codex'), findsOneWidget);
  });

  testWidgets('from /codex, tapping "Open Level 1" shows "Playing level: 1"',
      (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/codex');
    await tester.pumpAndSettle();
    await tester.tap(find.text('OPEN LEVEL 1'));
    await tester.pumpAndSettle();
    expect(find.text('Playing level: 1'), findsOneWidget);
  });

  testWidgets('from /play/1, "Back to Codex" returns to /codex', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/play/1');
    await tester.pumpAndSettle();
    await tester.tap(find.text('BACK TO CODEX'));
    await tester.pumpAndSettle();
    expect(find.text('The Codex'), findsOneWidget);
  });

  testWidgets('/demo route shows "Cartographer\'s Codex" header', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/demo');
    await tester.pumpAndSettle();
    // The primitives demo screen has "Cartographer's Codex" in the header.
    expect(find.textContaining("Cartographer"), findsWidgets);
  });

  testWidgets('bogus route shows "Lost in the woods" error screen',
      (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    goRouter.go('/lost-in-the-woods-nowhere');
    await tester.pumpAndSettle();
    expect(find.text('Lost in the woods'), findsOneWidget);
  });
}
