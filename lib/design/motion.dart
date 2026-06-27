import 'package:flutter/widgets.dart';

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

  /// Calmer settle for staggered reveals — a touch longer than [popIn].
  static const Duration settle = Duration(milliseconds: 420);

  /// True when the OS "reduce motion" / "remove animations" accessibility
  /// setting is on. Gate decorative loops and celebratory bursts on this;
  /// keep essential state changes instant instead of animated.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
