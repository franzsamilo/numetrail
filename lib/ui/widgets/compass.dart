import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/motion.dart';
import '../../design/typography.dart';

/// HUD compass. Outer brass case, inner parchment dial, a needle that points
/// to the Cartographer Rank (1–5). Subtle idle jitter ±2° every 8–12s.
class Compass extends StatefulWidget {
  const Compass({
    super.key,
    this.rank = 3,
    this.diameter = 96,
    this.idle = true,
  });

  /// 1..5
  final int rank;
  final double diameter;
  final bool idle;

  @override
  State<Compass> createState() => _CompassState();
}

class _CompassState extends State<Compass> with SingleTickerProviderStateMixin {
  late final AnimationController _jitter = AnimationController(
    vsync: this,
    duration: Motion.compassJitter,
  );
  Timer? _idleTimer;
  double _jitterTarget = 0;

  @override
  void initState() {
    super.initState();
    if (widget.idle) _scheduleJitter();
  }

  void _scheduleJitter() {
    _idleTimer?.cancel();
    final ms = 8000 + math.Random().nextInt(4000);
    _idleTimer = Timer(Duration(milliseconds: ms), () async {
      if (!mounted) return;
      _jitterTarget = (math.Random().nextDouble() - 0.5) * (2 * math.pi / 90);
      await _jitter.forward(from: 0);
      if (!mounted) return;
      _jitterTarget = 0;
      await _jitter.reverse();
      if (mounted) _scheduleJitter();
    });
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _jitter.dispose();
    super.dispose();
  }

  double get _baseAngle {
    // Rank 1 → -120°, rank 5 → +120°. Even spread.
    final r = widget.rank.clamp(1, 5);
    final t = (r - 1) / 4; // 0..1
    return (-120 + 240 * t) * math.pi / 180;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cartographer rank ${widget.rank} of 5',
      child: SizedBox.square(
        dimension: widget.diameter,
        child: AnimatedBuilder(
          animation: _jitter,
          builder: (_, __) {
            final angle = _baseAngle + _jitterTarget * _jitter.value;
            return CustomPaint(
              painter: _CompassPainter(angle: angle, rank: widget.rank),
            );
          },
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  _CompassPainter({required this.angle, required this.rank});
  final double angle;
  final int rank;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;

    // Brass outer ring
    final brass = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, 0),
        Offset(size.width, size.height),
        const <Color>[
          AppColors.brass400,
          AppColors.brass500,
          AppColors.brass600,
        ],
        const <double>[0.0, 0.5, 1.0],
      );
    canvas.drawCircle(center, r, brass);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = AppColors.ink900
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Inner dial
    final dialR = r * 0.78;
    canvas.drawCircle(center, dialR, Paint()..color = AppColors.parchment100);
    canvas.drawCircle(
      center,
      dialR,
      Paint()
        ..color = AppColors.ink100
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Tick marks
    final tick = Paint()
      ..color = AppColors.ink100
      ..strokeWidth = 1.0;
    for (var i = 0; i < 60; i++) {
      final a = i * (2 * math.pi / 60);
      final major = i % 15 == 0;
      final p1 = center +
          Offset(math.cos(a), math.sin(a)) * (dialR * (major ? 0.78 : 0.88));
      final p2 = center + Offset(math.cos(a), math.sin(a)) * (dialR * 0.95);
      tick.strokeWidth = major ? 1.6 : 0.8;
      canvas.drawLine(p1, p2, tick);
    }

    // Rank numerals around the dial (1..5)
    for (var k = 1; k <= 5; k++) {
      final t = (k - 1) / 4;
      final a = (-120 + 240 * t) * math.pi / 180;
      final pos = center + Offset(math.cos(a), math.sin(a)) * (dialR * 0.62);
      final tp = TextPainter(
        text: TextSpan(
          text: '$k',
          style: AppText.numeral.copyWith(
            color: k <= rank ? AppColors.ink900 : AppColors.ink50,
            fontSize: dialR * 0.18,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }

    // Needle
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final needlePath = Path()
      ..moveTo(0, -dialR * 0.82)
      ..lineTo(-4, 0)
      ..lineTo(0, dialR * 0.18)
      ..lineTo(4, 0)
      ..close();
    canvas.drawPath(needlePath, Paint()..color = AppColors.wax);
    canvas.drawPath(
      needlePath,
      Paint()
        ..color = AppColors.ink900
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.restore();

    // Center pivot
    canvas.drawCircle(center, 4, Paint()..color = AppColors.brass600);
    canvas.drawCircle(
      center,
      4,
      Paint()
        ..color = AppColors.ink900
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_CompassPainter old) =>
      old.angle != angle || old.rank != rank;
}
