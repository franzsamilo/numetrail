import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:numetrail/core/types/echo.dart';
import 'package:numetrail/core/types/player_state.dart';
import 'package:numetrail/state/player_provider.dart';

void main() {
  late Directory tmpDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmpDir = await Directory.systemTemp.createTemp('numetrail_player_test_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('player');
  });

  tearDown(() async {
    // Clear the box content between tests, keeping it open.
    await Hive.box<String>('player').clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await tmpDir.delete(recursive: true);
  });

  ProviderContainer makeContainer() => ProviderContainer(overrides: []);

  test('initial state equals PlayerState.initial()', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    final s = c.read(playerProvider);
    expect(s.name, '');
    expect(s.glyphsCollected, isEmpty);
    expect(s.levelsCompleted, isEmpty);
    expect(s.preTestScore, isNull);
    expect(s.postTestScore, isNull);
    expect(s.echoes, isEmpty);
  });

  test('setName updates state and persists across containers', () {
    final c1 = makeContainer();
    c1.read(playerProvider.notifier).setName('Maria');
    c1.dispose();

    final c2 = makeContainer();
    addTearDown(c2.dispose);
    expect(c2.read(playerProvider).name, 'Maria');
  });

  test('addGlyph is idempotent — duplicate glyph appears only once', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(playerProvider.notifier).addGlyph('⊆');
    c.read(playerProvider.notifier).addGlyph('⊆');
    expect(c.read(playerProvider).glyphsCollected, hasLength(1));
    expect(c.read(playerProvider).glyphsCollected.first, '⊆');
  });

  test('markEchoReviewed replaces Echo immutably (original arg unchanged)', () {
    final c = makeContainer();
    addTearDown(c.dispose);

    final original = Echo(
      problemId: 'p1',
      attemptedAt: 1000,
      wrongAnswer: '5',
    );

    c.read(playerProvider.notifier).addEcho(original);
    expect(original.reviewed, isFalse); // arg unchanged

    c.read(playerProvider.notifier).markEchoReviewed('p1');

    final updated = c.read(playerProvider).echoes.first;
    expect(updated.reviewed, isTrue);
    expect(original.reviewed, isFalse); // still false — immutability preserved
  });

  test('markEchoReviewed no-ops when problemId not found', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    // Should not throw.
    c.read(playerProvider.notifier).markEchoReviewed('nonexistent');
    expect(c.read(playerProvider).echoes, isEmpty);
  });

  test('markLevelComplete is idempotent', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(playerProvider.notifier).markLevelComplete(1);
    c.read(playerProvider.notifier).markLevelComplete(1);
    expect(c.read(playerProvider).levelsCompleted, hasLength(1));
  });

  test('recordPreTestScore and recordPostTestScore persist', () {
    final c1 = makeContainer();
    c1.read(playerProvider.notifier).recordPreTestScore(80);
    c1.read(playerProvider.notifier).recordPostTestScore(95);
    c1.dispose();

    final c2 = makeContainer();
    addTearDown(c2.dispose);
    expect(c2.read(playerProvider).preTestScore, 80);
    expect(c2.read(playerProvider).postTestScore, 95);
  });

  test('persisted JSON is valid and round-trips', () {
    final box = Hive.box<String>('player');
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(playerProvider.notifier).setName('Roundtrip');
    final raw = box.get('state')!;
    final decoded =
        PlayerState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(decoded.name, 'Roundtrip');
  });

  test('recordSprintResult marks the run complete and stores best time', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c
        .read(playerProvider.notifier)
        .recordSprintResult(111, 5400, completed: true);
    expect(c.read(playerProvider).levelsCompleted, contains(111));
    expect(c.read(playerProvider).bestSprintMs['111'], 5400);
  });

  test('recordSprintResult keeps the faster time on a repeat run', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    final n = c.read(playerProvider.notifier);
    n.recordSprintResult(111, 5400, completed: true);
    n.recordSprintResult(111, 7000, completed: true); // slower — ignored
    n.recordSprintResult(111, 3200, completed: true); // faster — kept
    expect(c.read(playerProvider).bestSprintMs['111'], 3200);
    expect(
      c.read(playerProvider).levelsCompleted.where((e) => e == 111).length,
      1,
    );
  });

  test('recordSprintResult with completed:false is a no-op', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c
        .read(playerProvider.notifier)
        .recordSprintResult(112, 9000, completed: false);
    expect(c.read(playerProvider).levelsCompleted, isEmpty);
    expect(c.read(playerProvider).bestSprintMs, isEmpty);
  });
}
