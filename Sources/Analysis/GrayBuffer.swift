import CoreGraphics
import Foundation

/// A downscaled grayscale representation of a CGImage with CPU pixel access,
/// used by CenteringAnalyzer for gradient projections. Values normalized 0...1.
struct GrayBuffer {
    let width: Int
    let height: Int
    private let pixels: [Double]   // row-major, width*height, 0...1

    init?(_ image: CGImage, targetWidth: Int) {
        let scale = Double(targetWidth) / Double(image.width)
        let w = max(1, targetWidth)
        let h = max(1, Int((Double(image.height) * scale).rounded()))

        var rgba = [UInt8](repeating: 0, count: w * h * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &rgba, width: w, height: h, bitsPerComponent: 8,
            bytesPerRow: w * 4, space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        ctx.interpolationQuality = .medium
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))

        var gray = [Double](repeating: 0, count: w * h)
        for i in 0..<(w * h) {
            let r = Double(rgba[i * 4 + 0])
            let g = Double(rgba[i * 4 + 1])
            let b = Double(rgba[i * 4 + 2])
            gray[i] = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
        }

        self.width = w
        self.height = h
        self.pixels = gray
    }

    @inline(__always) private func at(_ x: Int, _ y: Int) -> Double {
        pixels[y * width + x]
    }

    /// Read-only pixel access, 0...1 grayscale.
    @inline(__always) subscript(_ x: Int, _ y: Int) -> Double { at(x, y) }

    /// Mean |horizontal gradient| per column → ridges mark vertical border edges.
    func columnGradientProfile() -> [Double] {
        var profile = [Double](repeating: 0, count: width)
        for x in 1..<(width - 1) {
            var sum = 0.0
            for y in 0..<height {
                sum += abs(at(x + 1, y) - at(x - 1, y))
            }
            profile[x] = sum / Double(height)
        }
        return smooth(profile)
    }

    /// Mean |vertical gradient| per row → ridges mark horizontal border edges.
    func rowGradientProfile() -> [Double] {
        var profile = [Double](repeating: 0, count: height)
        for y in 1..<(height - 1) {
            var sum = 0.0
            for x in 0..<width {
                sum += abs(at(x, y + 1) - at(x, y - 1))
            }
            profile[y] = sum / Double(width)
        }
        return smooth(profile)
    }

    /// Variance of brightness around the outer ring — low for uniform borders.
    func perimeterVariance() -> Double {
        let ring = max(1, Int(Double(width) * 0.04))
        var values: [Double] = []
        for y in 0..<height {
            for x in 0..<width {
                let onRing = x < ring || x >= width - ring || y < ring || y >= height - ring
                if onRing { values.append(at(x, y)) }
            }
        }
        guard !values.isEmpty else { return 1 }
        let mean = values.reduce(0, +) / Double(values.count)
        let v = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)
        return v
    }

    private func smooth(_ a: [Double], window: Int = 3) -> [Double] {
        guard a.count > window else { return a }
        var out = a
        let half = window / 2
        for i in half..<(a.count - half) {
            var s = 0.0
            for k in -half...half { s += a[i + k] }
            out[i] = s / Double(window)
        }
        return out
    }
}
