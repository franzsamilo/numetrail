import 'package:flutter_test/flutter_test.dart';
import 'package:numetrail/core/game/sprint_levels.dart';

void main() {
  group('sprint level id scheme', () {
    test('isSprintLevel only matches the 110–129 run ids', () {
      for (final id in kSprintLevelIds) {
        expect(isSprintLevel(id), isTrue, reason: 'id $id should be a run');
      }
      expect(isSprintLevel(11), isFalse); // maze
      expect(isSprintLevel(23), isFalse); // maze
      expect(isSprintLevel(1), isFalse); // bonus sets
      expect(isSprintLevel(130), isFalse);
      expect(isSprintLevel(109), isFalse);
    });

    test('the catalog is the six group×difficulty runs', () {
      expect(kSprintLevelIds, <int>[111, 112, 113, 121, 122, 123]);
    });

    test('sprintGroup maps the hundreds/tens to as|md', () {
      expect(sprintGroup(111), 'as');
      expect(sprintGroup(113), 'as');
      expect(sprintGroup(121), 'md');
      expect(sprintGroup(123), 'md');
    });

    test('sprintDifficulty is the ones digit (1..3)', () {
      expect(sprintDifficulty(111), 1);
      expect(sprintDifficulty(112), 2);
      expect(sprintDifficulty(113), 3);
      expect(sprintDifficulty(121), 1);
      expect(sprintDifficulty(123), 3);
    });

    test('the maze sibling is the run id minus 100', () {
      expect(mazeSiblingOf(111), 11);
      expect(mazeSiblingOf(123), 23);
    });
  });

  group('sprint skill filters', () {
    test('as covers add+subtract, md covers multiply+divide', () {
      expect(sprintSkillFilter('as'), <String>['ops.add', 'ops.subtract']);
      expect(sprintSkillFilter('md'), <String>['ops.multiply', 'ops.divide']);
    });
  });

  group('sprint difficulty ramp', () {
    test('easy tier (1) stays at difficulty 1 the whole run', () {
      for (var i = 0; i < kSprintLength; i++) {
        expect(sprintDifficultyForPosition(i, 1), 1);
      }
    });

    test('hard tier (3) ramps from 1 up to 3, never decreasing', () {
      var prev = 0;
      for (var i = 0; i < kSprintLength; i++) {
        final d = sprintDifficultyForPosition(i, 3);
        expect(d, greaterThanOrEqualTo(prev), reason: 'monotonic ramp');
        expect(d, inInclusiveRange(1, 3));
        prev = d;
      }
      expect(sprintDifficultyForPosition(0, 3), 1, reason: 'starts easy');
      expect(sprintDifficultyForPosition(kSprintLength - 1, 3), 3,
          reason: 'ends at tier');
    });

    test('medium tier (2) never exceeds 2 and ends at 2', () {
      for (var i = 0; i < kSprintLength; i++) {
        expect(sprintDifficultyForPosition(i, 2), inInclusiveRange(1, 2));
      }
      expect(sprintDifficultyForPosition(kSprintLength - 1, 2), 2);
    });
  });

  group('sprint level names', () {
    test('reuse the maze sibling level names', () {
      expect(sprintLevelName(111), 'Sunny Steps');
      expect(sprintLevelName(113), 'Cloud Climb');
      expect(sprintLevelName(121), 'Forest Trail');
      expect(sprintLevelName(123), 'Mountain Peak');
    });
  });
}
