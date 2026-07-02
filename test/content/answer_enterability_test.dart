// Executable audit: every problem's correct answer must be both ENTERABLE
// through its real input widget and GRADABLE by the screens' compare logic.
//
// This guards the class of bug the client reported — a test question whose
// answer the student physically cannot type. It runs deterministically over
// the bundled content, so a future pool edit that adds, say, a decimal answer
// or a multiple-choice answer that isn't one of its own choices fails loudly
// here instead of silently shipping an unanswerable question.
//
// Input/grading facts this encodes (keep in sync with the widgets):
//   * Numeric pads (problem_panel.dart + problem_popup.dart): digits 0–9 and a
//     single leading minus, max 6 characters. No decimal point. Grading
//     (test_screen / play_screen) parses both sides with num.tryParse and
//     compares numerically.
//   * Multiple-choice: the student submits a choice label verbatim; grading is
//     `answer.trim() == choice.trim()`, so the answer must equal one of the
//     choices exactly.
//   * Trail Run tiles always include the answer as a tappable tile, so numeric
//     answers are reachable there regardless of the pad — the pad cap is still
//     the binding constraint because the same numeric answers also appear in
//     the maze popup pad.

import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/core/content/content_loader.dart';
import 'package:numetrail/core/types/problem.dart';

/// Mirrors `_NumberPad._maxLen` in both pad widgets.
const int kPadMaxLen = 6;

/// All bundled problem pools (mirrors ContentLoader's registered list).
const List<String> kPools = <String>[
  'sets_grade7',
  'basic_ops_grade7',
  'multiplication_grade7',
  'division_grade7',
  'erunt_test',
];

/// Returns a human-readable reason the answer is NOT enterable+gradable, or
/// null when it's fine.
String? unenterableReason(Problem p) {
  switch (p.type) {
    case 'numeric':
      final n = num.tryParse(p.answer.toString().trim());
      if (n == null) {
        return 'numeric answer "${p.answer}" does not parse as a number';
      }
      // The pad can only type integers (no decimal key).
      if (n != n.truncate()) {
        return 'numeric answer "${p.answer}" is not an integer — the pad has '
            'no decimal point';
      }
      // The string the student must type (e.g. "-14") must fit the pad cap.
      final typed = n.toInt().toString();
      if (typed.length > kPadMaxLen) {
        return 'numeric answer "$typed" is ${typed.length} chars — exceeds the '
            '$kPadMaxLen-key pad cap';
      }
      return null;
    case 'multiple-choice':
      final choices = p.choices;
      if (choices == null || choices.isEmpty) {
        return 'multiple-choice problem has no choices';
      }
      final answer = p.answer.toString().trim();
      final trimmed = choices.map((c) => c.trim()).toList();
      if (!trimmed.contains(answer)) {
        return 'answer "$answer" is not one of its choices $choices — '
            'ungradable';
      }
      return null;
    default:
      return 'unknown problem type "${p.type}"';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await ContentLoader.instance.load();
  });

  group('answer enterability + gradability', () {
    for (final pool in kPools) {
      test('every answer in $pool can be entered and graded', () {
        final problems = ContentLoader.instance.problemPool(pool);
        expect(problems, isNotEmpty, reason: '$pool failed to load');

        final broken = <String>[];
        for (final p in problems) {
          final reason = unenterableReason(p);
          if (reason != null) broken.add('${p.id}: $reason');
        }

        expect(
          broken,
          isEmpty,
          reason: 'Unanswerable/ungradable problems in $pool:\n'
              '${broken.join('\n')}',
        );
      });
    }

    test('the pre/post-test pool actually exercises negative answers', () {
      // Regression anchor for the reported bug: if the test pool ever loses its
      // negative answers, the sign-key requirement would silently stop being
      // covered. This asserts the pad-minus path stays meaningful.
      final pool = ContentLoader.instance.problemPool('erunt_test');
      final negatives = pool.where((p) {
        final n = num.tryParse(p.answer.toString());
        return n != null && n < 0;
      });
      expect(negatives, isNotEmpty,
          reason: 'erunt_test should contain negative-answer questions');
    });
  });
}
