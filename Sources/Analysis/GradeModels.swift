import CoreGraphics

/// Classification of a card's border style, which determines whether centering
/// can be measured (see docs/phase1-centering.md §5).
enum CardClass {
    case bordered      // classic colored border — centering measurable
    case borderless    // full-art / full-bleed — centering not measurable here
    case uncertain
}

/// A single-face centering measurement in canonical pixel space.
struct CenteringMeasurement {
    /// Worse-axis off-center split, e.g. 55 means 55/45.
    let split: Int
    let horizontal: Int
    let vertical: Int
    let innerFrame: CGRect
    let confidence: Double
    let cardClass: CardClass
}

/// Combined front/back centering outcome and resulting grade ceiling.
struct CenteringResult {
    let front: CenteringMeasurement
    let back: CenteringMeasurement?
    let grade: Double?            // nil when borderless/uncertain
    let isHalfPointCandidate: Bool
}

/// PSA centering tolerances, transcribed from STANDARDS.md §1.
/// Each entry: the maximum off-center split allowed on front and back for that grade.
/// A card earns the highest grade whose front AND back splits both pass.
enum CenteringTolerances {
    /// (grade, maxFrontSplit, maxBackSplit). Ordered high → low.
    static let table: [(grade: Double, front: Int, back: Int)] = [
        (10, 55, 75),
        (9,  60, 90),
        (8,  65, 90),
        (7,  70, 90),
        (6,  80, 90),
        (5,  85, 90),
        (4,  85, 90),
        (3,  90, 90),
        (2,  90, 90),
        (1.5, 90, 90),
    ]

    /// Highest grade whose FRONT tolerance admits this split (back handled separately).
    static func frontGrade(forSplit split: Int) -> Double {
        for row in table where split <= row.front {
            return row.grade
        }
        return 1 // below all tolerances
    }

    static func backGrade(forSplit split: Int) -> Double {
        for row in table where split <= row.back {
            return row.grade
        }
        return 1
    }

    /// Final centering grade given measured front (and optional back) splits.
    /// Centering is a *ceiling* on the overall grade — min of the two faces.
    static func grade(front: Int, back: Int?) -> Double {
        let f = frontGrade(forSplit: front)
        guard let back else { return f }
        return min(f, backGrade(forSplit: back))
    }

    /// Half-point candidate when the card clears grade N and its centering split
    /// comfortably beats N's tolerance, approaching N+1 (STANDARDS §5, 2..9 only).
    static func isHalfPointCandidate(grade: Double, frontSplit: Int) -> Bool {
        guard grade >= 2, grade <= 9 else { return false }
        guard let idx = table.firstIndex(where: { $0.grade == grade }),
              idx > 0 else { return false }
        let nextTolerance = table[idx - 1].front   // tolerance for grade N+1
        let margin = table[idx].front - nextTolerance
        guard margin > 0 else { return false }
        // Within the better half of this grade's centering band.
        return frontSplit <= nextTolerance + margin / 2
    }
}
