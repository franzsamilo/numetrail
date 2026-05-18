import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';

void main() {
  group('Problem', () {
    const multipleChoiceJson = {
      'id': 'sets-001',
      'skill': 'sets.union',
      'difficulty': 1,
      'prompt': r'If A = \{1,2,3\} and B = \{3,4,5\}, what is A \cup B?',
      'type': 'multiple-choice',
      'choices': ['{1,2,3}', '{3}', '{1,2,3,4,5}', '{4,5}'],
      'answer': '{1,2,3,4,5}',
      'hint': 'Union combines all unique elements from both sets.',
      'explanation':
          r'A \cup B contains every element in A, in B, or in both. Duplicates appear once.',
    };

    const numericJson = {
      'id': 'algebra-001',
      'skill': 'algebra.evaluate',
      'difficulty': 2,
      'prompt': r'Evaluate 3x + 2 when x = 4.',
      'type': 'numeric',
      'answer': 14,
      'explanation': r'3(4) + 2 = 12 + 2 = 14',
    };

    test('fromJson parses a multiple-choice problem correctly', () {
      final problem = Problem.fromJson(multipleChoiceJson);

      expect(problem.id, 'sets-001');
      expect(problem.skill, SkillTag.setsUnion);
      expect(problem.difficulty, 1);
      expect(problem.type, 'multiple-choice');
      expect(problem.choices, hasLength(4));
      expect(problem.choices, contains('{1,2,3,4,5}'));
      expect(problem.answer, '{1,2,3,4,5}');
      expect(problem.hint, isNotNull);
      expect(problem.explanation, isNotEmpty);
    });

    test('fromJson parses a numeric problem correctly', () {
      final problem = Problem.fromJson(numericJson);

      expect(problem.id, 'algebra-001');
      expect(problem.skill, SkillTag.algebraEvaluate);
      expect(problem.difficulty, 2);
      expect(problem.type, 'numeric');
      expect(problem.choices, isNull);
      expect(problem.hint, isNull);
      expect(problem.answer, 14);
    });

    test('toJson round-trips a multiple-choice problem', () {
      final original = Problem.fromJson(multipleChoiceJson);
      final json = original.toJson();
      final roundTripped = Problem.fromJson(json);

      expect(roundTripped.id, original.id);
      expect(roundTripped.skill, original.skill);
      expect(roundTripped.difficulty, original.difficulty);
      expect(roundTripped.prompt, original.prompt);
      expect(roundTripped.type, original.type);
      expect(roundTripped.answer, original.answer);
      expect(roundTripped.choices, original.choices);
      expect(roundTripped.hint, original.hint);
      expect(roundTripped.explanation, original.explanation);
    });

    test('toJson round-trips a numeric problem', () {
      final original = Problem.fromJson(numericJson);
      final json = original.toJson();
      final roundTripped = Problem.fromJson(json);

      expect(roundTripped.id, original.id);
      expect(roundTripped.skill, original.skill);
      expect(roundTripped.answer, original.answer);
      expect(roundTripped.choices, isNull);
      expect(roundTripped.hint, isNull);
    });

    test('toJson omits null optional fields', () {
      final problem = Problem.fromJson(numericJson);
      final json = problem.toJson();

      expect(json.containsKey('choices'), isFalse);
      expect(json.containsKey('hint'), isFalse);
    });
  });
}
