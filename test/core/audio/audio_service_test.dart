import 'package:flutter/widgets.dart' show AppLifecycleState;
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

  // Pure decision table for the app-lifecycle music handling. Keeps the
  // "should we pause / resume the loop?" logic plugin-free so it is
  // verifiable in flutter_test (where AudioPlayer can't be constructed).
  group('musicLifecycleAction', () {
    MusicLifecycleAction call(
      AppLifecycleState state, {
      bool hasActiveTrack = true,
      bool musicEnabled = true,
      bool suspended = false,
    }) =>
        AudioService.musicLifecycleAction(
          state: state,
          hasActiveTrack: hasActiveTrack,
          musicEnabled: musicEnabled,
          suspended: suspended,
        );

    test('pauses when backgrounded with music playing', () {
      expect(call(AppLifecycleState.paused), MusicLifecycleAction.pause);
    });

    test('pauses on hidden (engine fires it before paused)', () {
      expect(call(AppLifecycleState.hidden), MusicLifecycleAction.pause);
    });

    test('pauses on detached so audio stops on teardown', () {
      expect(call(AppLifecycleState.detached), MusicLifecycleAction.pause);
    });

    test('does NOT pause on transient inactive (notification shade, dialogs)',
        () {
      expect(call(AppLifecycleState.inactive), MusicLifecycleAction.none);
    });

    test('does not double-pause when already suspended', () {
      expect(
        call(AppLifecycleState.paused, suspended: true),
        MusicLifecycleAction.none,
      );
    });

    test('does not pause when no track is active', () {
      expect(
        call(AppLifecycleState.paused, hasActiveTrack: false),
        MusicLifecycleAction.none,
      );
    });

    test('does not pause when music is disabled (nothing playing)', () {
      expect(
        call(AppLifecycleState.paused, musicEnabled: false),
        MusicLifecycleAction.none,
      );
    });

    test('resumes when foregrounded after a lifecycle pause', () {
      expect(
        call(AppLifecycleState.resumed, suspended: true),
        MusicLifecycleAction.resume,
      );
    });

    test('does not resume if it was not suspended by lifecycle', () {
      expect(
        call(AppLifecycleState.resumed, suspended: false),
        MusicLifecycleAction.none,
      );
    });

    test('does not un-mute: no resume when user disabled music', () {
      expect(
        call(AppLifecycleState.resumed, suspended: true, musicEnabled: false),
        MusicLifecycleAction.none,
      );
    });
  });
}
