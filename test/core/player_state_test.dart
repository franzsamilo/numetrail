import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/types/attempt_log.dart';
import 'package:numetrail/core/types/echo.dart';
import 'package:numetrail/core/types/player_state.dart';
import 'package:numetrail/core/types/skill_tag.dart';

void main() {
  group('PlayerState', () {
    test('initial() returns an empty state', () {
      final state = PlayerState.initial();

      expect(state.name, '');
      expect(state.glyphsCollected, isEmpty);
      expect(state.levelsCompleted, isEmpty);
      expect(state.preTestScore, isNull);
      expect(state.postTestScore, isNull);
      expect(state.echoes, isEmpty);
      expect(state.stats, isEmpty);
    });

    test('copyWith only mutates the fields that are passed', () {
      final original = PlayerState.initial();

      final updated = original.copyWith(
        name: 'Ana',
        glyphsCollected: ['⊆'],
      );

      expect(updated.name, 'Ana');
      expect(updated.glyphsCollected, ['⊆']);
      // Unchanged fields must remain equal to original.
      expect(updated.levelsCompleted, original.levelsCompleted);
      expect(updated.preTestScore, original.preTestScore);
      expect(updated.postTestScore, original.postTestScore);
      expect(updated.echoes, original.echoes);
      expect(updated.stats, original.stats);
    });

    test('copyWith does not mutate the original', () {
      final original = PlayerState.initial();
      original.copyWith(name: 'ghost');

      expect(original.name, '');
    });

    test('full JSON round-trip with one Echo and one AttemptLog', () {
      final echo = Echo(
        problemId: 'sets-001',
        attemptedAt: 1716000000,
        wrongAnswer: '{1,2,3}',
        reviewed: false,
      );

      final log = const AttemptLog(
        levelId: 1,
        problemId: 'sets-001',
        skill: SkillTag.setsUnion,
        correct: false,
        timeMs: 4200,
        rankAtTime: 2,
        timestamp: 1716000000,
      );

      final state = PlayerState(
        name: 'Ana',
        glyphsCollected: ['⊆', 'ℝ'],
        levelsCompleted: [1],
        preTestScore: 12,
        postTestScore: 18,
        echoes: [echo],
        stats: [log],
      );

      final json =
          jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>;
      final restored = PlayerState.fromJson(json);

      expect(restored.name, state.name);
      expect(restored.glyphsCollected, state.glyphsCollected);
      expect(restored.levelsCompleted, state.levelsCompleted);
      expect(restored.preTestScore, state.preTestScore);
      expect(restored.postTestScore, state.postTestScore);

      expect(restored.echoes, hasLength(1));
      expect(restored.echoes.first.problemId, echo.problemId);
      expect(restored.echoes.first.wrongAnswer, echo.wrongAnswer);
      expect(restored.echoes.first.reviewed, echo.reviewed);

      expect(restored.stats, hasLength(1));
      expect(restored.stats.first.levelId, log.levelId);
      expect(restored.stats.first.skill, log.skill);
      expect(restored.stats.first.correct, log.correct);
      expect(restored.stats.first.timeMs, log.timeMs);
    });

    test('null test scores survive a round-trip', () {
      final state = PlayerState.initial();
      final json =
          jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>;
      final restored = PlayerState.fromJson(json);

      expect(restored.preTestScore, isNull);
      expect(restored.postTestScore, isNull);
    });

    test('copyWith can clear nullable scores by passing null', () {
      final s = PlayerState(
        name: 'a',
        glyphsCollected: const [],
        levelsCompleted: const [],
        preTestScore: 80,
        postTestScore: 92,
        echoes: const [],
        stats: const [],
      );
      final cleared = s.copyWith(preTestScore: null, postTestScore: null);
      expect(cleared.preTestScore, isNull);
      expect(cleared.postTestScore, isNull);
    });

    test('fromJson tolerates missing list fields', () {
      final s = PlayerState.fromJson(<String, dynamic>{'name': 'partial'});
      expect(s.name, 'partial');
      expect(s.glyphsCollected, isEmpty);
      expect(s.levelsCompleted, isEmpty);
      expect(s.echoes, isEmpty);
      expect(s.stats, isEmpty);
      expect(s.preTestScore, isNull);
      expect(s.postTestScore, isNull);
    });
  });
}
