import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/content/content_loader.dart';
import '../core/game/problem_engine.dart';
import '../core/game/sprint_levels.dart';
import '../core/types/problem.dart';

/// Immutable state of one Trail Run: the fixed queue of problems plus the
/// player's progress through it. Pure — no clock, no I/O — so the run logic is
/// trivially testable. The screen owns wall-clock timing and attempt logging.
class SprintState {
  const SprintState({
    required this.runId,
    required this.problems,
    this.index = 0,
    this.correct = 0,
    this.missed = const <Problem>[],
  });

  factory SprintState.start(int runId, List<Problem> problems) =>
      SprintState(runId: runId, problems: problems);

  final int runId;
  final List<Problem> problems;
  final int index;
  final int correct;
  final List<Problem> missed;

  int get total => problems.length;
  bool get isDone => index >= problems.length;
  Problem? get current => isDone ? null : problems[index];

  /// Records [chosen] against the current problem and advances by one. A wrong
  /// answer appends the problem to [missed] (for the post-run review). No-op
  /// once the run is done.
  SprintState recordAnswer(String chosen) {
    if (isDone) return this;
    final p = problems[index];
    final isCorrect = chosen == p.answer.toString();
    return SprintState(
      runId: runId,
      problems: problems,
      index: index + 1,
      correct: correct + (isCorrect ? 1 : 0),
      missed: isCorrect ? missed : <Problem>[...missed, p],
    );
  }
}

/// Builds a run's 10-problem queue from the cached content pools, filtered to
/// the run's operation group and difficulty-ramped by position.
List<Problem> buildSprintQueue(int runId, {math.Random? random}) {
  final group = sprintGroup(runId);
  final tier = sprintDifficulty(runId);
  final loader = ContentLoader.instance;
  final pool = group == 'md'
      ? <Problem>[
          ...loader.problemPool('multiplication_grade7'),
          ...loader.problemPool('division_grade7'),
        ]
      : loader.problemPool('basic_ops_grade7');
  final filter = sprintSkillFilter(group);
  final rng = random ?? math.Random();

  final recent = <String>[];
  final out = <Problem>[];
  for (var i = 0; i < kSprintLength; i++) {
    final p = pickNextProblem(
      pool: pool,
      recentIds: recent,
      preferredDifficulty: sprintDifficultyForPosition(i, tier),
      skillFilter: filter,
      random: rng,
    );
    if (p == null) break;
    out.add(p);
    recent.add(p.id);
  }
  return out;
}

/// AutoDispose family keyed by run level id. Disposing on screen-pop means a
/// fresh queue every time the player opens a run.
class SprintNotifier extends AutoDisposeFamilyNotifier<SprintState, int> {
  @override
  SprintState build(int runId) =>
      SprintState.start(runId, buildSprintQueue(runId));

  /// Answer the current problem with [chosen] (one of the tile strings).
  void answer(String chosen) => state = state.recordAnswer(chosen);

  /// Re-roll a fresh queue for the same run ("Run again").
  void restart() => state = SprintState.start(arg, buildSprintQueue(arg));
}

final sprintProvider =
    NotifierProvider.autoDispose.family<SprintNotifier, SprintState, int>(
  SprintNotifier.new,
);
