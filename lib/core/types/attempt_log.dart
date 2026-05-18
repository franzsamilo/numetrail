import 'skill_tag.dart';

class AttemptLog {
  final int levelId;
  final String problemId;
  final SkillTag skill;
  final bool correct;
  final int timeMs;
  final int rankAtTime;
  final int timestamp;

  const AttemptLog({
    required this.levelId,
    required this.problemId,
    required this.skill,
    required this.correct,
    required this.timeMs,
    required this.rankAtTime,
    required this.timestamp,
  });

  factory AttemptLog.fromJson(Map<String, dynamic> json) {
    return AttemptLog(
      levelId: json['levelId'] as int,
      problemId: json['problemId'] as String,
      skill: SkillTag.fromTag(json['skill'] as String),
      correct: json['correct'] as bool,
      timeMs: json['timeMs'] as int,
      rankAtTime: json['rankAtTime'] as int,
      timestamp: json['timestamp'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'levelId': levelId,
      'problemId': problemId,
      'skill': skill.tag,
      'correct': correct,
      'timeMs': timeMs,
      'rankAtTime': rankAtTime,
      'timestamp': timestamp,
    };
  }
}
