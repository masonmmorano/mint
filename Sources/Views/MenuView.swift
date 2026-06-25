import SwiftUI

/// Account + settings + about (the hamburger destination).
struct MenuView: View {
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    HStack {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.largeTitle).foregroundStyle(.secondary)
                        VStack(alignment: .leading) {
                            Text("Not signed in").font(.headline)
                            Text("Accounts & sync coming later").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Data") {
                    LabeledContent("Stored scans", value: "On this device")
                    Text("Scans and their images are saved locally on your iPhone.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    Text("Mint is an unofficial tool and is not affiliated with, endorsed by, or connected to PSA or Collectors Universe. Grades shown are estimates based on publicly described grading standards and are not guarantees of any official grade.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Menu")
        }
    }
}
