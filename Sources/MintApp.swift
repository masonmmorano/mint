import SwiftData
import SwiftUI

@main
struct MintApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: ScanRecord.self)
    }
}
