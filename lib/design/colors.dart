import 'package:flutter/painting.dart' show Color;

/// "Storybook Adventure" palette — kids' adventure-quest. Cream paper
/// canvas, ember CTAs, amber sunshine accents, forest-green success,
/// pond-blue water, warm ink outlines. Anchored to the three reference
/// images in `assets/img-context/` (chunky warrior + top-down forest
/// mazes) per `docs/design-archetype-storybook-adventure.md`.
///
/// Replaces the prior "Crayon Quest" sky palette — the brief calls for a
/// top-down meadow world, not a side-scroller sky, so the canvas is now
/// warm cream and meadow-green lives on the play surface itself.
///
/// Existing call sites refer to older names ("coral", "saffron", "wave",
/// "leather", "parchment", "brass", "ink", "cream", etc.) — those names
/// are kept as constants pointing at coherent slots so the swap is one
/// file. Naming is a relic; the palette below is the single source of
/// truth.
class AppColors {
  AppColors._();

  // ────────────────────────────────────────────────────────────────────────
  // Canonical "Storybook Adventure" palette
  // ────────────────────────────────────────────────────────────────────────

  /// Primary screen background — cartoon sky blue. Kid-friendly accent
  /// the team explicitly asked to keep.
  static const canvas = Color(0xFFBFE3FF);

  /// Deeper sky band — cloud shadows / HUD strip / pressed canvas.
  static const canvasMuted = Color(0xFF9CC8E8);

  /// Chunky storybook outline — warm dark brown ink, never pure black.
  /// Lives on top of the sky canvas so the silhouettes still read
  /// hand-painted, not Material-flat.
  static const canvasLine = Color(0xFF2B1F14);

  /// Card / page surface — same cream as the canvas; layered surfaces lean
  /// on outlines + offset shadows for separation, not on a tonal jump.
  static const paper = Color(0xFFFFF6E0);

  /// Inset / recessed paper (input field interior).
  static const paperMuted = Color(0xFFF0E2BD);

  /// Pressed paper.
  static const paperPressed = Color(0xFFE6D2A2);

  /// Primary CTA — terracotta ember.
  static const coral = Color(0xFFE0612D);

  /// Hover / mid accent.
  static const coralMid = Color(0xFFC54E1F);

  /// Pressed accent (deep).
  static const coralDeep = Color(0xFFB23E1A);

  /// Sunshine accent — amber.
  static const saffron = Color(0xFFF0B23A);
  static const saffronDeep = Color(0xFFC68720);

  /// Cool counterweight — pond / water / info.
  static const wave = Color(0xFF6BB7D6);

  // World colors — used by the meadow backdrop + path painters.
  static const meadow = Color(0xFF8FCB6F);
  static const meadowDeep = Color(0xFF5FA34C);
  static const pathTan = Color(0xFFE6C998);
  static const pathTanDeep = Color(0xFFB6975A);

  // Text colors

  /// Body text on the canvas surface — warm dark ink (still reads on
  /// the sky canvas without going cold-grey).
  static const textOnCanvas = Color(0xFF1F3144);

  /// Muted body on canvas — slate (matches the sky background).
  static const textOnCanvasDim = Color(0xFF425973);

  /// Body text on paper — warm dark ink.
  static const textOnPaper = Color(0xFF2B1F14);

  /// Muted body on paper.
  static const textOnPaperDim = Color(0xFF5B4730);

  // Status

  /// Wrong / destructive — warm rust (brief use; never for game-over).
  static const error = Color(0xFFB22F25);

  /// Correct / forest — success.
  static const success = Color(0xFF4F8F3E);

  // Shadows — chunky storybook offset, zero blur.

  static const shadow = Color(0x66241A11);
  static const shadowSubtle = Color(0x22241A11);

  /// Sky deepening band — convenience alias matching `canvasMuted` for
  /// places that want to read as "sky" semantically.
  static const sky = canvas;
  static const skyDeep = canvasMuted;

  // ────────────────────────────────────────────────────────────────────────
  // Semantic tints & overlays — named so call sites stop hand-rolling
  // `.withValues(alpha: 0.14)` magic numbers that drifted screen to screen.
  // ────────────────────────────────────────────────────────────────────────

  /// Faint coral wash — behind glyph chips and active accents (~14%).
  static const coralWash = Color(0x24E0612D);

  /// Stronger coral tint — selected / emphasised state (~30%).
  static const coralTint = Color(0x4DE0612D);

  /// Saffron wash — partial-progress fill, sunny highlights (~30%).
  static const saffronWash = Color(0x4DF0B23A);

  /// Success wash — completed fill, correct halo (~22%).
  static const successWash = Color(0x384F8F3E);

  /// Hairline divider / inner border on paper — warm ink (~24%).
  static const hairline = Color(0x3D2B1F14);

  /// Modal scrim behind overlays and popups — warm dark (~58%).
  static const scrim = Color(0x941A130C);

  // ────────────────────────────────────────────────────────────────────────
  // Backwards-compat names (older code still references these directly).
  // Each one maps to a coherent slot in the Storybook Adventure palette.
  // ────────────────────────────────────────────────────────────────────────

  // Canvas → leather
  static const leather900 = canvas;
  static const leather800 = canvasMuted;
  static const leather700 = canvasLine;

  // Paper → parchment
  static const parchment50 = Color(0xFFFFF6E0);
  static const parchment100 = paper;
  static const parchment200 = paperMuted;
  static const parchment300 = paperPressed;
  static const parchment400 = Color(0xFFC2A878);

  // Ink → text on paper / dark warm ink
  static const ink50 = textOnPaperDim;
  static const ink100 = textOnPaper;
  static const ink200 = Color(0xFF1A130C);
  static const ink900 = Color(0xFF1A130C);

  // Cream → text colors that read on a cream canvas (kept dark, not pale).
  static const cream50 = textOnCanvas;
  static const cream100 = Color(0xFF3E2F1F);
  static const cream200 = textOnCanvasDim;
  static const cream300 = Color(0xFF8A6F4F);

  // Brass scale → CTA family (ember + amber).
  static const brass300 = saffron;
  static const brass400 = Color(0xFFF7C56A);
  static const brass500 = coral;
  static const brass600 = coralMid;
  static const brass700 = coralDeep;

  // Status aliases
  static const wax = coral;
  static const moss = success;
  static const fog = wave;

  // Shadows
  static const warmShadow = shadowSubtle;
  static const deepShadow = shadow;
}
