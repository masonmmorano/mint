import CoreGraphics
import Foundation
import Vision

/// Pre-analysis quality checks (see docs/phase1-centering.md §2).
/// Rejects shots that would produce unreliable measurements.
enum QualityGate {

    // Tunables — calibrate against real captures.
    static let minBlurVariance = 0.0015   // Laplacian variance on 0...1 gray
    static let maxGlareFraction = 0.06    // blown-highlight pixel fraction

    // The on-screen guide spans ~27% of the photo (the preview crops the sides), so the
    // ~60% in the design doc would reject correctly aligned cards.
    static let minFillFraction = 0.18
    static let maxCornerDeviation = 8.0   // degrees away from 90 at the worst corner

    struct Report {
        let blurVariance: Double
        let glareFraction: Double
        var passed: Bool { issues.isEmpty }
        var issues: [Issue]
    }

    enum Issue: String {
        case blurry = "Image looks blurry — hold steady and tap to focus."
        case glare = "Too much glare — tilt the card or move the light source."
        case tooFar = "Card is too small — move closer to fill the guide."
        case tilted = "Hold the phone flat, directly above the card."
    }

    /// Evaluate a detection: framing (from the quad) plus image quality.
    static func evaluate(_ detection: CardDetector.Detection) -> Report {
        var report = evaluate(detection.rectified)
        if Double(CardDetector.area(detection.quad)) < minFillFraction { report.issues.append(.tooFar) }
        if cornerDeviation(detection) > maxCornerDeviation { report.issues.append(.tilted) }
        return report
    }

    /// Largest difference from 90° among the quad's corners, in source pixels.
    private static func cornerDeviation(_ d: CardDetector.Detection) -> Double {
        let p = [d.quad.topLeft, d.quad.topRight, d.quad.bottomRight, d.quad.bottomLeft]
            .map { (x: Double($0.x * d.sourceSize.width), y: Double($0.y * d.sourceSize.height)) }
        return (0..<4).map { i in
            let c = p[i], a = p[(i + 3) % 4], b = p[(i + 1) % 4]
            let angle = atan2(a.y - c.y, a.x - c.x) - atan2(b.y - c.y, b.x - c.x)
            let degrees = abs(atan2(sin(angle), cos(angle))) * 180 / .pi
            return abs(degrees - 90)
        }.max() ?? 0
    }

    /// Evaluate a rectified card image.
    static func evaluate(_ image: CGImage) -> Report {
        guard let gray = GrayBuffer(image, targetWidth: 400) else {
            return Report(blurVariance: 0, glareFraction: 1, issues: [.blurry, .glare])
        }
        let blur = laplacianVariance(gray)
        let glare = glareFraction(gray)

        var issues: [Issue] = []
        if blur < minBlurVariance { issues.append(.blurry) }
        if glare > maxGlareFraction { issues.append(.glare) }
        return Report(blurVariance: blur, glareFraction: glare, issues: issues)
    }

    /// Variance of a 4-neighbor Laplacian — low variance ⇒ soft/blurry.
    private static func laplacianVariance(_ gray: GrayBuffer) -> Double {
        var values: [Double] = []
        values.reserveCapacity(gray.width * gray.height)
        for y in 1..<(gray.height - 1) {
            for x in 1..<(gray.width - 1) {
                let lap = gray[x - 1, y] + gray[x + 1, y] + gray[x, y - 1] + gray[x, y + 1]
                    - 4 * gray[x, y]
                values.append(lap)
            }
        }
        guard !values.isEmpty else { return 0 }
        let mean = values.reduce(0, +) / Double(values.count)
        return values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)
    }

    /// Fraction of near-white, low-local-detail pixels (specular blowout).
    private static func glareFraction(_ gray: GrayBuffer) -> Double {
        var blown = 0
        let total = gray.width * gray.height
        for y in 0..<gray.height {
            for x in 0..<gray.width where gray[x, y] > 0.97 {
                blown += 1
            }
        }
        return total > 0 ? Double(blown) / Double(total) : 1
    }
}
