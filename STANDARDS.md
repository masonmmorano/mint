# PSA Grading Standards — Reference Spec

> Source of truth for how Mint maps card condition to an estimated grade.
> **Unofficial** — transcribed from publicly described PSA standards for reference,
> not affiliated with or endorsed by PSA / Collectors Universe.
>
> Structure: the four pillars below (Centering, Corners, Edges, Surface) map 1:1 to
> Mint's analyzers. Centering is numeric; the other three are condition matrices used
> to define ML labels. The full verbatim PSA text is preserved in the Appendix.

---

## 1. Centering (numeric — used directly by the CV analyzer)

Ratio per axis = `min(border) / max(border)`, expressed as a split (e.g. 60/40).
**Rule:** a card earns the highest grade whose *front and back* tolerances are **both** met.

| Grade | Label | Front (max off-center) | Back (max off-center) |
|------:|-------|:----------------------:|:---------------------:|
| 10 | Gem Mint | 55/45 | 75/25 |
| 9  | Mint     | 60/40 | 90/10 |
| 8  | NM-MT    | 65/35 | 90/10 |
| 7  | NM       | 70/30 | 90/10 |
| 6  | EX-MT    | 80/20 | 90/10 |
| 5  | EX       | 85/15 | 90/10 |
| 4  | VG-EX    | 85/15 | 90/10 |
| 3  | VG       | 90/10 | 90/10 |
| 2  | Good     | 90/10 | 90/10 |
| 1.5| Fair     | ~90/10 | ~90/10 |
| 1  | Poor     | (not specified — graded on damage/integrity) | — |

> Note: centering is a **ceiling**, not the final grade — a perfectly centered card
> still can't grade 10 if a corner is soft. See §5 Aggregation.

---

## 2. Corners

| Grade | Corner condition |
|------:|------------------|
| 10 | Four perfectly sharp corners |
| 9  | Sharp — no fraying |
| 8  | Slightest fraying at one or two corners |
| 7  | Slight fraying on some corners |
| 6  | Slightly graduated fraying |
| 5  | Very minor rounding becoming evident |
| 4  | Corners may be slightly rounded |
| 3  | Some rounding, not extreme |
| 2  | Accelerated rounding |
| 1.5| Extreme wear, possibly affecting framing of the picture |
| 1  | Extreme wear; a corner may be missing |

---

## 3. Edges

| Grade | Edge condition (incl. border whitening) |
|------:|------------------------------------------|
| 10 | Clean, sharp edges; no whitening |
| 9  | Clean; at most *slightly* off-white borders (one minor flaw only) |
| 8  | Slightly off-white borders permissible |
| 7  | — (no specific edge defect called out) |
| 6  | Very slight notching on edges; some off-whiteness on borders |
| 5  | Minor chipping on edges; some off-whiteness on borders |
| 4  | Borders may be slightly off-white |
| 3  | Noticeable edge wear; borders somewhat yellowed/discolored |
| 2  | Chipping of enamel on obverse; considerable discoloration |
| 1.5| Advanced chipping; borders brown and dirty |
| 1  | Severe edge damage; pieces may be missing |

---

## 4. Surface

Folds in: focus/registration, original gloss, scratches/scuffing, staining,
printing defects, creases, discoloration, warping.

| Grade | Surface condition |
|------:|-------------------|
| 10 | Sharp focus, full original gloss, free of staining of any kind. Allowance for a *slight* printing imperfection only if it doesn't impair overall appeal |
| 9  | Exactly **one** minor flaw allowed: a very slight wax stain on reverse, *or* a minor printing imperfection, *or* slightly off-white borders |
| 8  | Appears Mint 9 at a glance; on close inspection may show a very slight wax stain on reverse and/or a minor printing imperfection |
| 7  | Slight surface wear on close inspection; focus may be slightly out-of-register; minor printing blemish ok; slight wax staining on **back only**; most original gloss retained |
| 6  | Visible surface wear or a printing defect; a very light scratch only on close inspection; focus slightly out-of-register; some loss of gloss; minor wax stain on reverse |
| 5  | Surface wear / printing defects more visible; loss of gloss more apparent; several light scratches on close inspection |
| 4  | Surface wear noticeable but modest; light scuffing or scratches; some gloss retained; a light crease may be visible |
| 3  | Surface wear apparent; light scuffing/scratches; much (not all) gloss lost; slight stain on obverse, more prominent wax staining on reverse; a crease may be visible; printing defects possible |
| 2  | Obvious surface wear; scratching, scuffing, light staining; gloss may be completely absent; several creases; considerable discoloration |
| 1.5| Advanced wear: scuffing, scratching, pitting, chipping, staining; out-of-register; one or more heavy creases. Must be **fully intact** (no missing solid pieces) |
| 1  | Eye appeal nearly gone; may be missing small pieces; major creasing through the layers; extreme discoloration/dirtiness; possible warping or destructive defect |

---

## 5. Overall grade aggregation

- **Weakest-link / ceiling behavior:** centering caps the maximum achievable grade
  (§1), and any single severe pillar drags the overall down. A card is not a 10 if
  any pillar falls below 10.
- **Single-flaw rule at the top:** a 9 permits exactly **one** minor flaw; a 10
  permits effectively none (bar a trivial print imperfection). Encode this as a hard
  gate near the top of the scale.
- **Implementation start:** `overall = min(pillar grades)` with small penalties for
  multiple secondary defects, then calibrate against real graded cards later.

### Half-point grades
Cards showing high-end qualities **within a grade, between PSA 2 and PSA 9**, may earn
a **+0.5** bump. PSA evaluates all attributes but with a **clear focus on centering**.
→ Practically: if a card meets grade *N* on all pillars and its centering comfortably
exceeds grade *N*'s tolerance (approaching *N+1*), it's a candidate for *N.5*.

---

## Appendix — Verbatim PSA text

> Preserved exactly as provided, for traceability against the structured tables above.

**PSA 10 — Gem Mint**
A PSA Gem Mint 10 card is a virtually perfect card. Attributes include four perfectly sharp corners, sharp focus and full original gloss. A PSA Gem Mint 10 card must be free of staining of any kind, but an allowance may be made for a slight printing imperfection, if it doesn't impair the overall appeal of the card. The image must be centered on the card within a tolerance not to exceed approximately 55/45 percent on the front, and 75/25 percent on the reverse.

**PSA 9 — Mint**
A PSA Mint 9 is a superb condition card that exhibits only one of the following minor flaws: a very slight wax stain on reverse, a minor printing imperfection or slightly off white borders. Centering must be approximately 60/40 or better on the front and 90/10 or better on the reverse.

**PSA 8 — NM-MT**
A PSA NM-MT 8 is a super high-end card that appears Mint 9 at first glance, but upon closer inspection, the card can exhibit the following: a very slight wax stain on reverse, slightest fraying at one or two corners, a minor printing imperfection, and/or slightly off-white borders. Centering must be approximately 65/35 or better on the front and 90/10 or better on the reverse.

**PSA 7 — NM**
A PSA NM 7 is a card with just a slight surface wear visible upon close inspection. There may be slight fraying on some corners. Picture focus may be slightly out-of register. A minor printing blemish is acceptable. Slight wax staining is acceptable on the back of the card only. Most of the original gloss is retained. Centering must be approximately 70/30 or better on the front and 90/10 or better on the back.

**PSA 6 — EX-MT**
A PSA 6 card may have visible surface wear or a printing defect which does not detract from its overall appeal. A very light scratch may be detected only upon close inspection. Corners may have slightly graduated fraying. Picture focus may be slightly out-of-register. Card may show some loss of original gloss, may have minor wax stain on reverse, may exhibit very slight notching on edges and may also show some off-whiteness on borders. Centering must be 80/20 or better on the front and 90/10 or better on the reverse.

**PSA 5 — EX**
On PSA 5 cards, very minor rounding of the corners is becoming evident. Surface wear or printing defects are more visible. There may be minor chipping on edges. Loss of original gloss will be more apparent. Focus of picture may be slightly out-of-register. Several light scratches may be visible upon close inspection, but do not detract from the appeal of the card. Card may show some off-whiteness of borders. Centering must be 85/15 or better on the front and 90/10 or better on the back.

**PSA 4 — VG-EX**
A PSA 4 card's corners may be slightly rounded. Surface wear is noticeable but modest. The card may have light scuffing or light scratches. Some original gloss will be retained. Borders may be slightly off-white. A light crease may be visible. Centering must be 85/15 or better on the front and 90/10 or better on the back.

**PSA 3 — VG**
A PSA 3 card reveals some rounding of the corners, though not extreme. Some surface wear will be apparent, along with possible light scuffing or light scratches. Focus may be somewhat off-register and edges may exhibit noticeable wear. Much, but not all, of the card's original gloss will be lost. Borders may be somewhat yellowed and/or discolored. A crease may be visible. Printing defects are possible. Slight stain may show on obverse and wax staining on reverse may be more prominent. Centering must be 90/10 or better on the front and back.

**PSA 2 — Good**
A PSA 2 card's corners show accelerated rounding and surface wear is starting to become obvious. A good card may have scratching, scuffing, light staining, or chipping of enamel on obverse. There may be several creases. Original gloss may be completely absent. Card may show considerable discoloration. Centering must be 90/10 or better on the front and back.

**PSA 1.5 — Fair**
A PSA 1.5 card's corners will show extreme wear, possibly affecting framing of the picture. The surface of the card will show advanced stages of wear, including scuffing, scratching, pitting, chipping and staining. The picture will possibly be quite out-of-register and the borders may have become brown and dirty. The card may have one or more heavy creases. In order to achieve a Fair grade, a card must be fully intact. Even though the card may be heavily worn, it cannot achieve this grade if it is missing solid pieces of the card as a result of a major tear, etc. This would include damage such as the removal of the back layer of the card or an entire corner. The centering must be approximately 90/10 or better on the front and back.

**PSA 1 — Poor**
A PSA 1 will exhibit many of the same qualities of a PSA 1.5 but the defects may have advanced to such a serious stage that the eye appeal of the card has nearly vanished in its entirety. A Poor card may be missing one or two small pieces, exhibit major creasing that nearly breaks through all the layers of cardboard or it may contain extreme discoloration or dirtiness throughout that may make it difficult to identify the issue or content of the card on either the front or back. A card of this nature may also show noticeable warping or another type of destructive defect.

**Half-point grades**
Cards that exhibit high-end qualities within each particular grade, between PSA 2 and PSA 9, may achieve a half-point increase. While PSA graders will evaluate all of the attributes possessed by a card in order to determine if the card may be eligible, there will be a clear focus on centering.
