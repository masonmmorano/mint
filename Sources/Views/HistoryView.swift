import SwiftData
import SwiftUI

/// Past scans, newest first. Backed by SwiftData; images load from disk.
/// This is also the dataset browser — labeled scans become ML ground truth.
struct HistoryView: View {
    @Query(sort: \ScanRecord.capturedAt, order: .reverse) private var scans: [ScanRecord]
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationStack {
            Group {
                if scans.isEmpty {
                    ContentUnavailableView(
                        "No scans yet",
                        systemImage: "clock",
                        description: Text("Cards you scan will appear here.")
                    )
                } else {
                    List {
                        Section {
                            ForEach(scans) { scan in
                                NavigationLink {
                                    ScanDetailView(scan: scan)
                                } label: {
                                    ScanRow(scan: scan)
                                }
                            }
                            .onDelete(perform: delete)
                        } footer: {
                            Text("\(scans.count) scans · \(labeledCount) labeled")
                        }
                    }
                }
            }
            .navigationTitle("History")
        }
    }

    private var labeledCount: Int { scans.filter(\.isLabeled).count }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let scan = scans[index]
            ScanStore.delete(id: scan.id)
            modelContext.delete(scan)
        }
    }
}

private struct ScanRow: View {
    let scan: ScanRecord

    var body: some View {
        HStack(spacing: 12) {
            thumbnail
            VStack(alignment: .leading, spacing: 2) {
                Text("Centering \(scan.centeringGradeText)")
                    .font(.headline)
                Text(scan.capturedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if scan.isLabeled {
                Image(systemName: "tag.fill").foregroundStyle(.green)
            }
        }
    }

    private var thumbnail: some View {
        Group {
            if let ui = ScanStore.loadUIImage(id: scan.id, named: "front.jpg") {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Color.gray.opacity(0.2)
            }
        }
        .frame(width: 44, height: 62)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
