import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// 56dp round button pinned to the top-right of `PlayScreen`. Toggles
/// between zoomed-in walking view and zoomed-out overview. Glyph swaps
/// between `+` (zoom in) when the camera is out, and `−` (zoom out) when
/// the camera is in.
class ZoomButton extends StatefulWidget {
  const ZoomButton({
    super.key,
    required this.overview,
    required this.onTap,
  });

  /// Current state. When true the world is in overview (zoomed out); the
  /// glyph shows `+` so tapping zooms back in.
  final bool overview;
  final VoidCallback onTap;

  @override
  State<ZoomButton> createState() => _ZoomButtonState();
}

class _ZoomButtonState extends State<ZoomButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.overview ? 'Zoom in' : 'Zoom out',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.paper,
            border: Border.all(color: AppColors.canvasLine, width: 3),
            borderRadius: BorderRadius.circular(28),
            boxShadow: _pressed
                ? const <BoxShadow>[]
                : const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.canvasLine,
                      offset: Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: _Glass(zoomIn: widget.overview),
        ),
      ),
    );
  }
}

/// Drawn glyph — a magnifying glass with a `+` or `−` inside.
class _Glass extends StatelessWidget {
  const _Glass({required this.zoomIn});

  /// When true draws `+`, otherwise `−`.
  final bool zoomIn;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(28, 28),
      painter: _GlassPainter(zoomIn: zoomIn),
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter({required this.zoomIn});
  final bool zoomIn;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AppColors.canvasLine;
    // Glass ring
    final ringCenter = Offset(w * 0.42, h * 0.42);
    final ringR = w * 0.30;
    canvas.drawCircle(ringCenter, ringR, stroke);
    // Handle
    canvas.drawLine(
      Offset(ringCenter.dx + ringR * 0.75, ringCenter.dy + ringR * 0.75),
      Offset(w * 0.92, h * 0.92),
      stroke,
    );
    // Plus / minus inside the ring
    canvas.drawLine(
      Offset(ringCenter.dx - ringR * 0.45, ringCenter.dy),
      Offset(ringCenter.dx + ringR * 0.45, ringCenter.dy),
      stroke,
    );
    if (zoomIn) {
      canvas.drawLine(
        Offset(ringCenter.dx, ringCenter.dy - ringR * 0.45),
        Offset(ringCenter.dx, ringCenter.dy + ringR * 0.45),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.zoomIn != zoomIn;
}
