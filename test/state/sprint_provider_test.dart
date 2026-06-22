import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/state/sprint_provider.dart';

Problem _p(String id, Object answer, {String type = 'numeric'}) => Problem(
      id: id,
      skill: SkillTag.opsAdd,
      difficulty: 1,
      prompt: '$id = ?',
      type: type,
      answer: answer,
      explanation: 'e',
    );

void main() {
  final three = <Problem>[_p('a', 12), _p('b', -5), _p('c', 7)];

  group('SprintState', () {
    test('start sits on the first problem with empty tallies', () {
      final s = SprintState.start(111, three);
      expect(s.index, 0);
      expect(s.current, three.first);
      expect(s.isDone, isFalse);
      expect(s.correct, 0);
      expect(s.missed, isEmpty);
      expect(s.total, 3);
    });

    test('a correct answer advances and increments the correct count', () {
      final s = SprintState.start(111, three).recordAnswer('12');
      expect(s.index, 1);
      expect(s.correct, 1);
      expect(s.missed, isEmpty);
      expect(s.current, three[1]);
    });

    test('a wrong answer advances and records the missed problem', () {
      final s = SprintState.start(111, three).recordAnswer('999');
      expect(s.index, 1);
      expect(s.correct, 0);
      expect(s.missed, <Problem>[three.first]);
    });

    test('answering every problem finishes the run', () {
      var s = SprintState.start(111, three);
      s = s.recordAnswer('12'); // correct
      s = s.recordAnswer('0'); // wrong
      s = s.recordAnswer('7'); // correct
      expect(s.isDone, isTrue);
      expect(s.current, isNull);
      expect(s.correct, 2);
      expect(s.missed, <Problem>[three[1]]);
    });

    test('recordAnswer after the run is done is a no-op', () {
      var s = SprintState.start(111, <Problem>[_p('only', 3)]);
      s = s.recordAnswer('3');
      final afterDone = s.recordAnswer('anything');
      expect(afterDone.index, s.index);
      expect(afterDone.correct, s.correct);
      expect(afterDone.isDone, isTrue);
    });
  });
}
