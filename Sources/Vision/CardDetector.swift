import CoreImage
import Vision

/// Detects the card quadrilateral and perspective-corrects it to a canonical
/// top-down image (see docs/phase1-centering.md §3–4).
enum CardDetector {

    /// Canonical output size, preserving the 5:7 (2.5"×3.5") card aspect.
    static let canonicalSize = CGSize(width: 750, height: 1050)

    struct Detection {
        let rectified: CGImage
        let quad: VNRectangleObservation   // normalized corners in source space
        let sourceSize: CGSize
    }

    private static let context = CIContext()

    static func detect(in source: CGImage) -> Detection? {
        let request = VNDetectRectanglesRequest()
        request.minimumAspectRatio = 0.55     // 5:7 ≈ 0.71, with perspective slack
        request.maximumAspectRatio = 0.95
        request.minimumSize = 0.4
        request.minimumConfidence = 0.6
        request.maximumObservations = 5
        request.quadratureTolerance = 25

        let handler = VNImageRequestHandler(cgImage: source, options: [:])
        try? handler.perform([request])

        guard let observation = bestObservation(request.results) else { return nil }
        guard let rectified = rectify(source, observation: observation) else { return nil }
        return Detection(rectified: rectified, quad: observation,
                         sourceSize: CGSize(width: source.width, height: source.height))
    }

    private static func bestObservation(_ results: [VNRectangleObservation]?) -> VNRectangleObservation? {
        // Prefer the largest candidate: the printed inner frame is also card-shaped,
        // but we need the outer card edge.
        results?.max { area($0) < area($1) }
    }

    /// Quad area in normalized units, i.e. the fraction of the frame it covers.
    static func area(_ q: VNRectangleObservation) -> CGFloat {
        let p = [q.topLeft, q.topRight, q.bottomRight, q.bottomLeft]
        return abs((0..<4).reduce(0) { sum, i in
            let a = p[i], b = p[(i + 1) % 4]
            return sum + a.x * b.y - b.x * a.y
        }) / 2
    }

    // Edge-refinement tunables. Vision's corners can be ~0.5% off, which is several
    // points of centering split on a thin border.
    private static let refineMargin = 0.03        // context kept outside each detected edge
    private static let refineSearch = 0.015       // search ± this fraction around each edge
    private static let refineSize = CGSize(width: 1500, height: 2100)
    private static let maxEdgeSpread = 4.0        // px median residual; above ⇒ keep Vision's edge

    /// Rectify with a small margin, refine the true card edges, then rectify to canonical.
    private static func rectify(_ source: CGImage, observation: VNRectangleObservation) -> CGImage? {
        let ci = CIImage(cgImage: source)
        let w = ci.extent.width, h = ci.extent.height

        // Vision normalized coords (origin bottom-left) → CIImage pixel coords, pushed
        // outward from the center so the real edges are inside the crop.
        let raw = [observation.topLeft, observation.topRight, observation.bottomLeft, observation.bottomRight]
            .map { CGPoint(x: $0.x * w, y: $0.y * h) }
        let cx = raw.map(\.x).reduce(0, +) / 4, cy = raw.map(\.y).reduce(0, +) / 4
        let grow = 1 / (1 - 2 * refineMargin)
        let padded = raw.map { CGPoint(x: cx + ($0.x - cx) * grow, y: cy + ($0.y - cy) * grow) }

        guard let loose = render(corrected(ci, padded), size: refineSize),
              let gray = GrayBuffer(loose, targetWidth: loose.width) else { return nil }
        return render(corrected(CIImage(cgImage: loose), refinedCorners(gray)), size: canonicalSize)
    }

    /// Perspective-correct `image` to the quad [TL, TR, BL, BR] (bottom-left origin).
    private static func corrected(_ image: CIImage, _ c: [CGPoint]) -> CIImage {
        image.applyingFilter("CIPerspectiveCorrection", parameters: [
            "inputTopLeft": CIVector(cgPoint: c[0]),
            "inputTopRight": CIVector(cgPoint: c[1]),
            "inputBottomLeft": CIVector(cgPoint: c[2]),
            "inputBottomRight": CIVector(cgPoint: c[3]),
        ])
    }

    private static func render(_ image: CIImage, size: CGSize) -> CGImage? {
        // A card lying sideways: rotate it upright rather than squashing it.
        let upright = image.extent.width > image.extent.height ? image.oriented(.right) : image
        let scaled = upright
            .transformed(by: CGAffineTransform(translationX: -upright.extent.minX, y: -upright.extent.minY))
            .transformed(by: CGAffineTransform(scaleX: size.width / upright.extent.width,
                                               y: size.height / upright.extent.height))
        return context.createCGImage(scaled, from: CGRect(origin: .zero, size: size))
    }

    /// Fit a line to each card edge and intersect them. Returns [TL, TR, BL, BR] in
    /// bottom-left-origin pixels of the loose crop.
    private static func refinedCorners(_ gray: GrayBuffer) -> [CGPoint] {
        let w = Double(gray.width), h = Double(gray.height)
        // Vertical edges: x = a + b*y. Horizontal edges: y = a + b*x (top-left origin).
        let left = edgeLine(along: gray.height, near: w * refineMargin, across: gray.width) { gray[$1, $0] }
        let right = edgeLine(along: gray.height, near: w * (1 - refineMargin), across: gray.width) { gray[$1, $0] }
        let top = edgeLine(along: gray.width, near: h * refineMargin, across: gray.height) { gray[$0, $1] }
        let bottom = edgeLine(along: gray.width, near: h * (1 - refineMargin), across: gray.height) { gray[$0, $1] }

        func meet(_ v: (a: Double, b: Double), _ z: (a: Double, b: Double)) -> CGPoint {
            let y = (z.a + z.b * v.a) / (1 - z.b * v.b)
            return CGPoint(x: v.a + v.b * y, y: h - y)
        }
        return [meet(left, top), meet(right, top), meet(left, bottom), meet(right, bottom)]
    }

    /// Strongest brightness step near `near` on many scanlines, joined by a robust
    /// (median-slope) line. Skips the ends, where the card's corners are rounded.
    private static func edgeLine(along: Int, near: Double, across: Int,
                                 at pixel: (_ along: Int, _ across: Int) -> Double) -> (a: Double, b: Double) {
        let reach = Double(across) * refineSearch
        let lo = max(2, Int(near - reach)), hi = min(across - 3, Int(near + reach))
        let points: [(t: Double, e: Double)] = stride(from: 0.12, through: 0.88, by: 0.02).map { f in
            let t = Int(Double(along) * f)
            var best = (step: -1.0, at: near)
            for i in lo...hi {
                let step = abs(pixel(t, i) + pixel(t, i + 1) - pixel(t, i - 1) - pixel(t, i - 2))
                if step > best.step { best = (step, Double(i)) }
            }
            return (Double(t), best.at)
        }
        let half = points.count / 2
        let slope = median((0..<(points.count - half)).map {
            (points[$0 + half].e - points[$0].e) / (points[$0 + half].t - points[$0].t)
        })
        let offset = median(points.map { $0.e - slope * $0.t })
        let spread = median(points.map { abs($0.e - offset - slope * $0.t) })
        return spread <= maxEdgeSpread ? (offset, slope) : (near, 0)
    }

    private static func median(_ v: [Double]) -> Double { v.sorted()[v.count / 2] }
}
