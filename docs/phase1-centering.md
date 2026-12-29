# Phase 1 — Capture + Centering (design)

Goal: a working, accurate **centering** estimate from a guided photo, on-device.
This is the only pillar with hard numeric tolerances (see [STANDARDS.md](../STANDARDS.md) §1),
so it ships standalone *and* every capture quietly seeds the ML dataset for later pillars.

## Pipeline

```
AVFoundation capture (guided, locked exposure/focus)
  → Quality gate        (blur, glare, fill, perspective)   ── reject & re-prompt
  → Card-quad detection (Vision rectangle)                 ── outer card edge
  → Rectify             (perspective correct → 5:7 canonical)
  → Inner-frame detect  (border vs art boundary)
  → Border measurement  (L,R,T,B widths in px)
  → Ratios → grade      (per STANDARDS table)
  → Result + overlay    (+ persist image for dataset)
```

## 1. Capture

- Custom `AVCaptureSession` (photo preset), `AVCapturePhotoOutput`.
- **Lock** continuous exposure/focus once the card is framed to reduce glare/blur variance.
- On-screen **card-shaped guide** (5:7 portrait) the user aligns to. This both improves
  capture quality and pre-normalizes scale for detection.
- Capture front and back as separate steps (centering needs both for the final grade).

## 2. Quality gate (reject bad shots before analysis)

| Check | Metric | Reject when |
|---|---|---|
| Blur | variance of Laplacian over a downscaled grayscale crop | variance < threshold (too soft) |
| Glare | fraction of near-white, low-detail blown-highlight pixels | fraction > threshold |
| Fill | card-quad area / frame area | < ~18% (the on-screen guide itself spans only ~27% of the photo) |
| Perspective | max corner-angle deviation from 90° / side-length skew | too skewed (not top-down) |

Thresholds start as constants in `QualityGate` and get tuned against real captures.

## 3. Card-quad detection

- `VNDetectRectanglesRequest`:
  - `minimumAspectRatio` / `maximumAspectRatio` bracketing the card's 5:7 (≈0.71),
    with slack for perspective.
  - `minimumSize` ~0.4, `quadratureTolerance` modest, `maximumObservations` low.
- Pick the highest-confidence observation whose aspect ratio is card-like.
- Output: four normalized corner points (the **outer card edge**).

## 4. Rectification

- `CIFilter.perspectiveCorrection()` with the four detected corners → top-down image.
- Normalize to a fixed canonical size preserving **5:7** (e.g. 750×1050).
- After this step the *outer card edge == image edge*, which makes border measurement
  a matter of locating the **inner frame** only.

## 5. Inner-frame detection (the crux)

PSA centering measures the **printed border/frame** position relative to the card edge,
not the art. We must find the inner rectangle = where the border meets the design.

**Two card classes:**

- **Bordered** (classic yellow-border Pokémon, most vintage WOTC): clear uniform border.
  - Primary method: **gradient projection.** On the rectified grayscale image, compute a
    column-wise gradient profile (sum of |∂I/∂x| per column) and a row-wise profile.
    Scanning inward from each edge, the first strong, sustained gradient ridge marks the
    border→art boundary. The four ridges define the inner frame box.
  - Secondary cue: **border color uniformity.** Sample the perimeter; if a dominant
    near-uniform hue exists (e.g. yellow), segment it to confirm/refine the inner box.
- **Borderless / full-art**: centering is defined by factory **cut** vs printed design —
  no measurable frame. **MVP: detect and decline** ("centering estimate unavailable for
  full-art cards") rather than report a wrong number.

Detection returns: inner-frame rect in canonical pixels, plus a `confidence` and a
`cardClass` (`bordered` / `borderless` / `uncertain`).

## 6. Border measurement → ratios → grade

Given outer edge (image bounds W×H) and inner frame rect `(x, y, w, h)`:

```
L = x                 R = W - (x + w)        // left / right border widths
T = y                 B = H - (y + h)        // top / bottom border widths

horizontalSplit = round( max(L,R) / (L+R) * 100 )   // e.g. 55  → 55/45
verticalSplit   = round( max(T,B) / (T+B) * 100 )

centeringSplit  = worse of (horizontalSplit, verticalSplit)   // graders use the worse axis
```

- **Grade:** highest grade whose tolerance ≥ measured split (front uses front column,
  back uses back column in STANDARDS §1). Final centering grade = min(frontGrade, backGrade).
- Half-point hook: if a card clears grade *N* and its centering comfortably beats *N*'s
  tolerance (approaching *N+1*), flag as an *N.5* candidate (STANDARDS §5).

## 7. Result + dataset seed

- Show overall centering grade, the front/back splits, and an **overlay** drawing the
  detected outer edge + inner frame + the four border measurements (trust through
  transparency — the user can see *why*).
- Persist the rectified image + detected rects + measured splits (Phase 2 storage).
  When the user later tags a known PSA grade, this becomes labeled ground truth.

## Data structures (Swift sketch)

```swift
enum CardClass { case bordered, borderless, uncertain }

struct CenteringMeasurement {
    let split: Int          // e.g. 55 (=> 55/45), worse axis
    let horizontal: Int
    let vertical: Int
    let innerFrame: CGRect   // canonical px
    let confidence: Double
    let cardClass: CardClass
}

struct CenteringResult {
    let front: CenteringMeasurement
    let back: CenteringMeasurement?
    let grade: Double?       // nil if borderless/uncertain
    let isHalfPointCandidate: Bool
}
```

## Acceptance criteria for Phase 1

- On a clearly bordered card photographed under decent light, the reported front split is
  within ~±3 points of a manual ruler measurement.
- Borderless cards are detected and declined, not mis-graded.
- The quality gate rejects obviously blurry/glare-heavy shots.
- Every accepted capture is persisted with its rectified image + measurements.

## Known limitations (carry into later phases)

- Off-center *and* skewed perspective can bias measurement → rely on the perspective gate.
- Non-uniform borders (full-bleed holos, art borders) reduce inner-frame confidence.
- Inner-frame gradient projection needs per-card-type tuning; expect iteration on real data.
