import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// CustomClipper that produces an irregular polygonal outline with a few
/// jittered "torn paper" points along each edge. Seeded so the shape is
/// stable across rebuilds.
class DeckledClipper extends CustomClipper<Path> {
  const DeckledClipper({
    this.seed = 17,
    this.jitter = 2.2,
    this.pointsPerEdge = 7,
  });

  final int seed;
  final double jitter;
  final int pointsPerEdge;

  @override
  Path getClip(Size size) {
    final rng = math.Random(seed);
    final path = Path();
    final corners = <Offset>[
      const Offset(0, 0),
      Offset(size.width, 0),
      Offset(size.width, size.height),
      Offset(0, size.height),
    ];

    Offset jitterPoint(Offset base, Offset edgeNormal) {
      final n = (rng.nextDouble() - 0.5) * 2 * jitter;
      return base + edgeNormal * n;
    }

    Offset edgeNormalFor(Offset a, Offset b) {
      final d = b - a;
      final len = d.distance;
      if (len == 0) return Offset.zero;
      // perpendicular inward
      return Offset(-d.dy / len, d.dx / len);
    }

    path.moveTo(corners[0].dx, corners[0].dy);
    for (var i = 0; i < corners.length; i++) {
      final a = corners[i];
      final b = corners[(i + 1) % corners.length];
      final normal = edgeNormalFor(a, b);
      for (var p = 1; p <= pointsPerEdge; p++) {
        final t = p / (pointsPerEdge + 1);
        final base = Offset.lerp(a, b, t)!;
        final pt = jitterPoint(base, normal);
        path.lineTo(pt.dx, pt.dy);
      }
      path.lineTo(b.dx, b.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(DeckledClipper old) =>
      old.seed != seed ||
      old.jitter != jitter ||
      old.pointsPerEdge != pointsPerEdge;
}
