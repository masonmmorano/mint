# Mint — Pokémon Card Pre-Grading (iOS)

An iPhone app that estimates a Pokémon card's grade using publicly described PSA
standards. **Unofficial** — not affiliated with or endorsed by PSA / Collectors
Universe. Output is an *estimate*, never a guarantee.

## Decisions (locked)

- **Scope:** Full automatic 4-pillar grading (centering, corners, edges, surface)
- **Platform:** Native iOS, Swift + SwiftUI
- **Processing:** 100% on-device (Vision + Core ML)
- **Goal:** Personal / learning project — optimize for learning + a working prototype

## The four pillars (what we're estimating)

| Pillar | Signal | Method | Phase |
|---|---|---|---|
| Centering | Border-ratio front/back | Classic CV (border detection) | 1 |
| Corners | Sharpness / whitening / fray | Core ML on macro crops | 3 |
| Edges | Chipping / whitening | Core ML on edge strips | 3 |
| Surface | Scratches / print lines / dents / gloss | Core ML on full surface | 4 |

### Centering reference thresholds (PSA, approximate, public)
| Grade | Front | Back |
|---|---|---|
| 10 (Gem Mint) | 55/45 or better | 75/25 or better |
| 9 (Mint) | 60/40 | 90/10 |
| 8 (NM-MT) | 65/35 | 90/10 |
| 7 (NM) | 70/30 | 90/10 |

Centering ratio per axis = `min(border) / max(border)` mapped to the X/Y split.

## Architecture (on-device pipeline)

```
Capture (AVFoundation, guided)
  → Quality gate (glare, blur, alignment, full-card-in-frame)
  → Rectify (detect card quad → perspective-correct → normalize to canonical size)
  → Pillar analyzers (run in parallel):
        • Centering  → classic CV (border measurement)
        • Corners    → 4 macro crops → Core ML
        • Edges      → 4 edge strips → Core ML
        • Surface    → full face → Core ML
  → Aggregator (sub-scores → overall 1–10, PSA-style "weakest link" capping)
  → Result view (overall grade, per-pillar breakdown, annotated overlays)
```

### Key Apple frameworks
- **AVFoundation** — custom guided capture (lock exposure/focus, macro on supported devices)
- **Vision** — `VNDetectRectanglesRequest` / contour detection for card-quad + borders
- **Core Image** — perspective correction, glare/blur metrics
- **Core ML + Create ML** — the three ML pillars
- **SwiftUI** — UI; **SwiftData** or files — store captures + labels for the dataset

## Grade aggregation

PSA effectively caps the overall grade by the *weakest* relevant pillar (a card
can't be a 10 with a soft corner). Model this as:

```
overall = floor( weakest_pillar_grade, with small penalties for secondary defects )
```

Start rules-based and transparent; refine weights against real graded cards later.

## The data strategy (the real work for "full auto")

ML pillars need labeled images. Plan to **bootstrap the dataset using the app itself**:

1. **Self-capture loop:** Every scan stores rectified images + crops locally. When you
   own/borrow graded cards (known PSA grade), label them → ground truth.
2. **Public graded listings:** eBay "sold" graded-card photos show the slab label
   (grade) + card — a labeling source. (Respect ToS; for personal/learning use.)
3. **PSA cert lookup:** cert numbers → official grade for cards you photograph.
4. **Augmentation:** rotation, lighting, glare synthesis, crops to multiply scarce data.
5. **Start with binary/coarse models** (e.g. corner: sharp vs. soft) before regressing
   to fine sub-grades — far less data needed to get something working.

> Reality check: expect to need hundreds→thousands of labeled examples *per pillar*
> for decent accuracy. This is why Phase 1–2 ship value with zero ML and quietly
> accumulate training data.

## Roadmap (phased)

**Phase 0 — Scaffold**
- Xcode project, SwiftUI shell, tab nav (Scan / History / Settings), disclaimers.

**Phase 1 — Capture + Centering (first useful app)**
- Guided capture UI with card-frame overlay + quality gate (glare/blur/alignment).
- Card-quad detection → perspective rectification.
- Centering analyzer (front + back) → centering grade vs. table above.
- Result screen with measured ratios + overlay. **Ships a real, accurate feature.**

**Phase 2 — Dataset plumbing**
- Persist every scan's rectified image + pillar crops (corners/edges/surface).
- Manual labeling UI: enter known PSA grade → tag the stored crops as ground truth.
- Export pipeline for Create ML.

**Phase 3 — Corners + Edges ML**
- Train coarse Core ML classifiers on accumulated crops; integrate into pipeline.
- Promote from coarse → graded once data allows.

**Phase 4 — Surface ML**
- Hardest pillar (glare-sensitive). Multi-angle capture to separate glare from defects.

**Phase 5 — Aggregation tuning + polish**
- Calibrate overall-grade mapping against real graded cards; confidence indicators;
  history, comparisons, share/export.

## Risks / open questions
- **Glare** is the dominant practical problem for surface/edges — may need multi-shot.
- **Macro focus** varies by iPhone model — detect capability, guide the user.
- **Accuracy expectations** — frame results as estimates + confidence, never guarantees.
- **Trademark** — neutral branding ("Mint"); explicit "unofficial / not PSA" disclaimer.
```
