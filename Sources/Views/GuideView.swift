import SwiftUI

/// Reference screen: how PSA grading works, for quick in-app lookup.
/// Centering numbers mirror CenteringTolerances / STANDARDS.md §1.
struct GuideView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("The four pillars") {
                    pillar("Centering", "Border ratios, front & back. The only numeric pillar — measured automatically.", "rectangle.center.inset.filled")
                    pillar("Corners", "Sharpness vs. fraying and rounding.", "square.on.square.dashed")
                    pillar("Edges", "Chipping, whitening, roughness along the borders.", "square.dashed")
                    pillar("Surface", "Scratches, print lines, gloss, staining, creases.", "sparkles")
                }

                Section("Centering tolerances (max off-center)") {
                    HStack {
                        Text("Grade").fontWeight(.semibold)
                        Spacer()
                        Text("Front").fontWeight(.semibold).frame(width: 70, alignment: .trailing)
                        Text("Back").fontWeight(.semibold).frame(width: 70, alignment: .trailing)
                    }
                    .font(.caption)
                    ForEach(CenteringTolerances.table, id: \.grade) { row in
                        HStack {
                            Text(gradeText(row.grade))
                            Spacer()
                            Text(split(row.front)).frame(width: 70, alignment: .trailing).monospacedDigit()
                            Text(split(row.back)).frame(width: 70, alignment: .trailing).monospacedDigit()
                        }
                        .font(.subheadline)
                    }
                }

                Section {
                    Text("Mint is an unofficial tool and is not affiliated with PSA. Grades shown are estimates, not guarantees.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Grading Guide")
        }
    }

    private func pillar(_ name: String, _ desc: String, _ icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(.tint).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.weight(.semibold))
                Text(desc).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func gradeText(_ g: Double) -> String {
        g.rounded() == g ? "PSA \(Int(g))" : String(format: "PSA %.1f", g)
    }

    private func split(_ s: Int) -> String { "\(s)/\(100 - s)" }
}
