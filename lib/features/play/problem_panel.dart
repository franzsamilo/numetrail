import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../core/types/problem.dart';
import '../../core/types/skill_tag.dart';
import '../../design/colors.dart';
import '../../design/motion.dart';
import '../../design/prompt_text.dart';
import '../../design/typography.dart';

/// Bottom panel that shows the current problem.
///
/// When [problem] is null, collapses to a 60dp peek with prompt text
/// inviting the player to tap an exit. Otherwise expands to ~280dp showing
/// the math prompt, optional hint, and an answer input (multi-choice grid
/// or numeric text field).
///
/// The panel is "dumb": it surfaces `onSubmit(String answer)` and lets the
/// parent screen decide what to do (compare, log, animate).
class ProblemPanel extends StatefulWidget {
  const ProblemPanel({
    super.key,
    required this.problem,
    required this.onSubmit,
    this.showMeta = true,
  });

  final Problem? problem;
  final void Function(String answer) onSubmit;

  /// When false, the skill label and difficulty badge are hidden — the
  /// student just sees the prompt and the input. Used by gameplay and test
  /// screens to keep the cognitive load tight for low-numeracy learners.
  final bool showMeta;

  @override
  State<ProblemPanel> createState() => _ProblemPanelState();
}

class _ProblemPanelState extends State<ProblemPanel> {
  final TextEditingController _numericCtrl = TextEditingController();

  @override
  void didUpdateWidget(covariant ProblemPanel old) {
    super.didUpdateWidget(old);
    // Clear numeric field whenever the active problem changes.
    if (old.problem?.id != widget.problem?.id) {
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
    final problem = widget.problem;
    if (problem == null) {
      return _CollapsedPeek();
    }
    return _ExpandedPanel(
      problem: problem,
      numericCtrl: _numericCtrl,
      onSubmit: widget.onSubmit,
      showMeta: widget.showMeta,
    );
  }
}

class _CollapsedPeek extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.parchment100,
        border: Border(
          top: BorderSide(color: AppColors.ink100, width: 1),
        ),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          // Small brass ? token echoing the exit badges above — also pulses
          // so the visual link between hint and tap target is unmistakable.
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                center: Alignment(-0.3, -0.4),
                radius: 0.95,
                colors: <Color>[
                  AppColors.brass400,
                  AppColors.brass500,
                  AppColors.brass600,
                ],
                stops: <double>[0.0, 0.55, 1.0],
              ),
              border: Border.all(color: AppColors.ink900, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              '?',
              style: AppText.display.copyWith(
                fontSize: 18,
                color: AppColors.ink900,
                height: 1,
              ),
            ),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
                begin: 1.0,
                end: 1.12,
                duration: 1000.ms,
                curve: Curves.easeInOutCubic,
              ),
          const SizedBox(width: 10),
          const Text(
            'Tap a question to start',
            style: AppText.body,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ExpandedPanel extends StatelessWidget {
  const _ExpandedPanel({
    required this.problem,
    required this.numericCtrl,
    required this.onSubmit,
    required this.showMeta,
  });

  final Problem problem;
  final TextEditingController numericCtrl;
  final void Function(String answer) onSubmit;
  final bool showMeta;

  @override
  Widget build(BuildContext context) {
    // Cap the panel at 56% of the screen so very long word-problem prompts
    // don't push it off the bottom on small phones — the content scrolls
    // within the panel instead. Lower cap than before so the maze above
    // stays visually dominant; was 62% / minHeight 280.
    final screenHeight = MediaQuery.of(context).size.height;
    final maxPanelHeight = screenHeight * 0.56;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: 220,
        maxHeight: maxPanelHeight,
      ),
      decoration: const BoxDecoration(
        color: AppColors.parchment100,
        border: Border(
          top: BorderSide(color: AppColors.ink100, width: 1),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (showMeta) ...<Widget>[
              // Header row: skill on left, difficulty badge on right.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      _skillLabel(problem.skill),
                      style: AppText.script,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_roman(problem.difficulty)} of III',
                    style: AppText.script,
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            // Prompt — chooses LaTeX vs. plain text by content, so long word
            // problems wrap instead of running off the side of the screen.
            Semantics(
              label: problem.prompt,
              child: PromptText(problem.prompt),
            ),
            if (problem.hint != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                problem.hint!,
                style: AppText.body.copyWith(
                  color: AppColors.ink50,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 14),
            // Input.
            if (problem.type == 'multiple-choice')
              _ChoicesGrid(
                choices: problem.choices ?? const <String>[],
                onSubmit: onSubmit,
              )
            else
              _NumberPad(controller: numericCtrl, onSubmit: onSubmit),
          ],
        ),
      ),
    );
  }
}

class _ChoicesGrid extends StatelessWidget {
  const _ChoicesGrid({required this.choices, required this.onSubmit});

  final List<String> choices;
  final void Function(String answer) onSubmit;

  @override
  Widget build(BuildContext context) {
    // 2-column wrap layout — Flexible-wrapped rows look better at small widths
    // than a fixed Grid with Math.tex, which sometimes overflows.
    final rows = <Widget>[];
    for (var i = 0; i < choices.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: <Widget>[
              Expanded(
                  child: _ChoiceButton(label: choices[i], onSubmit: onSubmit)),
              if (i + 1 < choices.length) ...<Widget>[
                const SizedBox(width: 8),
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
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _pressed
                  ? const <Color>[
                      AppColors.brass600,
                      AppColors.brass500,
                      AppColors.brass400,
                    ]
                  : const <Color>[
                      AppColors.brass400,
                      AppColors.brass500,
                      AppColors.brass600,
                    ],
            ),
            border: Border.all(color: AppColors.ink900, width: 3),
            boxShadow: _pressed
                ? const <BoxShadow>[]
                : const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.warmShadow,
                      offset: Offset(0, 3),
                      blurRadius: 5,
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: Math.tex(
            widget.label,
            textStyle: AppText.numeral.copyWith(
              fontSize: 18,
              color: AppColors.ink900,
            ),
            onErrorFallback: (err) => Text(
              widget.label,
              style: AppText.body.copyWith(color: AppColors.ink900),
            ),
          ),
        ),
      ),
    );
  }
}

/// Big on-screen number pad. Replaces the system soft keyboard for kids.
///
/// - Always visible (no focus/tap-to-open ceremony).
/// - 56-px keys × 3 columns × 4 rows.
/// - Erase (⌫) on the bottom-left, Submit (✓) on the bottom-right.
/// - Mutates the shared [controller] so the parent panel can read the
///   answer for grading.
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

  /// Toggles a leading ASCII minus on the input. Many ERUNT test answers are
  /// negative (−5, −7, −12 …) and the custom pad replaces the system keyboard,
  /// so without this key those questions are unanswerable. Mirrors the in-maze
  /// popup pad so both inputs behave identically.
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
    // parses to null, grades wrong, and in the test would irrevocably consume
    // a research question. Require a parseable number, matching the grader.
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
        // Display: shows current entered number in big numerals.
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, _) {
            final empty = value.text.isEmpty;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.parchment200,
                border: Border(
                  bottom: BorderSide(color: AppColors.ink100, width: 2),
                ),
              ),
              child: Text(
                empty ? '?' : value.text,
                style: AppText.numeralLarge.copyWith(
                  fontSize: 26,
                  color: empty
                      ? AppColors.ink50.withValues(alpha: 0.45)
                      : AppColors.ink900,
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
        const SizedBox(height: 6),
        _KeyRow(<_KeySpec>[
          _KeySpec.digit('4', _tap),
          _KeySpec.digit('5', _tap),
          _KeySpec.digit('6', _tap),
        ]),
        const SizedBox(height: 6),
        _KeyRow(<_KeySpec>[
          _KeySpec.digit('1', _tap),
          _KeySpec.digit('2', _tap),
          _KeySpec.digit('3', _tap),
        ]),
        const SizedBox(height: 6),
        // Bottom row: erase, zero, submit. Submit pulses when the player has
        // typed at least one digit — visual "ready, tap me" cue.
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

/// Submit key with a conditional pulse — pulses only when the controller has
/// at least one character, so the kid sees "ready to send" at a glance.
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
              end: 1.06,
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
          if (i < keys.length - 1) const SizedBox(width: 6),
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
          height: 48,
          decoration: BoxDecoration(
            color: isSubmit
                ? null
                : (_pressed ? AppColors.parchment300 : AppColors.parchment200),
            gradient: isSubmit
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _pressed
                        ? const <Color>[
                            AppColors.brass600,
                            AppColors.brass500,
                            AppColors.brass400,
                          ]
                        : const <Color>[
                            AppColors.brass400,
                            AppColors.brass500,
                            AppColors.brass600,
                          ],
                  )
                : null,
            border: Border.all(color: AppColors.ink900, width: 3),
            boxShadow: _pressed
                ? const <BoxShadow>[]
                : const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.warmShadow,
                      offset: Offset(0, 3),
                      blurRadius: 4,
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: Text(
            spec.label,
            style: AppText.numeralLarge.copyWith(
              fontSize: 22,
              color: AppColors.ink900,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

String _skillLabel(SkillTag s) {
  final parts = s.tag.split('.');
  // 'sets' → 'Sets',  'union' → 'Union'.
  String cap(String w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1);
  return parts.map(cap).join(' · ');
}

String _roman(int n) {
  switch (n) {
    case 1:
      return 'I';
    case 2:
      return 'II';
    case 3:
      return 'III';
    default:
      return n.toString();
  }
}
