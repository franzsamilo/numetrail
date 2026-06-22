import 'dart:math' as math;

import '../types/problem.dart';

/// Picks the next problem from a pool, avoiding repeats from `recentIds` and
/// preferring a target difficulty when one is requested.
///
/// Selection rules, in priority order:
/// 1. The pool is pre-filtered by the optional [skillFilter] (list of skill
///    tags, e.g. ['ops.add','ops.subtract']), [idPrefix], and
///    [difficultyBand] (`(min, max)`). Any combination is supported.
/// 2. Problems whose id appears in `recentIds` are dropped — unless that would
///    leave the pool empty, in which case `recentIds` is ignored.
/// 3. If [preferredDifficulty] is given (1, 2, or 3), prefer problems of that
///    difficulty. If none match, walk outward by ±1, then ±2, before falling
///    back to a uniform pick over the recent-filtered remainder.
/// 4. Otherwise pick uniformly at random.
///
/// An optional [random] can be injected for deterministic tests.
///
/// Returns `null` only if the (filtered) pool is empty.
Problem? pickNextProblem({
  required List<Problem> pool,
  Iterable<String> recentIds = const <String>[],
  int? preferredDifficulty,
  List<String>? skillFilter,
  String? idPrefix,
  (int, int)? difficultyBand,
  math.Random? random,
}) {
  if (pool.isEmpty) return null;

  // ---- Pre-filter the pool by level-scoped knobs -----------------------
  Iterable<Problem> filteredIt = pool;
  if (skillFilter != null && skillFilter.isNotEmpty) {
    filteredIt = filteredIt.where((p) => skillFilter.contains(p.skill.tag));
  }
  if (idPrefix != null && idPrefix.isNotEmpty) {
    filteredIt = filteredIt.where((p) => p.id.startsWith(idPrefix));
  }
  if (difficultyBand != null) {
    final (lo, hi) = difficultyBand;
    filteredIt = filteredIt.where(
      (p) => p.difficulty >= lo && p.difficulty <= hi,
    );
  }
  final filtered = filteredIt.toList(growable: false);
  if (filtered.isEmpty) return null;

  final rng = random ?? math.Random();
  final recent = recentIds.toSet();

  final candidates = filtered.where((p) => !recent.contains(p.id)).toList();
  final source = candidates.isEmpty ? filtered : candidates;

  if (preferredDifficulty != null) {
    // Walk outward from the target — exact match first, then ±1, then ±2.
    for (final delta in const <int>[0, 1, -1, 2, -2]) {
      final d = preferredDifficulty + delta;
      if (d < 1 || d > 3) continue;
      final matching = source.where((p) => p.difficulty == d).toList();
      if (matching.isNotEmpty) {
        return matching[rng.nextInt(matching.length)];
      }
    }
  }

  return source[rng.nextInt(source.length)];
}

/// Maps a 0-indexed checkpoint position to the difficulty the picker should
/// prefer. Earlier checkpoints serve as confidence-building warm-ups; the
/// final checkpoint is the hardest. Used by [PlayScreen] when picking the
/// next pair of problems for a junction.
///
/// Index → difficulty:
///   0–1 → 1 (warm-up)
///   2–3 → 2 (build)
///     4 → 3 (final test)
///
/// Anything beyond 4 saturates at 3.
int difficultyForCheckpoint(int checkpointIndex) {
  if (checkpointIndex <= 1) return 1;
  if (checkpointIndex <= 3) return 2;
  return 3;
}
