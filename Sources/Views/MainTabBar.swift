import SwiftUI

/// Tabs in the custom bottom bar. Scan is a center action, not a tab.
enum AppTab { case home, guide, history, menu }

/// Custom bottom navigation bar with a raised center "scan" bump.
/// Layout: Home · Guide · (Scan) · Binder · Menu
struct MainTabBar: View {
    @Binding var selection: AppTab
    let onScan: () -> Void

    private let barHeight: CGFloat = 58
    private let bumpSize: CGFloat = 60

    var body: some View {
        ZStack {
            // Flat bar with four side slots and a reserved center gap.
            HStack(spacing: 0) {
                sideButton(.home, "house.fill", "Home")
                sideButton(.guide, "book.fill", "Guide")
                Color.clear.frame(maxWidth: .infinity)        // center reserve
                sideButton(.history, "square.grid.3x3.fill", "Binder")
                sideButton(.menu, "line.3.horizontal", "Menu")
            }
            .frame(height: barHeight)
            .background(.regularMaterial)
            .overlay(alignment: .top) { Divider() }

            scanButton
        }
    }

    private var scanButton: some View {
        Button(action: onScan) {
            ZStack {
                // Seated "bump" base in the bar material...
                Circle()
                    .fill(.regularMaterial)
                    .frame(width: bumpSize + 14, height: bumpSize + 14)
                // ...with the accent action button on top.
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: bumpSize, height: bumpSize)
                    .shadow(color: .black.opacity(0.2), radius: 5, y: 3)
                Image(systemName: "camera.fill")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .offset(y: -20)
        .accessibilityLabel("Scan a card")
    }

    private func sideButton(_ tab: AppTab, _ icon: String, _ label: String) -> some View {
        Button {
            selection = tab
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .medium))
                Text(label)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(selection == tab ? Color.accentColor : Color.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: barHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
