import 'echo.dart';

class PlayerState {
  final String name;
  final List<String> glyphsCollected;
  final List<int> levelsCompleted;
  final int? preTestScore;
  final int? postTestScore;
  final List<Echo> echoes;

  /// Level ids whose video lesson the player has finished watching. The
  /// `/play/:id` route is gated on this — players are redirected to the
  /// lesson screen until the corresponding id appears here.
  final List<int> lessonsWatched;

  /// Group ids ('as' / 'md') whose video lesson the player has watched.
  /// Replaces per-level [lessonsWatched] for the new group lesson gate; the
  /// per-level list is kept for back-compat with older persisted state.
  final List<String> groupsLessonsWatched;

  /// Music playback toggle, persisted across launches.
  final bool audioMusic;

  /// SFX playback toggle, persisted across launches.
  final bool audioSfx;

  /// Best Trail Run finish time in milliseconds, keyed by run level id as a
  /// string (e.g. `'111'`). Lower is better. Empty until a run is completed.
  final Map<String, int> bestSprintMs;

  const PlayerState({
    required this.name,
    required this.glyphsCollected,
    required this.levelsCompleted,
    this.preTestScore,
    this.postTestScore,
    required this.echoes,
    this.lessonsWatched = const <int>[],
    this.groupsLessonsWatched = const <String>[],
    this.audioMusic = true,
    this.audioSfx = true,
    this.bestSprintMs = const <String, int>{},
  });

  factory PlayerState.initial() {
    return const PlayerState(
      name: '',
      glyphsCollected: [],
      levelsCompleted: [],
      preTestScore: null,
      postTestScore: null,
      echoes: [],
      lessonsWatched: [],
      groupsLessonsWatched: [],
      audioMusic: true,
      audioSfx: true,
    );
  }

  static const Object _absent = Object();

  PlayerState copyWith({
    String? name,
    List<String>? glyphsCollected,
    List<int>? levelsCompleted,
    Object? preTestScore = _absent,
    Object? postTestScore = _absent,
    List<Echo>? echoes,
    List<int>? lessonsWatched,
    List<String>? groupsLessonsWatched,
    bool? audioMusic,
    bool? audioSfx,
    Map<String, int>? bestSprintMs,
  }) {
    return PlayerState(
      name: name ?? this.name,
      glyphsCollected: glyphsCollected ?? this.glyphsCollected,
      levelsCompleted: levelsCompleted ?? this.levelsCompleted,
      preTestScore: identical(preTestScore, _absent)
          ? this.preTestScore
          : preTestScore as int?,
      postTestScore: identical(postTestScore, _absent)
          ? this.postTestScore
          : postTestScore as int?,
      echoes: echoes ?? this.echoes,
      lessonsWatched: lessonsWatched ?? this.lessonsWatched,
      groupsLessonsWatched: groupsLessonsWatched ?? this.groupsLessonsWatched,
      audioMusic: audioMusic ?? this.audioMusic,
      audioSfx: audioSfx ?? this.audioSfx,
      bestSprintMs: bestSprintMs ?? this.bestSprintMs,
    );
  }

  factory PlayerState.fromJson(Map<String, dynamic> json) {
    return PlayerState(
      name: json['name'] as String? ?? '',
      glyphsCollected:
          ((json['glyphsCollected'] as List<dynamic>?) ?? const <dynamic>[])
              .map((e) => e as String)
              .toList(),
      levelsCompleted:
          ((json['levelsCompleted'] as List<dynamic>?) ?? const <dynamic>[])
              .map((e) => e as int)
              .toList(),
      preTestScore: json['preTestScore'] as int?,
      postTestScore: json['postTestScore'] as int?,
      echoes: ((json['echoes'] as List<dynamic>?) ?? const <dynamic>[])
          .map((e) => Echo.fromJson(e as Map<String, dynamic>))
          .toList(),
      lessonsWatched:
          ((json['lessonsWatched'] as List<dynamic>?) ?? const <dynamic>[])
              .map((e) => e as int)
              .toList(),
      groupsLessonsWatched: ((json['groupsLessonsWatched'] as List<dynamic>?) ??
              const <dynamic>[])
          .map((e) => e as String)
          .toList(),
      audioMusic: json['audioMusic'] as bool? ?? true,
      audioSfx: json['audioSfx'] as bool? ?? true,
      bestSprintMs: ((json['bestSprintMs'] as Map<String, dynamic>?) ??
              const <String, dynamic>{})
          .map((k, v) => MapEntry(k, v as int)),
      // 'stats' key is intentionally ignored — stats live in StatsNotifier.
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'glyphsCollected': glyphsCollected,
      'levelsCompleted': levelsCompleted,
      'preTestScore': preTestScore,
      'postTestScore': postTestScore,
      'echoes': echoes.map((e) => e.toJson()).toList(),
      'lessonsWatched': lessonsWatched,
      'groupsLessonsWatched': groupsLessonsWatched,
      'audioMusic': audioMusic,
      'audioSfx': audioSfx,
      'bestSprintMs': bestSprintMs,
    };
  }
}
