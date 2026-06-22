import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/features/play/zoom_button.dart';

void main() {
  testWidgets('ZoomButton fires onTap and swaps glyph state', (tester) async {
    var taps = 0;
    var overview = false;

    Widget host() => WidgetsApp(
          color: const Color(0xFFFFFFFF),
          builder: (context, _) => Directionality(
            textDirection: TextDirection.ltr,
            child: StatefulBuilder(
              builder: (context, setState) => Center(
                child: ZoomButton(
                  overview: overview,
                  onTap: () {
                    taps++;
                    setState(() => overview = !overview);
                  },
                ),
              ),
            ),
          ),
        );

    await tester.pumpWidget(host());
    expect(taps, 0);

    await tester.tap(find.byType(ZoomButton));
    await tester.pump();
    expect(taps, 1);
    expect(overview, isTrue);

    await tester.tap(find.byType(ZoomButton));
    await tester.pump();
    expect(taps, 2);
    expect(overview, isFalse);
  });
}
