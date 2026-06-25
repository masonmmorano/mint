import Foundation
import SwiftData

/// Persisted record of one scan. Images live on disk under the scan's folder
/// (see ScanStore); this model holds the metadata + any ground-truth labels.
@Model
final class ScanRecord {
    @Attribute(.unique) var id: UUID
    var capturedAt: Date

    // Card / centering analysis (filled automatically at scan time).
    var cardClassRaw: String
    var frontSplit: Int
    var backSplit: Int          // -1 when no back captured
    var centeringGrade: Double  // -1 when not measurable
    var isHalfPointCandidate: Bool

    var hasBack: Bool

    // Ground-truth labels (filled in by the user via the labeling UI).
    var labelSourceRaw: String?     // "psa_cert" | "self" | "listing"
    var certNumber: String?
    var labelOverall: Int?          // 1...10 (use 15 for 1.5 if you like, or keep doubles separately)
    var labelCorners: Int?
    var labelEdges: Int?
    var labelSurface: Int?
    var labelCentering: Int?

    init(
        id: UUID,
        capturedAt: Date = .now,
        cardClass: CardClass,
        frontSplit: Int,
        backSplit: Int?,
        centeringGrade: Double?,
        isHalfPointCandidate: Bool,
        hasBack: Bool
    ) {
        self.id = id
        self.capturedAt = capturedAt
        self.cardClassRaw = String(describing: cardClass)
        self.frontSplit = frontSplit
        self.backSplit = backSplit ?? -1
        self.centeringGrade = centeringGrade ?? -1
        self.isHalfPointCandidate = isHalfPointCandidate
        self.hasBack = hasBack
    }

    var isLabeled: Bool { labelOverall != nil }

    var centeringGradeText: String {
        guard centeringGrade >= 0 else { return "N/A" }
        return centeringGrade.rounded() == centeringGrade
            ? "\(Int(centeringGrade))"
            : String(format: "%.1f", centeringGrade)
    }
}
