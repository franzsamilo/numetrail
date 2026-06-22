# Numetrail — Essence Brief

**Date:** 2026-06-18 (post-overhaul revision, grounded in the `assets/img-context/` references)
**Status:** Adopted — drives the design system.

## The one sentence

For Grade-7 students in Antique who shut down at the sight of basic arithmetic — a top-down adventure maze that feels like a storybook quest, where every correct answer pushes a small hero one step further along a winding forest path.

## Audience emotional state

- **Arrives feeling:** anxious about being wrong, ashamed of past low ERUNT scores, expecting another "worksheet on a phone."
- **Leaves feeling:** capable, like they made a *journey* (not took a test), surprised they had fun.
- **Trust required:** medium-high. The product must feel kind enough that a low-literate student keeps tapping. Parents/teachers must believe it's serious learning, not a noisy toy.

## Vibe axes (1 = first label, 10 = second label)

- **Warm ←→ Cold:** **2** (hand-knit, friendly, unmistakably warm)
- **Playful ←→ Serious:** **3** (Saturday-morning, but a quest, not a sugar rush)
- **Dense ←→ Airy:** **5** (a maze is dense by nature; surrounding chrome is calm)
- **Indie ←→ Institutional:** **3** (storybook, hand-illustrated, not Department-of-Education flat)
- **Analog ←→ Futuristic:** **2** (storybook paint and ink, not screens-in-screens)
- **Loud ←→ Quiet:** **5** (cheerful but not Vegas — Pokémon-trail not arcade-flash)

## Five keywords

**Adventurous, storybook, chunky, warm-earthy, kind.**

(Specifically NOT: "cute" — the references avoid kawaii; the warrior is heroic, the maze is a journey. NOT "polished" — it should feel hand-painted, not vector-perfect. NOT "Material" — the chrome must be unmistakably illustrated.)

## What this is NOT

- Not Material 3 with a brown palette. Not a stripped-down editorial template.
- Not kawaii — no big-head, big-eyed mascots. The references show a chunky **warrior**, not a fox cub.
- Not a sky-with-clouds side-scroller background. The references show **top-down outdoor maps** — paths through a forest meadow.
- Not abstract geometric corridors. The maze IS a path through grass/trees, drawn as that.
- Not a research console. The HUD must look like part of the world, not a dashboard.
- Not Western/Cartographer's-Codex sepia. Grass-green and warm browns dominate.

## Aesthetic precedents

- **Closest match (drawn from the three attached references):**
  - Image 1 — the **chunky cartoon warrior** with bold black outlines, beard, hammer, dark-olive vest. Bold cartoon, heroic, slightly comic-book.
  - Image 2 — square **top-down forest maze**: tan winding paths cut through a stylized green wood with mushrooms, flowers, and small landmarks.
  - Image 3 — a **horizontal meadow map**: brown paths around ponds and apple trees with a kid-explorer mascot at the start, signposts dotted along the route.
- **Wrong direction:** Duolingo (too vector-clean, too brand-loud), ABCmouse (clinical-cartoon edtech), generic Material edu apps (flat, identity-less).
- **Off-screen reference:** a children's adventure picture book and an old-school RPG world map (think early Zelda overworld, but painted in warm picture-book style).

## Constraints

- **Platform:** Android-first (Android 8+), iOS 13+ when possible. **Offline.** Single APK ≤ 25 MB per ABI.
- **Density:** Action-heavy (one tap, one decision at a time). Surrounding chrome is sparse — the maze itself is the dense moment.
- **Accessibility floor:** WCAG AA. Tap targets ≥ 48 dp. Numerals always in mono font for legibility. Reduce-motion respected. Non-literate students must still progress via visuals + audio.
- **Brand guardrails:**
  - Numi is the existing mascot name — the character can be reimagined but the name stays.
  - All assets bundled (no Google Fonts at runtime, no CDN illustrations).
  - Material widgets remain off-limits per CLAUDE.md §3.6.

## Implications for the design system

The brief points at a **Playful-Pop / Storybook-Adventure** spine, not Warm Editorial Scrapbook (too "magazine"), Cold Precision Grotesk (too "Linear"), or Kinetic Maximalist (too "Awwwards"). None of the three built archetypes in the catalog fits — so the next step (Step 2) is to synthesize the archetype from the brief and the references, using the `archetype-synthesizer` skill.

The Numi-as-fox-cub direction from the prior pass was **right in spirit (cartoon) but wrong in form** — the references want a chunky **explorer / warrior kid** with bold outlines, not a smol kawaii animal. The `CartoonBackdrop` I built is **wrong in viewpoint** — references are **top-down forest meadow**, not a sky-with-hills side-scroller backdrop. Both will be revised in Step 3.
