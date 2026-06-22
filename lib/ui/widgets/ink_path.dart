import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/motion.dart';

/// Animates a Bezier-or-arbitrary [Path] being drawn from 0 → 1, with a small
/// per-segment wobble so the stroke reads as ink, not a vector line. Used for
/// the maze paths and the demo of "ink reveal" motion.
class InkPath extends StatefulWidget {
  const InkPath({
    super.key,
    required this.pathBuilder,
    this.size = const Size(280, 60),
    this.color = AppColors.ink100,
    this.strokeWidth = 2.4,
    this.duration = Motion.ink,
    this.seed = 11,
    this.autoplay = true,
    this.loop = false,
    this.curve = Motion.ease,
  });

  /// Build the path against the given canvas size. Path coordinates must lie
  /// inside the size's rect.
  final Path Function(Size size) pathBuilder;
  final Size size;
  final Color color;
  final double strokeWidth;
  final Duration duration;
  final int seed;
  final bool autoplay;
  final bool loop;
  final Curve curve;

  @override
  State<InkPath> createState() => _InkPathState();
}

class _InkPathState extends State<InkPath> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);
  late Animation<double> _t =
      CurvedAnimation(parent: _controller, curve: widget.curve);

  @override
  void initState() {
    super.initState();
    if (widget.autoplay) {
      if (widget.loop) {
        _controller.repeat();
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void didUpdateWidget(covariant InkPath old) {
    super.didUpdateWidget(old);
    if (old.duration != widget.duration) _controller.duration = widget.duration;
    if (old.curve != widget.curve) {
      _t = CurvedAnimation(parent: _controller, curve: widget.curve);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void replay() {
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onTap: replay,
      behavior: HitTestBehavior.opaque,
      child: SizedBox.fromSize(
        size: widget.size,
        child: AnimatedBuilder(
          animation: _t,
          builder: (_, __) => CustomPaint(
            painter: _InkPathPainter(
              path: widget.pathBuilder(widget.size),
              progress: reduceMotion ? 1.0 : _t.value,
              color: widget.color,
              strokeWidth: widget.strokeWidth,
              seed: widget.seed,
            ),
            size: widget.size,
          ),
        ),
      ),
    );
  }
}

class _InkPathPainter extends CustomPainter {
  _InkPathPainter({
    required this.path,
    required this.progress,
    required this.color,
    required this.strokeWidth,
    required this.seed,
  });

  final Path path;
  final double progress;
  final Color color;
  final double strokeWidth;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = path.computeMetrics().toList();
    final clamped = progress.clamp(0.0, 1.0);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth;

    final wobble = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeCap = ui.StrokeCap.round
      ..strokeWidth = strokeWidth * 1.8;

    final rng = math.Random(seed);

    for (final m in metrics) {
      final len = m.length * clamped;
      if (len <= 0) continue;
      final visible = m.extractPath(0, len);
      // Halo for ink-bleed feeling
      canvas.drawPath(visible, wobble);
      // Main stroke
      canvas.drawPath(visible, paint);

      // Tiny ink specks at random points along the visible portion
      final speckCount = (len / 30).clamp(0, 8).toInt();
      for (var i = 0; i < speckCount; i++) {
        final d = rng.nextDouble() * len;
        final tangent = m.getTangentForOffset(d);
        if (tangent != null) {
          final p = tangent.position +
              Offset(
                (rng.nextDouble() - 0.5) * 2,
                (rng.nextDouble() - 0.5) * 2,
              );
          canvas.drawCircle(
            p,
            0.5 + rng.nextDouble() * 0.8,
            Paint()..color = color.withValues(alpha: 0.45),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_InkPathPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.seed != seed;
}
