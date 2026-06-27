import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/motion.dart';

/// Lightweight celebration confetti. Spawn one [ConfettiBurst] per screen
/// and call [ConfettiBurstController.burst] on a correct answer.
class ConfettiBurstController {
  _ConfettiBurstState? _state;

  /// Trigger a fresh confetti burst. [origin] is in local coordinates of the
  /// ConfettiBurst widget; defaults to horizontal-center, vertical 60%.
  void burst({Offset? origin}) => _state?._burst(origin: origin);
}

class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({
    super.key,
    required this.controller,
    this.count = 32,
    this.duration = const Duration(milliseconds: 1100),
  });

  final ConfettiBurstController controller;
  final int count;
  final Duration duration;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final Random _rng = Random();
  final List<_Particle> _parts = <_Particle>[];

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void dispose() {
    widget.controller._state = null;
    _ctrl.dispose();
    super.dispose();
  }

  void _burst({Offset? origin}) {
    if (!mounted) return;
    // Respect "remove animations": skip the confetti shower (a vestibular
    // trigger). Static success feedback — Numi, colour, SFX — still plays.
    if (Motion.reduced(context)) return;
    final box = context.findRenderObject();
    if (box is! RenderBox) return;
    final size = box.size;
    final o = origin ?? Offset(size.width / 2, size.height * 0.62);
    final colors = <Color>[
      AppColors.coral,
      AppColors.saffron,
      AppColors.paper,
      AppColors.coralDeep,
      AppColors.cream100,
    ];
    _parts.clear();
    for (var i = 0; i < widget.count; i++) {
      // Angle clustered upward (-90° ± 60°) so confetti shoots up then falls.
      final angle = -pi / 2 + (_rng.nextDouble() - 0.5) * (pi * 0.66);
      final speed = 260 + _rng.nextDouble() * 260;
      _parts.add(_Particle(
        origin: o,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        color: colors[_rng.nextInt(colors.length)],
        size: 5 + _rng.nextDouble() * 7,
        rot: _rng.nextDouble() * 2 * pi,
        rotV: (_rng.nextDouble() - 0.5) * 14,
      ));
    }
    _ctrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          if (_ctrl.value == 0 || _parts.isEmpty) {
            return const SizedBox.expand();
          }
          return CustomPaint(
            painter: _ConfettiPainter(parts: _parts, t: _ctrl.value),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _Particle {
  _Particle({
    required this.origin,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
    required this.rot,
    required this.rotV,
  });
  final Offset origin;
  final double vx, vy, size, rot, rotV;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.parts, required this.t});

  final List<_Particle> parts;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const gravity = 1300.0;
    for (final p in parts) {
      final dx = p.vx * t;
      final dy = p.vy * t + 0.5 * gravity * t * t;
      final x = p.origin.dx + dx;
      final y = p.origin.dy + dy;
      // Fade out in last 30% of life.
      final fadeStart = 0.70;
      final opacity = t < fadeStart
          ? 1.0
          : (1 - (t - fadeStart) / (1 - fadeStart)).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rot + p.rotV * t);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: p.size,
        height: p.size * 1.4,
      );
      canvas.drawRect(
        rect,
        Paint()..color = p.color.withValues(alpha: opacity),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
