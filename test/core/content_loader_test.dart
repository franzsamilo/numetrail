import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/content/content_loader.dart';
import 'package:numetrail/core/types/skill_tag.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContentLoader', () {
    setUp(() {
      // Reset the singleton's loaded state so each test starts fresh.
      // We access the instance and reset via reflection-equivalent: since the
      // loader caches, we directly manipulate via the internal flag by
      // calling load() again — but because we can't reset _loaded from
      // outside, we rely on the fact that all tests share the same instance
      // and load() is idempotent after the first call.
    });

    test('load() does not throw when asset bundle has no content files',
        () async {
      // The test asset bundle has no level or problem files registered.
      // load() must complete without throwing.
      await expectLater(
        ContentLoader.instance.load(),
        completes,
      );
    });

    test('level(99) returns null for a non-existent level', () async {
      await ContentLoader.instance.load();

      expect(ContentLoader.instance.level(99), isNull);
    });

    test('problemPool("missing") returns an empty list', () async {
      await ContentLoader.instance.load();

      expect(ContentLoader.instance.problemPool('missing'), isEmpty);
    });

    test(
        'problemPool with a known pool name returns a list (empty if not loaded)',
        () async {
      await ContentLoader.instance.load();

      // No actual JSON files exist yet; the loader should return [] gracefully.
      final pool = ContentLoader.instance.problemPool('sets_grade7');
      expect(pool, isA<List>());
    });

    test('load() is idempotent — calling twice does not throw', () async {
      await ContentLoader.instance.load();
      await expectLater(ContentLoader.instance.load(), completes);
    });

    test('rootBundle is available in test environment', () {
      // Confirm TestWidgetsFlutterBinding set up the channel correctly.
      expect(rootBundle, isNotNull);
    });

    test('loads level 1 from assets', () async {
      await ContentLoader.instance.load();
      final level = ContentLoader.instance.level(1);
      expect(level, isNotNull);
      expect(level!.name, 'The Sundered Sets');
      expect(level.rooms, hasLength(6));
      expect(level.rooms.firstWhere((r) => r.isStart).id, isNotEmpty);
      expect(level.rooms.firstWhere((r) => r.isExit).id, isNotEmpty);
    });

    test('loads sets_grade7 pool from assets', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('sets_grade7');
      expect(pool, hasLength(10));
      expect(pool.map((p) => p.skill).toSet(), {
        SkillTag.setsUnion,
        SkillTag.setsIntersection,
        SkillTag.setsDifference,
        SkillTag.setsSubset,
      });
    });

    test('all multiple-choice problems have answer in choices', () async {
      await ContentLoader.instance.load();
      final pool = ContentLoader.instance.problemPool('sets_grade7');
      for (final p in pool.where((p) => p.type == 'multiple-choice')) {
        expect(p.choices, contains(p.answer));
      }
    });
  });
}
