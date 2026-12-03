import SwiftUI

public struct FloatingTabBar: View {
    @Binding public var selectedTab: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Map index to SectionTheme (4 core tabs)
    private let tabs: [(index: Int, theme: SectionTheme)] = [
        (0, .today),
        (1, .workouts),
        (2, .hydration),
        (3, .nutrition)
    ]

    // Haptic feedback generator (created once, reused)
    @State private var hapticFeedbackGenerator: UIImpactFeedbackGenerator?

    public init(selectedTab: Binding<Int>) {
        self._selectedTab = selectedTab
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Native iPhone style top hairline divider
            Divider()
                .background(Color.white.opacity(0.12))

            HStack(spacing: 0) {
                ForEach(tabs, id: \.index) { tab in
                    let isSelected = selectedTab == tab.index

                    Button {
                        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.28, dampingFraction: 0.75)) {
                            selectedTab = tab.index
                            // Trigger haptic feedback on tab selection
                            impactFeedback()
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: tab.theme.symbol)
                                .font(.system(size: 21, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? tab.theme.accentColor : Color(white: 0.55))
                                .symbolEffect(.bounce, value: isSelected)

                            Text(tab.theme.rawValue)
                                .font(.system(size: 10, weight: isSelected ? .bold : .medium, design: .rounded))
                                .foregroundStyle(isSelected ? tab.theme.accentColor : Color(white: 0.55))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 2)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: selectedTab)
                    .onHover { hovering in
                        // subtle color feedback on hover (respect reduceMotion)
                        if !reduceMotion {
                            // Hover state: could add visual feedback later
                        }
                    }
                }
            }
        }
        .background(
            Color(red: 0.08, green: 0.08, blue: 0.11).opacity(0.94)
                .background(.ultraThinMaterial)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: - Haptic Feedback

    private func impactFeedback() {
        // Lazily create and trigger impact feedback generator
        if hapticFeedbackGenerator == nil {
            hapticFeedbackGenerator = UIImpactFeedbackGenerator(style: .medium)
        }
        hapticFeedbackGenerator?.impactOccurred()
    }
}