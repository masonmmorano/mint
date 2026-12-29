# 🌿 Mint

**On-device PSA-style grade estimation for Pokémon cards — 100% private, no backend, no cloud.**

Point your iPhone at a card. Mint detects the card, checks the shot quality, rectifies the
image, and estimates a grade across the four pillars graders care about — **centering,
corners, edges, and surface** — using publicly described PSA standards, entirely on your device.

> ⚠️ **Unofficial.** Mint is not affiliated with PSA or Collectors Universe. Every result is
> framed as an **estimate**, never a guarantee.

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/platform-iOS%2017+-black?logo=apple">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift&logoColor=white">
  <img alt="On-device" src="https://img.shields.io/badge/ML-Vision%20%2B%20Core%20ML-blue">
  <img alt="Privacy" src="https://img.shields.io/badge/data-100%25%20on--device-brightgreen">
  <img alt="Status" src="https://img.shields.io/badge/status-prototype-yellow">
</p>

---

## Preview

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/images/render-home-empty.png" alt="Home screen with a Scan a card button and zero scans" width="200"><br><sub>Home, first launch</sub></td>
    <td align="center" width="25%"><img src="docs/images/render-home-scan.png" alt="Home screen showing one scan and its centering estimate" width="200"><br><sub>Home, after a scan</sub></td>
    <td align="center" width="25%"><img src="docs/images/render-capture.png" alt="Camera screen with a sample card on a wooden table lined up in the guide" width="200"><br><sub>Scanning a card</sub></td>
    <td align="center" width="25%"><img src="docs/images/render-result.png" alt="Result screen with a centering ceiling of 9 and the measured border splits" width="200"><br><sub>Centering estimate</sub></td>
  </tr>
</table>

<p align="center"><sub>Phases 1–2 are not yet verified on a physical device. Renders based on the app's SwiftUI code, not device screenshots. The glass menu bar effect is simulated. The card is a made-up sample; its measurements come from Mint's analysis code. Grades are unofficial estimates of centering only.</sub></p>

## Why Mint?

Getting a card professionally graded is slow and expensive, and you often don't know if a card
is even *worth* submitting. Mint gives you a fast, free, **on-device** gut-check first — so you
can decide what's worth sending in.

- 🔒 **Private by design** — images never leave your phone. No accounts, no servers, no tracking.
- ⚡ **Instant** — capture → estimate in seconds, all on the Neural Engine.
- 📏 **Standards-based** — centering math + per-pillar tolerances mirror published PSA specs.
- 🃏 **Built for Pokémon** — tuned for Pokémon card layouts and borders.

## How it works

```
 📷  Guided capture          Align the card in the on-screen guide
  │
 ✅  Quality gate            Reject blurry / glare-heavy shots before grading
  │
 🔲  Card detection          Find the card quad and rectify to a flat rectangle
  │
 📐  Centering analysis      Measure inner-frame offsets vs. PSA tolerances
  │
 🎯  Grade estimate          Per-pillar result with an explainable overlay
  │
 💾  Save & label            Stored locally; add the real PSA grade as ground truth
```

Everything runs through Apple's **Vision** framework for detection and **Core ML** for the
per-pillar models — no network calls at any step.

## The four pillars

| Pillar | What it looks at | Status |
| --- | --- | --- |
| 🎯 **Centering** | Border symmetry, measured against PSA's centering table | ✅ Implemented (tuning) |
| 🔺 **Corners** | Sharpness / wear at each corner | 🧪 Planned (Core ML) |
| 📏 **Edges** | Whitening, nicks, and chips along edges | 🧪 Planned (Core ML) |
| ✨ **Surface** | Scratches, print lines, indentations, gloss | 🧪 Planned (Core ML) |

## Roadmap

- [x] **Phase 0** — XcodeGen scaffold + SwiftUI shell with a custom camera-centric tab bar
- [x] **Phase 1** — Guided capture → quality gate → detect → rectify → centering estimate
- [x] **Phase 2** — On-device history & labeling (SwiftData) to build a ground-truth dataset
- [ ] **Phase 3** — Per-pillar Core ML models trained on accumulated labeled crops

See [PLAN.md](PLAN.md) for the full roadmap and [STANDARDS.md](STANDARDS.md) for the grading spec.

## Tech stack

- **Swift + SwiftUI**, iOS 17, iPhone only
- **AVFoundation** camera pipeline with a live card-guide overlay
- **Vision** for card-quad detection & rectification; classic CV for blur/glare gating
- **Core ML** for the per-pillar grade models (Phase 3)
- **SwiftData** for local scan history, crops, and ground-truth labels
- **100% on-device** — there is no backend

## Building

The repo is authored on Windows but built on a Mac (Xcode required for iOS). The Xcode project
is **not** committed — it's generated from [`project.yml`](project.yml) via
[XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen     # once
xcodegen generate         # regenerate after adding/removing source files
open Mint.xcodeproj
```

Then in Xcode: set your Signing team (a free Apple ID works), select your iPhone, and `Cmd+R`.
Camera + Core ML require a **real device** — not the Simulator.

## Project layout

```
project.yml          XcodeGen project definition (perms, target, iOS 17)
Sources/
  Views/             SwiftUI screens + custom camera-centric tab bar
  Camera/            AVFoundation controller + live preview & card guide
  Vision/            Card detection, rectification, quality gating
  Analysis/          Scan flow, centering analyzer, grade models
  Storage/           SwiftData records, image store, crop extraction
docs/                Algorithm design + data-collection notes
```

---

<sub>Personal / learning project. Unofficial — not affiliated with PSA or Collectors Universe.
All output is an estimate.</sub>
