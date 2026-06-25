import SwiftData
import SwiftUI

/// Enter the known PSA grade for a scan so it becomes ML ground truth.
struct LabelEditorView: View {
    @Bindable var scan: ScanRecord
    @Environment(\.dismiss) private var dismiss

    private let sources = ["self", "psa_cert", "listing"]
    private let gradeOptions = Array(1...10)   // overall PSA grades

    // Local edit state (0 == unset).
    @State private var source: String = "self"
    @State private var cert: String = ""
    @State private var overall = 0
    @State private var centering = 0
    @State private var corners = 0
    @State private var edges = 0
    @State private var surface = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("Source") {
                    Picker("Source", selection: $source) {
                        ForEach(sources, id: \.self) { Text(label(for: $0)).tag($0) }
                    }
                    TextField("PSA cert # (optional)", text: $cert)
                        .keyboardType(.numberPad)
                }

                Section("Grades") {
                    gradePicker("Overall", $overall)
                    gradePicker("Centering", $centering)
                    gradePicker("Corners", $corners)
                    gradePicker("Edges", $edges)
                    gradePicker("Surface", $surface)
                }

                Section {
                    Text("Tip: enter the cert # and look it up via the PSA public API later to auto-fill grades (see docs/data-collection.md).")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add Label")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(overall == 0)
                }
            }
            .onAppear(perform: loadExisting)
        }
    }

    private func gradePicker(_ title: String, _ binding: Binding<Int>) -> some View {
        Picker(title, selection: binding) {
            Text("—").tag(0)
            ForEach(gradeOptions, id: \.self) { Text("\($0)").tag($0) }
        }
    }

    private func label(for source: String) -> String {
        switch source {
        case "psa_cert": return "PSA cert (verified)"
        case "listing": return "Marketplace listing"
        default: return "My card"
        }
    }

    private func loadExisting() {
        source = scan.labelSourceRaw ?? "self"
        cert = scan.certNumber ?? ""
        overall = scan.labelOverall ?? 0
        centering = scan.labelCentering ?? 0
        corners = scan.labelCorners ?? 0
        edges = scan.labelEdges ?? 0
        surface = scan.labelSurface ?? 0
    }

    private func save() {
        scan.labelSourceRaw = source
        scan.certNumber = cert.isEmpty ? nil : cert
        scan.labelOverall = overall == 0 ? nil : overall
        scan.labelCentering = centering == 0 ? nil : centering
        scan.labelCorners = corners == 0 ? nil : corners
        scan.labelEdges = edges == 0 ? nil : edges
        scan.labelSurface = surface == 0 ? nil : surface
        dismiss()
    }
}
