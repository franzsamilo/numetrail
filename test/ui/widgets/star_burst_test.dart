import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/ui/widgets/star_burst.dart';

void main() {
  testWidgets('StarBurst mounts without crashing and accepts bursts',
      (tester) async {
    final controller = StarBurstController();

    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) => Directionality(
          textDirection: TextDirection.ltr,
          child: StarBurst(controller: controller),
        ),
      ),
    );

    controller.burst(const Offset(160, 240));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
  });

  testWidgets('StarBurstController.burst before mount is a no-op',
      (tester) async {
    final controller = StarBurstController();
    // Should not throw — controller exists but no widget bound yet.
    controller.burst(Offset.zero);
    expect(tester.takeException(), isNull);
  });
}
