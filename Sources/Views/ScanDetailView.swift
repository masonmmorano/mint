import SwiftData
import SwiftUI

/// Detail for a stored scan: images, centering analysis, and ground-truth labels.
struct ScanDetailView: View {
    @Bindable var scan: ScanRecord
    @State private var editingLabels = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                images
                centeringCard
                labelCard
            }
            .padding()
        }
        .navigationTitle(scan.capturedAt.formatted(date: .abbreviated, time: .shortened))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $editingLabels) {
            LabelEditorView(scan: scan)
        }
    }

    private var images: some View {
        HStack(spacing: 12) {
            faceImage("front.jpg", label: "Front")
            if scan.hasBack {
                faceImage("back.jpg", label: "Back")
            }
        }
    }

    private func faceImage(_ name: String, label: String) -> some View {
        VStack(spacing: 6) {
            if let ui = ScanStore.loadUIImage(id: scan.id, named: name) {
                Image(uiImage: ui)
                    .resizable()
                    .aspectRatio(5.0 / 7.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8).fill(.gray.opacity(0.2))
                    .aspectRatio(5.0 / 7.0, contentMode: .fit)
            }
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
    }

    private var centeringCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Centering estimate").font(.headline)
            LabeledContent("Grade ceiling", value: scan.centeringGradeText)
            LabeledContent("Front split", value: splitText(scan.frontSplit))
            if scan.backSplit >= 0 {
                LabeledContent("Back split", value: splitText(scan.backSplit))
            }
            if scan.isHalfPointCandidate {
                Text("Half-point candidate")
                    .font(.caption.weight(.semibold)).foregroundStyle(.tint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private var labelCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Ground-truth label").font(.headline)
                Spacer()
                Button(scan.isLabeled ? "Edit" : "Add") { editingLabels = true }
            }
            if scan.isLabeled {
                if let s = scan.labelSourceRaw { LabeledContent("Source", value: s) }
                if let c = scan.certNumber, !c.isEmpty { LabeledContent("Cert #", value: c) }
                gradeRow("Overall", scan.labelOverall)
                gradeRow("Centering", scan.labelCentering)
                gradeRow("Corners", scan.labelCorners)
                gradeRow("Edges", scan.labelEdges)
                gradeRow("Surface", scan.labelSurface)
            } else {
                Text("Not labeled. Add the known PSA grade to make this scan training data.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func gradeRow(_ label: String, _ value: Int?) -> some View {
        if let value { LabeledContent(label, value: "\(value)") }
    }

    private func splitText(_ s: Int) -> String { s > 0 ? "\(s)/\(100 - s)" : "—" }
}
