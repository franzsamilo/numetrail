// The pre/post-test screen renders its numeric input through ProblemPanel's
// number pad (not the in-maze popup). Many ERUNT test answers are negative
// (−5, −7, −12 …), so the pad MUST let a student enter a minus sign — the
// client reported that the test was unanswerable without it. These tests drive
// the bare ProblemPanel (no Hive providers, like the popup test) and assert the
// sign-toggle key exists and produces a negative answer.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/app/theme.dart';
import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/features/play/problem_panel.dart';

// Key labels are unique glyphs (U+2212 MINUS SIGN, U+2713 CHECK MARK) distinct
// from the ASCII the display echoes back, so a glyph finder matches the key and
// nothing else.
final String _signKey = String.fromCharCode(0x2212); // − on the pad
final String _submitKey = String.fromCharCode(0x2713); // ✓ on the pad

Problem _negativeNumeric() => const Problem(
      id: 'erunt-add-02-test',
      skill: SkillTag.opsAdd,
      difficulty: 2,
      prompt: '2 + (-7) = ?',
      type: 'numeric',
      answer: -5,
      explanation: '2 + (-7) = -5.',
      hint: 'Adding a negative is like taking away.',
    );

// A tall canvas so the prompt + 4 key rows fit without the panel scrolling —
// keeps every key on-screen and tappable.
const Size _canvas = Size(400, 1200);

Widget _harness(Widget child) {
  return MediaQuery(
    data: const MediaQueryData(
      size: _canvas,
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

void main() {
  group('ProblemPanel number pad — sign entry', () {
    testWidgets('exposes a sign-toggle key for numeric problems',
        (tester) async {
      tester.view.physicalSize = _canvas;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _harness(
          ProblemPanel(
            problem: _negativeNumeric(),
            onSubmit: (_) {},
            showMeta: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.text(_signKey), findsOneWidget);
    });

    testWidgets('enters a negative answer and submits it', (tester) async {
      tester.view.physicalSize = _canvas;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? submitted;
      await tester.pumpWidget(
        _harness(
          ProblemPanel(
            problem: _negativeNumeric(),
            onSubmit: (a) => submitted = a,
            showMeta: false,
          ),
        ),
      );
      await tester.pump();

      // Display starts at '?', so a digit glyph is unique to the key here.
      await tester.tap(find.text('5'));
      await tester.pump();
      await tester.tap(find.text(_signKey));
      await tester.pump();
      await tester.tap(find.text(_submitKey));
      final captured = submitted; // onSubmit fires synchronously on tap.

      // Entering a digit mounts the submit-pulse, which schedules a
      // flutter_animate zero-duration restart timer. Pump a real frame so the
      // timer fires, then unmount the (now infinitely repeating) pulse so
      // nothing is left pending at end-of-test.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(const SizedBox.shrink());
      expect(captured, '-5');
    });

    testWidgets('toggling the sign twice returns to a positive answer',
        (tester) async {
      tester.view.physicalSize = _canvas;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? submitted;
      await tester.pumpWidget(
        _harness(
          ProblemPanel(
            problem: _negativeNumeric(),
            onSubmit: (a) => submitted = a,
            showMeta: false,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('7'));
      await tester.pump();
      await tester.tap(find.text(_signKey));
      await tester.pump();
      await tester.tap(find.text(_signKey));
      await tester.pump();
      await tester.tap(find.text(_submitKey));
      final captured = submitted; // onSubmit fires synchronously on tap.

      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(const SizedBox.shrink());
      expect(captured, '7');
    });

    testWidgets('a lone minus (no digit) is not submittable', (tester) async {
      tester.view.physicalSize = _canvas;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? submitted;
      await tester.pumpWidget(
        _harness(
          ProblemPanel(
            problem: _negativeNumeric(),
            onSubmit: (a) => submitted = a,
            showMeta: false,
          ),
        ),
      );
      await tester.pump();

      // Sign on an empty field yields "-", which has no digit. Submitting it
      // must be a no-op so it never consumes a research question.
      await tester.tap(find.text(_signKey));
      await tester.pump();
      await tester.tap(find.text(_submitKey));
      await tester.pump();

      expect(submitted, isNull);
    });
  });
}
