import 'package:flutter/widgets.dart';

import '../../design/typography.dart';

/// Tweens an integer from its previous value up to [value] over [duration].
/// Used on big stat numbers (test scores, journal counts) so they feel earned
/// rather than dropped in.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.from = 0,
    this.duration = const Duration(milliseconds: 900),
    this.style,
    this.textAlign,
  });

  final int value;
  final int from;
  final Duration duration;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: from, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, v, __) {
        return Text(
          '$v',
          style: style ?? AppText.numeralLarge,
          textAlign: textAlign,
        );
      },
    );
  }
}
