import 'dart:math';

import 'package:flutter/widgets.dart';

/// Imperative shake controller — call [shake] to trigger a horizontal wobble
/// on the wrapped subtree.
class ShakeController {
  _ShakeState? _state;

  void shake() => _state?._shake();
}

/// Wraps [child] in a horizontal-wobble animation triggered by
/// [ShakeController.shake]. Honors reduce-motion.
class Shake extends StatefulWidget {
  const Shake({
    super.key,
    required this.controller,
    required this.child,
    this.amplitude = 10,
    this.duration = const Duration(milliseconds: 420),
  });

  final ShakeController controller;
  final Widget child;
  final double amplitude;
  final Duration duration;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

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

  void _shake() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _ctrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        if (_ctrl.value == 0) return child!;
        final t = _ctrl.value;
        // 4 oscillations with linear decay.
        final dx = sin(t * pi * 8) * widget.amplitude * (1 - t);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
