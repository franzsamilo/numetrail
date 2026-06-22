import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../design/colors.dart';

/// 56dp round button pinned to the top-left of `PlayScreen`. Two cartoon
/// bars `||` drawn over a paper-cream circle with a chunky outline and a
/// flat drop shadow that snaps off when pressed.
class PauseButton extends StatefulWidget {
  const PauseButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<PauseButton> createState() => _PauseButtonState();
}

class _PauseButtonState extends State<PauseButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Pause',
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
          child: const _Bars(),
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars();
  @override
  Widget build(BuildContext context) {
    Widget bar() => Container(
          width: 6,
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.canvasLine,
            borderRadius: BorderRadius.circular(3),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[bar(), const SizedBox(width: 6), bar()],
    );
  }
}
