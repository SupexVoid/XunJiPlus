import SwiftUI
import UIKit

enum AppearanceMode: String, CaseIterable, Codable, Identifiable {
    case system = "跟随系统"
    case light = "浅色白"
    case dark = "深色黑"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Adaptive Minimalist Monochrome Theme (Light/Dark auto-following iOS system appearance).
/// Restraint palette: pure white / soft gray / ink black + single crisp athletic blue accent.
enum AppTheme {
    // Adaptive surfaces
    static let bg = Color(UIColor.systemGroupedBackground)
    static let card = Color(UIColor.secondarySystemGroupedBackground)
    static let cardElevated = Color(UIColor.tertiarySystemGroupedBackground)
    static let border = Color(UIColor.separator).opacity(0.32)

    // Adaptive text
    static let textPrimary = Color(UIColor.label)
    static let textSecondary = Color(UIColor.secondaryLabel)
    static let textTertiary = Color(UIColor.tertiaryLabel)

    // Monochrome primary CTA (black on light, white on dark)
    static let ink = Color(UIColor.label)
    static let inkInverse = Color(UIColor.systemBackground)

    // Single restrained athletic blue (like XunJi reference) + semantic muted indicators
    static let accent = Color(red: 0.09, green: 0.47, blue: 1.0)         // #1778FF 重点蓝
    static let accentSoft = Color(red: 0.52, green: 0.74, blue: 1.0)     // #85BDFF 辅助浅蓝
    static let muscleIdle = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 0.24, alpha: 1.0)
            : UIColor(red: 0.85, green: 0.87, blue: 0.90, alpha: 1.0)
    })

    static let mint = Color(red: 0.12, green: 0.68, blue: 0.48)
    static let coral = Color(red: 0.90, green: 0.30, blue: 0.24)
    static let amber = Color(red: 0.90, green: 0.56, blue: 0.12)
    static let blue = accent
    static let purple = accent

    static let heroGradient = LinearGradient(
        colors: [ink, ink],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let fireGradient = LinearGradient(
        colors: [accent, accent],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// XunJi-style stimulus intensity color:
    /// High stimulus (low recovery ratio) = deep athletic blue; Moderate = soft blue; Idle = clean light gray.
    static func heatColor(stimulusLevel: Double) -> Color {
        if stimulusLevel >= 0.55 {
            return accent
        } else if stimulusLevel >= 0.20 {
            return accentSoft
        } else {
            return muscleIdle
        }
    }

    static func recoveryColor(for ratio: Double) -> Color {
        switch ratio {
        case ..<0.45: return coral
        case 0.45..<0.75: return amber
        default: return mint
        }
    }
}

struct CleanCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 18
    var padding: CGFloat = 18
    var highlightBorder: Color? = nil

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(highlightBorder ?? AppTheme.border, lineWidth: highlightBorder == nil ? 0.6 : 1.2)
                    )
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 18, padding: CGFloat = 18, highlightBorder: Color? = nil) -> some View {
        modifier(CleanCardModifier(cornerRadius: cornerRadius, padding: padding, highlightBorder: highlightBorder))
    }
}

struct CircularProgressRing: View {
    let progress: Double
    let color: Color
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.border.opacity(0.65), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0.02), 1.0))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: progress)
        }
    }
}
