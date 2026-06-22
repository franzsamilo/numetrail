import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/core/types/problem.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/features/play/insight_overlay.dart';

void main() {
  testWidgets('InsightOverlay shows wrong answer and explanation',
      (tester) async {
    final problem = Problem(
      id: 'test-1',
      skill: SkillTag.opsAdd,
      difficulty: 1,
      prompt: '1+1',
      type: 'numeric',
      answer: 2,
      explanation: 'One plus one is two.',
    );

    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, child) => Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: InsightOverlay(
              problem: problem,
              wrongAnswer: '3',
              onDismiss: () {},
            ),
          ),
        ),
      ),
    );
    // Pump the flutter_animate entrance + scale (220 + 260 ms).
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('You said: 3'), findsOneWidget);
    expect(find.text('One plus one is two.'), findsOneWidget);
    expect(find.text('TRY AGAIN'), findsOneWidget);
  });
}
