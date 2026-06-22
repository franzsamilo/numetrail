import 'dart:math' as math;

import '../types/problem.dart';

/// Builds the three answer tiles for a Trail Run problem: the correct answer
/// plus two distractors, shuffled.
///
/// Multiple-choice problems reuse their own `choices`. Numeric problems (the
/// bulk of the ERUNT pool) get plausible near-miss distractors — off-by-one,
/// off-by-ten, and sign-flip — because those mirror the mistakes a kid actually
/// makes, so a wrong tap reflects a real error rather than random noise.
///
/// Pass a seeded [random] for deterministic output (tests, replays).
List<String> sprintChoicesFor(Problem problem, {math.Random? random}) {
  final rng = random ?? math.Random();
  final answer = problem.answer.toString();

  if (problem.type == 'multiple-choice' &&
      problem.choices != null &&
      problem.choices!.isNotEmpty) {
    return _fromChoices(answer, problem.choices!, rng);
  }
  return _numericChoices(answer, problem.answer, rng);
}

List<String> _fromChoices(
    String answer, List<String> choices, math.Random rng) {
  final others = choices.where((c) => c != answer).toList()..shuffle(rng);
  final picked = <String>{answer, ...others.take(2)}.toList();
  picked.shuffle(rng);
  return picked;
}

List<String> _numericChoices(
    String answer, Object? rawAnswer, math.Random rng) {
  final n = (rawAnswer is num) ? rawAnswer.toInt() : int.tryParse(answer);
  if (n == null) {
    // Non-numeric answer with no choices — degrade gracefully rather than crash.
    return <String>[answer];
  }
  // Candidate near-misses, in rough order of pedagogical plausibility.
  final candidates = <int>[
    n + 1,
    n - 1,
    if (n != 0) -n,
    n + 2,
    n - 2,
    n + 10,
    n - 10,
  ];
  final distractors = <int>[];
  for (final c in candidates) {
    if (c == n || distractors.contains(c)) continue;
    distractors.add(c);
  }
  distractors.shuffle(rng);
  final tiles = <String>[
    answer,
    ...distractors.take(2).map((d) => d.toString()),
  ];
  tiles.shuffle(rng);
  return tiles;
}
