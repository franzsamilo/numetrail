import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:numetrail/core/types/attempt_log.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/state/stats_provider.dart';

AttemptLog _makeLog({int levelId = 1, String problemId = 'p1'}) {
  return AttemptLog(
    levelId: levelId,
    problemId: problemId,
    skill: SkillTag.setsUnion,
    correct: true,
    timeMs: 1200,
    rankAtTime: 2,
    timestamp: 1000000,
  );
}

void main() {
  late Directory tmpDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmpDir = await Directory.systemTemp.createTemp('numetrail_stats_test_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('stats');
  });

  tearDown(() async {
    await Hive.box<String>('stats').clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await tmpDir.delete(recursive: true);
  });

  ProviderContainer makeContainer() => ProviderContainer();

  test('empty list on first load', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    expect(c.read(statsProvider), isEmpty);
  });

  test('append adds log to the list', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(statsProvider.notifier).append(_makeLog());
    expect(c.read(statsProvider), hasLength(1));
    expect(c.read(statsProvider).first.problemId, 'p1');
  });

  test('append persists and is readable across containers', () {
    final c1 = makeContainer();
    c1.read(statsProvider.notifier).append(_makeLog(problemId: 'pA'));
    c1.read(statsProvider.notifier).append(_makeLog(problemId: 'pB'));
    c1.dispose();

    final c2 = makeContainer();
    addTearDown(c2.dispose);
    expect(c2.read(statsProvider), hasLength(2));
    expect(c2.read(statsProvider).map((l) => l.problemId).toList(),
        containsAll(['pA', 'pB']));
  });

  test('clearAll resets to empty and persists', () async {
    final c1 = makeContainer();
    c1.read(statsProvider.notifier).append(_makeLog());
    c1.read(statsProvider.notifier).clearAll();
    c1.dispose();

    // Close and reopen the box to confirm the cleared state was actually written
    // to storage, not just reflected in memory.
    await Hive.close();
    await Hive.openBox<String>('stats');

    final c2 = makeContainer();
    addTearDown(c2.dispose);
    expect(c2.read(statsProvider), isEmpty);
  });

  test('multiple appends accumulate correctly', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    for (var i = 0; i < 5; i++) {
      c.read(statsProvider.notifier).append(_makeLog(problemId: 'p$i'));
    }
    expect(c.read(statsProvider), hasLength(5));
  });

  test('build() skips corrupt entries instead of failing whole load', () async {
    // Write one corrupt entry and one valid entry directly into the box.
    final box = Hive.box<String>('stats');
    await box.add('{"this":"is not an attempt log"}');
    await box.add(jsonEncode(_makeLog(problemId: 'valid').toJson()));

    // A new container re-runs build() against the populated box.
    final c = makeContainer();
    addTearDown(c.dispose);

    // Only the valid entry should survive; the corrupt one is silently skipped.
    expect(c.read(statsProvider), hasLength(1));
    expect(c.read(statsProvider).first.problemId, 'valid');
  });
}
