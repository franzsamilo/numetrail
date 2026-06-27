/// Spacing + radius scale for the Storybook Adventure UI.
///
/// Before this, screens used ad-hoc gaps (14 / 18 / 20 / 22 / 28…) so nothing
/// breathed the same way twice. This is a small, predictable rhythm — reach
/// for the named step, not a raw number, so every screen shares one cadence.
class AppSpace {
  AppSpace._();

  /// 4 — hairline gaps; nudging an icon off text.
  static const double xxs = 4;

  /// 8 — tight stacks, chip padding.
  static const double xs = 8;

  /// 12 — gaps inside a card.
  static const double sm = 12;

  /// 16 — default gap between related blocks; card inner padding.
  static const double md = 16;

  /// 20 — screen horizontal padding; gap between blocks.
  static const double lg = 20;

  /// 24 — gap between sections.
  static const double xl = 24;

  /// 32 — major section breaks.
  static const double xxl = 32;

  /// 48 — hero breathing room; footer offset.
  static const double huge = 48;

  // ── Corner radii ──────────────────────────────────────────────────────
  // Two steps only, so the system reads consistent instead of a grab-bag.

  /// 12 — small chips, slots, badges.
  static const double radiusSm = 12;

  /// 18 — the house radius: cards, buttons, inputs, play blocks.
  static const double radiusMd = 18;

  /// 26 — large panels and overlays.
  static const double radiusLg = 26;
}
