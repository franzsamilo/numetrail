import 'package:flutter/widgets.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../ui/painters/paper_texture.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';
import '../../ui/widgets/compass.dart';
import '../../ui/widgets/glyph_badge.dart';
import '../../ui/widgets/ink_path.dart';
import '../../ui/widgets/wax_seal.dart';

/// Visual lock-in screen. Every primitive from CLAUDE.md §3.5 in one place,
/// rendered on real parchment with real fonts and real ink reveal. If this
/// reads as "explorer's journal," we're approved to build gameplay.
class PrimitivesDemoScreen extends StatelessWidget {
  const PrimitivesDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.leather900,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: PaperTexture()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const <Widget>[
                  _Header(),
                  SizedBox(height: 28),
                  _CardSection(),
                  SizedBox(height: 32),
                  _ButtonSection(),
                  SizedBox(height: 32),
                  _SealSection(),
                  SizedBox(height: 32),
                  _CompassSection(),
                  SizedBox(height: 32),
                  _InkPathSection(),
                  SizedBox(height: 32),
                  _GlyphSection(),
                  SizedBox(height: 32),
                  _PaletteFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sections
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const <Widget>[
            Text(
              'Cartographer’s Codex',
              style: AppText.script,
            ),
            Text(
              'v0.1 — visual lock-in',
              style: AppText.script,
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text('Numetrail', style: AppText.displayLarge),
        const SizedBox(height: 6),
        Container(width: 120, height: 1.4, color: AppColors.ink100),
        const SizedBox(height: 12),
        Text(
          'A field demonstration of every primitive in the codex. '
          'If it reads as a Material demo, the screen is wrong.',
          style: AppText.body.copyWith(color: AppColors.ink50),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.note});
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(
            title,
            style: AppText.display.copyWith(fontSize: 22, height: 1),
          ),
          const SizedBox(width: 10),
          Container(width: 40, height: 1, color: AppColors.ink50),
          const SizedBox(width: 10),
          if (note != null)
            Expanded(
              child: Text(
                note!,
                style: AppText.script,
              ),
            ),
        ],
      ),
    );
  }
}

class _CardSection extends StatelessWidget {
  const _CardSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionTitle('Codex Card',
            note: 'parchment, deckled, off-kilter'),
        CodexCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('On the Sundered Sets', style: AppText.display),
              const SizedBox(height: 8),
              Text(
                'A junction in this maze accepts only those who can name what '
                'two collections share. The path forward will ink itself in '
                'when the answer agrees with the map.',
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              Row(
                children: const <Widget>[
                  Text('Difficulty', style: AppText.script),
                  SizedBox(width: 8),
                  Text('II of V', style: AppText.numeral),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(
              child: CodexCard(
                seed: 31,
                rotation: 0.012,
                background: AppColors.parchment50,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Score',
                        style: AppText.script.copyWith(color: AppColors.ink50)),
                    const SizedBox(height: 4),
                    const Text('1 240', style: AppText.numeralLarge),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: CodexCard(
                seed: 53,
                rotation: -0.014,
                background: AppColors.parchment200,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Streak',
                        style: AppText.script.copyWith(color: AppColors.ink50)),
                    const SizedBox(height: 4),
                    const Text('07', style: AppText.numeralLarge),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ButtonSection extends StatelessWidget {
  const _ButtonSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionTitle('Brass Button', note: 'no radius, hard ink border'),
        Wrap(
          spacing: 16,
          runSpacing: 14,
          children: <Widget>[
            BrassButton(label: 'Open the Codex', onPressed: () {}),
            BrassButton(label: 'Enter', onPressed: () {}, minWidth: 120),
            BrassButton(label: 'Locked', onPressed: null, enabled: false),
          ],
        ),
      ],
    );
  }
}

class _SealSection extends StatelessWidget {
  const _SealSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionTitle('Wax Seal', note: 'lock, marker, achievement'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: const <Widget>[
            _SealItem(
              seal: WaxSeal(size: 72, glyph: '✕', kind: WaxSealKind.locked),
              caption: 'Locked',
            ),
            _SealItem(
              seal: WaxSeal(size: 72, glyph: '▲', kind: WaxSealKind.marker),
              caption: 'Player',
            ),
            _SealItem(
              seal:
                  WaxSeal(size: 72, glyph: '★', kind: WaxSealKind.achievement),
              caption: 'Glyph won',
            ),
          ],
        ),
      ],
    );
  }
}

class _SealItem extends StatelessWidget {
  const _SealItem({required this.seal, required this.caption});
  final Widget seal;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        seal,
        const SizedBox(height: 8),
        Text(caption, style: AppText.script),
      ],
    );
  }
}

class _CompassSection extends StatelessWidget {
  const _CompassSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionTitle(
          'Compass',
          note: 'rank 1 → 5; idle jitter every 8–12s',
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: const <Widget>[
            _CompassItem(rank: 1),
            _CompassItem(rank: 3),
            _CompassItem(rank: 5),
          ],
        ),
      ],
    );
  }
}

class _CompassItem extends StatelessWidget {
  const _CompassItem({required this.rank});
  final int rank;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Compass(rank: rank, diameter: 96),
        const SizedBox(height: 6),
        Text('rank $rank', style: AppText.script),
      ],
    );
  }
}

class _InkPathSection extends StatelessWidget {
  const _InkPathSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionTitle('Ink Path', note: 'tap to redraw'),
        CodexCard(
          padding: const EdgeInsets.all(18),
          background: AppColors.parchment50,
          rotation: 0.004,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'A path is revealed only when the answer agrees.',
                style: AppText.script.copyWith(color: AppColors.ink50),
              ),
              const SizedBox(height: 12),
              Center(
                child: InkPath(
                  size: const Size(300, 86),
                  pathBuilder: (s) {
                    final p = Path();
                    p.moveTo(8, s.height * 0.7);
                    p.cubicTo(
                      s.width * 0.25,
                      s.height * -0.1,
                      s.width * 0.6,
                      s.height * 1.05,
                      s.width - 8,
                      s.height * 0.4,
                    );
                    return p;
                  },
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: InkPath(
                  size: const Size(300, 50),
                  color: AppColors.moss,
                  pathBuilder: (s) {
                    final p = Path();
                    p.moveTo(8, s.height * 0.5);
                    p.quadraticBezierTo(
                      s.width * 0.5,
                      -10,
                      s.width - 8,
                      s.height * 0.5,
                    );
                    return p;
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlyphSection extends StatelessWidget {
  const _GlyphSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionTitle('Glyph Codex', note: '5 topics; 3 collected'),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.spaceBetween,
          children: const <Widget>[
            GlyphBadge(glyph: '⊆', label: 'Sets', collected: true),
            GlyphBadge(glyph: 'ℝ', label: 'Reals', collected: true),
            GlyphBadge(glyph: '×', label: 'Algebra', collected: true),
            GlyphBadge(glyph: '=', label: 'Equations'),
            GlyphBadge(glyph: '⧋', label: 'Measurement'),
          ],
        ),
      ],
    );
  }
}

class _PaletteFooter extends StatelessWidget {
  const _PaletteFooter();

  @override
  Widget build(BuildContext context) {
    final swatches = <_Swatch>[
      const _Swatch('parchment100', AppColors.parchment100),
      const _Swatch('parchment200', AppColors.parchment200),
      const _Swatch('ink100', AppColors.ink100),
      const _Swatch('ink900', AppColors.ink900),
      const _Swatch('brass500', AppColors.brass500),
      const _Swatch('wax', AppColors.wax),
      const _Swatch('moss', AppColors.moss),
      const _Swatch('fog', AppColors.fog),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionTitle('Palette'),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: swatches,
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            'Antique National School · Research artifact, 2026',
            style: AppText.script.copyWith(color: AppColors.ink50),
          ),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isLight = color.computeLuminance() > 0.5;
    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: AppColors.ink100, width: 0.8),
      ),
      alignment: Alignment.bottomLeft,
      padding: const EdgeInsets.all(6),
      child: Text(
        name,
        style: AppText.script.copyWith(
          fontSize: 12,
          color: isLight ? AppColors.ink900 : AppColors.parchment100,
        ),
      ),
    );
  }
}
