import SwiftUI

enum AppTheme {
    static let bg = Color(red: 0.045, green: 0.055, blue: 0.095)
    static let card = Color(red: 0.09, green: 0.11, blue: 0.17)
    static let cardElevated = Color(red: 0.125, green: 0.15, blue: 0.23)
    static let border = Color.white.opacity(0.09)

    static let mint = Color(red: 0.18, green: 0.90, blue: 0.66)
    static let coral = Color(red: 1.0, green: 0.42, blue: 0.30)
    static let amber = Color(red: 1.0, green: 0.72, blue: 0.25)
    static let blue = Color(red: 0.32, green: 0.64, blue: 1.0)
    static let purple = Color(red: 0.65, green: 0.46, blue: 1.0)
    static let textSecondary = Color.white.opacity(0.64)

    static let heroGradient = LinearGradient(
        colors: [mint, blue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let fireGradient = LinearGradient(
        colors: [coral, amber],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func recoveryColor(for ratio: Double) -> Color {
        switch ratio {
        case ..<0.45: return coral
        case 0.45..<0.75: return amber
        default: return mint
        }
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 20
    var highlightBorder: Color? = nil

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(highlightBorder ?? AppTheme.border, lineWidth: highlightBorder == nil ? 1 : 1.4)
                    )
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 20, highlightBorder: Color? = nil) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, highlightBorder: highlightBorder))
    }
}

struct CircularProgressRing: View {
    let progress: Double
    let color: Color
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.10), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0.02), 1.0))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
        }
    }
}
