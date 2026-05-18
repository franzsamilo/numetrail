import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:numetrail/app/router.dart';
import 'package:numetrail/app/theme.dart';

void main() {
  late Directory tmpDir;

  setUpAll(() async {
    tmpDir = await Directory.systemTemp.createTemp('numetrail_widget_test_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('player');
    await Hive.openBox<String>('stats');
  });

  tearDownAll(() async {
    await Hive.close();
    await tmpDir.delete(recursive: true);
  });

  testWidgets('app boots and shows home screen title', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: goRouter,
          theme: buildCodexTheme(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Numetrail'), findsOneWidget);
  });
}
