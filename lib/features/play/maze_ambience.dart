import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// Screen-space ambient life drawn over the maze: drifting butterflies and
/// falling petals (purely decorative) plus a few tappable sparkle motes
/// that pop cosmetically.
///
/// Hit-testing is deliberately minimal: the decorative layer is wrapped in
/// [IgnorePointer] and only the small mote hit-boxes absorb taps, so
/// corridor taps still fall through to the maze below. Motes award NO score
/// — they're delight only, keeping the research metric clean.
///
/// Honors reduce-motion by rendering nothing.
class MazeAmbience extends StatefulWidget {
  const MazeAmbience({super.key, this.onMotePop});

  /// Called with the global tap position when a sparkle mote is popped.
  final void Function(Offset globalPos)? onMotePop;

  @override
  State<MazeAmbience> createState() => _MazeAmbienceState();
}

class _MazeAmbienceState extends State<MazeAmbience>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  final Random _rng = Random(7);
  List<_Butterfly> _butterflies = const [];
  List<_Petal> _petals = const [];
  List<_Mote> _motes = const [];
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  void _seed(Size s) {
    _butterflies = List<_Butterfly>.generate(2, (i) => _Butterfly(_rng, i));
    _petals = List<_Petal>.generate(7, (_) => _Petal(_rng));
    _motes = List<_Mote>.generate(3, (_) => _Mote(_rng, s));
    _seeded = true;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect reduce-motion: no idle motion at all.
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (!_seeded || size.isEmpty) {
          if (!size.isEmpty) _seed(size);
          if (!_seeded) return const SizedBox.shrink();
        }
        return AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final t = _clock.value;
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // Decorative layer — never absorbs taps.
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _AmbiencePainter(
                          t: t,
                          butterflies: _butterflies,
                          petals: _petals,
                          size: size,
                        ),
                      ),
                    ),
                  ),
                ),
                for (final m in _motes) _buildMote(m, t, size),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMote(_Mote m, double t, Size size) {
    final p = m.pos(t);
    const r = 26.0;
    return Positioned(
      left: p.dx - r,
      top: p.dy - r,
      width: r * 2,
      height: r * 2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final box = context.findRenderObject() as RenderBox?;
          final global = box?.localToGlobal(p) ?? p;
          widget.onMotePop?.call(global);
          setState(() => m.respawn(_rng, size));
        },
        child: CustomPaint(painter: _MotePainter(t)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

class _Butterfly {
  _Butterfly(Random rng, int i)
      : phase = rng.nextDouble(),
        baseY = 0.18 + rng.nextDouble() * 0.5,
        amp = 0.06 + rng.nextDouble() * 0.10,
        speed = 0.7 + rng.nextDouble() * 0.5,
        hue = i,
        flap = 9 + rng.nextInt(4);

  final double phase;
  final double baseY; // 0..1 of height
  final double amp; // vertical sway as fraction of height
  final double speed;
  final int hue; // selects colour
  final int flap;

  Offset pos(double t, Size s) {
    final x = (((t * speed) + phase) % 1.0) * (s.width + 120) - 60;
    final y = (baseY + amp * sin((t * speed * 2 + phase) * 2 * pi)) * s.height;
    return Offset(x, y);
  }

  double wing(double t) => (sin(t * 2 * pi * flap) * 0.5 + 0.5); // 0..1
}

class _Petal {
  _Petal(Random rng)
      : x = rng.nextDouble(),
        seed = rng.nextDouble(),
        fall = 0.5 + rng.nextDouble() * 0.4,
        sway = 0.02 + rng.nextDouble() * 0.05,
        spin = rng.nextDouble() * 2 * pi,
        warm = rng.nextBool();

  final double x; // base x as fraction
  final double seed;
  final double fall;
  final double sway;
  final double spin;
  final bool warm;

  Offset pos(double t, Size s) {
    final y = (((t * fall) + seed) % 1.0) * (s.height + 40) - 20;
    final px = (x + sway * sin((t * fall * 3 + seed) * 2 * pi)) * s.width;
    return Offset(px, y);
  }
}

class _Mote {
  _Mote(Random rng, Size s) {
    respawn(rng, s);
  }

  late Offset _centre;
  late double _phase;

  void respawn(Random rng, Size s) {
    // Keep motes in the central band, clear of the HUD strip + bottom edge.
    _centre = Offset(
      s.width * (0.12 + rng.nextDouble() * 0.76),
      s.height * (0.22 + rng.nextDouble() * 0.56),
    );
    _phase = rng.nextDouble();
  }

  // Gentle bob so they're still easy to tap.
  Offset pos(double t) =>
      _centre +
      Offset(
        6 * sin((t * 2 + _phase) * 2 * pi),
        8 * cos((t * 1.6 + _phase) * 2 * pi),
      );
}

// ---------------------------------------------------------------------------
// Painters
// ---------------------------------------------------------------------------

class _AmbiencePainter extends CustomPainter {
  _AmbiencePainter({
    required this.t,
    required this.butterflies,
    required this.petals,
    required this.size,
  });

  final double t;
  final List<_Butterfly> butterflies;
  final List<_Petal> petals;
  final Size size;

  static const List<Color> _wingColors = <Color>[
    AppColors.coral,
    AppColors.saffron,
    AppColors.wave,
  ];

  @override
  void paint(Canvas canvas, Size s) {
    // Petals.
    for (final p in petals) {
      final pos = p.pos(t, s);
      final color = (p.warm ? AppColors.saffron : AppColors.coral)
          .withValues(alpha: 0.55);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin + t * 6.28);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 9, height: 5),
        Paint()..color = color,
      );
      canvas.restore();
    }

    // Butterflies.
    for (final b in butterflies) {
      final pos = b.pos(t, s);
      if (pos.dx < -40 || pos.dx > s.width + 40) continue;
      final wing = b.wing(t); // 0..1
      final color = _wingColors[b.hue % _wingColors.length];
      _drawButterfly(canvas, pos, wing, color);
    }
  }

  void _drawButterfly(Canvas canvas, Offset c, double wing, Color color) {
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = AppColors.canvasLine.withValues(alpha: 0.8);
    final fill = Paint()..color = color.withValues(alpha: 0.92);
    // wing horizontal squash simulates the flap.
    final wx = 0.35 + 0.65 * wing;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    // Body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 2.6, height: 12),
        const Radius.circular(1.3),
      ),
      Paint()..color = AppColors.canvasLine,
    );
    for (final side in <double>[-1, 1]) {
      canvas.save();
      canvas.scale(side * wx, 1);
      // Upper + lower wing.
      final upper =
          Rect.fromCenter(center: const Offset(7, -3), width: 12, height: 10);
      final lower =
          Rect.fromCenter(center: const Offset(6, 5), width: 9, height: 8);
      canvas.drawOval(upper, fill);
      canvas.drawOval(upper, ink);
      canvas.drawOval(lower, fill);
      canvas.drawOval(lower, ink);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AmbiencePainter old) => true;
}

class _MotePainter extends CustomPainter {
  _MotePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final pulse = 0.7 + 0.3 * sin(t * 2 * pi * 3);
    final glow = Paint()
      ..color = AppColors.saffron.withValues(alpha: 0.22 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(c, 12 * pulse, glow);
    // Four-point sparkle.
    final spark = Paint()
      ..color = AppColors.saffron
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final r = 9.0 * pulse;
    canvas.drawLine(c.translate(-r, 0), c.translate(r, 0), spark);
    canvas.drawLine(c.translate(0, -r), c.translate(0, r), spark);
    canvas.drawCircle(c, 2.2, Paint()..color = AppColors.canvas);
  }

  @override
  bool shouldRepaint(_MotePainter old) => true;
}
