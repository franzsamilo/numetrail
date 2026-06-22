import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// Cartoon storybook backdrop.
///
/// Two presentation modes:
///   - **page mode** (default) — sky-blue gradient + sun + cloud
///     silhouettes + a meadow-green hill ribbon along the bottom.
///     Used on Home / Codex / Group / Lesson — the chunky cartoon
///     storybook canvas the team asked for, with the sky-blue accent
///     they specifically wanted to keep.
///   - **world mode** (`worldMode: true`) — pulls a pre-rendered maze
///     sprite (`assets/sprites/maze_world.png`) and stretches it to
///     fill the canvas. The maze painter then layers paths / rooms /
///     doors on top. Used by the play screen so the world reads like
///     a hand-painted top-down map (per the img-context references).
class CartoonBackdrop extends StatelessWidget {
  const CartoonBackdrop({
    super.key,
    this.worldMode = false,
    this.bottomHillHeight = 0.24,
    this.levelId,
  });

  /// When true the world-sprite fills the canvas; when false the
  /// sky+sun+clouds+hill scene paints procedurally.
  final bool worldMode;

  /// Fraction of canvas height occupied by the green hill ribbon in page
  /// mode. Set lower for content-dense screens.
  final double bottomHillHeight;

  /// When in worldMode, the level whose themed sprite to render. Falls
  /// back to the generic meadow sprite when null or unknown.
  final int? levelId;

  @override
  Widget build(BuildContext context) {
    if (worldMode) {
      return _WorldSprite(levelId: levelId);
    }
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _PageBackdropPainter(hillHeight: bottomHillHeight),
      ),
    );
  }
}

/// Stretches the appropriate themed sprite to fill its parent. Sprites
/// live at `assets/sprites/level_<id>_world.png`; falls back to the
/// generic `maze_world.png` for unknown ids, and to a flat meadow fill
/// if no asset is loadable so the play screen never crashes.
class _WorldSprite extends StatelessWidget {
  const _WorldSprite({this.levelId});

  final int? levelId;

  @override
  Widget build(BuildContext context) {
    final id = levelId;
    final primary = id == null ? null : 'assets/sprites/level_${id}_world.png';
    return Image.asset(
      primary ?? 'assets/sprites/maze_world.png',
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (context, _, __) => Image.asset(
        'assets/sprites/maze_world.png',
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, __, ___) => Container(
          color: AppColors.meadow,
        ),
      ),
    );
  }
}

class _PageBackdropPainter extends CustomPainter {
  _PageBackdropPainter({required this.hillHeight});

  final double hillHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    // ---- 1. Sky gradient -----------------------------------------------
    final skyRect = Offset.zero & size;
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[AppColors.canvas, AppColors.canvasMuted],
        ).createShader(skyRect),
    );

    // ---- 2. Sun --------------------------------------------------------
    final sunCenter = Offset(w * 0.82, h * 0.14);
    final sunR = math.min(w, h) * 0.07;
    final sunFill = Paint()..color = AppColors.saffron;
    final sunOutline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = AppColors.canvasLine;
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AppColors.saffronDeep;
    for (var i = 0; i < 6; i++) {
      final angle = i * (math.pi * 2 / 6);
      canvas.drawLine(
        Offset(sunCenter.dx + math.cos(angle) * (sunR + 4),
            sunCenter.dy + math.sin(angle) * (sunR + 4)),
        Offset(sunCenter.dx + math.cos(angle) * (sunR + 14),
            sunCenter.dy + math.sin(angle) * (sunR + 14)),
        rayPaint,
      );
    }
    canvas.drawCircle(sunCenter, sunR, sunFill);
    canvas.drawCircle(sunCenter, sunR, sunOutline);

    // ---- 3. Clouds -----------------------------------------------------
    void cloud(Offset center, double scale) {
      final fill = Paint()..color = AppColors.paper;
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.canvasLine;
      final path = Path()
        ..addOval(Rect.fromCircle(center: center, radius: 22 * scale))
        ..addOval(Rect.fromCircle(
            center: center.translate(28 * scale, -10 * scale),
            radius: 24 * scale))
        ..addOval(Rect.fromCircle(
            center: center.translate(58 * scale, 0), radius: 22 * scale))
        ..addOval(Rect.fromCircle(
            center: center.translate(36 * scale, 10 * scale),
            radius: 20 * scale));
      canvas.drawPath(path, fill);
      canvas.drawPath(path, outline);
    }

    cloud(Offset(w * 0.18, h * 0.16), 1.0);
    cloud(Offset(w * 0.55, h * 0.08), 0.85);
    cloud(Offset(w * 0.34, h * 0.30), 0.65);

    // ---- 4. Hill ribbon along the bottom -------------------------------
    final hillBaseY = h * (1 - hillHeight);
    final hill = Path()
      ..moveTo(-20, hillBaseY + 40)
      ..quadraticBezierTo(w * 0.30, hillBaseY - 20, w * 0.58, hillBaseY + 20)
      ..quadraticBezierTo(w * 0.85, hillBaseY + 60, w + 20, hillBaseY + 10)
      ..lineTo(w + 20, h + 20)
      ..lineTo(-20, h + 20)
      ..close();
    canvas.drawPath(hill, Paint()..color = AppColors.meadow);
    canvas.drawPath(
        hill,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = AppColors.canvasLine);

    // A few darker grass tufts dotted along the hill so it doesn't read flat.
    final rng = math.Random(7);
    final tuft = Paint()..color = AppColors.meadowDeep;
    for (var i = 0; i < 9; i++) {
      final tx = rng.nextDouble() * w;
      final ty = hillBaseY + 50 + rng.nextDouble() * (h * hillHeight * 0.7);
      final r = 5 + rng.nextDouble() * 7;
      canvas.drawCircle(Offset(tx, ty), r, tuft);
    }
  }

  @override
  bool shouldRepaint(_PageBackdropPainter old) => old.hillHeight != hillHeight;
}
