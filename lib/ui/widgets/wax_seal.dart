import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';

enum WaxSealKind { locked, marker, achievement }

/// A circular wax seal — radial gradient, slight rotation, embossed glyph in
/// the center. Used as level-lock indicator, player avatar marker, and on
/// completion / glyph-grant moments.
class WaxSeal extends StatelessWidget {
  const WaxSeal({
    super.key,
    this.size = 56,
    this.glyph,
    this.icon,
    this.kind = WaxSealKind.locked,
    this.rotation = -0.05,
  });

  final double size;
  final String? glyph;
  final Widget? icon;
  final WaxSealKind kind;
  final double rotation;

  Color get _base => switch (kind) {
        WaxSealKind.locked => AppColors.wax,
        WaxSealKind.marker => AppColors.wax,
        WaxSealKind.achievement => AppColors.brass500,
      };

  @override
  Widget build(BuildContext context) {
    final base = _base;
    final highlight = Color.lerp(base, AppColors.parchment100, 0.35)!;
    final shadow = Color.lerp(base, AppColors.ink900, 0.45)!;

    return Transform.rotate(
      angle: rotation,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.4),
            radius: 0.95,
            colors: <Color>[highlight, base, shadow],
            stops: const <double>[0.0, 0.55, 1.0],
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: AppColors.warmShadow,
              offset: Offset(0, 3),
              blurRadius: 5,
            ),
          ],
        ),
        child: CustomPaint(
          painter: _WaxRimPainter(base: base),
          child: Center(
            child: icon ??
                (glyph != null
                    ? Text(
                        glyph!,
                        style: AppText.display.copyWith(
                          fontSize: size * 0.42,
                          color: shadow,
                          height: 1,
                        ),
                      )
                    : null),
          ),
        ),
      ),
    );
  }
}

class _WaxRimPainter extends CustomPainter {
  _WaxRimPainter({required this.base});
  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 1.5;

    // dotted "stamped" indent ring
    final rim = Paint()
      ..color = Color.lerp(base, AppColors.ink900, 0.55)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, radius, rim);

    final notch = Paint()..color = Color.lerp(base, AppColors.ink900, 0.35)!;
    const count = 18;
    for (var i = 0; i < count; i++) {
      final a = i * (2 * math.pi / count);
      final p = center + Offset(math.cos(a), math.sin(a)) * (radius - 4);
      canvas.drawCircle(p, 0.9, notch);
    }
  }

  @override
  bool shouldRepaint(_WaxRimPainter old) => old.base != base;
}
