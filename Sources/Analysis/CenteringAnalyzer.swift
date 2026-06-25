import CoreGraphics
import Foundation

/// Measures centering from a *rectified* card image (outer card edge == image edge).
/// First-pass gradient-projection approach — see docs/phase1-centering.md §5–6.
/// Thresholds are intentionally explicit constants for tuning against real captures.
enum CenteringAnalyzer {

    // Tunables
    private static let analysisWidth = 500          // downscale target for speed
    private static let edgeIgnoreFraction = 0.02    // ignore a sliver at the very edge
    private static let maxBorderFraction = 0.30     // border won't exceed 30% of a side
    private static let minRidgeProminence = 1.6     // ridge must beat local baseline ×this

    /// Analyze one face. `image` must already be perspective-corrected to ~5:7.
    static func measure(_ image: CGImage) -> CenteringMeasurement? {
        guard let gray = GrayBuffer(image, targetWidth: analysisWidth) else { return nil }

        let cardClass = classifyBorder(gray)
        guard cardClass != .borderless else {
            return CenteringMeasurement(split: 0, horizontal: 0, vertical: 0,
                                        innerFrame: .zero, confidence: 0, cardClass: .borderless)
        }

        // Gradient projections.
        let colProfile = gray.columnGradientProfile()
        let rowProfile = gray.rowGradientProfile()

        guard
            let left = innerRidge(colProfile, from: .start, length: gray.width),
            let right = innerRidge(colProfile, from: .end, length: gray.width),
            let top = innerRidge(rowProfile, from: .start, length: gray.height),
            let bottom = innerRidge(rowProfile, from: .end, length: gray.height)
        else { return nil }

        let w = gray.width, h = gray.height
        let L = left, R = w - right, T = top, B = h - bottom
        guard L > 0, R > 0, T > 0, B > 0 else { return nil }

        let horizontal = split(L, R)
        let vertical = split(T, B)
        let worse = max(horizontal, vertical)

        let innerFrame = CGRect(x: left, y: top, width: right - left, height: bottom - top)
        let confidence = ridgeConfidence(colProfile, rowProfile)

        return CenteringMeasurement(
            split: worse, horizontal: horizontal, vertical: vertical,
            innerFrame: innerFrame, confidence: confidence,
            cardClass: cardClass
        )
    }

    /// Combine front + optional back into a graded result.
    static func result(front: CenteringMeasurement, back: CenteringMeasurement?) -> CenteringResult {
        guard front.cardClass != .borderless else {
            return CenteringResult(front: front, back: back, grade: nil, isHalfPointCandidate: false)
        }
        let grade = CenteringTolerances.grade(front: front.split, back: back?.split)
        let half = CenteringTolerances.isHalfPointCandidate(grade: grade, frontSplit: front.split)
        return CenteringResult(front: front, back: back, grade: grade, isHalfPointCandidate: half)
    }

    // MARK: - Inner ridge search

    private enum Direction { case start, end }

    /// Scan inward from one edge of a 1-D profile to the first prominent gradient ridge.
    /// Returns the index (in profile coordinates) of the border→art boundary.
    private static func innerRidge(_ profile: [Double], from dir: Direction, length: Int) -> Int? {
        let n = profile.count
        guard n > 4 else { return nil }
        let ignore = Int(Double(n) * edgeIgnoreFraction)
        let maxBorder = Int(Double(n) * maxBorderFraction)
        let baseline = (profile.reduce(0, +) / Double(n)).clampedAboveZero

        let range: StrideThrough<Int> = dir == .start
            ? stride(from: ignore, through: ignore + maxBorder, by: 1)
            : stride(from: n - 1 - ignore, through: n - 1 - ignore - maxBorder, by: -1)

        for i in range where i >= 0 && i < n {
            if profile[i] >= baseline * minRidgeProminence {
                return Int(Double(i) / Double(n) * Double(length))
            }
        }
        return nil
    }

    private static func ridgeConfidence(_ col: [Double], _ row: [Double]) -> Double {
        let peak = (col.max() ?? 0) + (row.max() ?? 0)
        let mean = (col.reduce(0, +) + row.reduce(0, +)) / Double(col.count + row.count)
        guard mean > 0 else { return 0 }
        return min(1.0, (peak / mean) / 20.0)
    }

    // MARK: - Border classification

    /// Rough bordered-vs-borderless check: bordered cards have a near-uniform,
    /// relatively bright/saturated perimeter ring. Full-art cards do not.
    private static func classifyBorder(_ gray: GrayBuffer) -> CardClass {
        let variance = gray.perimeterVariance()
        if variance < 0.02 { return .bordered }
        if variance > 0.08 { return .borderless }
        return .uncertain
    }

    // MARK: - Helpers

    private static func split(_ a: Int, _ b: Int) -> Int {
        let total = a + b
        guard total > 0 else { return 50 }
        return Int((Double(max(a, b)) / Double(total) * 100).rounded())
    }
}

private extension Double {
    var clampedAboveZero: Double { self <= 0 ? 0.0001 : self }
}
