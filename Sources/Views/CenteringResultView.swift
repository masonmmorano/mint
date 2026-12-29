import SwiftUI

/// Shows the centering estimate with a transparent breakdown and overlay.
struct CenteringResultView: View {
    let result: CenteringResult
    let front: CGImage?
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                gradeHeader

                if let front {
                    Image(decorative: front, scale: 1)
                        .resizable()
                        .aspectRatio(5.0 / 7.0, contentMode: .fit)
                        .overlay(CenteringOverlay(measurement: result.front))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .frame(maxHeight: 360)
                }

                measurementCard("Front", result.front)
                if let back = result.back {
                    measurementCard("Back", back)
                }

                Text("Estimate only — not an official PSA grade.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button("Done", action: onDone)
                    .buttonStyle(.borderedProminent)
                    .tint(Color.evergreen)
                    .controlSize(.large)
            }
            .padding()
        }
        .navigationTitle("Centering")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()   // scan is finished; leave via Done
    }

    private var gradeHeader: some View {
        VStack(spacing: 4) {
            if let grade = result.grade {
                Text(gradeText(grade))
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                if result.isHalfPointCandidate {
                    Text("Half-point candidate")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tint)
                }
                Text("Centering ceiling")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("N/A").font(.system(size: 44, weight: .bold))
                Text("Centering not measurable for this card")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private func measurementCard(_ label: String, _ m: CenteringMeasurement) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.headline)
            LabeledContent("Horizontal", value: splitText(m.horizontal))
            LabeledContent("Vertical", value: splitText(m.vertical))
            LabeledContent("Worse axis", value: splitText(m.split))
            LabeledContent("Confidence", value: "\(Int(m.confidence * 100))%")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private func gradeText(_ g: Double) -> String {
        g.rounded() == g ? "\(Int(g))" : String(format: "%.1f", g)
    }

    private func splitText(_ s: Int) -> String { s > 0 ? "\(s)/\(100 - s)" : "—" }
}

/// Draws the detected inner frame over the card to show what was measured.
private struct CenteringOverlay: View {
    let measurement: CenteringMeasurement

    var body: some View {
        GeometryReader { geo in
            // innerFrame is in canonical (750×1050) space; map to view size.
            let sx = geo.size.width / CardDetector.canonicalSize.width
            let sy = geo.size.height / CardDetector.canonicalSize.height
            let f = measurement.innerFrame
            Rectangle()
                .stroke(.green, lineWidth: 2)
                .frame(width: f.width * sx, height: f.height * sy)
                .position(x: (f.midX) * sx, y: (f.midY) * sy)
        }
    }
}
