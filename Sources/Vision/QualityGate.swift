import CoreGraphics

/// Pre-analysis quality checks (see docs/phase1-centering.md §2).
/// Rejects shots that would produce unreliable measurements.
enum QualityGate {

    // Tunables — calibrate against real captures.
    static let minBlurVariance = 0.0015   // Laplacian variance on 0...1 gray
    static let maxGlareFraction = 0.06    // blown-highlight pixel fraction

    struct Report {
        let blurVariance: Double
        let glareFraction: Double
        var passed: Bool { issues.isEmpty }
        var issues: [Issue]
    }

    enum Issue: String {
        case blurry = "Image looks blurry — hold steady and tap to focus."
        case glare = "Too much glare — tilt the card or move the light source."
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
