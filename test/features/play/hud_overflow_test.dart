import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:numetrail/core/types/level.dart';
import 'package:numetrail/features/play/hud.dart';

/// HUD at 320 dp width with everything visible — checkpoint strip,
/// streak chip, star tally, timer. Catches the overflow regression
/// that an active streak makes more likely.
void main() {
  late Directory tmpDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmpDir = await Directory.systemTemp.createTemp('numetrail_hud_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('player');
    await Hive.openBox<String>('stats');
    await Hive.openBox<String>('session');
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
  testWidgets('HUD does not overflow at 320 dp with streak + stars active',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const level = Level(
      id: 11,
      name: 'Sunny Steps',
      topic: 'ops',
      glyph: '+',
      problemPool: 'basic_ops_grade7',
      rooms: <Room>[
        Room(id: 'r1', x: 0, y: 0, isStart: true, exits: <String>['r2']),
        Room(id: 'r2', x: 100, y: 0, exits: <String>['r3']),
        Room(id: 'r3', x: 200, y: 0, exits: <String>['r4']),
        Room(id: 'r4', x: 300, y: 0, exits: <String>['r5']),
        Room(id: 'r5', x: 400, y: 0, exits: <String>['r6']),
        Room(id: 'r6', x: 500, y: 0, isExit: true, exits: <String>[]),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, _) => Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: const <Widget>[
                Hud(level: level, starsEarned: 42, streak: 5),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(tester.takeException(), isNull,
        reason: 'HUD overflowed at 320 dp with streak + stars');
  });

  testWidgets('HUD renders without streak chip when streak < 2',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, _) => const Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: <Widget>[
                Hud(starsEarned: 0, streak: 1),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // No ×N chip visible.
    expect(find.textContaining('×'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
