import SwiftUI

extension Color {
    /// Brand mint (#3EB489), used for the camera actions.
    static let mintGreen = Color(red: 0.243, green: 0.706, blue: 0.537)
    /// Deep evergreen (#1B6B50) / pale mint (#7FDDBB): selected-tab tint in light / dark mode.
    static let evergreen = Color(red: 0.106, green: 0.420, blue: 0.314)
    static let paleMint = Color(red: 0.498, green: 0.867, blue: 0.733)
}

/// Tabs in the custom bottom bar. Scan is a center action, not a tab.
enum AppTab { case home, guide, history, menu }

/// Floating glass navigation bar with a raised center "scan" button.
/// Layout: Home · Guide · (Scan) · Binder · Menu
struct MainTabBar: View {
    @Binding var selection: AppTab
    let onScan: () -> Void

    /// Gap between the bar and the physical bottom edge of the screen.
    static let bottomMargin: CGFloat = 24
    /// Space screens reserve so their last row can scroll clear of the bar.
    static let contentInset: CGFloat = 80

    private let barHeight: CGFloat = 62
    private let scanSize: CGFloat = 60
    @Namespace private var highlight
    @Environment(\.colorScheme) private var colorScheme

    private var selectedTint: Color { colorScheme == .dark ? .paleMint : .evergreen }

    var body: some View {
        HStack(spacing: 0) {
            sideButton(.home, "house.fill", "Home")
            sideButton(.guide, "book.fill", "Guide")
            Color.clear.frame(maxWidth: .infinity)        // center reserve
            sideButton(.history, "square.grid.3x3.fill", "Binder")
            sideButton(.menu, "line.3.horizontal", "Menu")
        }
        .padding(.horizontal, 6)
        .frame(height: barHeight)
        .modifier(FloatingGlass())
        .overlay { scanButton }
        .padding(.horizontal, 20)
    }

    private var scanButton: some View {
        Button(action: onScan) {
            Image(systemName: "camera.fill")
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: scanSize, height: scanSize)
                .background(Color.mintGreen.gradient, in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .offset(y: -12)
        .accessibilityLabel("Scan a card")
    }

    private func sideButton(_ tab: AppTab, _ icon: String, _ label: String) -> some View {
        Button {
            withAnimation(.snappy) { selection = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .medium))
                Text(label)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(selection == tab ? selectedTint : Color.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: barHeight - 12)
            .background {
                if selection == tab {
                    Capsule()
                        .fill(Color.mintGreen.opacity(0.2))
                        .matchedGeometryEffect(id: "selection", in: highlight)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selection == tab ? .isSelected : [])
    }
}

/// Liquid Glass on iOS 26+, frosted material on iOS 17–25.
private struct FloatingGlass: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.2)   // glassEffect needs the iOS 26 SDK (Xcode 26+)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .capsule)
        } else {
            frosted(content)
        }
        #else
        frosted(content)
        #endif
    }

    private func frosted(_ content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
    }
}
