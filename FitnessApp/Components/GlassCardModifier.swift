import SwiftUI

public struct GlassCardModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var strokeColor: Color
    
    public init(cornerRadius: CGFloat = 20, strokeColor: Color = Color.white.opacity(0.12)) {
        self.cornerRadius = cornerRadius
        self.strokeColor = strokeColor
    }
    
    public func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(UIColor.secondarySystemBackground).opacity(0.8))
                    .background(.ultraThinMaterial)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(strokeColor, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 5)
    }
}

public extension View {
    func glassCard(cornerRadius: CGFloat = 20, strokeColor: Color = Color.white.opacity(0.12)) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, strokeColor: strokeColor))
    }
}

