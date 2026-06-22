import 'dart:math' as math;
import 'dart:ui';

import '../types/level.dart';

/// Builds a hand-drawn-feeling cubic Bezier [Path] between two rooms.
///
/// The control points are offset perpendicular to the straight line between
/// `from` and `to` by a deterministic seeded amount. The same `(from, to,
/// seed)` triplet always produces the same `Path` so the maze does not
/// "wobble" between rebuilds.
///
/// Coordinates are in logical canvas units (1000 × 700); callers transform
/// the result with a [FittedBox] when rendering.
Path buildEdgePath({
  required Room from,
  required Room to,
  required int seed,
}) {
  final dx = to.x - from.x;
  final dy = to.y - from.y;
  final dist = math.sqrt(dx * dx + dy * dy);

  // Degenerate edges: two rooms at the same point fall back to a tiny straight
  // line.
  if (dist <= 0.0001) {
    return Path()
      ..moveTo(from.x, from.y)
      ..lineTo(to.x, to.y);
  }

  // Unit perpendicular (rotated 90°). Points "left" of the from→to direction.
  final px = -dy / dist;
  final py = dx / dist;

  // Seeded RNG for stable per-edge variation.
  final rng = math.Random(seed);

  // Curve amplitude: ~12% of edge length, with ±35% jitter. The bend is
  // capped so very long edges don't produce wildly bowed curves.
  final ampBase = math.min(dist * 0.12, 80.0);
  final amp1 = ampBase * (0.65 + rng.nextDouble() * 0.7); // 0.65..1.35×
  final amp2 = ampBase * (0.65 + rng.nextDouble() * 0.7);

  // Most curves bend toward the same side; flip ~30% of the time so the maze
  // doesn't look like all paths arc the same way.
  final side1 = rng.nextDouble() < 0.30 ? -1.0 : 1.0;
  final side2 = rng.nextDouble() < 0.18 ? -side1 : side1;

  // Control points: 1/3 and 2/3 along the line, displaced perpendicularly.
  final c1x =
      from.x + dx * (0.28 + rng.nextDouble() * 0.08) + px * amp1 * side1;
  final c1y =
      from.y + dy * (0.28 + rng.nextDouble() * 0.08) + py * amp1 * side1;
  final c2x =
      from.x + dx * (0.62 + rng.nextDouble() * 0.08) + px * amp2 * side2;
  final c2y =
      from.y + dy * (0.62 + rng.nextDouble() * 0.08) + py * amp2 * side2;

  return Path()
    ..moveTo(from.x, from.y)
    ..cubicTo(c1x, c1y, c2x, c2y, to.x, to.y);
}

/// Deterministic seed for an edge between two rooms.
///
/// `(fromId + toId).hashCode` gives a stable but varied integer.  Edges are
/// directional, so r1→r2 and r2→r1 will have different seeds — by design,
/// since the visual orientation of the bend depends on direction.
int edgeSeed(String fromId, String toId) => (fromId + toId).hashCode;
