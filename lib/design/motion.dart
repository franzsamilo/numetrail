import 'package:flutter/animation.dart';

class Motion {
  Motion._();

  static const Duration ink = Duration(milliseconds: 800);
  static const Duration pageTurn = Duration(milliseconds: 350);
  static const Duration press = Duration(milliseconds: 120);
  static const Duration compassJitter = Duration(milliseconds: 200);

  static const Curve ease = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;

  /// Bouncy spring used for cartoon entrances and Numi's correct/wrong
  /// reactions.
  static const Curve bounce = Curves.elasticOut;

  /// Cartoon "pop" curve — overshoot then settle. Used by buttons + cards.
  static const Curve spring = Cubic(0.34, 1.56, 0.64, 1);

  /// Standard duration for cartoon entrances.
  static const Duration popIn = Duration(milliseconds: 320);
}
