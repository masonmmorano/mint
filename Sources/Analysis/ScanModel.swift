import CoreGraphics
import SwiftUI

/// Orchestrates the Phase 1 scan flow: capture front → (optionally back) →
/// detect, quality-gate, rectify, measure centering → result.
@MainActor
final class ScanModel: ObservableObject {
    enum Step { case front, back, done }

    @Published var step: Step = .front
    @Published var isProcessing = false
    @Published var statusMessage: String?
    @Published var result: CenteringResult?

    @Published var rectifiedFront: CGImage?
    @Published var rectifiedBack: CGImage?

    /// Stable id for this scan, used as the on-disk dataset folder name.
    private(set) var scanId = UUID()

    private var frontMeasurement: CenteringMeasurement?

    /// Run the full per-face pipeline on a freshly captured image.
    /// Returns true if the face was accepted and we advanced.
    func process(_ captured: CGImage) async -> Bool {
        isProcessing = true
        statusMessage = nil
        defer { isProcessing = false }

        guard let detection = CardDetector.detect(in: captured) else {
            statusMessage = "Couldn't find the card. Fit it inside the guide and try again."
            return false
        }

        let quality = QualityGate.evaluate(detection.rectified)
        guard quality.passed else {
            statusMessage = quality.issues.map(\.rawValue).joined(separator: "\n")
            return false
        }

        guard let measurement = CenteringAnalyzer.measure(detection.rectified) else {
            statusMessage = "Couldn't measure centering. Try better, even lighting."
            return false
        }

        if measurement.cardClass == .borderless {
            statusMessage = "Centering estimate isn't supported for full-art cards yet."
            // Still record the capture for the dataset, but stop the centering flow.
        }

        switch step {
        case .front:
            rectifiedFront = detection.rectified
            frontMeasurement = measurement
            step = .back
            return true
        case .back:
            rectifiedBack = detection.rectified
            if let front = frontMeasurement {
                result = CenteringAnalyzer.result(front: front, back: measurement)
            }
            step = .done
            return true
        case .done:
            return false
        }
    }

    /// Skip the back face and grade on the front only.
    func finishFrontOnly() {
        guard let front = frontMeasurement else { return }
        result = CenteringAnalyzer.result(front: front, back: nil)
        step = .done
    }

    func reset() {
        step = .front
        result = nil
        rectifiedFront = nil
        rectifiedBack = nil
        frontMeasurement = nil
        statusMessage = nil
        scanId = UUID()
    }
}
