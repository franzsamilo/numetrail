import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:numetrail/state/session_provider.dart';

void main() {
  late Directory tmpDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmpDir = await Directory.systemTemp.createTemp('numetrail_session_test_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('session');
  });

  tearDown(() async {
    await Hive.box<String>('session').clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await tmpDir.delete(recursive: true);
  });

  ProviderContainer makeContainer() => ProviderContainer();

  test('initial state is SessionState.empty()', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    final s = c.read(sessionProvider);
    expect(s.levelId, isNull);
    expect(s.currentRoomId, isNull);
    expect(s.rank, 1);
    expect(s.correctStreak, 0);
    expect(s.wrongStreak, 0);
    expect(s.startedAt, 0);
    expect(s.traversedRoomIds, isEmpty);
  });

  test(
      'startLevel sets levelId, currentRoomId, traversedRoomIds, resets streaks',
      () {
    final c = makeContainer();
    addTearDown(c.dispose);

    // Dirty state first.
    c.read(sessionProvider.notifier).startLevel(1, 'r1');
    c.read(sessionProvider.notifier).recordCorrect();
    c.read(sessionProvider.notifier).recordCorrect(); // rank -> 2

    // Now start a fresh level.
    c.read(sessionProvider.notifier).startLevel(2, 'r0');

    final s = c.read(sessionProvider);
    expect(s.levelId, 2);
    expect(s.currentRoomId, 'r0');
    expect(s.traversedRoomIds, ['r0']);
    expect(s.rank, 1);
    expect(s.correctStreak, 0);
    expect(s.wrongStreak, 0);
    expect(s.startedAt, isNonZero);
  });

  test('two consecutive recordCorrect calls raise rank by 1', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).startLevel(1, 'r1');
    expect(c.read(sessionProvider).rank, 1);

    c.read(sessionProvider.notifier).recordCorrect();
    expect(
        c.read(sessionProvider).rank, 1); // first correct: no rank change yet

    c.read(sessionProvider.notifier).recordCorrect();
    expect(c.read(sessionProvider).rank, 2); // second correct: rank up
  });

  test('rank is capped at 5 after sufficient correct streaks', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).startLevel(1, 'r1');

    // 8 corrects in a row => rank increases at 2,4,6,8 => +4, total 5 (cap)
    for (var i = 0; i < 10; i++) {
      c.read(sessionProvider.notifier).recordCorrect();
    }
    expect(c.read(sessionProvider).rank, 5);
  });

  test('recordWrong drops rank but never below 1', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).startLevel(1, 'r1');
    expect(c.read(sessionProvider).rank, 1);

    c.read(sessionProvider.notifier).recordWrong();
    expect(c.read(sessionProvider).rank, 1); // floor

    // Raise rank to 3 then drop.
    for (var i = 0; i < 4; i++) {
      c.read(sessionProvider.notifier).recordCorrect();
    }
    expect(c.read(sessionProvider).rank, 3);

    c.read(sessionProvider.notifier).recordWrong();
    expect(c.read(sessionProvider).rank, 2);
  });

  test('recordWrong resets correctStreak', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).startLevel(1, 'r1');
    c.read(sessionProvider.notifier).recordCorrect();
    c.read(sessionProvider.notifier).recordWrong();
    expect(c.read(sessionProvider).correctStreak, 0);
  });

  test('clear() resets to empty state', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).startLevel(3, 'r5');
    c.read(sessionProvider.notifier).clear();
    final s = c.read(sessionProvider);
    expect(s.levelId, isNull);
    expect(s.traversedRoomIds, isEmpty);
    expect(s.rank, 1);
  });

  test('JSON round-trip survives a container restart', () {
    final c1 = makeContainer();
    c1.read(sessionProvider.notifier).startLevel(1, 'r1');
    c1.read(sessionProvider.notifier).recordCorrect();
    c1.read(sessionProvider.notifier).recordCorrect();
    c1.read(sessionProvider.notifier).enterRoom('r2');
    c1.dispose();

    final c2 = makeContainer();
    addTearDown(c2.dispose);
    final s = c2.read(sessionProvider);
    expect(s.levelId, 1);
    expect(s.rank, 2);
    expect(s.traversedRoomIds, containsAll(['r1', 'r2']));
  });

  test('enterRoom does not double-append when already the last room', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).startLevel(1, 'r1');
    c.read(sessionProvider.notifier).enterRoom('r1');
    expect(c.read(sessionProvider).traversedRoomIds, hasLength(1));
  });

  test('setCurrentProblem updates problemId and resets wrongStreak', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).startLevel(1, 'r1');
    c.read(sessionProvider.notifier).recordWrong();
    c.read(sessionProvider.notifier).recordWrong();
    expect(c.read(sessionProvider).wrongStreak, 2);

    c.read(sessionProvider.notifier).setCurrentProblem('p42');
    expect(c.read(sessionProvider).currentProblemId, 'p42');
    expect(c.read(sessionProvider).wrongStreak, 0);
  });
}
