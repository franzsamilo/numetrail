import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';

/// Editorial back-link: tiny "←  back" in dim cream, with a 48 dp touch
/// target. Used for all secondary "back" navigation across the app.
class BackLink extends StatelessWidget {
  const BackLink({
    super.key,
    required this.onTap,
    this.label = '←  back',
  });

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Text(
              label,
              style: AppText.body.copyWith(
                color: AppColors.textOnCanvasDim,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
