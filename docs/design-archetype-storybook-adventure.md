# Storybook Adventure (synthesized)

A one-off archetype for kids' adventure-quest apps where the **journey is the UI**. Sits between Playful Pop (which would be too candy-bright and abstract) and Warm Editorial Scrapbook (which would be too magazine and not heroic enough). Synthesized 2026-06-18 from the Numetrail brief.

## Brief it serves

- Vibe: **Warm 2 · Playful 3 · Airy 5 · Indie 3 · Analog 2 · Quiet 5**
- Trust: medium-high. Kind but credible, not hyped.
- Keywords: **adventurous, storybook, chunky, warm-earthy, kind**.
- NOTs: not kawaii, not Material, not sky-with-clouds backdrop, not abstract geometric corridors, not vector-clean.
- The product features a maze / quest / journey as its central interaction.

If the next brief has these axes and the journey-as-UI shape, reuse this. If it doesn't, don't force it.

## References reverse-engineered

1. **Chunky cartoon warrior** (image 1) — bold 2–3px ink outline, dark olive vest, terracotta beard, beige skin. Stylised muscle silhouette, no anatomical detail. The character reads at small sizes because outline + silhouette do the work.
2. **Square top-down forest maze** (image 2) — tan winding paths on a green meadow, dotted with stylised cartoon trees (round dark-green canopies, brown trunks), mushrooms, flower clumps. The path itself is the gameplay surface.
3. **Horizontal meadow map with kid explorer** (image 3) — brown winding paths, ponds (sky-blue rounded blobs with rim outline), apple trees, wooden signposts. A small kid-character with a backpack stands at the start.

**Shared DNA:**
- Every shape carries a 2–3px dark-ink outline. No alpha-blurred shadows; if anything is "raised," it's by a hard zero-blur offset shadow.
- Warm earthy palette anchored on **grass green** + **path brown** + **cream sky** + **terracotta** + **mushroom red**, with **sky-blue ponds** as the cool counterweight.
- Organic / rounded / slightly irregular shapes. Trees aren't identical. Paths curve. Nothing is on a strict geometric grid.
- Illustration *is* the world, not decoration. The chrome (HUD, buttons) reads like signposts and parchment.
- Heroic character but tiny in frame — the **journey** is the headline, the character is the cursor.

## Typography

Two voices, no more:

| Role | Family category | Anchor (which axis) | Concrete pick |
|---|---|---|---|
| `display` / `headline` — quest titles, room names | **Rounded humanist sans, bold, slight quirk** | Warm 2 + Playful 3 + Indie 3 | **Fredoka** or **Baloo 2** — chunky rounded sans with a hand-drawn-friendly silhouette |
| `body` — instructions, hints, explanations | **Friendly readable sans** | Warm 2 + Trust medium-high | **Nunito** at 16–17 px |
| `numeral` — math content, score, timer | **Rounded mono** | Numeracy product + legibility | **DM Mono** (already bundled) — kept *as numerals only*, not as a kicker |

What we drop vs. the previous editorial pass:
- IM Fell English / Crimson Pro 900 / mono-uppercase kickers — too magazine, too cold for this brief.
- Caveat — too scrapbook-handwritten for a quest.

## Color

Anchored to: **warm + adventurous + medium trust + storybook**. Mono-on-white is wrong; futurist neons are wrong; sepia parchment is wrong. The palette is a **picture-book meadow**.

```text
Background world (maze)
  meadow-green        #8FCB6F   — the grass the maze sits on
  meadow-green-deep   #5FA34C   — far hills / hill outlines

Path (the actual playable corridor)
  path-tan            #E6C998   — winding paths drawn between rooms
  path-tan-deep       #B6975A   — path outline / contour

Card / paper surfaces
  cream               #FFF6E0   — card fill (unchanged from prior pass — still right)
  cream-pressed       #F0E2BD

Hero accents
  ember               #E0612D   — primary CTA (terracotta — warm coral, NOT bright red)
  ember-deep          #B23E1A
  amber               #F0B23A   — sunshine accent (sun, coins, badges)
  amber-deep          #C68720

Pond / info
  pond                #6BB7D6   — sky-blue (water, info chips)
  pond-deep           #2E7A99

Status
  forest              #4F8F3E   — correct / success (matches deep meadow)
  rust                #B22F25   — wrong (used briefly; never for game-over per the kid-friendly mechanic)

Ink / outlines / text
  ink                 #2B1F14   — the dark-brown ink used for every outline + body text
  ink-soft            #5B4730   — body on cream
```

Every outlined shape uses `ink` at 2–3 px. Outlines are **always brown-ink**, never pure black — that's what makes the world feel painted instead of vector.

## Surfaces

Anchored to: **Indie 3 + Playful 3 + Analog 2**.

- **Border radius**: 14–20 px on cards and buttons. Pure rectangles read too clinical; pill-rounded reads too SaaS. Mid-radius keeps the chunky-storybook silhouette.
- **Borders**: every interactive surface carries a 2–3 px `ink` border. No borderless cards.
- **Shadow**: hard, zero-blur, 4–6 px offset in `ink @ 30%`. No blurred ambient shadows. Pressed state snaps the shadow to 0.
- **Card fill**: cream by default; coral/amber when a card is acting as a "loud" CTA.
- **Texture**: a faint paper grain (≤ 8 % alpha) **is allowed** on cards, optional on world. Never on text.
- **Maze world**: top-down `CustomPainter`. The base is `meadow-green` with `meadow-green-deep` scattered tufts. The path is `path-tan` with a 2 px `path-tan-deep` outline. Rooms = small clearings (a wider tan disc). Trees = rounded green canopies with brown trunks, scattered in fixed positions so the world feels designed.

This is the surface system. There is no separate "play backdrop" vs. "lobby backdrop" — every screen sits on a **friendly cream backdrop** with the maze world living **inside** the play screen as the main canvas.

## Motion

Anchored to: **Loud 5 + Analog 2** → moderate motion intensity, organic character. Use `motion-system` at the "lively but not kinetic" level.

Character:
- **Easing**: organic `cubic-bezier(0.2, 0.8, 0.2, 1)`. Mild overshoot OK on character squash, never on chrome.
- **Durations**: 180–320 ms for chrome transitions. 600–900 ms for path-walking (you want the *journey* to be felt).
- **Character**: the hero bobs while idle (3 px, 2400 ms sine), legs swing while walking, squashes on a correct landing, recoils on a wrong push-back. The world itself is **mostly still** — leaves never rustle, sun never animates. Stillness is what lets the hero read.

## Imagery & voice

From the NOTs:

- No Material icons. No flat vector mascots. No kawaii animals. No sepia parchment. No abstract corridors.
- What's left: **picture-book illustrations** — round-canopy trees, mushroom dots, pond blobs, signposts. All rendered in `CustomPainter` so the APK stays under budget.

Voice (from the audience emotional state — arrives anxious, leaves capable):
- Second person, present tense. "You got it." "Try again." "Walk into the forest."
- Short sentences. Never two clauses where one will do.
- Concrete examples in explanations ("count your fingers"; "9 marbles, lose 4, you have 5"). No formal mathematical English.
- One emoji-equivalent per screen max — and the emoji-equivalent is a **drawn glyph**, not a real emoji.

## Dart / Flutter token API

```dart
class AppColors {
  // World
  static const meadow      = Color(0xFF8FCB6F);
  static const meadowDeep  = Color(0xFF5FA34C);
  static const pathTan     = Color(0xFFE6C998);
  static const pathTanDeep = Color(0xFFB6975A);

  // Surfaces
  static const cream        = Color(0xFFFFF6E0);
  static const creamPressed = Color(0xFFF0E2BD);

  // Accents
  static const ember     = Color(0xFFE0612D);
  static const emberDeep = Color(0xFFB23E1A);
  static const amber     = Color(0xFFF0B23A);
  static const amberDeep = Color(0xFFC68720);

  // Cool counterweight
  static const pond     = Color(0xFF6BB7D6);
  static const pondDeep = Color(0xFF2E7A99);

  // Status
  static const forest = Color(0xFF4F8F3E);
  static const rust   = Color(0xFFB22F25);

  // Ink
  static const ink     = Color(0xFF2B1F14);
  static const inkSoft = Color(0xFF5B4730);
}
```

These remap onto the canonical slot names in the existing `lib/design/colors.dart` — the back-compat aliases (`coral`, `saffron`, `wave`, etc.) continue to point at the same canonical slots, so call sites don't change. Specifically:

| Canonical slot | New value | Old (Crayon Quest) value |
|---|---|---|
| `canvas` | `cream` (`#FFF6E0`) | sky `#BFE3FF` |
| `canvasMuted` | `creamPressed` (`#F0E2BD`) | sky-deep `#9CC8E8` |
| `canvasLine` | `ink` (`#2B1F14`) | slate `#4E6A88` |
| `paper` | `cream` (`#FFF6E0`) | warm cream `#FFF6E0` |
| `paperMuted` | `creamPressed` (`#F0E2BD`) | warm cream-mid |
| `coral` | `ember` (`#E0612D`) | coral-red `#FF6B5C` |
| `saffron` | `amber` (`#F0B23A`) | sunshine `#FFD24A` |
| `wave` | `pond` (`#6BB7D6`) | aqua `#3CC4D8` |
| `success` | `forest` (`#4F8F3E`) | grass-bright `#5BC25B` |

## Anti-patterns specific to this aesthetic

- **Reaching for kawaii.** The brief picked a chunky warrior, not a smol creature. Big eyes / small body is the wrong silhouette.
- **Letting the world animate.** If everything moves, nothing reads. Animate the hero; keep the meadow still.
- **Pure black outlines.** Use `ink` (warm dark brown). Pure black flattens the storybook feel.
- **Adding a separate scenic backdrop.** This archetype has **one** world — the meadow. No sky + clouds + hills + sun all at once. Either you're inside the maze (top-down meadow) or you're on a cream paper page; never both.
- **Flat-vector illustration.** Every shape needs the 2–3 px outline. Without it, the world reads as Material-with-color.
- **Multiple voices in type.** Two voices: rounded display sans for headings, friendly humanist sans for body. Mono ONLY for numerals. No serif, no script.

## Composition note

Drives Step 3 of `app-context-to-design-system` for Numetrail. If a second project lands in the same vibe space (kids' quest / adventure / map-based learning), reuse this. If it recurs, graduate into the catalog as **Storybook Adventure** with its own pair of skills.
