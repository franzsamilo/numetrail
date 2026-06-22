import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/core/game/pathfinding.dart';
import 'package:numetrail/core/types/level.dart';

const _r1 = Room(id: 'r1', x: 100, y: 200, exits: <String>['r2']);
const _r2 = Room(id: 'r2', x: 500, y: 350, exits: <String>[]);

void main() {
  group('buildEdgePath', () {
    test('is deterministic: same seed → identical path length', () {
      final a = buildEdgePath(from: _r1, to: _r2, seed: 42);
      final b = buildEdgePath(from: _r1, to: _r2, seed: 42);
      final lenA = a.computeMetrics().first.length;
      final lenB = b.computeMetrics().first.length;
      expect(lenA, closeTo(lenB, 1e-9));
    });

    test('different seeds produce different paths', () {
      final a = buildEdgePath(from: _r1, to: _r2, seed: 1);
      final b = buildEdgePath(from: _r1, to: _r2, seed: 2);
      final lenA = a.computeMetrics().first.length;
      final lenB = b.computeMetrics().first.length;
      // Most seed pairs will diverge; allow a tiny tolerance window in case
      // of an unlucky collision (we use this seed pair every test so it's
      // checked once and stable).
      expect((lenA - lenB).abs() > 0.5, isTrue,
          reason: 'seed 1 and seed 2 should produce visibly different paths');
    });

    test('handles zero-distance edge without throwing', () {
      const same = Room(id: 'a', x: 50, y: 50, exits: <String>[]);
      // A zero-length path is allowed to have no metrics — the contract is
      // that the call itself does not throw.
      expect(
        () => buildEdgePath(from: same, to: same, seed: 7),
        returnsNormally,
      );
    });

    test('path starts at "from" and ends at "to"', () {
      final path = buildEdgePath(from: _r1, to: _r2, seed: 99);
      final metric = path.computeMetrics().first;
      final start = metric.getTangentForOffset(0)!.position;
      final end = metric.getTangentForOffset(metric.length)!.position;
      expect(start.dx, closeTo(_r1.x, 0.001));
      expect(start.dy, closeTo(_r1.y, 0.001));
      expect(end.dx, closeTo(_r2.x, 0.001));
      expect(end.dy, closeTo(_r2.y, 0.001));
    });
  });

  group('edgeSeed', () {
    test('is stable for the same id pair', () {
      expect(edgeSeed('r1', 'r2'), edgeSeed('r1', 'r2'));
    });

    test('is direction-sensitive (r1→r2 differs from r2→r1)', () {
      // Not strictly required by the spec, but documents current behaviour.
      // hashCode collisions are vanishingly unlikely for this pair.
      expect(edgeSeed('r1', 'r2') == edgeSeed('r2', 'r1'), isFalse);
    });
  });
}
