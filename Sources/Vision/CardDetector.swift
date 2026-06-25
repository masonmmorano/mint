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
        return Detection(rectified: rectified, quad: observation)
    }

    private static func bestObservation(_ results: [VNRectangleObservation]?) -> VNRectangleObservation? {
        results?.max { $0.confidence < $1.confidence }
    }

    /// Apply perspective correction using the detected corners, then scale to canonical.
    private static func rectify(_ source: CGImage, observation: VNRectangleObservation) -> CGImage? {
        let ci = CIImage(cgImage: source)
        let w = ci.extent.width, h = ci.extent.height

        // Vision normalized coords (origin bottom-left) → CIImage pixel coords.
        func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * w, y: p.y * h) }

        let corrected = ci.applyingFilter("CIPerspectiveCorrection", parameters: [
            "inputTopLeft": CIVector(cgPoint: point(observation.topLeft)),
            "inputTopRight": CIVector(cgPoint: point(observation.topRight)),
            "inputBottomLeft": CIVector(cgPoint: point(observation.bottomLeft)),
            "inputBottomRight": CIVector(cgPoint: point(observation.bottomRight)),
        ])

        // Scale to canonical size (preserve 5:7).
        let scaleX = canonicalSize.width / corrected.extent.width
        let scaleY = canonicalSize.height / corrected.extent.height
        let scaled = corrected.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

        return context.createCGImage(scaled, from: CGRect(origin: .zero, size: canonicalSize))
    }
}
