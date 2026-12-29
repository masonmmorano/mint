import SwiftData
import SwiftUI

/// Dashboard: quick stats + the primary scan call-to-action.
struct HomeView: View {
    @Query(sort: \ScanRecord.capturedAt, order: .reverse) private var scans: [ScanRecord]
    let onScan: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Button(action: onScan) {
                        VStack(spacing: 10) {
                            Image(systemName: "camera.viewfinder").font(.system(size: 44))
                            Text("Scan a card").font(.headline)
                            Text("Estimate centering against PSA tolerances")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                        .background(Color.mintGreen.opacity(0.2), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 12) {
                        statCard("\(scans.count)", "Scans")
                        statCard("\(labeledCount)", "Labeled")
                    }

                    if let recent = scans.first {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Most recent").font(.headline)
                            NavigationLink {
                                ScanDetailView(scan: recent)
                            } label: {
                                recentRow(recent)
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
            .navigationTitle("Mint")
        }
    }

    private var labeledCount: Int { scans.filter(\.isLabeled).count }

    private func statCard(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 30, weight: .bold, design: .rounded))
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private func recentRow(_ scan: ScanRecord) -> some View {
        HStack(spacing: 12) {
            if let ui = ScanStore.loadUIImage(id: scan.id, named: "front.jpg") {
                Image(uiImage: ui).resizable().scaledToFill()
                    .frame(width: 44, height: 62).clipShape(RoundedRectangle(cornerRadius: 6))
            }
            VStack(alignment: .leading) {
                Text("Centering \(scan.centeringGradeText)").font(.subheadline.weight(.semibold))
                Text(scan.capturedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .padding(10)
        .background(.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}
