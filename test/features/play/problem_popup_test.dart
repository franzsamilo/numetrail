// Responsive smoke test for the in-maze problem popup.
//
// Math.tex renders LaTeX at fixed width with no wrapping, so the longest
// prompts and choice labels can overflow the popup card on narrow screens.
// PromptText and the popup's choice button wrap Math.tex in FittedBox to
// scale down to fit — these tests cover the realistic worst case (sets
// pool, 320 dp wide phone) and assert no render overflow surfaces.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/app/theme.dart';
import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/features/play/problem_popup.dart';

const _longLatexPrompt =
    r'Sets X = \{x \mid x \text{ is an even number}, 1 \leq x \leq 10\} and Y = \{x \mid x \text{ is a multiple of } 3, 1 \leq x \leq 10\}. List X \cup Y.';

const _longLatexChoices = <String>[
  r'\{2, 3, 4, 6, 8, 9, 10\}',
  r'\{6\}',
  r'\{2, 4, 6, 8, 10\}',
  r'\{3, 6, 9\}',
];

Problem _latexMultiChoice() => Problem(
      id: 'sets-003-test',
      skill: SkillTag.setsUnion,
      difficulty: 3,
      prompt: _longLatexPrompt,
      type: 'multiple-choice',
      answer: r'\{2, 3, 4, 6, 8, 9, 10\}',
      choices: _longLatexChoices,
      explanation: 'X union Y.',
      hint:
          'X has the evens 2-10; Y has the multiples of 3 up to 10. Combine without repeating.',
    );

Problem _longWordNumeric() => const Problem(
      id: 'ops-add-006-test',
      skill: SkillTag.opsAdd,
      difficulty: 3,
      prompt:
          'A sari-sari store sold 248 pesos on Monday and 367 pesos on Tuesday. How much in total?',
      type: 'numeric',
      answer: 615,
      explanation: '248 + 367 = 615.',
      hint:
          'Add by place value: ones, then tens, then hundreds. Watch for carries.',
    );

Widget _harness({required Widget child, required Size size}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      devicePixelRatio: 1,
      disableAnimations: true,
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MaterialApp(
        theme: buildCodexTheme(),
        home: Scaffold(body: child),
      ),
    ),
  );
}

const List<(String, Size)> _sizes = <(String, Size)>[
  ('phone-tiny  320×568', Size(320, 568)),
  ('phone-android 360×800', Size(360, 800)),
  ('phone-typical 390×844', Size(390, 844)),
  ('tablet  768×1024', Size(768, 1024)),
];

void main() {
  group('ProblemPopup — LaTeX multi-choice', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders without overflow at $label', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _harness(
            size: size,
            child: ProblemPopup(
              problem: _latexMultiChoice(),
              onSubmit: (_) {},
              onClose: () {},
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull,
            reason: 'LaTeX popup overflowed at $label');
      });
    }
  });

  group('ProblemPopup — long word-problem numeric', () {
    for (final (label, size) in _sizes) {
      testWidgets('renders without overflow at $label', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _harness(
            size: size,
            child: ProblemPopup(
              problem: _longWordNumeric(),
              onSubmit: (_) {},
              onClose: () {},
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull,
            reason: 'Word-problem popup overflowed at $label');
      });
    }
  });
}
