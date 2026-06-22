import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';

/// Editorial block — the new card. Hard rectangle on cream paper, thick
/// coral top accent bar that asserts "this is a section", optional big
/// monospace section number in the top-right corner. No tilt, no torn
/// edges, no decoration. The block is the design.
///
/// Name kept (`CodexCard`) so existing call sites keep working. Old API
/// (`seed`, `rotation`, `borderColor`, `borderWidth`, `accentColor`,
/// `accentWidth`) is preserved but largely ignored — the new look is
/// opinionated.
class CodexCard extends StatelessWidget {
  const CodexCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(22, 26, 22, 24),
    this.background = AppColors.paper,
    this.seed = 17,
    this.rotation = 0.0,
    this.borderColor,
    this.borderWidth = 0.0,
    this.accentColor = AppColors.coral,
    this.accentWidth = 6.0,
    this.showShadow = true,
    this.number,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;
  final int seed;
  final double rotation;
  final Color? borderColor;
  final double borderWidth;

  /// Thick top accent bar.
  final Color accentColor;
  final double accentWidth;

  final bool showShadow;

  /// Optional big section number "01" displayed in the top-right corner.
  final String? number;

  @override
  Widget build(BuildContext context) {
    final pad = padding is EdgeInsets ? padding as EdgeInsets : EdgeInsets.zero;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.canvasLine, width: 2),
        boxShadow: showShadow
            ? const <BoxShadow>[
                BoxShadow(
                  color: AppColors.shadow,
                  offset: Offset(4, 6),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: <Widget>[
            if (number != null)
              Positioned(
                top: 14,
                right: 18,
                child: Text(
                  number!,
                  style: AppText.sectionNumber.copyWith(
                    fontSize: 38,
                    color: AppColors.coral.withValues(alpha: 0.18),
                  ),
                ),
              ),
            Padding(padding: pad, child: child),
          ],
        ),
      ),
    );
  }
}
