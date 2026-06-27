import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/motion.dart';
import '../../design/spacing.dart';
import '../../design/typography.dart';

/// Solid coral button — no gradient, no fancy shadow. Block of color with a
/// mono uppercase label. Pressed state inverts the colors (the label gets
/// loud).
///
/// Name kept (`BrassButton`) so existing call sites keep working.
class BrassButton extends StatefulWidget {
  const BrassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.minWidth = 200,
    this.height = 56,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final double minWidth;
  final double height;
  final bool enabled;

  @override
  State<BrassButton> createState() => _BrassButtonState();
}

class _BrassButtonState extends State<BrassButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final canPress = widget.enabled && widget.onPressed != null;
    final fill = !canPress
        ? AppColors.paperPressed
        : (_pressed ? AppColors.coralDeep : AppColors.coral);
    final labelColor = !canPress
        ? AppColors.textOnPaperDim
        : (_pressed ? AppColors.paper : AppColors.textOnPaper);
    return Semantics(
      button: true,
      enabled: canPress,
      label: widget.label,
      child: GestureDetector(
        onTapDown: canPress ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: canPress ? () => setState(() => _pressed = false) : null,
        onTap: canPress
            ? () {
                HapticFeedback.selectionClick();
                setState(() => _pressed = false);
                widget.onPressed!();
              }
            : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.ease,
          // Depress into the page on tap: slide down by the shadow's 6px as
          // the shadow drops — the same chunky-button feel as the home play
          // blocks and the choice buttons, so every tap reads the same.
          transform: _pressed
              ? Matrix4.translationValues(0, 6, 0)
              : Matrix4.identity(),
          transformAlignment: Alignment.center,
          constraints: BoxConstraints(
            minWidth: widget.minWidth,
            minHeight: widget.height,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppSpace.radiusMd),
            // Chunky cartoon outline reads on both canvas and paper.
            border: Border.all(
              color: AppColors.canvasLine,
              width: 4,
            ),
            boxShadow: _pressed
                ? const <BoxShadow>[]
                : const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.canvasLine,
                      offset: Offset(0, 6),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (widget.icon != null) ...<Widget>[
                widget.icon!,
                const SizedBox(width: 10),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.label.toUpperCase(),
                    maxLines: 1,
                    style: AppText.buttonMono.copyWith(color: labelColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
