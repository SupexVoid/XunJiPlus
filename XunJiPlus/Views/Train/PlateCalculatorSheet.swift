import SwiftUI

/// XunJi-style Barbell Plate Calculator: calculates per-side plates for standard 20kg / 15kg / 10kg barbells.
struct PlateCalculatorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var targetWeight: Double
    @State private var barWeight: Double = 20.0

    private let availablePlates: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]

    init(initialWeight: Double = 62.5) {
        _targetWeight = State(initialValue: max(initialWeight, 20.0))
    }

    private var perSidePlates: [Double] {
        var remaining = max((targetWeight - barWeight) / 2.0, 0)
        var plates: [Double] = []
        for p in availablePlates {
            while remaining + 0.001 >= p {
                plates.append(p)
                remaining -= p
            }
        }
        return plates
    }

    private var summaryText: String {
        if perSidePlates.isEmpty { return "空杆即可，无需额外配片" }
        var counts: [(Double, Int)] = []
        for p in availablePlates {
            let c = perSidePlates.filter { abs($0 - p) < 0.01 }.count
            if c > 0 { counts.append((p, c)) }
        }
        return counts.map { "\(formatWeight($0.0))kg × \($0.1)" }.joined(separator: "  +  ")
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                VStack(spacing: 22) {
                    // Barbell weight picker
                    Picker("杠铃杆重", selection: $barWeight) {
                        Text("20kg 奥杆").tag(20.0)
                        Text("15kg 轻杆").tag(15.0)
                        Text("10kg 曲杆").tag(10.0)
                    }
                    .pickerStyle(.segmented)

                    // Target weight stepper
                    VStack(spacing: 10) {
                        Text("目标总重量")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)

                        HStack(spacing: 24) {
                            Button {
                                targetWeight = max(barWeight, targetWeight - 2.5)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }

                            Text("\(formatWeight(targetWeight)) kg")
                                .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(AppTheme.textPrimary)
                                .frame(minWidth: 140)

                            Button {
                                targetWeight = min(260, targetWeight + 2.5)
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(AppTheme.accent)
                            }
                        }
                    }
                    .glassCard(cornerRadius: 18, padding: 18)

                    // Visual Barbell Sleeve Diagram
                    VStack(spacing: 14) {
                        Text("单侧配片示意")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textSecondary)

                        HStack(spacing: 3) {
                            // Inner shaft
                            Rectangle()
                                .fill(AppTheme.textTertiary.opacity(0.5))
                                .frame(width: 44, height: 10)
                            // Collar
                            RoundedRectangle(cornerRadius: 2)
                                .fill(AppTheme.textSecondary)
                                .frame(width: 8, height: 24)

                            // Plates
                            ForEach(Array(perSidePlates.enumerated()), id: \.offset) { _, p in
                                VStack(spacing: 3) {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(plateColor(p))
                                        .frame(width: plateWidth(p), height: plateHeight(p))
                                        .overlay(
                                            Text(formatWeight(p))
                                                .font(.system(size: 8, weight: .bold))
                                                .foregroundStyle(.white)
                                                .rotationEffect(.degrees(-90))
                                                .fixedSize()
                                        )
                                }
                            }

                            // Outer sleeve
                            Rectangle()
                                .fill(AppTheme.textTertiary.opacity(0.4))
                                .frame(minWidth: 28, maxWidth: 60, height: 12)
                                .clipShape(RoundedRectangle(cornerRadius: 2))
                        }
                        .frame(height: 112)

                        Text(summaryText)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.accent)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .glassCard(cornerRadius: 18, padding: 18)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("杠铃配片计算器")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func plateHeight(_ p: Double) -> CGFloat {
        switch p {
        case 25: return 104
        case 20: return 96
        case 15: return 86
        case 10: return 74
        case 5: return 62
        case 2.5: return 50
        default: return 40
        }
    }

    private func plateWidth(_ p: Double) -> CGFloat {
        p >= 15 ? 18 : (p >= 5 ? 15 : 13)
    }

    private func plateColor(_ p: Double) -> Color {
        switch p {
        case 25: return AppTheme.coral
        case 20: return AppTheme.accent
        case 15: return AppTheme.amber
        case 10: return AppTheme.mint
        case 5: return AppTheme.ink.opacity(0.85)
        default: return AppTheme.textSecondary
        }
    }

    private func formatWeight(_ w: Double) -> String {
        String(format: "%.2f", w)
            .replacingOccurrences(of: ".00", with: "")
            .replacingOccurrences(of: "0$", with: "", options: .regularExpression)
    }
}
