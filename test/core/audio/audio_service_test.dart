import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/core/audio/audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AudioService toggles persist on the singleton', () async {
    final s = AudioService.instance;
    await s.setMusicEnabled(false);
    expect(s.musicEnabled, isFalse);
    await s.setSfxEnabled(false);
    expect(s.sfxEnabled, isFalse);
    await s.setMusicEnabled(true);
    expect(s.musicEnabled, isTrue);
    await s.setSfxEnabled(true);
    expect(s.sfxEnabled, isTrue);
  });

  test('playMusic(none) does not throw', () async {
    final s = AudioService.instance;
    await s.setMusicEnabled(true);
    await s.playMusic(MusicTrack.none);
    expect(s.currentTrack, MusicTrack.none);
  });

  test('sfx no-ops when disabled', () async {
    final s = AudioService.instance;
    await s.setSfxEnabled(false);
    await s.sfx(SfxId.tap);
    expect(s.sfxEnabled, isFalse);
  });
}
