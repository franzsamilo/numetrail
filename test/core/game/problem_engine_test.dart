import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/core/game/problem_engine.dart';
import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';

Problem _p(String id,
    {SkillTag skill = SkillTag.setsUnion, int difficulty = 1}) {
  return Problem(
    id: id,
    skill: skill,
    difficulty: difficulty,
    prompt: id,
    type: 'numeric',
    answer: 1,
    explanation: '—',
  );
}

void main() {
  group('pickNextProblem', () {
    test('returns null for an empty pool', () {
      expect(pickNextProblem(pool: const <Problem>[]), isNull);
    });

    test('returns the only problem when the pool has one item', () {
      final pool = <Problem>[_p('a')];
      final out = pickNextProblem(pool: pool, random: math.Random(0));
      expect(out!.id, 'a');
    });

    test('avoids recent ids when other options exist', () {
      final pool = <Problem>[_p('a'), _p('b'), _p('c')];
      final rng = math.Random(0);
      for (var i = 0; i < 25; i++) {
        final out = pickNextProblem(
            pool: pool, recentIds: const <String>['a'], random: rng);
        expect(out!.id, isNot('a'));
      }
    });

    test('falls back to the full pool when recentIds covers everything', () {
      final pool = <Problem>[_p('a'), _p('b')];
      final out = pickNextProblem(
        pool: pool,
        recentIds: const <String>['a', 'b'],
        random: math.Random(7),
      );
      expect(out, isNotNull);
      expect(<String>['a', 'b'], contains(out!.id));
    });

    test(
        'over many picks, never picks the same problem twice in a row when '
        'avoided via recentIds', () {
      final pool = <Problem>[_p('a'), _p('b'), _p('c')];
      final rng = math.Random(123);
      String? last;
      for (var i = 0; i < 40; i++) {
        final out = pickNextProblem(
          pool: pool,
          recentIds: last == null ? const <String>[] : <String>[last],
          random: rng,
        );
        expect(out, isNotNull);
        expect(out!.id, isNot(last));
        last = out.id;
      }
    });

    test(
        'preferredDifficulty returns a matching-difficulty problem when one '
        'exists in the pool', () {
      final pool = <Problem>[
        _p('a', difficulty: 1),
        _p('b', difficulty: 2),
        _p('c', difficulty: 3),
        _p('d', difficulty: 2),
      ];
      final rng = math.Random(0);
      // Over many picks at difficulty 2, every pick should be either b or d.
      for (var i = 0; i < 40; i++) {
        final out = pickNextProblem(
          pool: pool,
          preferredDifficulty: 2,
          random: rng,
        );
        expect(out, isNotNull);
        expect(out!.difficulty, 2);
      }
    });

    test(
        'preferredDifficulty falls back to the nearest difficulty when '
        'no exact match exists', () {
      final pool = <Problem>[
        _p('a', difficulty: 1),
        _p('b', difficulty: 3),
      ];
      // Target difficulty 2 doesn't exist; the picker walks outward by ±1
      // and lands on either 1 or 3 — never null.
      final rng = math.Random(0);
      for (var i = 0; i < 20; i++) {
        final out = pickNextProblem(
          pool: pool,
          preferredDifficulty: 2,
          random: rng,
        );
        expect(out, isNotNull);
        expect(<int>[1, 3], contains(out!.difficulty));
      }
    });

    test('preferredDifficulty still honors recentIds', () {
      final pool = <Problem>[
        _p('a', difficulty: 2),
        _p('b', difficulty: 2),
        _p('c', difficulty: 2),
      ];
      final rng = math.Random(0);
      for (var i = 0; i < 30; i++) {
        final out = pickNextProblem(
          pool: pool,
          recentIds: const <String>['a'],
          preferredDifficulty: 2,
          random: rng,
        );
        expect(out, isNotNull);
        expect(out!.id, isNot('a'));
      }
    });
  });

  group('difficultyForCheckpoint', () {
    test('warm-up checkpoints (0, 1) target difficulty 1', () {
      expect(difficultyForCheckpoint(0), 1);
      expect(difficultyForCheckpoint(1), 1);
    });

    test('build checkpoints (2, 3) target difficulty 2', () {
      expect(difficultyForCheckpoint(2), 2);
      expect(difficultyForCheckpoint(3), 2);
    });

    test('final checkpoint (4) targets difficulty 3', () {
      expect(difficultyForCheckpoint(4), 3);
    });

    test('saturates at difficulty 3 beyond the final checkpoint', () {
      expect(difficultyForCheckpoint(5), 3);
      expect(difficultyForCheckpoint(10), 3);
    });
  });

  group('pickNextProblem filters', () {
    final pool = <Problem>[
      _p('a-1', skill: SkillTag.opsAdd, difficulty: 1),
      _p('a-2', skill: SkillTag.opsAdd, difficulty: 2),
      _p('s-erunt-1', skill: SkillTag.opsSubtract, difficulty: 2),
      _p('m-3', skill: SkillTag.opsMultiply, difficulty: 3),
    ];

    test('skillFilter restricts to listed tags', () {
      for (var i = 0; i < 30; i++) {
        final p = pickNextProblem(
          pool: pool,
          recentIds: const <String>[],
          skillFilter: const <String>['ops.add'],
          random: math.Random(i),
        );
        expect(p, isNotNull);
        expect(p!.id.startsWith('a-'), isTrue);
      }
    });

    test('idPrefix narrows by id prefix', () {
      final p = pickNextProblem(
        pool: pool,
        recentIds: const <String>[],
        idPrefix: 's-erunt',
        random: math.Random(0),
      );
      expect(p?.id, 's-erunt-1');
    });

    test('difficultyBand keeps within range', () {
      for (var i = 0; i < 30; i++) {
        final p = pickNextProblem(
          pool: pool,
          recentIds: const <String>[],
          difficultyBand: const (1, 2),
          random: math.Random(i),
        );
        expect(p, isNotNull);
        expect(p!.difficulty >= 1 && p.difficulty <= 2, isTrue);
      }
    });

    test('combined filters scope to intersection', () {
      for (var i = 0; i < 30; i++) {
        final p = pickNextProblem(
          pool: pool,
          recentIds: const <String>[],
          skillFilter: const <String>['ops.add', 'ops.subtract'],
          difficultyBand: const (2, 2),
          random: math.Random(i),
        );
        expect(p, isNotNull);
        expect(p!.difficulty, 2);
        expect(<String>{'ops.add', 'ops.subtract'}, contains(p.skill.tag));
      }
    });

    test('returns null when filters exclude every problem', () {
      final p = pickNextProblem(
        pool: pool,
        recentIds: const <String>[],
        skillFilter: const <String>['ops.divide'],
        random: math.Random(0),
      );
      expect(p, isNull);
    });

    test('no filters → behaves as before', () {
      final p = pickNextProblem(
        pool: pool,
        recentIds: const <String>[],
        random: math.Random(0),
      );
      expect(p, isNotNull);
    });
  });
}
