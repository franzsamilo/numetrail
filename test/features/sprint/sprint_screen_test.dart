import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:numetrail/core/content/content_loader.dart';
import 'package:numetrail/features/sprint/sprint_screen.dart';
import 'package:numetrail/state/sprint_provider.dart';

Widget _host(ProviderContainer container) {
  return UncontrolledProviderScope(
    container: container,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        ),
        child: const SprintScreen(runId: 111),
      ),
    ),
  );
}

void main() {
  late Directory tmpDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmpDir = await Directory.systemTemp.createTemp('numetrail_sprint_');
    Hive.init(tmpDir.path);
    await Hive.openBox<String>('player');
    await Hive.openBox<String>('stats');
    await ContentLoader.instance.load();
  });

  tearDown(() async {
    await Hive.box<String>('player').clear();
    await Hive.box<String>('stats').clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await tmpDir.delete(recursive: true);
  });

  testWidgets('builds a full 10-problem A&S run', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_host(container));
    await tester.pumpAndSettle();

    final st = container.read(sprintProvider(111));
    expect(st.total, 10);
    expect(st.current, isNotNull);
    expect(st.index, 0);
  });
}
