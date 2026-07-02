import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../core/types/problem.dart';
import '../../design/colors.dart';
import '../../design/motion.dart';
import '../../design/prompt_text.dart';
import '../../design/typography.dart';

/// Floating problem card. Sits over the maze with a dimmed backdrop. Opens
/// when the player taps a quiz door, closes when they tap outside / the X,
/// and auto-closes when the parent reports a successful submit.
///
/// "Dumb" widget — surfaces [onSubmit] and [onClose], the parent owns flow
/// (grading, walk animation, game over).
class ProblemPopup extends StatefulWidget {
  const ProblemPopup({
    super.key,
    required this.problem,
    required this.onSubmit,
    required this.onClose,
  });

  final Problem problem;
  final void Function(String answer) onSubmit;
  final VoidCallback onClose;

  @override
  State<ProblemPopup> createState() => _ProblemPopupState();
}

class _ProblemPopupState extends State<ProblemPopup> {
  final TextEditingController _numericCtrl = TextEditingController();

  @override
  void didUpdateWidget(covariant ProblemPopup old) {
    super.didUpdateWidget(old);
    if (old.problem.id != widget.problem.id) {
      _numericCtrl.clear();
    }
  }

  @override
  void dispose() {
    _numericCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxCardHeight = media.size.height * 0.78;
    final maxCardWidth = media.size.width > 520 ? 460.0 : media.size.width - 32;

    return Stack(
      children: <Widget>[
        // Backdrop — dimmed, tap dismisses.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onClose,
            child: Container(
              color: AppColors.canvas.withValues(alpha: 0.62),
            ),
          ),
        ),
        // Centered card.
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxCardWidth,
              maxHeight: maxCardHeight,
            ),
            child: _Card(
              problem: widget.problem,
              numericCtrl: _numericCtrl,
              onSubmit: widget.onSubmit,
              onClose: widget.onClose,
            )
                .animate()
                .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
                .scale(
                  begin: const Offset(0.92, 0.92),
                  end: const Offset(1, 1),
                  duration: 220.ms,
                  curve: Curves.easeOutCubic,
                ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.problem,
    required this.numericCtrl,
    required this.onSubmit,
    required this.onClose,
  });

  final Problem problem;
  final TextEditingController numericCtrl;
  final void Function(String answer) onSubmit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.canvasLine, width: 3),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.canvasLine,
            offset: Offset(6, 8),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: GestureDetector(
          // Eat taps so they don't bubble to the backdrop and close the popup.
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _Header(onClose: onClose),
                const SizedBox(height: 12),
                Semantics(
                  label: problem.prompt,
                  child: PromptText(problem.prompt),
                ),
                if (problem.hint != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    problem.hint!,
                    style: AppText.body.copyWith(
                      color: AppColors.textOnPaperDim,
                      fontStyle: FontStyle.italic,
                      fontSize: 14,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (problem.type == 'multiple-choice')
                  _ChoicesGrid(
                    choices: problem.choices ?? const <String>[],
                    onSubmit: onSubmit,
                  )
                else
                  _NumberPad(
                    controller: numericCtrl,
                    onSubmit: onSubmit,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          'SOLVE TO PASS',
          style: AppText.monoLabel.copyWith(
            color: AppColors.coral,
            letterSpacing: 2.5,
          ),
        ),
        Semantics(
          button: true,
          label: 'Close',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.paperMuted,
                border: Border.all(color: AppColors.canvasLine, width: 1),
              ),
              alignment: Alignment.center,
              child: Text(
                '✕',
                style: AppText.numeral.copyWith(
                  color: AppColors.textOnPaperDim,
                  height: 1.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Multiple-choice input
// ---------------------------------------------------------------------------

class _ChoicesGrid extends StatelessWidget {
  const _ChoicesGrid({required this.choices, required this.onSubmit});

  final List<String> choices;
  final void Function(String answer) onSubmit;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < choices.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: <Widget>[
              Expanded(
                child: _ChoiceButton(label: choices[i], onSubmit: onSubmit),
              ),
              if (i + 1 < choices.length) ...<Widget>[
                const SizedBox(width: 10),
                Expanded(
                  child: _ChoiceButton(
                    label: choices[i + 1],
                    onSubmit: onSubmit,
                  ),
                ),
              ] else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _ChoiceButton extends StatefulWidget {
  const _ChoiceButton({required this.label, required this.onSubmit});

  final String label;
  final void Function(String answer) onSubmit;

  @override
  State<_ChoiceButton> createState() => _ChoiceButtonState();
}

class _ChoiceButtonState extends State<_ChoiceButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = _pressed
        ? AppColors.coralDeep.withValues(alpha: 0.55)
        : AppColors.canvasLine;
    final shadows = _pressed
        ? const <BoxShadow>[]
        : <BoxShadow>[
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.10),
              offset: const Offset(0, 3),
              blurRadius: 8,
            ),
          ];
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _pressed = false);
          widget.onSubmit(widget.label);
        },
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.ease,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          // Lift-on-rest: small drop shadow at idle, removed on press so
          // the choice physically settles into the page when tapped.
          transform: Matrix4.translationValues(0, _pressed ? 1 : 0, 0),
          decoration: BoxDecoration(
            color: _pressed ? AppColors.paperPressed : AppColors.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: shadows,
          ),
          alignment: Alignment.center,
          // Math.tex labels like "\{1, 2, 3, 4, 5\}" can be wider than the
          // narrow choice cell on a 320 dp phone. FittedBox(scaleDown) keeps
          // the requested 19 px font when it fits and shrinks to fit when it
          // doesn't, so no label ever clips the button.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Math.tex(
              widget.label,
              textStyle: AppText.numeral.copyWith(
                fontSize: 19,
                color: AppColors.textOnPaper,
                fontWeight: FontWeight.w600,
              ),
              onErrorFallback: (err) => Text(
                widget.label,
                style: AppText.body.copyWith(color: AppColors.textOnPaper),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Numeric input (custom number pad)
// ---------------------------------------------------------------------------

class _NumberPad extends StatefulWidget {
  const _NumberPad({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final void Function(String answer) onSubmit;

  @override
  State<_NumberPad> createState() => _NumberPadState();
}

class _NumberPadState extends State<_NumberPad> {
  static const int _maxLen = 6;

  void _tap(String digit) {
    final cur = widget.controller.text;
    if (cur.length >= _maxLen) return;
    final next = cur + digit;
    widget.controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    HapticFeedback.selectionClick();
  }

  void _erase() {
    final cur = widget.controller.text;
    if (cur.isEmpty) return;
    final next = cur.substring(0, cur.length - 1);
    widget.controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    HapticFeedback.selectionClick();
  }

  /// Toggles a leading ASCII minus on the input. Many ERUNT problems
  /// have negative answers (e.g. −7) and there's no system keyboard
  /// available since we use a custom pad.
  void _toggleSign() {
    final cur = widget.controller.text;
    final String next;
    if (cur.startsWith('-')) {
      next = cur.substring(1);
    } else {
      if (cur.length >= _maxLen) return;
      next = '-$cur';
    }
    widget.controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    HapticFeedback.selectionClick();
  }

  void _submit() {
    // A lone '-' (sign toggled on an empty field) is not a real answer: it
    // parses to null and would grade wrong. Require a parseable number,
    // matching the grader.
    final text = widget.controller.text;
    if (num.tryParse(text) == null) return;
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, _) {
            final empty = value.text.isEmpty;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.paperMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.canvasLine, width: 1),
              ),
              child: Text(
                empty ? '?' : value.text,
                style: AppText.numeralLarge.copyWith(
                  fontSize: 26,
                  color: empty
                      ? AppColors.textOnPaperDim.withValues(alpha: 0.55)
                      : AppColors.textOnPaper,
                  height: 1.0,
                ),
              ),
            );
          },
        ),
        _KeyRow(<_KeySpec>[
          _KeySpec.digit('7', _tap),
          _KeySpec.digit('8', _tap),
          _KeySpec.digit('9', _tap),
        ]),
        const SizedBox(height: 8),
        _KeyRow(<_KeySpec>[
          _KeySpec.digit('4', _tap),
          _KeySpec.digit('5', _tap),
          _KeySpec.digit('6', _tap),
        ]),
        const SizedBox(height: 8),
        _KeyRow(<_KeySpec>[
          _KeySpec.digit('1', _tap),
          _KeySpec.digit('2', _tap),
          _KeySpec.digit('3', _tap),
        ]),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _Key(
                spec: _KeySpec.action(
                  '⌫',
                  _erase,
                  semanticLabel: 'Erase',
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _Key(
                spec: _KeySpec.action(
                  '−',
                  _toggleSign,
                  semanticLabel: 'Toggle sign',
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(child: _Key(spec: _KeySpec.digit('0', _tap))),
            const SizedBox(width: 6),
            Expanded(
              child: _SubmitKey(
                controller: widget.controller,
                onSubmit: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SubmitKey extends StatelessWidget {
  const _SubmitKey({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasAnswer = num.tryParse(value.text) != null;
        final key = _Key(spec: _KeySpec.submit('✓', onSubmit));
        if (!hasAnswer) return key;
        return key.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
              begin: 1.0,
              end: 1.05,
              duration: 800.ms,
              curve: Curves.easeInOutCubic,
            );
      },
    );
  }
}

class _KeySpec {
  const _KeySpec._({
    required this.label,
    required this.onTap,
    required this.kind,
    this.semanticLabel,
  });
  factory _KeySpec.digit(String d, void Function(String) onDigit) =>
      _KeySpec._(label: d, onTap: () => onDigit(d), kind: _KeyKind.digit);
  factory _KeySpec.action(String l, VoidCallback onTap,
          {required String semanticLabel}) =>
      _KeySpec._(
        label: l,
        onTap: onTap,
        kind: _KeyKind.action,
        semanticLabel: semanticLabel,
      );
  factory _KeySpec.submit(String l, VoidCallback onTap) => _KeySpec._(
        label: l,
        onTap: onTap,
        kind: _KeyKind.submit,
        semanticLabel: 'Submit',
      );

  final String label;
  final VoidCallback onTap;
  final _KeyKind kind;
  final String? semanticLabel;
}

enum _KeyKind { digit, action, submit }

class _KeyRow extends StatelessWidget {
  const _KeyRow(this.keys);
  final List<_KeySpec> keys;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (var i = 0; i < keys.length; i++) ...<Widget>[
          Expanded(child: _Key(spec: keys[i])),
          if (i < keys.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _Key extends StatefulWidget {
  const _Key({required this.spec});
  final _KeySpec spec;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final isSubmit = spec.kind == _KeyKind.submit;
    final isAction = spec.kind == _KeyKind.action;

    Color fill;
    Color border;
    Color labelColor;
    if (isSubmit) {
      fill = _pressed ? AppColors.coralDeep : AppColors.coral;
      border = AppColors.coralDeep;
      labelColor = AppColors.paper;
    } else if (isAction) {
      fill = _pressed ? AppColors.paperPressed : AppColors.paperMuted;
      border = AppColors.canvasLine;
      labelColor = AppColors.textOnPaperDim;
    } else {
      fill = _pressed ? AppColors.paperPressed : AppColors.paper;
      border = _pressed
          ? AppColors.coralDeep.withValues(alpha: 0.55)
          : AppColors.canvasLine;
      labelColor = AppColors.textOnPaper;
    }

    // Subtle drop shadow at rest, removed on press — matches the
    // choice-button "settle into the page" feel. Submit key gets a
    // stronger coral shadow so it visually leads.
    final List<BoxShadow> shadows;
    if (_pressed) {
      shadows = const <BoxShadow>[];
    } else if (isSubmit) {
      shadows = <BoxShadow>[
        BoxShadow(
          color: AppColors.coralDeep.withValues(alpha: 0.30),
          offset: const Offset(0, 4),
          blurRadius: 10,
        ),
      ];
    } else {
      shadows = <BoxShadow>[
        BoxShadow(
          color: AppColors.shadow.withValues(alpha: 0.08),
          offset: const Offset(0, 2),
          blurRadius: 6,
        ),
      ];
    }

    return Semantics(
      button: true,
      label: spec.semanticLabel ?? spec.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          setState(() => _pressed = false);
          spec.onTap();
        },
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.ease,
          height: 52,
          transform: Matrix4.translationValues(0, _pressed ? 1 : 0, 0),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border, width: 1.5),
            boxShadow: shadows,
          ),
          alignment: Alignment.center,
          child: Text(
            spec.label,
            style: AppText.numeralLarge.copyWith(
              fontSize: 22,
              color: labelColor,
              height: 1.0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
