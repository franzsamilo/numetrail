class AppAssets {
  AppAssets._();

  static const paperGrain = 'assets/textures/paper_grain.png';

  static String glyph(String name) => 'assets/glyphs/$name.svg';

  static String level(int id) => 'assets/content/levels/level_$id.json';
  static String problemPool(String name) =>
      'assets/content/problems/${name}_grade7.json';

  // ---- Audio (Phase D: cartoon overhaul) ---------------------------------
  // These paths are relative to `assets/` because `audioplayers.AssetSource`
  // already prefixes that root. Missing files are non-fatal — AudioService
  // logs once in debug.
  static const String musicLobby = 'audio/music/lobby_loop.wav';
  static const String musicPlay = 'audio/music/play_loop.wav';

  static const String sfxTap = 'audio/sfx/tap.wav';
  static const String sfxCorrect = 'audio/sfx/correct.wav';
  static const String sfxWrong = 'audio/sfx/wrong.wav';
  static const String sfxWalk = 'audio/sfx/walk.wav';
}
