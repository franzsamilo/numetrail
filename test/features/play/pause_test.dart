import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/features/play/pause_button.dart';

void main() {
  testWidgets('PauseButton fires onTap', (tester) async {
    var fired = false;
    await tester.pumpWidget(
      ProviderScope(
        child: WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: PauseButton(onTap: () => fired = true),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(PauseButton));
    await tester.pump();
    expect(fired, isTrue);
  });
}
