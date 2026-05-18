import 'skill_tag.dart';

class Problem {
  final String id;
  final SkillTag skill;
  final int difficulty;
  final String prompt;
  final String type; // 'numeric' | 'multiple-choice'
  final dynamic answer; // String or num
  final List<String>? choices;
  final String? hint;
  final String explanation;

  const Problem({
    required this.id,
    required this.skill,
    required this.difficulty,
    required this.prompt,
    required this.type,
    required this.answer,
    required this.explanation,
    this.choices,
    this.hint,
  });

  factory Problem.fromJson(Map<String, dynamic> json) {
    return Problem(
      id: json['id'] as String,
      skill: SkillTag.fromTag(json['skill'] as String),
      difficulty: json['difficulty'] as int,
      prompt: json['prompt'] as String,
      type: json['type'] as String,
      answer: json['answer'],
      explanation: json['explanation'] as String,
      choices:
          (json['choices'] as List<dynamic>?)?.map((e) => e as String).toList(),
      hint: json['hint'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'skill': skill.tag,
      'difficulty': difficulty,
      'prompt': prompt,
      'type': type,
      'answer': answer,
      'explanation': explanation,
      if (choices != null) 'choices': choices,
      if (hint != null) 'hint': hint,
    };
  }
}
