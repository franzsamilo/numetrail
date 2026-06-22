import 'package:flutter/painting.dart';

import 'colors.dart';

class AppFonts {
  AppFonts._();
  static const display = 'IMFellEnglish';
  static const body = 'CrimsonPro';
  static const numeral = 'DMMono';
  static const script = 'Caveat';
}

class AppText {
  AppText._();

  // ---- Display (hero / page titles) ----------------------------------------

  static const display = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 30,
    color: AppColors.ink900,
    height: 1.28,
    letterSpacing: 0.2,
  );

  static const displayLarge = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 44,
    color: AppColors.ink900,
    height: 1.15,
    letterSpacing: 0.5,
  );

  // ---- Body (paragraphs, helper copy) --------------------------------------

  static const body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 17,
    color: AppColors.ink100,
    height: 1.6,
    letterSpacing: 0.15,
  );

  static const bodyBold = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 17,
    color: AppColors.ink100,
    height: 1.6,
    letterSpacing: 0.15,
    fontWeight: FontWeight.w700,
  );

  // ---- Numerals (math content) ---------------------------------------------

  static const numeral = TextStyle(
    fontFamily: AppFonts.numeral,
    fontSize: 18,
    color: AppColors.ink100,
    height: 1.35,
  );

  static const numeralLarge = TextStyle(
    fontFamily: AppFonts.numeral,
    fontSize: 28,
    color: AppColors.ink100,
    height: 1.25,
  );

  // ---- Script (hand-written annotations — used sparingly) ------------------

  static const script = TextStyle(
    fontFamily: AppFonts.script,
    fontSize: 18,
    color: AppColors.fog,
    height: 1.4,
  );

  // ---- Button (display font, uppercased) ----------------------------------

  static const button = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 16,
    color: AppColors.ink900,
    letterSpacing: 1.5,
    height: 1.2,
  );

  // ---- Editorial typography (new theme) -----------------------------------

  /// Huge section number — "01" / "02" / "03". Treated as a graphic element
  /// rather than read text. Coral on canvas.
  static const sectionNumber = TextStyle(
    fontFamily: AppFonts.numeral,
    fontSize: 64,
    color: AppColors.coral,
    height: 0.95,
    letterSpacing: -1.5,
    fontWeight: FontWeight.w700,
  );

  /// Same shape, smaller — for inline numbered list items.
  static const sectionNumberSmall = TextStyle(
    fontFamily: AppFonts.numeral,
    fontSize: 22,
    color: AppColors.coral,
    height: 1.0,
    fontWeight: FontWeight.w700,
  );

  /// Uppercased mono label — section header copy ("LEVELS", "PRE-TEST",
  /// "FOR TEACHERS"). Reads like a magazine kicker.
  static const monoLabel = TextStyle(
    fontFamily: AppFonts.numeral,
    fontSize: 12,
    color: AppColors.textOnCanvasDim,
    height: 1.2,
    letterSpacing: 2.5,
    fontWeight: FontWeight.w700,
  );

  /// Bigger mono label — used for level names on tiles ("COUNTING HALL").
  static const monoLabelLarge = TextStyle(
    fontFamily: AppFonts.numeral,
    fontSize: 18,
    color: AppColors.textOnCanvas,
    height: 1.1,
    letterSpacing: 1.5,
    fontWeight: FontWeight.w700,
  );

  /// Big bold serif headline — "NUMETRAIL", "PICK A LEVEL". Replaces the
  /// historical IM Fell English usages with a confident Crimson Pro Bold.
  static const headline = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 40,
    color: AppColors.textOnCanvas,
    height: 1.05,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w900,
  );

  /// Smaller headline for in-screen sections / overlays.
  static const headlineSmall = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 26,
    color: AppColors.textOnCanvas,
    height: 1.15,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w900,
  );

  /// Solid solid-button label — uppercase mono on coral.
  static const buttonMono = TextStyle(
    fontFamily: AppFonts.numeral,
    fontSize: 14,
    color: AppColors.textOnPaper,
    height: 1.2,
    letterSpacing: 1.5,
    fontWeight: FontWeight.w700,
  );

  /// Big hand-drawn cartoon title — IM Fell English at 38pt. Pair with
  /// [OutlinedText] so the stroked outline reads against the busy backdrop.
  static const cartoonTitle = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 38,
    color: AppColors.textOnCanvas,
    letterSpacing: 0.3,
    height: 1.1,
    fontWeight: FontWeight.w700,
  );

  // ---- On-leather variants -------------------------------------------------
  // The same metrics with cream colors, for text that sits directly on the
  // dark leather screen background. Card-internal text keeps the ink
  // versions above.

  static final TextStyle displayOnLeather =
      display.copyWith(color: AppColors.cream50);

  static final TextStyle displayLargeOnLeather =
      displayLarge.copyWith(color: AppColors.cream50);

  static final TextStyle bodyOnLeather =
      body.copyWith(color: AppColors.cream100);

  static final TextStyle bodyBoldOnLeather =
      bodyBold.copyWith(color: AppColors.cream100);

  static final TextStyle numeralOnLeather =
      numeral.copyWith(color: AppColors.cream100);

  static final TextStyle numeralLargeOnLeather =
      numeralLarge.copyWith(color: AppColors.cream50);

  static final TextStyle scriptOnLeather =
      script.copyWith(color: AppColors.cream200);
}
