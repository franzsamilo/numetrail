import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Sanity check: every sprite the runtime tries to load must exist on
/// disk and be a non-trivial PNG. Catches "we declared it in pubspec but
/// the file was never generated" regressions before release.
void main() {
  test('all level world sprites exist + are non-trivial', () {
    const slugs = <String>[
      'maze_world.png',
      'level_1_world.png',
      'level_11_world.png',
      'level_12_world.png',
      'level_13_world.png',
      'level_21_world.png',
      'level_22_world.png',
      'level_23_world.png',
    ];
    for (final slug in slugs) {
      final f = File('assets/sprites/$slug');
      expect(f.existsSync(), isTrue, reason: 'missing $slug');
      expect(f.lengthSync(), greaterThan(2048),
          reason: '$slug exists but is < 2 KB');
    }
  });

  test('all Numi sprite poses exist + are non-trivial', () {
    const poses = <String>[
      'idle',
      'blink',
      'walk1',
      'walk2',
      'happy',
      'jump',
      'sad',
      'dizzy',
      'thinking',
    ];
    for (final pose in poses) {
      final f = File('assets/sprites/numi/numi_$pose.png');
      expect(f.existsSync(), isTrue, reason: 'missing numi_$pose.png');
      expect(f.lengthSync(), greaterThan(2048),
          reason: 'numi_$pose.png exists but is < 2 KB');
    }
  });

  test('launcher icons exist', () {
    final main = File('assets/icon/launcher.png');
    final fg = File('assets/icon/launcher_foreground.png');
    expect(main.existsSync(), isTrue);
    expect(fg.existsSync(), isTrue);
    expect(main.lengthSync(), greaterThan(2048));
    expect(fg.lengthSync(), greaterThan(2048));
  });
}
