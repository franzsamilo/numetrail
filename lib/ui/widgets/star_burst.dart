import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/motion.dart';

/// Imperative controller — call `burst(at:)` to fire saffron stars
/// outward from a screen position. Wraps an internal stream the widget
/// listens to so the parent doesn't need to manage animation state.
class StarBurstController {
  void Function(Offset)? _onBurst;

  void burst(Offset at) => _onBurst?.call(at);

  void _bind(void Function(Offset) f) => _onBurst = f;
  void _unbind() => _onBurst = null;
}

/// Confetti-like saffron stars that fan out from the supplied position
/// and fall under gravity. Stack on top of the play screen via
/// `Positioned.fill`. Reuses the existing ConfettiBurst pattern but uses
/// star glyphs and warmer colours.
class StarBurst extends StatefulWidget {
  const StarBurst({super.key, required this.controller});
  final StarBurstController controller;

  @override
  State<StarBurst> createState() => _StarBurstState();
}

class _StarBurstState extends State<StarBurst> with TickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_Particle> _particles = <_Particle>[];
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    widget.controller._bind(_spawn);
    _ticker = createTicker(_tick)..start();
  }

  @override
  void didUpdateWidget(covariant StarBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._unbind();
      widget.controller._bind(_spawn);
    }
  }

  @override
  void dispose() {
    widget.controller._unbind();
    _ticker.dispose();
    super.dispose();
  }

  void _spawn(Offset at) {
    // Respect "remove animations": skip the flying particles (a vestibular
    // trigger). The Numi reaction, colour change, and SFX still land.
    if (Motion.reduced(context)) return;
    final rng = math.Random();
    for (var i = 0; i < 14; i++) {
      final angle = -math.pi / 2 + (rng.nextDouble() - 0.5) * math.pi * 0.9;
      final speed = 240 + rng.nextDouble() * 220;
      _particles.add(_Particle(
        pos: at,
        vel: Offset(math.cos(angle) * speed, math.sin(angle) * speed),
        spin: (rng.nextDouble() - 0.5) * 8,
        rotation: rng.nextDouble() * math.pi * 2,
        color: i.isEven ? AppColors.saffron : AppColors.coral,
        life: 1.0,
      ));
    }
    setState(() {});
  }

  void _tick(Duration elapsed) {
    if (_particles.isEmpty) {
      _last = elapsed;
      return;
    }
    final dtMs = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    for (final p in _particles) {
      p.pos = p.pos + p.vel * dtMs;
      p.vel = p.vel + const Offset(0, 760) * dtMs; // gravity
      p.rotation += p.spin * dtMs;
      p.life -= dtMs * 0.72;
    }
    _particles.removeWhere((p) => p.life <= 0);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _StarPainter(particles: _particles),
      ),
    );
  }
}

class _Particle {
  _Particle({
    required this.pos,
    required this.vel,
    required this.spin,
    required this.rotation,
    required this.color,
    required this.life,
  });

  Offset pos;
  Offset vel;
  double spin;
  double rotation;
  final Color color;
  double life;
}

class _StarPainter extends CustomPainter {
  _StarPainter({required this.particles});
  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final alpha = p.life.clamp(0.0, 1.0);
      final fill = Paint()..color = p.color.withValues(alpha: alpha);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.canvasLine.withValues(alpha: alpha);
      canvas.save();
      canvas.translate(p.pos.dx, p.pos.dy);
      canvas.rotate(p.rotation);
      _drawStar(canvas, fill, stroke);
      canvas.restore();
    }
  }

  static const double _r = 9.0;
  void _drawStar(Canvas canvas, Paint fill, Paint stroke) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final isOuter = i.isEven;
      final r = isOuter ? _r : _r * 0.42;
      final a = -math.pi / 2 + (i * math.pi / 5);
      final p = Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => true;
}
