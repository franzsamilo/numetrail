import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/content/content_loader.dart';
import 'package:numetrail/core/types/level.dart';
import 'package:numetrail/core/types/skill_tag.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContentLoader', () {
    setUp(() {
      // Reset the singleton's loaded state so each test starts fresh.
      // We access the instance and reset via reflection-equivalent: since the
      // loader caches, we directly manipulate via the internal flag by
      // calling load() again — but because we can't reset _loaded from
      // outside, we rely on the fact that all tests share the same instance
      // and load() is idempotent after the first call.
    });

    test('load() does not throw when asset bundle has no content files',
        () async {
      // The test asset bundle has no level or problem files registered.
      // load() must complete without throwing.
      await expectLater(
        ContentLoader.instance.load(),
        completes,
      );
    });

    test('level(99) returns null for a non-existent level', () async {
      await ContentLoader.instance.load();

      expect(ContentLoader.instance.level(99), isNull);
    });

    test('problemPool("missing") returns an empty list', () async {
      await ContentLoader.instance.load();

      expect(ContentLoader.instance.problemPool('missing'), isEmpty);
    });

    test(
        'problemPool with a known pool name returns a list (empty if not loaded)',
        () async {
      await ContentLoader.instance.load();

      // No actual JSON files exist yet; the loader should return [] gracefully.
      final pool = ContentLoader.instance.problemPool('sets_grade7');
      expect(pool, isA<List>());
    });

    test('load() is idempotent — calling twice does not throw', () async {
      await ContentLoader.instance.load();
      await expectLater(ContentLoader.instance.load(), completes);
    });

    test('rootBundle is available in test environment', () {
      // Confirm TestWidgetsFlutterBinding set up the channel correctly.
      expect(rootBundle, isNotNull);
    });

    test('loads level 1 from assets', () async {
      await ContentLoader.instance.load();
      final level = ContentLoader.instance.level(1);
      expect(level, isNotNull);
      expect(level!.name, 'The Sundered Sets');
      // The level grew a fork + alt exit chain so the JSON now has more
      // than the original six rooms — assert the lower bound so the test
      // stays load-bearing without coupling to the exact room count.
      expect(level.rooms.length, greaterThanOrEqualTo(6));
      expect(level.rooms.firstWhere((r) => r.isStart).id, isNotEmpty);
      expect(level.rooms.firstWhere((r) => r.isExit).id, isNotEmpty);
    });

    test('loads sets_grade7 pool from assets', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('sets_grade7');
      expect(pool, hasLength(20));
      expect(pool.map((p) => p.skill).toSet(), {
        SkillTag.setsUnion,
        SkillTag.setsIntersection,
        SkillTag.setsDifference,
        SkillTag.setsSubset,
      });
    });

    test('ERUNT levels 2–4 all load and reference valid pools', () async {
      await ContentLoader.instance.load();
      final l2 = ContentLoader.instance.level(2);
      final l3 = ContentLoader.instance.level(3);
      final l4 = ContentLoader.instance.level(4);
      expect(l2?.name, 'The Counting Hall');
      expect(l2?.problemPool, 'basic_ops_grade7');
      expect(l3?.name, 'The Number Bridge');
      expect(l3?.problemPool, 'multiplication_grade7');
      expect(l4?.name, "The Cipher's Vault");
      expect(l4?.problemPool, 'division_grade7');
      // Every level has a start and an exit.
      for (final level in <Level?>[l2, l3, l4]) {
        expect(level!.rooms.where((r) => r.isStart).length, 1);
        expect(level.rooms.where((r) => r.isExit).length, 1);
      }
    });

    test('multiplication_grade7 pool is all ops.multiply', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('multiplication_grade7');
      expect(pool, isNotEmpty);
      expect(pool.every((p) => p.skill == SkillTag.opsMultiply), isTrue);
    });

    test('division_grade7 pool is all ops.divide', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('division_grade7');
      expect(pool, isNotEmpty);
      expect(pool.every((p) => p.skill == SkillTag.opsDivide), isTrue);
    });

    test('all multiple-choice problems across all pools have answer in choices',
        () async {
      await ContentLoader.instance.load();
      const poolNames = <String>[
        'sets_grade7',
        'basic_ops_grade7',
        'multiplication_grade7',
        'division_grade7',
        'erunt_test',
      ];
      for (final name in poolNames) {
        final pool = ContentLoader.instance.problemPool(name);
        for (final p in pool.where((p) => p.type == 'multiple-choice')) {
          expect(
            p.choices,
            contains(p.answer),
            reason: 'Pool "$name" problem "${p.id}" answer not in choices',
          );
        }
      }
    });

    test('erunt_test pool has 16 questions balanced 4 per op', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('erunt_test');
      expect(pool, hasLength(16));
      final byOp = <SkillTag, int>{};
      for (final p in pool) {
        byOp.update(p.skill, (n) => n + 1, ifAbsent: () => 1);
      }
      // Balanced: 4 questions per operation so pre / post score distribution
      // is comparable across the four ERUNT skills.
      expect(byOp[SkillTag.opsAdd], 4);
      expect(byOp[SkillTag.opsSubtract], 4);
      expect(byOp[SkillTag.opsMultiply], 4);
      expect(byOp[SkillTag.opsDivide], 4);
    });

    // -------------------------------------------------------------------------
    // Schema sweep — every problem across every pool must satisfy the contract
    // the runtime relies on. A broken field here is silent gameplay corruption.
    // -------------------------------------------------------------------------

    group('schema sweep across all pools', () {
      const allPools = <String>[
        'sets_grade7',
        'basic_ops_grade7',
        'multiplication_grade7',
        'division_grade7',
        'erunt_test',
      ];

      test('every problem has non-empty id, prompt, type, explanation',
          () async {
        await ContentLoader.instance.load();
        for (final name in allPools) {
          final pool = ContentLoader.instance.problemPool(name);
          for (final p in pool) {
            expect(p.id, isNotEmpty,
                reason: '$name has a problem with empty id');
            expect(p.prompt, isNotEmpty,
                reason: '$name/${p.id} has empty prompt');
            expect(p.type, isNotEmpty, reason: '$name/${p.id} has empty type');
            expect(p.explanation, isNotEmpty,
                reason: '$name/${p.id} has empty explanation');
          }
        }
      });

      test('every problem.type is numeric or multiple-choice', () async {
        await ContentLoader.instance.load();
        const valid = <String>{'numeric', 'multiple-choice'};
        for (final name in allPools) {
          for (final p in ContentLoader.instance.problemPool(name)) {
            expect(valid, contains(p.type),
                reason: '$name/${p.id} has unknown type "${p.type}"');
          }
        }
      });

      test('every problem has a non-null answer', () async {
        await ContentLoader.instance.load();
        for (final name in allPools) {
          for (final p in ContentLoader.instance.problemPool(name)) {
            expect(p.answer, isNotNull,
                reason: '$name/${p.id} has null answer');
          }
        }
      });

      test(
          'every multiple-choice problem has non-empty choices including '
          'the answer', () async {
        await ContentLoader.instance.load();
        for (final name in allPools) {
          final mc = ContentLoader.instance
              .problemPool(name)
              .where((p) => p.type == 'multiple-choice');
          for (final p in mc) {
            expect(p.choices, isNotNull, reason: '$name/${p.id} no choices');
            expect(p.choices, isNotEmpty,
                reason: '$name/${p.id} empty choices');
            expect(p.choices, contains(p.answer),
                reason: '$name/${p.id} answer "${p.answer}" not in choices');
          }
        }
      });

      test('every skill string round-trips through SkillTag.fromTag', () async {
        await ContentLoader.instance.load();
        for (final name in allPools) {
          for (final p in ContentLoader.instance.problemPool(name)) {
            // p.skill is already a SkillTag at this point — the loader threw
            // on unknown strings during parse — but assert the round-trip
            // explicitly so a regression is loud.
            expect(SkillTag.fromTag(p.skill.tag), p.skill,
                reason: '$name/${p.id} skill failed round-trip');
          }
        }
      });

      test('no duplicate problem ids across any pool', () async {
        await ContentLoader.instance.load();
        final seen = <String, String>{}; // id -> pool name
        for (final name in allPools) {
          for (final p in ContentLoader.instance.problemPool(name)) {
            expect(seen, isNot(contains(p.id)),
                reason:
                    'Problem id "${p.id}" appears in both $name and ${seen[p.id]}');
            seen[p.id] = name;
          }
        }
      });

      test('every problem.difficulty is 1, 2, or 3', () async {
        await ContentLoader.instance.load();
        for (final name in allPools) {
          for (final p in ContentLoader.instance.problemPool(name)) {
            expect(<int>{1, 2, 3}, contains(p.difficulty),
                reason: '$name/${p.id} has difficulty ${p.difficulty}');
          }
        }
      });
    });

    // -------------------------------------------------------------------------
    // Level schema sweep — every level must have a valid room graph the game
    // can actually navigate.
    // -------------------------------------------------------------------------

    group('level schema sweep', () {
      test('every loaded level has exactly one start and at least one exit',
          () async {
        await ContentLoader.instance.load();
        for (final id in const <int>[1, 2, 3, 4]) {
          final level = ContentLoader.instance.level(id);
          expect(level, isNotNull, reason: 'Level $id missing');
          expect(level!.rooms.where((r) => r.isStart).length, 1,
              reason: 'Level $id should have exactly one start');
          expect(level.rooms.where((r) => r.isExit).length,
              greaterThanOrEqualTo(1),
              reason: 'Level $id should have at least one exit');
        }
      });

      test('every level.problemPool points to a loaded pool', () async {
        await ContentLoader.instance.load();
        for (final id in const <int>[1, 2, 3, 4]) {
          final level = ContentLoader.instance.level(id);
          expect(level, isNotNull);
          final pool = ContentLoader.instance.problemPool(level!.problemPool);
          expect(pool, isNotEmpty,
              reason: 'Level $id pool "${level.problemPool}" is empty');
        }
      });

      test('all room.exits reference rooms that exist on the same level',
          () async {
        await ContentLoader.instance.load();
        for (final id in const <int>[1, 2, 3, 4]) {
          final level = ContentLoader.instance.level(id);
          expect(level, isNotNull);
          final ids = level!.rooms.map((r) => r.id).toSet();
          for (final room in level.rooms) {
            for (final exitId in room.exits) {
              expect(ids, contains(exitId),
                  reason:
                      'Level $id room "${room.id}" exits to unknown "$exitId"');
            }
          }
        }
      });

      // -------------------------------------------------------------------------
      // Pool depth — guarantees that a full run (5 checkpoints × 3 doors = 15
      // distinct picks) never starves the picker. The picker biases toward a
      // target difficulty per checkpoint (d1, d1, d2, d2, d3), so each pool
      // needs at least 6 d1 (cp 0–1), 6 d2 (cp 2–3), and 3 d3 (cp 4) to serve
      // the run without falling back to a neighbor tier.
      // -------------------------------------------------------------------------

      test(
          'every level pool has enough problems per difficulty for a full '
          '15-pick run', () async {
        await ContentLoader.instance.load();
        const levelPools = <String>{
          'sets_grade7',
          'basic_ops_grade7',
          'multiplication_grade7',
          'division_grade7',
        };
        for (final name in levelPools) {
          final pool = ContentLoader.instance.problemPool(name);
          final byDifficulty = <int, int>{};
          for (final p in pool) {
            byDifficulty.update(p.difficulty, (n) => n + 1, ifAbsent: () => 1);
          }
          expect(pool.length, greaterThanOrEqualTo(15),
              reason: '$name has only ${pool.length} problems; need ≥ 15');
          expect(byDifficulty[1] ?? 0, greaterThanOrEqualTo(6),
              reason: '$name has only ${byDifficulty[1] ?? 0} d1 problems; '
                  'need ≥ 6 for checkpoints 0–1');
          expect(byDifficulty[2] ?? 0, greaterThanOrEqualTo(6),
              reason: '$name has only ${byDifficulty[2] ?? 0} d2 problems; '
                  'need ≥ 6 for checkpoints 2–3');
          expect(byDifficulty[3] ?? 0, greaterThanOrEqualTo(3),
              reason: '$name has only ${byDifficulty[3] ?? 0} d3 problems; '
                  'need ≥ 3 for the final checkpoint');
        }
      });

      test('every non-exit room has altExit set (two-exit contract)', () async {
        await ContentLoader.instance.load();
        for (final id in const <int>[1, 2, 3, 4]) {
          final level = ContentLoader.instance.level(id);
          expect(level, isNotNull);
          for (final room in level!.rooms.where((r) => !r.isExit)) {
            expect(room.altExit, isNotNull,
                reason: 'Level $id room "${room.id}" missing altExit');
          }
        }
      });
    });
  });
}
