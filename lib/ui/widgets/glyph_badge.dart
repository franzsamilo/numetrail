import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';

/// Display unit for a collected (or not-yet-collected) glyph in the Codex.
/// We render glyphs from a font glyph (string) by default; an [iconBuilder]
/// can be supplied later for SVG glyphs without changing call sites.
class GlyphBadge extends StatelessWidget {
  const GlyphBadge({
    super.key,
    required this.glyph,
    this.label,
    this.collected = false,
    this.size = 64,
  });

  final String glyph;
  final String? label;
  final bool collected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = collected ? AppColors.ink900 : AppColors.ink50;
    return Semantics(
      label: '${label ?? glyph}, ${collected ? "collected" : "not collected"}',
      child: SizedBox(
        width: size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color:
                    collected ? AppColors.parchment200 : AppColors.parchment100,
                border: Border.all(
                  color: collected
                      ? AppColors.ink100
                      : AppColors.ink50.withValues(alpha: 0.45),
                  width: collected ? 1.2 : 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                glyph,
                style: AppText.display.copyWith(
                  fontSize: size * 0.55,
                  color: color.withValues(alpha: collected ? 1 : 0.35),
                  height: 1,
                ),
              ),
            ),
            if (label != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                label!,
                textAlign: TextAlign.center,
                style: AppText.script.copyWith(
                  color: color,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
