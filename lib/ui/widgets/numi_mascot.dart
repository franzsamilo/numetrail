import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// Numi — Numetrail's kid-explorer mascot. Backed by PNG sprite art in
/// `assets/sprites/numi/` so the in-game character carries more detail
/// than a single-pass `CustomPainter` could afford.
///
/// Animation hooks:
///  - `walking` drives a two-frame walk cycle (walk1 ↔ walk2).
///  - idle poses blink every few seconds.
///  - changing `mood` to a reaction (jump / wrong / celebrating) fires a
///    one-shot squash-stretch pop.
///
/// API is back-compatible with the prior `NumiMascot`: same constructor
/// plus the original `NumiMood` values; `jump` is added for the
/// correct-answer leap.
enum NumiMood {
  happy,
  neutral,
  thinking,
  sad,
  celebrating,
  walking,
  wrong,
  jump
}

class NumiMascot extends StatefulWidget {
  const NumiMascot({
    super.key,
    this.size = 84,
    this.mood = NumiMood.happy,
    this.color = AppColors.coral,
    this.bob = true,
    this.facingRight = true,
    this.walking = false,
  });

  final double size;
  final NumiMood mood;

  /// Kept for back-compat; the PNG sprites are pre-coloured, so this
  /// param is no longer applied to the body. Existing call sites still
  /// compile.
  final Color color;
  final bool bob;
  final bool facingRight;
  final bool walking;

  @override
  State<NumiMascot> createState() => _NumiMascotState();
}

class _NumiMascotState extends State<NumiMascot> with TickerProviderStateMixin {
  late final AnimationController _bobCtrl;
  late final AnimationController _stepCtrl;
  late final AnimationController _blinkCtrl;
  late final AnimationController _reactCtrl;
  bool _animationsRunning = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _bobCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    // Two-frame sprite walk cycle — value 0..1..0 picks the frame.
    _stepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    // Blink: a short closed-eye flash near the end of each cycle.
    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    // One-shot squash-stretch pop on reaction moods.
    _reactCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _stopLoops();
    } else if (!_animationsRunning) {
      _startLoops();
    }
    _syncWalk();
  }

  @override
  void didUpdateWidget(covariant NumiMascot old) {
    super.didUpdateWidget(old);
    if (old.walking != widget.walking) _syncWalk();
    if (old.mood != widget.mood && _isReaction(widget.mood) && !_reduceMotion) {
      _reactCtrl.forward(from: 0);
    }
  }

  bool _isReaction(NumiMood m) =>
      m == NumiMood.jump || m == NumiMood.wrong || m == NumiMood.celebrating;

  void _syncWalk() {
    if (widget.walking && !_reduceMotion) {
      if (!_stepCtrl.isAnimating) _stepCtrl.repeat(reverse: true);
    } else {
      _stepCtrl.stop();
      _stepCtrl.value = 0;
    }
  }

  void _startLoops() {
    _animationsRunning = true;
    if (widget.bob) _bobCtrl.repeat(reverse: true);
    _blinkCtrl.repeat();
  }

  void _stopLoops() {
    _animationsRunning = false;
    _bobCtrl.stop();
    _stepCtrl.stop();
    _blinkCtrl.stop();
  }

  @override
  void dispose() {
    _bobCtrl.dispose();
    _stepCtrl.dispose();
    _blinkCtrl.dispose();
    _reactCtrl.dispose();
    super.dispose();
  }

  /// Map mood + walking state → sprite asset name.
  String _poseAsset() {
    if (widget.walking) {
      return _stepCtrl.value < 0.5
          ? 'assets/sprites/numi/numi_walk1.png'
          : 'assets/sprites/numi/numi_walk2.png';
    }
    switch (widget.mood) {
      case NumiMood.celebrating:
        return 'assets/sprites/numi/numi_happy.png';
      case NumiMood.jump:
        return 'assets/sprites/numi/numi_jump.png';
      case NumiMood.wrong:
        return 'assets/sprites/numi/numi_dizzy.png';
      case NumiMood.sad:
        return 'assets/sprites/numi/numi_sad.png';
      case NumiMood.thinking:
        return 'assets/sprites/numi/numi_thinking.png';
      case NumiMood.walking:
        return 'assets/sprites/numi/numi_walk1.png';
      case NumiMood.happy:
      case NumiMood.neutral:
        // Occasional blink while idle.
        return (!_reduceMotion && _blinkCtrl.value > 0.96)
            ? 'assets/sprites/numi/numi_blink.png'
            : 'assets/sprites/numi/numi_idle.png';
    }
  }

  /// Squash-stretch scale for the active reaction. Returns (scaleX, scaleY).
  (double, double) _reactScale() {
    if (_reactCtrl.value == 0 || _reactCtrl.value == 1) return (1, 1);
    final p = sin(_reactCtrl.value * pi); // 0→1→0
    switch (widget.mood) {
      case NumiMood.jump:
        return (1 - 0.06 * p, 1 + 0.12 * p); // stretch tall
      case NumiMood.wrong:
        return (1 + 0.12 * p, 1 - 0.08 * p); // squash wide
      case NumiMood.celebrating:
        return (1 + 0.08 * p, 1 + 0.08 * p); // pop
      default:
        return (1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Numi the explorer',
      child: AnimatedBuilder(
        animation: Listenable.merge(
            <Listenable>[_bobCtrl, _stepCtrl, _blinkCtrl, _reactCtrl]),
        builder: (context, _) {
          final bob = sin(_bobCtrl.value * pi) * 3.0;
          final (rsx, rsy) = _reactScale();
          final scaleX = (widget.facingRight ? 1.0 : -1.0) * rsx;
          return Transform.translate(
            offset: Offset(0, -bob),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.identity()
                ..scaleByDouble(scaleX, rsy, 1.0, 1.0),
              child: SizedBox.square(
                dimension: widget.size,
                child: Image.asset(
                  _poseAsset(),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (context, _, __) =>
                      _NumiFallback(size: widget.size, mood: widget.mood),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Single-color CustomPainter fallback when sprites are missing — keeps
/// the in-game character readable on a fresh checkout where assets
/// haven't been generated yet.
class _NumiFallback extends StatelessWidget {
  const _NumiFallback({required this.size, required this.mood});
  final double size;
  final NumiMood mood;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FallbackPainter(mood: mood),
    );
  }
}

class _FallbackPainter extends CustomPainter {
  _FallbackPainter({required this.mood});
  final NumiMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(2.0, w * 0.04)
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.canvasLine;
    final body = Rect.fromCenter(
      center: Offset(cx, h * 0.66),
      width: w * 0.56,
      height: h * 0.36,
    );
    canvas.drawOval(body, Paint()..color = AppColors.coral);
    canvas.drawOval(body, ink);
    final head = Rect.fromCenter(
      center: Offset(cx, h * 0.34),
      width: w * 0.50,
      height: h * 0.46,
    );
    canvas.drawOval(head, Paint()..color = AppColors.coral);
    canvas.drawOval(head, ink);
    // Smile / frown.
    final p = Path();
    final mouthY = h * 0.50;
    if (mood == NumiMood.sad || mood == NumiMood.wrong) {
      p.moveTo(cx - w * 0.06, mouthY + h * 0.02);
      p.quadraticBezierTo(
          cx, mouthY - h * 0.02, cx + w * 0.06, mouthY + h * 0.02);
    } else {
      p.moveTo(cx - w * 0.06, mouthY);
      p.quadraticBezierTo(cx, mouthY + h * 0.04, cx + w * 0.06, mouthY);
    }
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.030
        ..strokeCap = StrokeCap.round
        ..color = AppColors.canvasLine,
    );
  }

  @override
  bool shouldRepaint(_FallbackPainter old) => old.mood != mood;
}
