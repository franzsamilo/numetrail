import 'dart:convert';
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
        'groupsLessonsWatched': <String>['as', 'md'],
        'audioMusic': true,
        'audioSfx': true,
      }),
    );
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

  testWidgets('app boots and shows home screen title', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: goRouter,
          theme: buildCodexTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Numetrail'), findsOneWidget);
  });
}
