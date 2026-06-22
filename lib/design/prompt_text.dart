import 'package:flutter/widgets.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import 'colors.dart';
import 'typography.dart';

/// Renders a problem prompt, explanation, or answer line in the right style.
///
/// The bug this fixes: `Math.tex` interprets its input as LaTeX, which
/// strips inter-word spaces and refuses to wrap. Word-problem prompts like
/// `"A bus has 24 passengers. At the next stop, 13 more get on. How many
/// passengers in total?"` end up rendered as one long unbroken stream that
/// gets clipped at the screen edge.
///
/// Detection is simple and works for the actual content shipped:
/// - Has a backslash → LaTeX. Render with `Math.tex`. The sets pool uses
///   `\cup`, `\cap`, `\setminus`, etc.
/// - Otherwise → plain text. Render with `Text`, which wraps naturally.
///
/// Short plain prompts (e.g. `"7 + 5 = ?"`) get the numeral font and a
/// larger size so they read as a math display. Long plain prompts (word
/// problems) drop to body font + normal size so they read as prose.
class PromptText extends StatelessWidget {
  const PromptText(
    this.source, {
    super.key,
    this.mathFontSize = 22,
    this.shortFontSize = 24,
    this.longFontSize = 18,
    this.shortThreshold = 42,
    this.textAlign = TextAlign.center,
    this.color,
  });

  final String source;
  final double mathFontSize;
  final double shortFontSize;
  final double longFontSize;
  final int shortThreshold;
  final TextAlign textAlign;

  /// Optional override for the text color. Default falls through to the
  /// underlying style's color (ink100 for body / numeral).
  final Color? color;

  bool get _isLatex => source.contains(r'\');

  @override
  Widget build(BuildContext context) {
    if (_isLatex) {
      // Math.tex renders LaTeX at a fixed natural width with no wrapping.
      // On narrow screens (320 dp phones, popup card ~250 dp content width)
      // a prompt like "A = \{1, 2, 3\} and B = \{3, 4, 5\}, what is A \cup B?"
      // overflows the popup and gets clipped by the card's ClipRRect. Wrapping
      // in FittedBox(scaleDown) keeps the requested font size when there's
      // room and shrinks proportionally when there isn't — so the full
      // equation is always readable on any device.
      return SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: textAlign == TextAlign.left
              ? Alignment.centerLeft
              : Alignment.center,
          child: Math.tex(
            source,
            textStyle: AppText.numeral.copyWith(
              fontSize: mathFontSize,
              color: color,
            ),
            onErrorFallback: (_) => Text(
              source,
              textAlign: textAlign,
              style: AppText.body.copyWith(
                fontSize: longFontSize,
                color: color,
              ),
            ),
          ),
        ),
      );
    }
    final isShort = source.length < shortThreshold;
    final base = isShort
        ? AppText.numeral.copyWith(fontSize: shortFontSize, height: 1.4)
        : AppText.body.copyWith(fontSize: longFontSize, height: 1.55);
    return Text(
      source,
      textAlign: textAlign,
      style: color == null ? base : base.copyWith(color: color),
    );
  }
}

/// Inline color hint so the `color: AppColors.x` style of import stays
/// available in call sites that import only `prompt_text.dart`.
const Color promptInkSubtle = AppColors.ink50;
