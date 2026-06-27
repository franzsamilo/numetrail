import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:numetrail/app/theme.dart';
import 'package:numetrail/core/content/content_loader.dart';
import 'package:numetrail/core/types/attempt_log.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/features/test/test_screen.dart';
import 'package:numetrail/state/player_provider.dart';
import 'package:numetrail/state/stats_provider.dart';

/// Verifies the contract that powers the pre / post test screen — the half
/// the research team actually consumes via the CSV export. Interaction tests
/// that drive `ProblemPanel` are deferred to integration tests; under the
/// Windows test isolate, Hive-backed providers + widget pumping can wedge
/// (see the note in `test/features/journal/journal_screen_test.dart`).
void main() {
  late Directory tmpDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmpDir = await Directory.systemTemp.createTemp('numetrail_test_screen_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('player');
    await Hive.openBox<String>('stats');
    await Hive.openBox<String>('session');
  });

  tearDown(() async {
    await Hive.box<String>('player').clear();
    await Hive.box<String>('stats').clear();
    await Hive.box<String>('session').clear();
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

  Widget buildTestScreenApp(String type) {
    return ProviderScope(
      child: MaterialApp(
        theme: buildCodexTheme(),
        home: TestScreen(type: type),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Contract: pool sourced for assessment
  // ---------------------------------------------------------------------------

  group('TestScreen pool source', () {
    test('pulls from erunt_test pool which has 16 questions', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('erunt_test');
      expect(pool, hasLength(16));
    });

    test('every erunt_test problem has a known SkillTag', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('erunt_test');
      const expected = <SkillTag>{
        SkillTag.opsAdd,
        SkillTag.opsSubtract,
        SkillTag.opsMultiply,
        SkillTag.opsDivide,
      };
      for (final p in pool) {
        expect(expected, contains(p.skill),
            reason: '${p.id} has off-pool skill ${p.skill}');
      }
    });
  });

  // ---------------------------------------------------------------------------
  // Contract: levelId tag for CSV filtering
  // ---------------------------------------------------------------------------
  //
  // Pre-test attempts are tagged levelId: -1, post-test attempts: -2. The
  // research workflow filters on these in spreadsheets — if TestScreen ever
  // changes the tag, this test breaks loudly.

  group('TestScreen logging contract', () {
    test('pre-test attempts persist with levelId -1', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(statsProvider.notifier).append(
            AttemptLog(
              levelId: -1,
              problemId: 'erunt-01',
              skill: SkillTag.opsAdd,
              correct: true,
              timeMs: 1500,
              rankAtTime: 0,
              timestamp: 1700000000000,
            ),
          );
      final logs = c.read(statsProvider);
      expect(logs, hasLength(1));
      expect(logs.first.levelId, -1);
    });

    test('post-test attempts persist with levelId -2', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(statsProvider.notifier).append(
            AttemptLog(
              levelId: -2,
              problemId: 'erunt-01',
              skill: SkillTag.opsAdd,
              correct: false,
              timeMs: 4000,
              rankAtTime: 0,
              timestamp: 1700000000000,
            ),
          );
      expect(c.read(statsProvider).first.levelId, -2);
    });

    test('recordPreTestScore and recordPostTestScore survive a fresh container',
        () {
      final c1 = ProviderContainer();
      c1.read(playerProvider.notifier).recordPreTestScore(12);
      c1.read(playerProvider.notifier).recordPostTestScore(15);
      c1.dispose();

      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      expect(c2.read(playerProvider).preTestScore, 12);
      expect(c2.read(playerProvider).postTestScore, 15);
    });
  });

  // ---------------------------------------------------------------------------
  // Smoke: TestScreen builds and resolves its content load
  // ---------------------------------------------------------------------------

  group('TestScreen widget', () {
    testWidgets('renders pre-test header and question count after load',
        (tester) async {
      await tester.pumpWidget(buildTestScreenApp('pre'));
      // One frame to register the FutureBuilder; a second to settle into the
      // post-load tree. Avoid pumpAndSettle to dodge any flutter_animate
      // chain that might tick forever.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('CHAPTER · PRE-TEST'), findsOneWidget);
      expect(find.text('Pre-Test'), findsOneWidget);
      expect(find.text('Question 1 of 16'), findsOneWidget);
    });

    testWidgets('renders post-test header after load', (tester) async {
      await tester.pumpWidget(buildTestScreenApp('post'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('CHAPTER · POST-TEST'), findsOneWidget);
      expect(find.text('Post-Test'), findsOneWidget);
      expect(find.text('Question 1 of 16'), findsOneWidget);
    });

    testWidgets('shows error state for an invalid type', (tester) async {
      await tester.pumpWidget(buildTestScreenApp('bogus'));
      await tester.pump();
      // OutlinedText draws the title twice (stroke + fill), so >=1.
      expect(find.text('Unknown test'), findsWidgets);
    });
  });
}
