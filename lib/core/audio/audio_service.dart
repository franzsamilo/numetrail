import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../design/assets.dart';

enum MusicTrack { none, lobby, play }

enum SfxId { tap, correct, wrong, walk }

/// Wraps `audioplayers` for the cartoon overhaul: one looping music player
/// plus a one-shot SFX player. Missing asset files are non-fatal — the
/// service logs once in debug and treats the call as a no-op, so the app
/// ships before the public-domain track is sourced.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  // Lazy AudioPlayer creation — `new AudioPlayer()` triggers a platform
  // channel call that explodes in flutter_test (no plugin binding). We
  // delay the constructor call so the singleton can be read from tests.
  AudioPlayer? _musicPlayer;
  AudioPlayer? _sfxPlayer;

  AudioPlayer? get _music {
    _musicPlayer ??= _tryCreatePlayer('numetrail-music');
    return _musicPlayer;
  }

  AudioPlayer? get _sfx {
    _sfxPlayer ??= _tryCreatePlayer('numetrail-sfx');
    return _sfxPlayer;
  }

  AudioPlayer? _tryCreatePlayer(String id) {
    try {
      return AudioPlayer(playerId: id);
    } catch (e) {
      _logMissing('player-create', e);
      return null;
    }
  }

  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  double _musicVolume = 0.55;
  MusicTrack _current = MusicTrack.none;
  bool _initDone = false;

  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled => _sfxEnabled;
  MusicTrack get currentTrack => _current;

  Future<void> init() async {
    if (_initDone) return;
    _initDone = true;
    final m = _music;
    final s = _sfx;
    if (m == null || s == null) return;
    try {
      await m.setReleaseMode(ReleaseMode.loop);
      await m.setVolume(_musicVolume);
      await s.setReleaseMode(ReleaseMode.release);
    } catch (e) {
      _logMissing('init', e);
    }
  }

  Future<void> playMusic(MusicTrack t) async {
    final m = _music;
    if (!_musicEnabled || t == MusicTrack.none) {
      try {
        await m?.stop();
      } catch (_) {/* ignore */}
      _current = t;
      return;
    }
    if (_current == t) return;
    final src = _musicSource(t);
    if (src == null || m == null) return;
    try {
      await m.stop();
      await m.play(src, volume: _musicVolume);
      _current = t;
    } catch (e) {
      _logMissing('music', e);
    }
  }

  Future<void> setMusicVolume(double v) async {
    _musicVolume = v.clamp(0.0, 1.0);
    if (_musicEnabled) {
      try {
        await _music?.setVolume(_musicVolume);
      } catch (_) {/* ignore */}
    }
  }

  /// Temporarily reduce music to [level], then restore.
  Future<void> duck(
    Duration d, {
    double level = 0.25,
  }) async {
    if (!_musicEnabled) return;
    final m = _music;
    if (m == null) return;
    try {
      await m.setVolume(level.clamp(0.0, 1.0));
      await Future<void>.delayed(d);
      await m.setVolume(_musicVolume);
    } catch (_) {/* ignore */}
  }

  Future<void> sfx(SfxId id) async {
    if (!_sfxEnabled) return;
    final src = _sfxSource(id);
    final s = _sfx;
    if (src == null || s == null) return;
    try {
      await s.stop();
      await s.play(src, volume: 0.8);
    } catch (e) {
      _logMissing('sfx', e);
    }
  }

  Future<void> setMusicEnabled(bool on) async {
    _musicEnabled = on;
    if (!on) {
      try {
        await _music?.stop();
      } catch (_) {/* ignore */}
    } else if (_current != MusicTrack.none) {
      final restore = _current;
      _current = MusicTrack.none;
      await playMusic(restore);
    }
  }

  Future<void> setSfxEnabled(bool on) async {
    _sfxEnabled = on;
  }

  Future<void> dispose() async {
    try {
      await _musicPlayer?.dispose();
      await _sfxPlayer?.dispose();
    } catch (_) {/* ignore */}
  }

  Source? _musicSource(MusicTrack t) {
    switch (t) {
      case MusicTrack.lobby:
        return AssetSource(AppAssets.musicLobby);
      case MusicTrack.play:
        return AssetSource(AppAssets.musicPlay);
      case MusicTrack.none:
        return null;
    }
  }

  Source? _sfxSource(SfxId id) {
    switch (id) {
      case SfxId.tap:
        return AssetSource(AppAssets.sfxTap);
      case SfxId.correct:
        return AssetSource(AppAssets.sfxCorrect);
      case SfxId.wrong:
        return AssetSource(AppAssets.sfxWrong);
      case SfxId.walk:
        return AssetSource(AppAssets.sfxWalk);
    }
  }

  void _logMissing(String channel, Object e) {
    if (kDebugMode) {
      debugPrint('AudioService[$channel] missing asset or unsupported: $e');
    }
  }
}
