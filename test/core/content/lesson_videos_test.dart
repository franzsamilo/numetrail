import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/content/lesson_videos.dart';

void main() {
  group('groupForLevelId', () {
    test('maze levels map to their operation group', () {
      expect(groupForLevelId(11), 'as');
      expect(groupForLevelId(13), 'as');
      expect(groupForLevelId(21), 'md');
      expect(groupForLevelId(23), 'md');
    });

    test('Trail Run levels (110–129) map to the same groups', () {
      expect(groupForLevelId(111), 'as');
      expect(groupForLevelId(113), 'as');
      expect(groupForLevelId(121), 'md');
      expect(groupForLevelId(123), 'md');
    });

    test('levels outside the group bands have no group', () {
      expect(groupForLevelId(1), '');
      expect(groupForLevelId(99), '');
      expect(groupForLevelId(130), '');
    });
  });

  group('lessonRequiredFor', () {
    test('run levels gate behind the group lesson (both videos set)', () {
      expect(lessonRequiredFor(111), isTrue);
      expect(lessonRequiredFor(121), isTrue);
    });
  });
}
