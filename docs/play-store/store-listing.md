# Play Console — Store listing

Where to enter: **Play Console → Main store listing**. Copy/paste the text
below. The graphics you must supply yourself are listed at the bottom.

## App name (max 30 chars)

**Numetrail: Math Adventure** _(25 chars — recommended)_
or simply **Numetrail** _(9 chars)_

## Short description (max 80 chars)

```
A hand-drawn math adventure: escape mazes and run trails by mastering arithmetic.
```
_(79 chars)_

## Full description (max 4000 chars)

```
Numetrail — math, mapped.

Numetrail turns numeracy practice into an adventure. Young explorers escape
hand-drawn map-mazes by mastering arithmetic at every junction — get the math
right and the path inks itself in, and the journey continues.

Two ways to play:
• The Maze — choose your route through a parchment world and solve to unlock
  each path.
• Trail Run — a fast count-up fluency sprint for quick, confident calculation.

Built around the four operations — addition, subtraction, multiplication, and
division — across skill groups and three difficulty rungs, so every learner
finds the right level of challenge.

What's inside:
• A warm, hand-drawn "explorer's journal" art style — no flashy ads, no clutter.
• A short guided lesson before each topic.
• A personal Journal that tracks progress, collected glyphs, and scores.
• Exportable progress data (CSV) for teachers and researchers.
• Runs well on modest Android phones.

Numetrail began as a science research project at Antique National School,
designed to measure how game-based practice supports numeracy. It shows no
third-party advertising and uses no tracking SDKs.
```

## Category & contact

- **App category:** Games → **Educational**
- **Tags:** education, math, kids learning (pick from Play's suggestions)
- **Email:** _<a real monitored email — required>_
- **Website / Privacy policy URL:** _<the URL where you host PRIVACY_POLICY.md>_

---

## Graphics you must supply

Play **will not let you publish** without these. I can't capture device
screenshots for you, but here's exactly what's needed:

| Asset | Spec | Notes |
|---|---|---|
| **App icon** | 512 × 512 PNG, 32-bit | ✅ **Provided** → `docs/play-store/app-icon-512.png` |
| **Feature graphic** | 1024 × 500 PNG/JPG | ✅ **Provided** → `docs/play-store/feature-graphic.png` |
| **Phone screenshots** | 2–8 images, PNG/JPG, max side ≤ 2× min side, each side 320–3840 px | ✅ **6 provided** → `docs/play-store/screenshots/` (1080×2160, valid 2:1). See note below. |
| **(Optional) 7" & 10" tablet screenshots** | — | Only if you want a tablet listing |
| **(Optional) Promo video** | YouTube URL | Skippable |

### How to capture phone screenshots

**Six draft screenshots are already provided** in `docs/play-store/screenshots/`
(`01-home`, `02-pretest`, `03-pick-group`, `04-levels`, `05-progress`,
`06-welcome` — captured on an emulator, cropped to 1080×2160 so they pass Play's
≤2:1 rule). They are upload-ready as-is.

> **Recommended:** retake on a **real phone** during internal testing (Step 5).
> The ambient sky animation only runs on a real device, so the decorative clouds
> drift clear of the screen titles — in the headless-emulator captures the clouds
> sit frozen over a few titles. The maze/Trail-Run *gameplay* screens also need a
> real device, because the lesson video (which gates them) won't load on the
> emulator. Good additions: the Maze mid-play, a maze problem popup, and Trail Run.

To capture your own, run the app and grab the best screens (Home, the Maze
mid-play, a problem panel, Trail Run, the Journal):

```
# with a device/emulator connected:
C:\flutter\bin\flutter run --release
# then on the device take screenshots, OR:
adb exec-out screencap -p > screenshot1.png
```

Aim for: **Home**, **Maze gameplay**, **a math problem**, **Trail Run**, and the
**Journal/progress** screen.
