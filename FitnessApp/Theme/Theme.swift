import SwiftUI
import UIKit.UIGestureRecognizerSubclass

// MARK: - Design System & Section Identity
public enum SectionTheme: String, CaseIterable {
    case today = "Today"
    case workouts = "Workouts"
    case muscles = "Muscles"
    case hydration = "Hydration"
    case nutrition = "Fuel & Stash"
    
    public var accentColor: Color {
        switch self {
        case .today:
            return Color(red: 0.56, green: 0.28, blue: 1.00) // Electric Violet
        case .workouts:
            return Color(red: 1.00, green: 0.08, blue: 0.58) // Hot Magenta
        case .muscles:
            return Color(red: 1.00, green: 0.38, blue: 0.12) // Molten Amber
        case .hydration:
            return Color(red: 0.00, green: 0.88, blue: 1.00) // Electric Cyan
        case .nutrition:
            return Color(red: 0.45, green: 0.95, blue: 0.20) // Neon Lime
        }
    }
    
    public var secondaryColor: Color {
        switch self {
        case .today:
            return Color(red: 0.38, green: 0.12, blue: 0.85)
        case .workouts:
            return Color(red: 0.85, green: 0.00, blue: 0.40)
        case .muscles:
            return Color(red: 0.90, green: 0.15, blue: 0.15)
        case .hydration:
            return Color(red: 0.00, green: 0.55, blue: 0.95)
        case .nutrition:
            return Color(red: 0.15, green: 0.80, blue: 0.40)
        }
    }
    
    public var symbol: String {
        switch self {
        case .today: return "sparkles"
        case .workouts: return "flame.fill"
        case .muscles: return "figure.strengthtraining.traditional"
        case .hydration: return "drop.fill"
        case .nutrition: return "leaf.fill"
        }
    }
}

// MARK: - Spacing & Corner Radius Scales
public struct Spacing {
    public static let xxs: CGFloat = 4
    public static let xs: CGFloat = 8
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 16
    public static let lg: CGFloat = 20
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 32
}

public struct CornerRadius {
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 18
    public static let lg: CGFloat = 26
    public static let xl: CGFloat = 34
    public static let pill: CGFloat = 9999
}

// MARK: - Typography Extensions
public extension Font {
    static func heroNumber(_ size: CGFloat = 48) -> Font {
        .system(size: size, weight: .black, design: .rounded)
    }
    
    static func statNumber(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    
    static func sectionHeader() -> Font {
        .system(size: 28, weight: .heavy, design: .rounded)
    }
}

// MARK: - Layered Glass Card Modifier (Distinct from Apple Fitness)
public struct LayeredGlassModifier: ViewModifier {
    public var accent: Color
    public var cornerRadius: CGFloat
    public var glowIntensity: Double
    
    public init(
        accent: Color = SectionTheme.today.accentColor,
        cornerRadius: CGFloat = CornerRadius.lg,
        glowIntensity: Double = 0.35
    ) {
        self.accent = accent
        self.cornerRadius = cornerRadius
        self.glowIntensity = glowIntensity
    }
    
    public func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(white: 0.14).opacity(0.85),
                                Color(white: 0.07).opacity(0.92)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .background(.ultraThinMaterial)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.35),
                                accent.opacity(0.4),
                                Color.white.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: accent.opacity(glowIntensity * 0.4), radius: 18, x: 0, y: 8)
            .shadow(color: Color.black.opacity(0.5), radius: 10, x: 0, y: 4)
    }
}

public extension View {
    func layeredGlass(
        accent: Color = SectionTheme.today.accentColor,
        cornerRadius: CGFloat = CornerRadius.lg,
        glowIntensity: Double = 0.35
    ) -> some View {
        modifier(LayeredGlassModifier(accent: accent, cornerRadius: cornerRadius, glowIntensity: glowIntensity))
    }
    
    func layeredGlass(accentColor: Color) -> some View {
        layeredGlass(accent: accentColor)
    }
}

public struct FitnessTheme {
    public struct Colors {
        public static let violetAccent = SectionTheme.today.accentColor
        public static let magentaAccent = SectionTheme.workouts.accentColor
        public static let amberAccent = SectionTheme.muscles.accentColor
        public static let cyanAccent = SectionTheme.hydration.accentColor
        public static let limeAccent = SectionTheme.nutrition.accentColor
        public static let textSecondary = Color.white.opacity(0.65)
    }
    public struct Spacing {
        public static let screenMargin: CGFloat = 16
        public static let cardPadding: CGFloat = 16
    }
    public struct Typography {
        public static let caption = Font.system(size: 11, weight: .bold, design: .rounded)
        public static let title3 = Font.system(size: 18, weight: .bold, design: .rounded)
        public static let statLarge = Font.system(size: 32, weight: .black, design: .rounded)
    }
}

public extension Color {
    init(hex: String) {
        let hexClean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hexClean).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hexClean.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Global Keyboard Dismissal Modifier
public func hideGlobalKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    for scene in UIApplication.shared.connectedScenes {
        if let windowScene = scene as? UIWindowScene {
            windowScene.windows.forEach { $0.endEditing(true) }
        }
    }
}

private final class KeyboardDismissTapGestureRecognizer: UITapGestureRecognizer {
    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
        false
    }
}

@MainActor
private final class KeyboardDismissalDelegate: NSObject, UIGestureRecognizerDelegate {
    static let shared = KeyboardDismissalDelegate()

    private weak var windowForPendingTap: UIWindow?
    private weak var firstResponderAtTouchBegan: UIView?
    private var lastTouchPointInWindow: CGPoint = .zero

    @objc func handleWindowTap() {
        let targetWindow = windowForPendingTap
        let responderAtBegan = firstResponderAtTouchBegan
        let point = lastTouchPointInWindow

        DispatchQueue.main.async {
            guard let window = targetWindow ?? UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap(\.windows)
                .first(where: \.isKeyWindow) else {
                return
            }

            // If no responder was editing when the tap started, the tap couldn't be meant to dismiss a keyboard
            // (and if it opened a new TextField on this tap, leave it focused!).
            guard let beganResponder = responderAtBegan else {
                return
            }

            let currentResponder = self.findFirstResponder(in: window)
            if let current = currentResponder, current !== beganResponder {
                // User tapped into a different TextField/TextView which just took focus.
                return
            }

            if self.containsTextInput(in: window, windowPoint: point) {
                return
            }

            hideGlobalKeyboard()
        }
    }

    private func findFirstResponder(in view: UIView) -> UIView? {
        if view.isFirstResponder { return view }
        for sub in view.subviews {
            if let found = findFirstResponder(in: sub) {
                return found
            }
        }
        return nil
    }

    private func isTextInputView(_ view: UIView?, windowPoint: CGPoint, in window: UIWindow) -> Bool {
        var current = view
        while let v = current {
            if v is UITextField || v is UITextView || v is UISearchBar || v is UITextInput {
                return true
            }
            let typeName = String(describing: type(of: v))
            if typeName.contains("UIText") || typeName.contains("TextField") || typeName.contains("TextView") || typeName.contains("SearchField") || typeName.contains("Keyboard") {
                return true
            }
            current = v.superview
        }
        return containsTextInput(in: window, windowPoint: windowPoint)
    }

    private func containsTextInput(in view: UIView, windowPoint: CGPoint) -> Bool {
        guard !view.isHidden, view.alpha > 0.01 else { return false }
        if view is UITextField || view is UITextView || view is UISearchBar || view is UITextInput {
            let rect = view.convert(view.bounds, to: nil).insetBy(dx: -8, dy: -8)
            if rect.contains(windowPoint) {
                return true
            }
        }
        for sub in view.subviews {
            if containsTextInput(in: sub, windowPoint: windowPoint) {
                return true
            }
        }
        return false
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let window = touch.window ?? gestureRecognizer.view as? UIWindow ?? touch.view?.window else {
            return false
        }
        let pt = touch.location(in: window)
        let currentResponder = findFirstResponder(in: window)
        windowForPendingTap = window
        firstResponderAtTouchBegan = currentResponder
        lastTouchPointInWindow = pt

        // Only recognize when an input is actually active AND touch isn't directly on a text input.
        guard currentResponder != nil else {
            return false
        }
        let isInput = isTextInputView(touch.view, windowPoint: pt, in: window)
        return !isInput
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        true
    }
}

private struct KeyboardDismissalWindowInstaller: UIViewRepresentable {
    func makeUIView(context: Context) -> InstallerView {
        let view = InstallerView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: InstallerView, context: Context) {
        uiView.installIfNeeded()
    }

    final class InstallerView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            installIfNeeded()
        }

        func installIfNeeded() {
            guard let window = self.window else { return }
            let alreadyInstalled = (window.gestureRecognizers ?? []).contains { $0 is KeyboardDismissTapGestureRecognizer }
            guard !alreadyInstalled else { return }

            let tap = KeyboardDismissTapGestureRecognizer(
                target: KeyboardDismissalDelegate.shared,
                action: #selector(KeyboardDismissalDelegate.handleWindowTap)
            )
            tap.cancelsTouchesInView = false
            tap.delaysTouchesBegan = false
            tap.delaysTouchesEnded = false
            tap.delegate = KeyboardDismissalDelegate.shared
            window.addGestureRecognizer(tap)
        }
    }
}

public struct DismissKeyboardOnTapModifier: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .background(
                KeyboardDismissalWindowInstaller()
                    .frame(width: 0, height: 0)
                    .allowsHitTesting(false)
            )
    }
}

public extension View {
    func hideKeyboard() {
        hideGlobalKeyboard()
    }
    
    func dismissKeyboardOnTap() -> some View {
        modifier(DismissKeyboardOnTapModifier())
    }
}

