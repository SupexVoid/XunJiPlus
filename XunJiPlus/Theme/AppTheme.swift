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

/// Adaptive Minimalist XunJi-Grade Theme (Light/Dark auto-following iOS system appearance).
/// Light mode matches XunJi's clean #F5F6F8 canvas, pure #FFFFFF cards, and crisp #1677FF athletic blue.
enum AppTheme {
    // Adaptive surfaces
    static let bg = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.systemGroupedBackground
            : UIColor(red: 0.961, green: 0.965, blue: 0.973, alpha: 1.0) // #F5F6F8
    })
    static let card = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.secondarySystemGroupedBackground
            : UIColor.white
    })
    static let cardElevated = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.tertiarySystemGroupedBackground
            : UIColor(red: 0.945, green: 0.953, blue: 0.965, alpha: 1.0)
    })
    static let border = Color(UIColor.separator).opacity(0.24)

    // Adaptive text
    static let textPrimary = Color(UIColor.label)
    static let textSecondary = Color(UIColor.secondaryLabel)
    static let textTertiary = Color(UIColor.tertiaryLabel)

    // Monochrome primary CTA (black on light, white on dark)
    static let ink = Color(UIColor.label)
    static let inkInverse = Color(UIColor.systemBackground)

    // Signature XunJi Blue (#1677FF) + Soft Blue + Semantic Palette
    static let accent = Color(red: 0.086, green: 0.467, blue: 1.0)       // #1677FF
    static let accentBright = Color(red: 0.118, green: 0.502, blue: 1.0) // #1E80FF
    static let accentSoft = Color(red: 0.52, green: 0.74, blue: 1.0)     // #85BDFF
    static let muscleIdle = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 0.24, alpha: 1.0)
            : UIColor(red: 0.85, green: 0.87, blue: 0.90, alpha: 1.0)
    })

    // XunJi 4-Macro Ring Pastel Accent Colors (exact screenshot palette)
    static let macroProtein = Color(red: 0.96, green: 0.69, blue: 0.25)  // Warm orange dot/ring
    static let macroCarbs = Color(red: 0.48, green: 0.54, blue: 0.94)    // Periwinkle blue
    static let macroFat = Color(red: 0.93, green: 0.36, blue: 0.45)      // Coral rose
    static let macroWater = Color(red: 0.14, green: 0.75, blue: 0.67)    // Fresh mint teal

    static let mint = Color(red: 0.12, green: 0.68, blue: 0.48)
    static let coral = Color(red: 0.90, green: 0.30, blue: 0.24)
    static let amber = Color(red: 0.92, green: 0.60, blue: 0.12)
    static let proYellow = Color(red: 0.98, green: 0.82, blue: 0.18)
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
    /// High stimulus = deep athletic blue; Moderate = soft blue; Idle = clean light gray.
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
                            .stroke(highlightBorder ?? AppTheme.border, lineWidth: highlightBorder == nil ? 0.5 : 1.2)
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
    var trackColor: Color? = nil
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor ?? AppTheme.border.opacity(0.65), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0.02), 1.0))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: progress)
        }
    }
}
