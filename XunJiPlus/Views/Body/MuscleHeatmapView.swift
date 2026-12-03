import SwiftUI

/// Interactive Front/Back Anatomical Muscle Fatigue Heatmap (#2 P1 Highlight, Requirement e).
struct MuscleHeatmapView: View {
    let statuses: [MuscleRecoveryStatus]
    @Binding var selectedMuscle: MuscleGroup
    @State private var showingFront: Bool = true

    private func status(for muscle: MuscleGroup) -> MuscleRecoveryStatus {
        statuses.first(where: { $0.muscle == muscle }) ?? MuscleRecoveryStatus(
            muscle: muscle,
            recoveryRatio: 0.9,
            recentVolumeKg: 0,
            hoursSinceLastTrained: nil,
            aiAdvice: "状态饱满，适合安排训练。"
        )
    }

    var body: some View {
        VStack(spacing: 14) {
            // Front / Back segmented header
            HStack {
                Label("肌群疲劳热力图", systemImage: "figure.arms.open")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                HStack(spacing: 4) {
                    sideButton(title: "正面", isFront: true)
                    sideButton(title: "背面", isFront: false)
                }
                .padding(3)
                .background(Capsule().fill(AppTheme.cardElevated))
            }

            // Legend
            HStack(spacing: 14) {
                legendDot(color: AppTheme.coral, text: "高疲劳 <45%")
                legendDot(color: AppTheme.amber, text: "恢复中 45–75%")
                legendDot(color: AppTheme.mint, text: "满血 >75%")
            }
            .font(.caption2.bold())

            // Interactive Body Canvas
            ZStack {
                // Subtle silhouette backdrop
                BodySilhouetteCanvas(showingFront: showingFront)
                    .frame(width: 220, height: 320)

                if showingFront {
                    // Front interactive muscle hotspots
                    muscleRegion(.shoulders, x: -56, y: -92, w: 30, h: 30)
                    muscleRegion(.shoulders, x: 56, y: -92, w: 30, h: 30)
                    muscleRegion(.chest, x: 0, y: -74, w: 78, h: 38, label: "胸大肌")
                    muscleRegion(.biceps, x: -64, y: -52, w: 24, h: 44)
                    muscleRegion(.biceps, x: 64, y: -52, w: 24, h: 44)
                    muscleRegion(.core, x: 0, y: -18, w: 56, h: 64, label: "核心")
                    muscleRegion(.quads, x: -24, y: 66, w: 36, h: 78, label: "股四")
                    muscleRegion(.quads, x: 24, y: 66, w: 36, h: 78)
                } else {
                    // Back interactive muscle hotspots
                    muscleRegion(.shoulders, x: -56, y: -92, w: 30, h: 30)
                    muscleRegion(.shoulders, x: 56, y: -92, w: 30, h: 30)
                    muscleRegion(.back, x: 0, y: -62, w: 80, h: 66, label: "背阔肌")
                    muscleRegion(.triceps, x: -64, y: -52, w: 24, h: 46)
                    muscleRegion(.triceps, x: 64, y: -52, w: 24, h: 46)
                    muscleRegion(.glutesHamstrings, x: 0, y: 36, w: 76, h: 74, label: "臀腿后链")
                    muscleRegion(.calves, x: -22, y: 122, w: 24, h: 52, label: "小腿")
                    muscleRegion(.calves, x: 22, y: 122, w: 24, h: 52)
                }
            }
            .frame(height: 320)

            // Quick muscle pill selector for precision tapping
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(MuscleGroup.allCases) { muscle in
                        let st = status(for: muscle)
                        let color = AppTheme.recoveryColor(for: st.recoveryRatio)
                        let isSel = selectedMuscle == muscle
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                selectedMuscle = muscle
                                showingFront = muscle.isFrontPrimary
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Circle().fill(color).frame(width: 7, height: 7)
                                Text("\(muscle.rawValue) \(st.recoveryPercent)%")
                                    .font(.caption2.bold())
                            }
                            .foregroundStyle(isSel ? .black : .white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(isSel ? color : AppTheme.cardElevated))
                        }
                    }
                }
            }

            // Selected Muscle Detail & AI Advice
            let current = status(for: selectedMuscle)
            let accent = AppTheme.recoveryColor(for: current.recoveryRatio)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(current.muscle.rawValue)
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Text("恢复度 \(current.recoveryPercent)%")
                        .font(.caption.bold())
                        .foregroundStyle(accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(accent.opacity(0.18)))
                    Spacer()
                    Text(current.statusLabel)
                        .font(.caption2.bold())
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Text(current.aiAdvice)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.86))
                    .lineSpacing(3)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
        }
        .glassCard()
    }

    private func sideButton(title: String, isFront: Bool) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                showingFront = isFront
            }
        } label: {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(showingFront == isFront ? .black : AppTheme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(showingFront == isFront ? AppTheme.mint : Color.clear))
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).foregroundStyle(AppTheme.textSecondary)
        }
    }

    private func muscleRegion(_ muscle: MuscleGroup, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, label: String? = nil) -> some View {
        let st = status(for: muscle)
        let color = AppTheme.recoveryColor(for: st.recoveryRatio)
        let isSelected = selectedMuscle == muscle

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                selectedMuscle = muscle
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: min(w, h) * 0.42, style: .continuous)
                    .fill(color.opacity(isSelected ? 0.85 : 0.56))
                    .overlay(
                        RoundedRectangle(cornerRadius: min(w, h) * 0.42, style: .continuous)
                            .stroke(isSelected ? Color.white : color, lineWidth: isSelected ? 2.2 : 1.0)
                    )
                    .shadow(color: color.opacity(isSelected ? 0.65 : 0.25), radius: isSelected ? 10 : 4)
                if let label {
                    Text(label)
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 2)
                }
            }
            .frame(width: w, height: h)
        }
        .offset(x: x, y: y)
    }
}

/// Stylized geometric human outline drawn via SwiftUI Canvas / Core Graphics.
struct BodySilhouetteCanvas: View {
    let showingFront: Bool

    var body: some View {
        Canvas { ctx, size in
            let cx = size.width / 2
            let strokeColor = Color.white.opacity(0.18)
            let fillColor = Color.white.opacity(0.05)

            // Head
            let head = Path(ellipseIn: CGRect(x: cx - 20, y: 6, width: 40, height: 46))
            ctx.fill(head, with: .color(fillColor))
            ctx.stroke(head, with: .color(strokeColor), lineWidth: 1.5)

            // Neck
            let neck = Path(roundedRect: CGRect(x: cx - 9, y: 50, width: 18, height: 14), cornerRadius: 4)
            ctx.fill(neck, with: .color(fillColor))

            // Torso
            var torso = Path()
            torso.move(to: CGPoint(x: cx - 54, y: 64))
            torso.addLine(to: CGPoint(x: cx + 54, y: 64))
            torso.addQuadCurve(to: CGPoint(x: cx + 38, y: 175), control: CGPoint(x: cx + 52, y: 120))
            torso.addLine(to: CGPoint(x: cx - 38, y: 175))
            torso.addQuadCurve(to: CGPoint(x: cx - 54, y: 64), control: CGPoint(x: cx - 52, y: 120))
            torso.closeSubpath()
            ctx.fill(torso, with: .color(fillColor))
            ctx.stroke(torso, with: .color(strokeColor), lineWidth: 1.5)

            // Arms
            let leftArm = Path(roundedRect: CGRect(x: cx - 76, y: 68, width: 22, height: 112), cornerRadius: 11)
            let rightArm = Path(roundedRect: CGRect(x: cx + 54, y: 68, width: 22, height: 112), cornerRadius: 11)
            ctx.fill(leftArm, with: .color(fillColor))
            ctx.fill(rightArm, with: .color(fillColor))
            ctx.stroke(leftArm, with: .color(strokeColor), lineWidth: 1.2)
            ctx.stroke(rightArm, with: .color(strokeColor), lineWidth: 1.2)

            // Legs
            let leftLeg = Path(roundedRect: CGRect(x: cx - 40, y: 176, width: 34, height: 136), cornerRadius: 16)
            let rightLeg = Path(roundedRect: CGRect(x: cx + 6, y: 176, width: 34, height: 136), cornerRadius: 16)
            ctx.fill(leftLeg, with: .color(fillColor))
            ctx.fill(rightLeg, with: .color(fillColor))
            ctx.stroke(leftLeg, with: .color(strokeColor), lineWidth: 1.2)
            ctx.stroke(rightLeg, with: .color(strokeColor), lineWidth: 1.2)

            // Spine / Center guide line
            var centerLine = Path()
            centerLine.move(to: CGPoint(x: cx, y: 66))
            centerLine.addLine(to: CGPoint(x: cx, y: 172))
            ctx.stroke(centerLine, with: .color(Color.white.opacity(showingFront ? 0.08 : 0.16)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
        }
    }
}
