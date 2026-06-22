import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// Editorial canvas — solid deep teal, a coral quarter-disc top-right, a
/// saffron disc bottom-left, faint kicker rule near the top, and a slow
/// drift of low-opacity math symbols (+ − × ÷ = ?) that rise and loop.
///
/// Name kept (`PaperTexture`) so existing call sites keep working.
class PaperTexture extends StatefulWidget {
  const PaperTexture({
    super.key,
    this.seed = 7, // kept for API compat; unused
    this.baseColor = AppColors.canvas,
    this.tint = AppColors.canvasMuted,
    this.drift = true,
  });

  /// Ignored — retained for backwards compatibility with old call sites.
  final int seed;
  final Color baseColor;
  final Color tint;

  /// When true, slowly drifts low-opacity math symbols across the canvas.
  final bool drift;

  @override
  State<PaperTexture> createState() => _PaperTextureState();
}

class _PaperTextureState extends State<PaperTexture>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_DriftGlyph> _glyphs;

  @override
  void initState() {
    super.initState();
    final rng = Random(11);
    const symbols = <String>['+', '−', '×', '÷', '=', '?', 'π'];
    _glyphs = List<_DriftGlyph>.generate(8, (i) {
      return _DriftGlyph(
        symbol: symbols[rng.nextInt(symbols.length)],
        // x as a fraction of width, y as a phase offset 0–1.
        xFrac: rng.nextDouble(),
        phase: rng.nextDouble(),
        size: 28 + rng.nextDouble() * 32,
        speed: 0.04 + rng.nextDouble() * 0.06,
        rotation: (rng.nextDouble() - 0.5) * 0.6,
      );
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.drift && !reduce) {
      if (!_ctrl.isAnimating) _ctrl.repeat();
    } else {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          return CustomPaint(
            painter: _EditorialCanvasPainter(
              base: widget.baseColor,
              glyphs: widget.drift ? _glyphs : const <_DriftGlyph>[],
              t: _ctrl.value,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _DriftGlyph {
  _DriftGlyph({
    required this.symbol,
    required this.xFrac,
    required this.phase,
    required this.size,
    required this.speed,
    required this.rotation,
  });
  final String symbol;
  final double xFrac;
  final double phase;
  final double size;
  final double speed;
  final double rotation;
}

class _EditorialCanvasPainter extends CustomPainter {
  _EditorialCanvasPainter({
    required this.base,
    required this.glyphs,
    required this.t,
  });

  final Color base;
  final List<_DriftGlyph> glyphs;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Solid base.
    canvas.drawRect(rect, Paint()..color = base);

    // Big coral quarter-disc anchored top-right — the editorial flourish.
    final discRadius = size.shortestSide * 0.55;
    final discCenter =
        Offset(size.width + discRadius * 0.25, -discRadius * 0.35);
    final discPaint = Paint()..color = AppColors.coral.withValues(alpha: 0.14);
    canvas.drawCircle(discCenter, discRadius, discPaint);

    // Smaller saffron circle low-left for a second beat.
    final dotPaint = Paint()..color = AppColors.saffron.withValues(alpha: 0.10);
    canvas.drawCircle(
      Offset(-size.width * 0.05, size.height * 0.85),
      size.shortestSide * 0.18,
      dotPaint,
    );

    // Drifting math symbols — slow upward float that wraps.
    for (final g in glyphs) {
      final phase = (g.phase + t / g.speed.clamp(0.04, 0.10) * 0.0006);
      // Position cycles 0 → 1 (top → bottom). Subtract from 1 so they rise.
      final cy = ((g.phase + t * g.speed * 1.5) % 1.0);
      final y = size.height * (1.0 - cy);
      final x = size.width * g.xFrac;
      // Fade in then out across the cycle.
      final alpha = (sin(cy * pi) * 0.10).clamp(0.0, 0.10);
      final tp = TextPainter(
        text: TextSpan(
          text: g.symbol,
          style: TextStyle(
            fontFamily: 'DMMono',
            fontSize: g.size,
            color: AppColors.paper.withValues(alpha: alpha),
            height: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(g.rotation + sin(phase * 2) * 0.05);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Faint horizontal hairline near the top — magazine kicker rule. Kept
    // as a single rule (not repeated per-section) so it doesn't read busy.
    final rule = Paint()
      ..color = AppColors.canvasLine.withValues(alpha: 0.55)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(24, 110),
      Offset(size.width - 24, 110),
      rule,
    );
  }

  @override
  bool shouldRepaint(_EditorialCanvasPainter old) =>
      old.base != base || old.t != t || old.glyphs != glyphs;
}
