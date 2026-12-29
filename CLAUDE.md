# CLAUDE.md — Mint

Project notes for Claude Code. Keep this current as the project evolves.

## What this is

**Mint** — a native iOS app that estimates a **Pokémon card's** grade using publicly
described PSA standards, fully on-device. **Unofficial**, not affiliated with PSA /
Collectors Universe; output is always framed as an *estimate*, never a guarantee.

Scope note: **Pokémon cards only** for now — assume Pokémon layouts/borders when tuning.

## Locked decisions

- Full automatic 4-pillar grading: **centering, corners, edges, surface**.
- Native **iOS**, **Swift + SwiftUI**, deployment target **iOS 17**, iPhone only.
- **100% on-device** (Vision + Core ML). No backend.
- **Personal / learning** project — optimize for learning + a working prototype.

## Key docs

- [PLAN.md](PLAN.md) — roadmap and phased plan.
- [STANDARDS.md](STANDARDS.md) — PSA grade spec (centering table + per-pillar matrices +
  verbatim appendix). The grading source of truth.
- [docs/phase1-centering.md](docs/phase1-centering.md) — centering algorithm design.
- [docs/data-collection.md](docs/data-collection.md) — dataset sourcing + labeling plan.

## Build & run workflow (IMPORTANT — cross-machine)

The repo is authored on **Windows** but built on a **Mac** (Xcode required for iOS).
The Xcode project is **not** committed — it's generated from `project.yml` via **XcodeGen**:

```bash
brew install xcodegen     # once
xcodegen generate         # regenerate after adding/removing source files
open Mint.xcodeproj
```

Then in Xcode: set Signing team (free Apple ID is fine), select your iPhone, Cmd+R.
On-device testing needs **no** App Store / paid account (free tier app expires after
7 days — just re-run from Xcode). Camera + Core ML require a real device, not the Simulator.

Adding a Swift file? Just create it under `Sources/` and re-run `xcodegen generate` — the
project picks up the folder automatically.

## Project structure

```
project.yml              XcodeGen project definition (perms, target, iOS 17)
Sources/
  Assets.xcassets        AccentColor + (empty) AppIcon
  MintApp.swift          @main (+ SwiftData modelContainer)
  Views/                 RootView (+ custom MainTabBar), HomeView, GuideView, MenuView,
                         CaptureView, CenteringResultView,
                         HistoryView, ScanDetailView, LabelEditorView
  Camera/                CameraController (AVFoundation), CameraPreview (+ card guide overlay)
  Vision/                CardDetector (rectangle detect + rectify), QualityGate (blur/glare)
  Analysis/              ScanModel (flow), CenteringAnalyzer, GrayBuffer, GradeModels
  Storage/               ScanRecord (@Model), ScanStore (image files), CropExtractor
docs/                    design + data docs
Datasets/                (gitignored) — note: on-device data lives in the app's
                         Application Support/Datasets, not in the repo
```

## Conventions

- Camera/UI types are `@MainActor`. Heavy CV runs off the main actor where practical.
- CV tunables live as named constants at the top of their type (QualityGate, CenteringAnalyzer)
  for easy calibration against real captures — don't bury magic numbers inline.
- Centering math + tolerances mirror STANDARDS.md §1 exactly (`CenteringTolerances`).
  If STANDARDS changes, update `GradeModels.swift` to match.
- Colors: the app accent is `Assets.xcassets/AccentColor` (evergreen, pale mint in dark);
  camera actions use `Color.mintGreen`. Don't hardcode blue or rely on the system tint.
- All graded output must be presented as an estimate with the disclaimer visible.

## Status / changelog

- **Phase 0 (done):** XcodeGen scaffold + SwiftUI shell. **Floating glass bar**
  (`MainTabBar`; Liquid Glass on iOS 26+, frosted material on 17–25, needs Xcode 26+ for glass): Home · Guide · (raised center camera "scan" bump) · Binder (history,
  9-pocket grid icon) · Menu (hamburger). Scan is a center action presented as a
  full-screen camera cover, not a tab.
- **Phase 1 (code scaffolded, UNVERIFIED on device):** guided capture → quality gate →
  card-quad detection → rectify → centering measurement → result with overlay. The
  CV (gradient-projection inner-frame detection, blur/glare metrics) is a **first pass**
  and needs tuning against real Pokémon card captures on a Mac/iPhone. Nothing here has
  been compiled yet — expect to fix small Swift/Vision issues on first build.
- **Phase 2 (code scaffolded, UNVERIFIED on device):** on-device local storage —
  SwiftData `ScanRecord` + `ScanStore` writing rectified front/back + per-pillar crops to
  `Application Support/Datasets/<scanId>/`. Every completed scan auto-persists. History tab
  lists scans (thumbnail, centering grade, labeled badge, swipe-to-delete); `ScanDetailView`
  shows images + analysis; `LabelEditorView` records the known PSA grade (source, cert #,
  per-pillar) as ground truth. No backend — all on device.
- **Pre-device fixes (synthetic tests only, app still never built):** photo orientation baked
  in; sideways cards rotated; card edges refined after Vision's quad; sub-pixel border ridge;
  fill/tilt quality checks; CV moved off the main actor; borderless back never graded.
  Known gaps: full-art cards can still classify as `uncertain` and get a number; no Create ML
  export yet (Phase 2 leftover); exposure/focus lock not implemented.
- **Next:** verify Phases 1–2 on device → tune centering thresholds → Phase 3 (per-pillar
  Core ML models trained on the accumulated labeled crops, per docs/data-collection.md).

## Open items

- Borderless/full-art centering is intentionally declined (not measurable by border method).
- PSA Public API is the primary label source for ML phases (see data doc) — needs a token.
