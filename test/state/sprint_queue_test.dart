import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/content/content_loader.dart';
import 'package:numetrail/core/game/sprint_levels.dart';
import 'package:numetrail/state/sprint_provider.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ContentLoader.instance.load();
  });

  test('A&S run builds a full queue scoped to add/subtract', () {
    final q = buildSprintQueue(111);
    expect(q.length, kSprintLength);
    for (final p in q) {
      expect(<String>['ops.add', 'ops.subtract'], contains(p.skill.tag),
          reason: 'A&S run drew a non-A&S problem: ${p.id}');
    }
  });

  test('M&D run builds a full queue scoped to multiply/divide', () {
    final q = buildSprintQueue(121);
    expect(q.length, kSprintLength);
    for (final p in q) {
      expect(<String>['ops.multiply', 'ops.divide'], contains(p.skill.tag),
          reason: 'M&D run drew a non-M&D problem: ${p.id}');
    }
  });

  test('every run id in the catalog yields a full queue', () {
    for (final id in kSprintLevelIds) {
      expect(buildSprintQueue(id).length, kSprintLength,
          reason: 'run $id did not fill to $kSprintLength problems');
    }
  });
}
