import SwiftUI

/// XunJi-inspired Side-by-Side 16-Subdivision Anatomical Muscle Heatmap (#2).
/// Features precision upper/mid-lower chest, front/side/rear delts, traps, lats,
/// lower back, biceps, triceps, forearms, abs, glutes, quads, hamstrings & calves
/// with clean leader-line callouts and interactive selection.
struct MuscleHeatmapView: View {
    let statuses: [MuscleRecoveryStatus]
    let rangeTitle: String
    @Binding var selectedMuscle: MuscleGroup

    private func status(for muscle: MuscleGroup) -> MuscleRecoveryStatus {
        statuses.first(where: { $0.muscle == muscle }) ?? MuscleRecoveryStatus(
            muscle: muscle,
            recoveryRatio: 1.0,
            stimulusLevel: 0.0,
            completedSets: 0,
            recentVolumeKg: 0,
            hoursSinceLastTrained: nil,
            aiAdvice: "尚未安排重点训练。"
        )
    }

    private func color(for muscle: MuscleGroup) -> Color {
        AppTheme.heatColor(stimulusLevel: status(for: muscle).stimulusLevel)
    }

    private func labelColor(for muscle: MuscleGroup) -> Color {
        let st = status(for: muscle)
        if selectedMuscle == muscle { return AppTheme.accent }
        if st.stimulusLevel >= 0.55 { return AppTheme.accent }
        if st.stimulusLevel >= 0.20 { return AppTheme.accentSoft }
        return AppTheme.textTertiary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("部位概览")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("人体肌肉的部位训练概况")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text(rangeTitle)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textTertiary)
            }

            // Side-by-side Front & Back Detailed Anatomical Canvas + Leader Lines
            GeometryReader { geo in
                let w = geo.size.width
                let h: CGFloat = 290
                let frontCX = w * 0.285
                let backCX = w * 0.725

                ZStack {
                    // Vector Anatomical Figures & Callout Leader Lines
                    Canvas { ctx, size in
                        drawFrontAnatomy(ctx: ctx, cx: frontCX, topY: 16, scale: 1.02)
                        drawBackAnatomy(ctx: ctx, cx: backCX, topY: 16, scale: 1.02)
                        drawLeaderLines(ctx: ctx, frontCX: frontCX, backCX: backCX, w: w, topY: 16)
                    }

                    // Tappable Left Labels (Front Figure)
                    calloutButton(.upperChest, x: 24, y: 66, align: .leading)
                    calloutButton(.midLowerChest, x: 24, y: 88, align: .leading)
                    calloutButton(.biceps, x: 24, y: 128, align: .leading)
                    calloutButton(.abs, x: 24, y: 166, align: .leading)
                    calloutButton(.quads, x: 24, y: 224, align: .leading)

                    // Tappable Middle-Left Labels (Front Right Side)
                    calloutButton(.frontDelt, x: w * 0.48, y: 58, align: .center)
                    calloutButton(.sideDelt, x: w * 0.48, y: 78, align: .center)
                    calloutButton(.forearms, x: w * 0.48, y: 140, align: .center)
                    calloutButton(.calves, x: w * 0.48, y: 248, align: .center)

                    // Tappable Middle-Right Labels (Back Left Side)
                    calloutButton(.rearDelt, x: w * 0.56, y: 98, align: .center)
                    calloutButton(.triceps, x: w * 0.56, y: 120, align: .center)
                    calloutButton(.lowerBack, x: w * 0.56, y: 174, align: .center)

                    // Tappable Right Labels (Back Figure)
                    calloutButton(.traps, x: w - 24, y: 64, align: .trailing)
                    calloutButton(.back, x: w - 24, y: 112, align: .trailing)
                    calloutButton(.glutes, x: w - 24, y: 176, align: .trailing)
                    calloutButton(.hamstrings, x: w - 24, y: 228, align: .trailing)
                }
                .frame(width: w, height: h)
            }
            .frame(height: 290)

            // Bottom Legend (Exact XunJi style)
            HStack {
                let sel = status(for: selectedMuscle)
                HStack(spacing: 6) {
                    Circle()
                        .fill(color(for: selectedMuscle))
                        .frame(width: 8, height: 8)
                    Text("\(sel.muscle.rawValue)")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("· \(sel.completedSets) 组 · 恢复 \(sel.recoveryPercent)%")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                HStack(spacing: 4) {
                    Text("重点")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                    RoundedRectangle(cornerRadius: 2).fill(AppTheme.accent).frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2).fill(AppTheme.accentSoft).frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2).fill(AppTheme.muscleIdle).frame(width: 10, height: 10)
                    Text("未练")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .glassCard(cornerRadius: 20, padding: 18)
    }

    private func calloutButton(_ muscle: MuscleGroup, x: CGFloat, y: CGFloat, align: HorizontalAlignment) -> some View {
        let isSelected = selectedMuscle == muscle
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedMuscle = muscle
            }
        } label: {
            Text(muscle.rawValue)
                .font(.system(size: 11, weight: isSelected ? .bold : .semibold))
                .foregroundStyle(labelColor(for: muscle))
                .padding(.horizontal, isSelected ? 5 : 2)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isSelected ? AppTheme.accent.opacity(0.12) : Color.clear)
                )
        }
        .position(x: x, y: y)
    }

    // MARK: - Precision Anatomical Drawing: Front View
    private func drawFrontAnatomy(ctx: GraphicsContext, cx: CGFloat, topY: CGFloat, scale s: CGFloat) {
        let outline = AppTheme.textTertiary.opacity(0.35)
        let neutral = AppTheme.muscleIdle

        func p(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint {
            CGPoint(x: cx + dx * s, y: topY + dy * s)
        }

        // Head & Neck
        let head = Path(ellipseIn: CGRect(x: cx - 12 * s, y: topY + 2 * s, width: 24 * s, height: 29 * s))
        ctx.fill(head, with: .color(neutral))
        let neck = Path(roundedRect: CGRect(x: cx - 6 * s, y: topY + 30 * s, width: 12 * s, height: 11 * s), cornerRadius: 3)
        ctx.fill(neck, with: .color(neutral))

        // Upper Traps collar (front visibility)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var trap = Path()
            trap.move(to: p(6 * sg, 34))
            trap.addLine(to: p(22 * sg, 43))
            trap.addLine(to: p(14 * sg, 46))
            trap.addLine(to: p(5 * sg, 41))
            trap.closeSubpath()
            ctx.fill(trap, with: .color(color(for: .traps)))
        }

        // Upper Chest (上胸 — clavicular head)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var upperPec = Path()
            upperPec.move(to: p(1.5 * sg, 44))
            upperPec.addLine(to: p(21 * sg, 45))
            upperPec.addLine(to: p(20 * sg, 55))
            upperPec.addLine(to: p(1.5 * sg, 54))
            upperPec.closeSubpath()
            fillMuscle(ctx, path: upperPec, muscle: .upperChest, outline: outline)
        }

        // Mid & Lower Chest (中下胸 — sternocostal head)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var midPec = Path()
            midPec.move(to: p(1.5 * sg, 55.5))
            midPec.addLine(to: p(20.5 * sg, 56.5))
            midPec.addQuadCurve(to: p(16 * sg, 73), control: p(22 * sg, 69))
            midPec.addQuadCurve(to: p(1.5 * sg, 71), control: p(8 * sg, 74))
            midPec.closeSubpath()
            fillMuscle(ctx, path: midPec, muscle: .midLowerChest, outline: outline)
        }

        // Front Delt (前束) & Side Delt (中束)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var frontDelt = Path()
            frontDelt.move(to: p(22 * sg, 45))
            frontDelt.addQuadCurve(to: p(27 * sg, 63), control: p(28 * sg, 52))
            frontDelt.addLine(to: p(21 * sg, 65))
            frontDelt.addLine(to: p(20.5 * sg, 52))
            frontDelt.closeSubpath()
            fillMuscle(ctx, path: frontDelt, muscle: .frontDelt, outline: outline)

            var sideDelt = Path()
            sideDelt.move(to: p(25 * sg, 44))
            sideDelt.addQuadCurve(to: p(32 * sg, 63), control: p(34 * sg, 51))
            sideDelt.addLine(to: p(27.5 * sg, 65))
            sideDelt.addQuadCurve(to: p(25 * sg, 44), control: p(29 * sg, 54))
            sideDelt.closeSubpath()
            fillMuscle(ctx, path: sideDelt, muscle: .sideDelt, outline: outline)
        }

        // Biceps (二头) & Forearms (小臂)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var bicep = Path()
            bicep.move(to: p(22.5 * sg, 67))
            bicep.addLine(to: p(31.5 * sg, 66))
            bicep.addQuadCurve(to: p(35 * sg, 95), control: p(36 * sg, 80))
            bicep.addLine(to: p(26 * sg, 96))
            bicep.addQuadCurve(to: p(22.5 * sg, 67), control: p(23 * sg, 82))
            bicep.closeSubpath()
            fillMuscle(ctx, path: bicep, muscle: .biceps, outline: outline)

            var forearm = Path()
            forearm.move(to: p(26.5 * sg, 98))
            forearm.addLine(to: p(35 * sg, 97))
            forearm.addLine(to: p(42 * sg, 130))
            forearm.addLine(to: p(35 * sg, 132))
            forearm.closeSubpath()
            fillMuscle(ctx, path: forearm, muscle: .forearms, outline: outline)
        }

        // Abs (6-pack + obliques)
        for row in 0..<3 {
            let y0 = 76.0 + Double(row) * 14.5
            for sign in [-1.0, 1.0] {
                let sg = CGFloat(sign)
                let rect = CGRect(
                    x: sg < 0 ? cx - 9.5 * s : cx + 1.5 * s,
                    y: topY + CGFloat(y0) * s,
                    width: 8 * s,
                    height: 12 * s
                )
                let ab = Path(roundedRect: rect, cornerRadius: 2.5)
                fillMuscle(ctx, path: ab, muscle: .abs, outline: outline)
            }
        }
        // Obliques
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var oblique = Path()
            oblique.move(to: p(11 * sg, 76))
            oblique.addLine(to: p(18 * sg, 75))
            oblique.addLine(to: p(17 * sg, 118))
            oblique.addLine(to: p(11 * sg, 118))
            oblique.closeSubpath()
            fillMuscle(ctx, path: oblique, muscle: .abs, outline: outline)
        }

        // Pelvis connector
        var pelvis = Path()
        pelvis.move(to: p(-18, 121))
        pelvis.addLine(to: p(18, 121))
        pelvis.addLine(to: p(6, 138))
        pelvis.addLine(to: p(-6, 138))
        pelvis.closeSubpath()
        ctx.fill(pelvis, with: .color(neutral))

        // Quads (股四头肌 — inner & outer sweep)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var quad = Path()
            quad.move(to: p(3 * sg, 138))
            quad.addLine(to: p(18 * sg, 125))
            quad.addQuadCurve(to: p(19 * sg, 195), control: p(24 * sg, 160))
            quad.addLine(to: p(7 * sg, 196))
            quad.addQuadCurve(to: p(3 * sg, 138), control: p(4 * sg, 168))
            quad.closeSubpath()
            fillMuscle(ctx, path: quad, muscle: .quads, outline: outline)
        }

        // Calves (小腿 front silhouette)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var calf = Path()
            calf.move(to: p(7 * sg, 200))
            calf.addLine(to: p(18 * sg, 200))
            calf.addQuadCurve(to: p(14 * sg, 250), control: p(22 * sg, 224))
            calf.addLine(to: p(8 * sg, 250))
            calf.addQuadCurve(to: p(7 * sg, 200), control: p(6 * sg, 224))
            calf.closeSubpath()
            fillMuscle(ctx, path: calf, muscle: .calves, outline: outline)
        }
    }

    // MARK: - Precision Anatomical Drawing: Back View
    private func drawBackAnatomy(ctx: GraphicsContext, cx: CGFloat, topY: CGFloat, scale s: CGFloat) {
        let outline = AppTheme.textTertiary.opacity(0.35)
        let neutral = AppTheme.muscleIdle

        func p(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint {
            CGPoint(x: cx + dx * s, y: topY + dy * s)
        }

        // Head & Neck
        let head = Path(ellipseIn: CGRect(x: cx - 12 * s, y: topY + 2 * s, width: 24 * s, height: 29 * s))
        ctx.fill(head, with: .color(neutral))
        let neck = Path(roundedRect: CGRect(x: cx - 6 * s, y: topY + 30 * s, width: 12 * s, height: 11 * s), cornerRadius: 3)
        ctx.fill(neck, with: .color(neutral))

        // Traps (斜方肌 diamond)
        var traps = Path()
        traps.move(to: p(0, 34))
        traps.addLine(to: p(21, 44))
        traps.addLine(to: p(11, 68))
        traps.addLine(to: p(0, 82))
        traps.addLine(to: p(-11, 68))
        traps.addLine(to: p(-21, 44))
        traps.closeSubpath()
        fillMuscle(ctx, path: traps, muscle: .traps, outline: outline)

        // Rear Delts (后束)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var rdelt = Path()
            rdelt.move(to: p(21 * sg, 45))
            rdelt.addQuadCurve(to: p(32 * sg, 63), control: p(34 * sg, 50))
            rdelt.addLine(to: p(22 * sg, 66))
            rdelt.closeSubpath()
            fillMuscle(ctx, path: rdelt, muscle: .rearDelt, outline: outline)
        }

        // Back / Lats (背部 V-taper)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var lat = Path()
            lat.move(to: p(11 * sg, 69))
            lat.addLine(to: p(22 * sg, 67))
            lat.addQuadCurve(to: p(16 * sg, 108), control: p(24 * sg, 88))
            lat.addLine(to: p(4 * sg, 104))
            lat.addLine(to: p(1.5 * sg, 83))
            lat.closeSubpath()
            fillMuscle(ctx, path: lat, muscle: .back, outline: outline)
        }

        // Lower Back (下背 erector spinae)
        var lowerBack = Path()
        lowerBack.move(to: p(-13, 106))
        lowerBack.addLine(to: p(13, 106))
        lowerBack.addLine(to: p(15, 125))
        lowerBack.addLine(to: p(-15, 125))
        lowerBack.closeSubpath()
        fillMuscle(ctx, path: lowerBack, muscle: .lowerBack, outline: outline)

        // Triceps (三头) & Forearms (小臂)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var tri = Path()
            tri.move(to: p(23 * sg, 68))
            tri.addLine(to: p(32 * sg, 66))
            tri.addQuadCurve(to: p(35 * sg, 95), control: p(36 * sg, 80))
            tri.addLine(to: p(26 * sg, 96))
            tri.closeSubpath()
            fillMuscle(ctx, path: tri, muscle: .triceps, outline: outline)

            var forearm = Path()
            forearm.move(to: p(26.5 * sg, 98))
            forearm.addLine(to: p(35 * sg, 97))
            forearm.addLine(to: p(42 * sg, 130))
            forearm.addLine(to: p(35 * sg, 132))
            forearm.closeSubpath()
            fillMuscle(ctx, path: forearm, muscle: .forearms, outline: outline)
        }

        // Glutes (臀部)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var glute = Path()
            glute.move(to: p(1 * sg, 127))
            glute.addLine(to: p(18 * sg, 126))
            glute.addQuadCurve(to: p(18 * sg, 154), control: p(23 * sg, 141))
            glute.addQuadCurve(to: p(1 * sg, 152), control: p(9 * sg, 158))
            glute.closeSubpath()
            fillMuscle(ctx, path: glute, muscle: .glutes, outline: outline)
        }

        // Hamstrings (腘绳肌)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var ham = Path()
            ham.move(to: p(3 * sg, 156))
            ham.addLine(to: p(18 * sg, 156))
            ham.addQuadCurve(to: p(17 * sg, 198), control: p(20 * sg, 178))
            ham.addLine(to: p(6 * sg, 198))
            ham.closeSubpath()
            fillMuscle(ctx, path: ham, muscle: .hamstrings, outline: outline)
        }

        // Calves (小腿后侧)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var calf = Path()
            calf.move(to: p(7 * sg, 202))
            calf.addLine(to: p(18 * sg, 202))
            calf.addQuadCurve(to: p(14 * sg, 250), control: p(23 * sg, 222))
            calf.addLine(to: p(8 * sg, 250))
            calf.closeSubpath()
            fillMuscle(ctx, path: calf, muscle: .calves, outline: outline)
        }
    }

    private func fillMuscle(_ ctx: GraphicsContext, path: Path, muscle: MuscleGroup, outline: Color) {
        ctx.fill(path, with: .color(color(for: muscle)))
        let isSel = selectedMuscle == muscle
        ctx.stroke(path, with: .color(isSel ? AppTheme.ink : outline), lineWidth: isSel ? 1.4 : 0.6)
    }

    private func drawLeaderLines(ctx: GraphicsContext, frontCX: CGFloat, backCX: CGFloat, w: CGFloat, topY: CGFloat) {
        let lineCol = AppTheme.textTertiary.opacity(0.32)
        let lines: [(CGPoint, CGPoint)] = [
            // Front left callouts
            (CGPoint(x: 42, y: 66), CGPoint(x: frontCX - 10, y: topY + 50)),   // 上胸
            (CGPoint(x: 46, y: 88), CGPoint(x: frontCX - 10, y: topY + 64)),   // 中下胸
            (CGPoint(x: 40, y: 128), CGPoint(x: frontCX - 28, y: topY + 84)),  // 二头
            (CGPoint(x: 40, y: 166), CGPoint(x: frontCX - 8, y: topY + 100)),  // 腹部
            (CGPoint(x: 40, y: 224), CGPoint(x: frontCX - 14, y: topY + 168)), // 股四
            // Front right callouts
            (CGPoint(x: w * 0.48 - 14, y: 58), CGPoint(x: frontCX + 23, y: topY + 52)),  // 前束
            (CGPoint(x: w * 0.48 - 14, y: 78), CGPoint(x: frontCX + 30, y: topY + 58)),  // 中束
            (CGPoint(x: w * 0.48 - 14, y: 140), CGPoint(x: frontCX + 35, y: topY + 114)),// 小臂
            (CGPoint(x: w * 0.48 - 14, y: 248), CGPoint(x: frontCX + 15, y: topY + 225)),// 小腿
            // Back left callouts
            (CGPoint(x: w * 0.56 + 14, y: 98), CGPoint(x: backCX - 27, y: topY + 58)),   // 后束
            (CGPoint(x: w * 0.56 + 14, y: 120), CGPoint(x: backCX - 28, y: topY + 82)),  // 三头
            (CGPoint(x: w * 0.56 + 14, y: 174), CGPoint(x: backCX - 10, y: topY + 118)), // 下背
            // Back right callouts
            (CGPoint(x: w - 40, y: 64), CGPoint(x: backCX + 12, y: topY + 52)),   // 斜方
            (CGPoint(x: w - 40, y: 112), CGPoint(x: backCX + 16, y: topY + 86)),  // 背部
            (CGPoint(x: w - 40, y: 176), CGPoint(x: backCX + 14, y: topY + 140)), // 臀部
            (CGPoint(x: w - 40, y: 228), CGPoint(x: backCX + 14, y: topY + 178))  // 腘绳
        ]

        for (a, b) in lines {
            var p = Path()
            p.move(to: a)
            p.addLine(to: b)
            ctx.stroke(p, with: .color(lineCol), lineWidth: 0.7)
        }
    }
}
