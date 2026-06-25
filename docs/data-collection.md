# Data Collection & Labeling Plan

The ML pillars (corners, edges, surface) are only as good as the labeled data behind
them. This is the real bottleneck for "full auto" grading. Scope: **Pokémon cards only**
for now — which helps, since layouts and border styles are consistent enough to tune
against.

## Label source priority

### 1. PSA Public API — primary, perfectly labeled ⭐
PSA exposes a public API: **cert number → official grade + front/back images**.
This is gold — the grade *is* the label, straight from PSA.

- Reference client: [brad-newman/fetch-psa-api](https://github.com/brad-newman/fetch-psa-api)
  — give it a token + a list of cert numbers, it downloads `[cert]-FRONT.jpg` /
  `[cert]-BACK.jpg` and the grade details to CSV.
- Token: requested from PSA ([cert lookup](https://www.psacard.com/cert)). Respect their
  API terms and rate limits — throttle, cache, don't hammer.
- **Caveat:** only cards graded **after Oct 2021** have images in the database.
- Getting cert numbers to query:
  - PSA [population report](https://www.psacard.com/pop) / registry browsing.
  - Cert numbers visible in marketplace listings (the slab label shows the cert #).

### 2. Your own graded cards — highest-fidelity, lowest-volume
Cards you own/borrow with known PSA grades, captured **through Mint's own capture flow**
(Phase 1). These match production exactly (same rectification + crops) → best training
signal per image. The PSA 10s/9s and lower scans you mentioned go here.

### 3. Public marketplace listings — supplementary, handle carefully
eBay "sold" graded-card photos show the grade on the slab label. Useful for volume but:
- **Copyright / ToS:** images are not yours; marketplace ToS restrict scraping. For a
  **personal/learning** project this is lower-risk, but do **not** redistribute images,
  don't republish a dataset, and keep it private. Revisit before any public release.
- Label noise: the slab label must be OCR'd/verified; framing varies wildly.

### 4. Prior art to learn from
[crimsonthinker/psa_pokemon_cards](https://github.com/crimsonthinker/psa_pokemon_cards) —
dual-VGG16 over per-aspect crops, U-Net card extraction, `grades.csv` per card, reported
~0.5-point average error. Good architectural reference for our Phase 3+ models.

## On-device storage schema (Phase 2)

Every accepted scan persists locally so the app accumulates training data as you use it.

```
Datasets/                       (gitignored — never committed)
  <scanId>/
    front.jpg                   rectified canonical 750×1050
    back.jpg
    crops/
      corner_tl.jpg corner_tr.jpg corner_bl.jpg corner_br.jpg
      edge_top.jpg edge_bottom.jpg edge_left.jpg edge_right.jpg
      surface.jpg
    meta.json
```

`meta.json`:
```json
{
  "scanId": "uuid",
  "capturedAt": "2026-06-24T00:00:00Z",
  "cardClass": "bordered",
  "centering": { "frontSplit": 56, "backSplit": 78, "grade": 9.0 },
  "labels": {                     // filled in by the labeling UI when known
    "source": "psa_cert | self | listing",
    "certNumber": "12345678",
    "overall": 9,
    "corners": 9, "edges": 9, "surface": 9, "centering": 9
  }
}
```

Persist with SwiftData (the `meta`) + files (images). History tab reads from here.

## Labeling workflow (Phase 2 UI)

1. After a scan, user can tap **"Add known grade"** → enter PSA cert # or grades manually.
2. If a cert # is entered, optionally fetch the official grade via the PSA API to confirm.
3. Store labels in `meta.json`. Labeled scans become ground truth.
4. **Export**: a script bundles labeled crops + a CSV into Create ML's expected layout.

## Modeling approach (Phase 3+)

- **Per-pillar models** (separate corner / edge / surface models). Centering stays CV.
- Start **coarse → fine**: e.g. corners as `sharp / slight-fray / rounded / heavy` before
  regressing to exact sub-grades. Far less data to get something working.
- **Ordinal**: grades are ranked, not independent classes — use ordinal regression or
  rank-consistent heads. Each pillar degrades along one axis (see STANDARDS tables).
- **Augmentation** to stretch scarce data: rotation/flip, brightness/contrast, synthetic
  glare, JPEG noise, small crops/shifts. Augment *after* rectification so geometry stays
  card-canonical.
- **Crops per pillar** come for free from the rectified canonical image: fixed-position
  corner squares, edge strips (wide enough to include border whitening), full surface.

## Volume targets (rough)

| Stage | Labeled examples / pillar | Expected result |
|---|---|---|
| Proof of life | 100–300 | coarse classifier, demo-quality |
| Usable | 1k–3k | decent per-pillar accuracy |
| Strong | 5k–10k+ | approaching prior-art ~0.5pt error |

PSA-10s are rarer (population skew) — deliberately oversample high grades when querying so
the model sees enough "perfect" examples, not just mid grades.

## Legal / ethical notes

- Mint stays **unofficial** and clearly labeled as an estimate (see SettingsView disclaimer).
- Don't redistribute scraped images or publish a dataset built from marketplace photos.
- Respect PSA API terms and rate limits.
- Reconsider all sourcing if this ever moves from personal/learning toward release.
