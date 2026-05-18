class Echo {
  final String problemId;
  final int attemptedAt;
  final String wrongAnswer;
  bool reviewed; // mutable by spec

  Echo({
    required this.problemId,
    required this.attemptedAt,
    required this.wrongAnswer,
    this.reviewed = false,
  });

  factory Echo.fromJson(Map<String, dynamic> json) {
    return Echo(
      problemId: json['problemId'] as String,
      attemptedAt: json['attemptedAt'] as int,
      wrongAnswer: json['wrongAnswer'] as String,
      reviewed: json['reviewed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'problemId': problemId,
      'attemptedAt': attemptedAt,
      'wrongAnswer': wrongAnswer,
      'reviewed': reviewed,
    };
  }
}
