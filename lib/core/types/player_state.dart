import 'echo.dart';
import 'attempt_log.dart';

class PlayerState {
  final String name;
  final List<String> glyphsCollected;
  final List<int> levelsCompleted;
  final int? preTestScore;
  final int? postTestScore;
  final List<Echo> echoes;
  final List<AttemptLog> stats;

  const PlayerState({
    required this.name,
    required this.glyphsCollected,
    required this.levelsCompleted,
    this.preTestScore,
    this.postTestScore,
    required this.echoes,
    required this.stats,
  });

  factory PlayerState.initial() {
    return const PlayerState(
      name: '',
      glyphsCollected: [],
      levelsCompleted: [],
      preTestScore: null,
      postTestScore: null,
      echoes: [],
      stats: [],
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
    List<AttemptLog>? stats,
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
      stats: stats ?? this.stats,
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
      stats: ((json['stats'] as List<dynamic>?) ?? const <dynamic>[])
          .map((e) => AttemptLog.fromJson(e as Map<String, dynamic>))
          .toList(),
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
      'stats': stats.map((s) => s.toJson()).toList(),
    };
  }
}
