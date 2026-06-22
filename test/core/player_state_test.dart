import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/types/echo.dart';
import 'package:numetrail/core/types/player_state.dart';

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
    });

    test('copyWith does not mutate the original', () {
      final original = PlayerState.initial();
      original.copyWith(name: 'ghost');

      expect(original.name, '');
    });

    test('full JSON round-trip with one Echo', () {
      final echo = Echo(
        problemId: 'sets-001',
        attemptedAt: 1716000000,
        wrongAnswer: '{1,2,3}',
        reviewed: false,
      );

      final state = PlayerState(
        name: 'Ana',
        glyphsCollected: ['⊆', 'ℝ'],
        levelsCompleted: [1],
        preTestScore: 12,
        postTestScore: 18,
        echoes: [echo],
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
    });

    test('fromJson silently ignores legacy stats key', () {
      // Old persisted JSON may contain a "stats" key; it should be ignored
      // gracefully now that stats live in StatsNotifier.
      final json = <String, dynamic>{
        'name': 'Legacy',
        'glyphsCollected': <dynamic>[],
        'levelsCompleted': <dynamic>[],
        'echoes': <dynamic>[],
        'stats': [
          {
            'levelId': 1,
            'problemId': 'p1',
            'skill': 'sets.union',
            'correct': true,
            'timeMs': 1000,
            'rankAtTime': 1,
            'timestamp': 1000000,
          }
        ],
      };
      final restored = PlayerState.fromJson(json);
      expect(restored.name, 'Legacy');
      expect(restored.echoes, isEmpty);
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
      expect(s.preTestScore, isNull);
      expect(s.postTestScore, isNull);
    });

    test('bestSprintMs defaults to empty and round-trips', () {
      expect(PlayerState.initial().bestSprintMs, isEmpty);

      final state = PlayerState(
        name: 'Ana',
        glyphsCollected: const [],
        levelsCompleted: const [111],
        echoes: const [],
        bestSprintMs: const <String, int>{'111': 5400},
      );
      final restored = PlayerState.fromJson(
          jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>);
      expect(restored.bestSprintMs, <String, int>{'111': 5400});
      expect(restored.levelsCompleted, <int>[111]);
    });

    test('copyWith updates bestSprintMs without touching other fields', () {
      final original = PlayerState.initial();
      final updated =
          original.copyWith(bestSprintMs: const <String, int>{'121': 8000});
      expect(updated.bestSprintMs, <String, int>{'121': 8000});
      expect(original.bestSprintMs, isEmpty);
      expect(updated.name, original.name);
    });
  });
}
