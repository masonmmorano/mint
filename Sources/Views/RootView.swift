import SwiftUI

/// App shell: a custom bottom bar over the selected screen, with a center
/// scan action presented as a full-screen camera flow.
struct RootView: View {
    @State private var selection: AppTab = .home
    @State private var showingScan = false

    var body: some View {
        ZStack(alignment: .bottom) {
            content
                // Reserve space so screen content isn't hidden behind the bar.
                .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 50) }

            MainTabBar(selection: $selection) { showingScan = true }
        }
        .ignoresSafeArea(.keyboard)
        .fullScreenCover(isPresented: $showingScan) {
            NavigationStack { CaptureView() }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch selection {
        case .home:    HomeView { showingScan = true }
        case .guide:   GuideView()
        case .history: HistoryView()
        case .menu:    MenuView()
        }
    }
}

#Preview {
    RootView()
}
