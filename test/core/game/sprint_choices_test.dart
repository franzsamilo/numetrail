import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/game/sprint_choices.dart';
import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';

Problem _numeric(String prompt, Object answer, {int difficulty = 1}) => Problem(
      id: 'n',
      skill: SkillTag.opsAdd,
      difficulty: difficulty,
      prompt: prompt,
      type: 'numeric',
      answer: answer,
      explanation: 'e',
    );

Problem _mc(List<String> choices, String answer) => Problem(
      id: 'm',
      skill: SkillTag.setsUnion,
      difficulty: 1,
      prompt: 'p',
      type: 'multiple-choice',
      answer: answer,
      explanation: 'e',
      choices: choices,
    );

void main() {
  group('sprintChoicesFor — numeric', () {
    test('returns exactly 3 distinct tiles that include the answer', () {
      final tiles =
          sprintChoicesFor(_numeric('7 + 5 = ?', 12), random: math.Random(1));
      expect(tiles.length, 3);
      expect(tiles.toSet().length, 3, reason: 'tiles must be distinct');
      expect(tiles, contains('12'));
    });

    test('the correct answer appears exactly once', () {
      final tiles =
          sprintChoicesFor(_numeric('7 + 5 = ?', 12), random: math.Random(2));
      expect(tiles.where((t) => t == '12').length, 1);
    });

    test('handles negative answers', () {
      final tiles = sprintChoicesFor(_numeric('2 + (−7) = ?', -5),
          random: math.Random(3));
      expect(tiles.length, 3);
      expect(tiles, contains('-5'));
      expect(tiles.toSet().length, 3);
    });

    test('handles a zero answer without a duplicate sign-flip tile', () {
      final tiles =
          sprintChoicesFor(_numeric('0 + 0 = ?', 0), random: math.Random(4));
      expect(tiles.length, 3);
      expect(tiles, contains('0'));
      expect(tiles.toSet().length, 3);
    });

    test('is deterministic for a fixed seed', () {
      final a =
          sprintChoicesFor(_numeric('9 − 12 = ?', -3), random: math.Random(7));
      final b =
          sprintChoicesFor(_numeric('9 − 12 = ?', -3), random: math.Random(7));
      expect(a, b);
    });
  });

  group('sprintChoicesFor — multiple choice', () {
    test('returns 3 tiles drawn from the original choices incl. answer', () {
      final tiles = sprintChoicesFor(
        _mc(<String>['{1,2,3}', '{3}', '{1,2,3,4,5}', '{4,5}'], '{1,2,3,4,5}'),
        random: math.Random(1),
      );
      expect(tiles.length, 3);
      expect(tiles, contains('{1,2,3,4,5}'));
      for (final t in tiles) {
        expect(<String>['{1,2,3}', '{3}', '{1,2,3,4,5}', '{4,5}'], contains(t));
      }
      expect(tiles.toSet().length, 3);
    });
  });
}
