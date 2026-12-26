import SwiftUI

/// High-detail XunJi-grade 19-Subdivision Anatomical Muscle Heatmap (#2).
/// Splits Chest into Upper/Mid/Lower, Delts into Front/Side/Rear, Biceps into Outer/Inner,
/// Back into Traps/Lats/Lower Back, Glutes into Upper/Lower, plus multi-head Quads & Calves.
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
                    Text("19 细分解剖肌群训练概况")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text(rangeTitle)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textTertiary)
            }

            GeometryReader { geo in
                let w = geo.size.width
                let h: CGFloat = 312
                let frontCX = w * 0.28
                let backCX = w * 0.725
                let topY: CGFloat = 14

                ZStack {
                    Canvas { ctx, _ in
                        drawBodyShell(ctx: ctx, cx: frontCX, topY: topY, isBack: false)
                        drawBodyShell(ctx: ctx, cx: backCX, topY: topY, isBack: true)
                        drawFrontMuscles(ctx: ctx, cx: frontCX, topY: topY)
                        drawBackMuscles(ctx: ctx, cx: backCX, topY: topY)
                        drawExactLeaderLines(ctx: ctx, frontCX: frontCX, backCX: backCX, w: w, topY: topY)
                    }

                    // Front-Left Callouts (x = 18)
                    callout(.upperChest, x: 18, y: 52)
                    callout(.midChest, x: 18, y: 72)
                    callout(.lowerChest, x: 18, y: 92)
                    callout(.bicepsOuter, x: 20, y: 116)
                    callout(.bicepsInner, x: 20, y: 136)
                    callout(.abs, x: 18, y: 168)
                    callout(.quads, x: 18, y: 206)

                    // Center Corridor Staggered Callouts (x = w * 0.502)
                    callout(.frontDelt, x: w * 0.495, y: 46)
                    callout(.sideDelt, x: w * 0.495, y: 66)
                    callout(.rearDelt, x: w * 0.51, y: 88)
                    callout(.triceps, x: w * 0.51, y: 110)
                    callout(.forearms, x: w * 0.495, y: 134)
                    callout(.lowerBack, x: w * 0.51, y: 162)
                    callout(.calves, x: w * 0.50, y: 252)

                    // Back-Right Callouts (x = w - 18)
                    callout(.traps, x: w - 18, y: 54)
                    callout(.lats, x: w - 18, y: 96)
                    callout(.upperGlutes, x: w - 18, y: 148)
                    callout(.lowerGlutes, x: w - 18, y: 170)
                    callout(.hamstrings, x: w - 18, y: 206)
                }
                .frame(width: w, height: h)
            }
            .frame(height: 312)

            // Bottom detail pill + Legend + AI Muscle Recovery Advice
            VStack(alignment: .leading, spacing: 8) {
                let sel = status(for: selectedMuscle)
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(color(for: selectedMuscle))
                            .frame(width: 8, height: 8)
                        Text(sel.muscle.rawValue)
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
                        RoundedRectangle(cornerRadius: 2).fill(AppTheme.accent).frame(width: 9, height: 9)
                        RoundedRectangle(cornerRadius: 2).fill(AppTheme.accentSoft).frame(width: 9, height: 9)
                        RoundedRectangle(cornerRadius: 2).fill(AppTheme.muscleIdle).frame(width: 9, height: 9)
                        Text("未练")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.accentBright)
                        .padding(.top, 2)
                    Text(sel.aiAdvice)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineSpacing(2)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.cardElevated))
            }
        }
        .glassCard(cornerRadius: 20, padding: 18)
    }

    private func callout(_ muscle: MuscleGroup, x: CGFloat, y: CGFloat) -> some View {
        let isSelected = selectedMuscle == muscle
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedMuscle = muscle
            }
        } label: {
            Text(muscle.rawValue)
                .font(.system(size: 10.5, weight: isSelected ? .bold : .semibold))
                .foregroundStyle(labelColor(for: muscle))
                .padding(.horizontal, isSelected ? 4 : 1)
                .padding(.vertical, 1.5)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isSelected ? AppTheme.accent.opacity(0.12) : Color.clear)
                )
        }
        .position(x: x, y: y)
    }

    // MARK: - Smooth Athletic Body Silhouette Underlay
    private func drawBodyShell(ctx: GraphicsContext, cx: CGFloat, topY: CGFloat, isBack: Bool) {
        let shellFill = AppTheme.muscleIdle.opacity(0.45)
        let shellStroke = AppTheme.textTertiary.opacity(0.28)
        func p(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: cx + dx, y: topY + dy) }

        // Head with subtle jawline & hair crown
        var head = Path()
        head.move(to: p(0, 2))
        head.addQuadCurve(to: p(11, 14), control: p(11, 2))
        head.addQuadCurve(to: p(9, 25), control: p(11, 21))
        head.addQuadCurve(to: p(0, 31), control: p(5, 31))
        head.addQuadCurve(to: p(-9, 25), control: p(-5, 31))
        head.addQuadCurve(to: p(-11, 14), control: p(-11, 21))
        head.addQuadCurve(to: p(0, 2), control: p(-11, 2))
        head.closeSubpath()
        ctx.fill(head, with: .color(shellFill))
        ctx.stroke(head, with: .color(shellStroke), lineWidth: 0.7)

        // Subtle hair cap
        var hair = Path()
        hair.move(to: p(-10.5, 13))
        hair.addQuadCurve(to: p(0, 1.5), control: p(-10, 2))
        hair.addQuadCurve(to: p(10.5, 13), control: p(10, 2))
        if isBack {
            hair.addQuadCurve(to: p(0, 22), control: p(8, 22))
            hair.addQuadCurve(to: p(-10.5, 13), control: p(-8, 22))
        } else {
            hair.addQuadCurve(to: p(0, 8), control: p(5, 7))
            hair.addQuadCurve(to: p(-10.5, 13), control: p(-5, 7))
        }
        hair.closeSubpath()
        ctx.fill(hair, with: .color(AppTheme.textTertiary.opacity(0.32)))

        // Unified sculpted torso + limbs silhouette
        var body = Path()
        body.move(to: p(-6.5, 29))
        body.addLine(to: p(-7, 38))
        body.addLine(to: p(-23, 43))
        // Left shoulder -> outer arm -> hand
        body.addQuadCurve(to: p(-35, 58), control: p(-35, 45))
        body.addLine(to: p(-37, 94))
        body.addLine(to: p(-43, 131))
        body.addQuadCurve(to: p(-45, 145), control: p(-47, 139))
        body.addQuadCurve(to: p(-37, 145), control: p(-40, 148))
        body.addLine(to: p(-34, 131))
        body.addLine(to: p(-26, 97))
        body.addLine(to: p(-22, 74))
        // Waist -> left leg -> foot
        body.addQuadCurve(to: p(-18, 122), control: p(-20, 100))
        body.addQuadCurve(to: p(-22, 164), control: p(-24, 140))
        body.addLine(to: p(-18, 198))
        body.addQuadCurve(to: p(-18, 226), control: p(-21, 212))
        body.addLine(to: p(-13, 260))
        body.addQuadCurve(to: p(-17, 272), control: p(-19, 268))
        body.addLine(to: p(-7, 272))
        body.addLine(to: p(-6, 260))
        body.addLine(to: p(-5, 200))
        body.addLine(to: p(-2, 142))
        // Crotch -> right leg -> foot
        body.addLine(to: p(2, 142))
        body.addLine(to: p(5, 200))
        body.addLine(to: p(6, 260))
        body.addLine(to: p(7, 272))
        body.addLine(to: p(17, 272))
        body.addQuadCurve(to: p(13, 260), control: p(19, 268))
        body.addLine(to: p(18, 226))
        body.addQuadCurve(to: p(18, 198), control: p(21, 212))
        body.addLine(to: p(22, 164))
        body.addQuadCurve(to: p(18, 122), control: p(24, 140))
        body.addQuadCurve(to: p(22, 74), control: p(20, 100))
        // Right inner arm -> hand -> outer arm -> right shoulder
        body.addLine(to: p(26, 97))
        body.addLine(to: p(34, 131))
        body.addLine(to: p(37, 145))
        body.addQuadCurve(to: p(45, 145), control: p(40, 148))
        body.addQuadCurve(to: p(43, 131), control: p(47, 139))
        body.addLine(to: p(37, 94))
        body.addLine(to: p(35, 58))
        body.addQuadCurve(to: p(23, 43), control: p(35, 45))
        body.addLine(to: p(7, 38))
        body.addLine(to: p(6.5, 29))
        body.closeSubpath()

        ctx.fill(body, with: .color(shellFill))
        ctx.stroke(body, with: .color(shellStroke), lineWidth: 0.7)
    }

    // MARK: - Front 10 Sculpted Subdivisions (3-Part Chest, Front/Side Delts, Outer/Inner Biceps, Abs, 3-Head Quads, Calves)
    private func drawFrontMuscles(ctx: GraphicsContext, cx: CGFloat, topY: CGFloat) {
        func p(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: cx + dx, y: topY + dy) }

        // Upper Traps collar (visible from front)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var trap = Path()
            trap.move(to: p(6.5 * sg, 36))
            trap.addLine(to: p(21 * sg, 43))
            trap.addLine(to: p(12 * sg, 44.5))
            trap.addLine(to: p(5.5 * sg, 41))
            trap.closeSubpath()
            fillMuscle(ctx, path: trap, muscle: .traps)
        }

        // 1. UPPER CHEST (上胸 — clavicular fan)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var upperPec = Path()
            upperPec.move(to: p(1.2 * sg, 45))
            upperPec.addLine(to: p(19.5 * sg, 44.5))
            upperPec.addQuadCurve(to: p(21 * sg, 53.5), control: p(22 * sg, 49))
            upperPec.addLine(to: p(1.2 * sg, 53.5))
            upperPec.closeSubpath()
            fillMuscle(ctx, path: upperPec, muscle: .upperChest)
        }

        // 2. MID CHEST (中胸 — sternal belly)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var midPec = Path()
            midPec.move(to: p(1.2 * sg, 54.8))
            midPec.addLine(to: p(21 * sg, 54.8))
            midPec.addQuadCurve(to: p(19.5 * sg, 64.5), control: p(22.5 * sg, 60))
            midPec.addLine(to: p(1.2 * sg, 64.5))
            midPec.closeSubpath()
            fillMuscle(ctx, path: midPec, muscle: .midChest)
        }

        // 3. LOWER CHEST (下胸 — sculpted costal lower crescent)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var lowerPec = Path()
            lowerPec.move(to: p(1.2 * sg, 65.8))
            lowerPec.addLine(to: p(19 * sg, 65.8))
            lowerPec.addQuadCurve(to: p(13.5 * sg, 73.5), control: p(18 * sg, 72.5))
            lowerPec.addQuadCurve(to: p(1.2 * sg, 71.5), control: p(6 * sg, 74.5))
            lowerPec.closeSubpath()
            fillMuscle(ctx, path: lowerPec, muscle: .lowerChest)
        }

        // 4. FRONT DELT (前束) & 5. SIDE DELT (中束)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var frontDelt = Path()
            frontDelt.move(to: p(21 * sg, 44.5))
            frontDelt.addQuadCurve(to: p(28.5 * sg, 62), control: p(28.5 * sg, 51))
            frontDelt.addLine(to: p(22 * sg, 65.5))
            frontDelt.addLine(to: p(21 * sg, 53))
            frontDelt.closeSubpath()
            fillMuscle(ctx, path: frontDelt, muscle: .frontDelt)

            var sideDelt = Path()
            sideDelt.move(to: p(24.5 * sg, 44))
            sideDelt.addQuadCurve(to: p(34.5 * sg, 62.5), control: p(35.5 * sg, 50))
            sideDelt.addLine(to: p(29 * sg, 64.5))
            sideDelt.addQuadCurve(to: p(24.5 * sg, 44), control: p(29.5 * sg, 54))
            sideDelt.closeSubpath()
            fillMuscle(ctx, path: sideDelt, muscle: .sideDelt)
        }

        // 6. BICEPS OUTER (二头外侧) & 7. BICEPS INNER (二头内侧)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var bInner = Path()
            bInner.move(to: p(22.5 * sg, 67))
            bInner.addLine(to: p(28.5 * sg, 66.5))
            bInner.addQuadCurve(to: p(30.5 * sg, 95.5), control: p(31.5 * sg, 81))
            bInner.addLine(to: p(26 * sg, 96))
            bInner.addQuadCurve(to: p(22.5 * sg, 67), control: p(23.5 * sg, 82))
            bInner.closeSubpath()
            fillMuscle(ctx, path: bInner, muscle: .bicepsInner)

            var bOuter = Path()
            bOuter.move(to: p(29 * sg, 66))
            bOuter.addLine(to: p(34.5 * sg, 65))
            bOuter.addQuadCurve(to: p(36 * sg, 94.5), control: p(37 * sg, 80))
            bOuter.addLine(to: p(31 * sg, 95.5))
            bOuter.addQuadCurve(to: p(29 * sg, 66), control: p(31.5 * sg, 81))
            bOuter.closeSubpath()
            fillMuscle(ctx, path: bOuter, muscle: .bicepsOuter)
        }

        // 8. FOREARMS (小臂)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var forearm = Path()
            forearm.move(to: p(26.5 * sg, 98.5))
            forearm.addLine(to: p(35.8 * sg, 97))
            forearm.addQuadCurve(to: p(41.5 * sg, 129), control: p(41 * sg, 111))
            forearm.addLine(to: p(34.8 * sg, 130))
            forearm.addQuadCurve(to: p(26.5 * sg, 98.5), control: p(29.5 * sg, 114))
            forearm.closeSubpath()
            fillMuscle(ctx, path: forearm, muscle: .forearms)
        }

        // 9. ABS (腹部 — 8-pack rectus abdominis + obliques)
        let rowY: [(CGFloat, CGFloat)] = [(76, 10), (88, 10), (100, 10.5), (112.5, 12)]
        for (y0, hRow) in rowY {
            for sign in [-1.0, 1.0] {
                let sg = CGFloat(sign)
                let rect = CGRect(
                    x: sg < 0 ? cx - 9.2 : cx + 1.2,
                    y: topY + y0,
                    width: 8.0,
                    height: hRow
                )
                fillMuscle(ctx, path: Path(roundedRect: rect, cornerRadius: 2.6), muscle: .abs)
            }
        }
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var oblique = Path()
            oblique.move(to: p(11 * sg, 76))
            oblique.addLine(to: p(18.5 * sg, 74))
            oblique.addQuadCurve(to: p(16.5 * sg, 119), control: p(19 * sg, 97))
            oblique.addLine(to: p(11 * sg, 119))
            oblique.closeSubpath()
            fillMuscle(ctx, path: oblique, muscle: .abs)
        }

        // 10. QUADS (股四头肌 — 3 sculpted heads: outer sweep + center rectus + inner VMO teardrop)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            // Outer vastus lateralis
            var outerQ = Path()
            outerQ.move(to: p(16 * sg, 129))
            outerQ.addQuadCurve(to: p(21 * sg, 162), control: p(23.5 * sg, 144))
            outerQ.addQuadCurve(to: p(16.5 * sg, 193), control: p(20.5 * sg, 178))
            outerQ.addLine(to: p(13 * sg, 191))
            outerQ.addQuadCurve(to: p(16 * sg, 129), control: p(16.5 * sg, 160))
            outerQ.closeSubpath()
            fillMuscle(ctx, path: outerQ, muscle: .quads)

            // Center rectus femoris
            var midQ = Path()
            midQ.move(to: p(10 * sg, 135))
            midQ.addLine(to: p(15 * sg, 134))
            midQ.addQuadCurve(to: p(12.5 * sg, 192), control: p(15.5 * sg, 164))
            midQ.addLine(to: p(8.5 * sg, 191))
            midQ.addQuadCurve(to: p(10 * sg, 135), control: p(8 * sg, 164))
            midQ.closeSubpath()
            fillMuscle(ctx, path: midQ, muscle: .quads)

            // Inner vastus medialis (teardrop)
            var innerQ = Path()
            innerQ.move(to: p(3.5 * sg, 142))
            innerQ.addLine(to: p(8.5 * sg, 141))
            innerQ.addLine(to: p(8 * sg, 194))
            innerQ.addQuadCurve(to: p(5.5 * sg, 195), control: p(4.5 * sg, 188))
            innerQ.addQuadCurve(to: p(3.5 * sg, 142), control: p(3 * sg, 168))
            innerQ.closeSubpath()
            fillMuscle(ctx, path: innerQ, muscle: .quads)
        }

        // Front-view Calves (小腿)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var calf = Path()
            calf.move(to: p(7.5 * sg, 206))
            calf.addLine(to: p(16.5 * sg, 206))
            calf.addQuadCurve(to: p(13.5 * sg, 254), control: p(20 * sg, 226))
            calf.addLine(to: p(8 * sg, 254))
            calf.addQuadCurve(to: p(7.5 * sg, 206), control: p(5.5 * sg, 226))
            calf.closeSubpath()
            fillMuscle(ctx, path: calf, muscle: .calves)
        }
    }

    // MARK: - Back 9 Sculpted Subdivisions (Traps, Rear Delts, Lats, Lower Back, Triceps, Upper/Lower Glutes, Hamstrings, Twin Calves)
    private func drawBackMuscles(ctx: GraphicsContext, cx: CGFloat, topY: CGFloat) {
        func p(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: cx + dx, y: topY + dy) }

        // 11. TRAPS (斜方肌 — classic kite/diamond)
        var traps = Path()
        traps.move(to: p(0, 35))
        traps.addLine(to: p(20, 44.5))
        traps.addQuadCurve(to: p(11, 68), control: p(16, 56))
        traps.addLine(to: p(0, 84))
        traps.addLine(to: p(-11, 68))
        traps.addQuadCurve(to: p(-20, 44.5), control: p(-16, 56))
        traps.closeSubpath()
        fillMuscle(ctx, path: traps, muscle: .traps)

        // 12. REAR DELTS (后束)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var rearDelt = Path()
            rearDelt.move(to: p(21 * sg, 45))
            rearDelt.addQuadCurve(to: p(34 * sg, 63), control: p(35.5 * sg, 50))
            rearDelt.addLine(to: p(22.5 * sg, 66))
            rearDelt.addQuadCurve(to: p(21 * sg, 45), control: p(20 * sg, 56))
            rearDelt.closeSubpath()
            fillMuscle(ctx, path: rearDelt, muscle: .rearDelt)
        }

        // 13. LATS & UPPER BACK (背阔肌 — wide V-taper wings)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var lat = Path()
            lat.move(to: p(12 * sg, 68))
            lat.addLine(to: p(22 * sg, 66.5))
            lat.addQuadCurve(to: p(16.5 * sg, 108), control: p(24.5 * sg, 88))
            lat.addLine(to: p(5 * sg, 104))
            lat.addLine(to: p(1.5 * sg, 85))
            lat.closeSubpath()
            fillMuscle(ctx, path: lat, muscle: .lats)
        }

        // 14. LOWER BACK (下背 — twin lumbar erector columns)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var erector = Path()
            erector.move(to: p(1.2 * sg, 104))
            erector.addLine(to: p(13.5 * sg, 107))
            erector.addLine(to: p(14.5 * sg, 124.5))
            erector.addLine(to: p(1.2 * sg, 124.5))
            erector.closeSubpath()
            fillMuscle(ctx, path: erector, muscle: .lowerBack)
        }

        // 15. TRICEPS (三头 — horseshoe lateral + long head)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var triLong = Path()
            triLong.move(to: p(23 * sg, 67))
            triLong.addLine(to: p(28.5 * sg, 66.5))
            triLong.addLine(to: p(30.5 * sg, 95.5))
            triLong.addLine(to: p(26 * sg, 96))
            triLong.closeSubpath()
            fillMuscle(ctx, path: triLong, muscle: .triceps)

            var triLat = Path()
            triLat.move(to: p(29 * sg, 66))
            triLat.addLine(to: p(34.5 * sg, 65))
            triLat.addQuadCurve(to: p(36 * sg, 94.5), control: p(37 * sg, 80))
            triLat.addLine(to: p(31 * sg, 95.5))
            triLat.closeSubpath()
            fillMuscle(ctx, path: triLat, muscle: .triceps)

            // Back Forearms
            var forearm = Path()
            forearm.move(to: p(26.5 * sg, 98.5))
            forearm.addLine(to: p(35.8 * sg, 97))
            forearm.addQuadCurve(to: p(41.5 * sg, 129), control: p(41 * sg, 111))
            forearm.addLine(to: p(34.8 * sg, 130))
            forearm.closeSubpath()
            fillMuscle(ctx, path: forearm, muscle: .forearms)
        }

        // 16. UPPER GLUTES (上臀 — gluteus medius fan) & 17. LOWER GLUTES (下臀 — gluteus maximus)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var uGlute = Path()
            uGlute.move(to: p(1.2 * sg, 126.5))
            uGlute.addLine(to: p(17.5 * sg, 126))
            uGlute.addQuadCurve(to: p(20.5 * sg, 139.5), control: p(21 * sg, 133))
            uGlute.addLine(to: p(1.2 * sg, 139.5))
            uGlute.closeSubpath()
            fillMuscle(ctx, path: uGlute, muscle: .upperGlutes)

            var lGlute = Path()
            lGlute.move(to: p(1.2 * sg, 140.8))
            lGlute.addLine(to: p(20.5 * sg, 140.8))
            lGlute.addQuadCurve(to: p(17 * sg, 157), control: p(21.5 * sg, 151))
            lGlute.addQuadCurve(to: p(1.2 * sg, 154), control: p(9 * sg, 159))
            lGlute.closeSubpath()
            fillMuscle(ctx, path: lGlute, muscle: .lowerGlutes)
        }

        // 18. HAMSTRINGS (腘绳肌 — dual medial/lateral bellies)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var hOuter = Path()
            hOuter.move(to: p(11 * sg, 159))
            hOuter.addLine(to: p(18 * sg, 159))
            hOuter.addQuadCurve(to: p(16.5 * sg, 197), control: p(20.5 * sg, 178))
            hOuter.addLine(to: p(11.5 * sg, 197))
            hOuter.closeSubpath()
            fillMuscle(ctx, path: hOuter, muscle: .hamstrings)

            var hInner = Path()
            hInner.move(to: p(4 * sg, 158))
            hInner.addLine(to: p(10 * sg, 159))
            hInner.addLine(to: p(10.5 * sg, 197))
            hInner.addLine(to: p(6 * sg, 197))
            hInner.closeSubpath()
            fillMuscle(ctx, path: hInner, muscle: .hamstrings)
        }

        // 19. CALVES (小腿 — twin gastrocnemius heads)
        for sign in [-1.0, 1.0] {
            let sg = CGFloat(sign)
            var cOuter = Path()
            cOuter.move(to: p(12.5 * sg, 204))
            cOuter.addQuadCurve(to: p(18.5 * sg, 224), control: p(20 * sg, 212))
            cOuter.addQuadCurve(to: p(13.5 * sg, 248), control: p(18 * sg, 238))
            cOuter.addLine(to: p(12 * sg, 248))
            cOuter.closeSubpath()
            fillMuscle(ctx, path: cOuter, muscle: .calves)

            var cInner = Path()
            cInner.move(to: p(11.5 * sg, 204))
            cInner.addQuadCurve(to: p(6 * sg, 224), control: p(5.5 * sg, 212))
            cInner.addQuadCurve(to: p(9.5 * sg, 248), control: p(6.5 * sg, 238))
            cInner.addLine(to: p(11.5 * sg, 248))
            cInner.closeSubpath()
            fillMuscle(ctx, path: cInner, muscle: .calves)
        }
    }

    private func fillMuscle(_ ctx: GraphicsContext, path: Path, muscle: MuscleGroup) {
        ctx.fill(path, with: .color(color(for: muscle)))
        let isSel = selectedMuscle == muscle
        ctx.stroke(
            path,
            with: .color(isSel ? AppTheme.ink : AppTheme.card),
            lineWidth: isSel ? 1.4 : 0.9
        )
    }

    // MARK: - Collision-Free Exact Leader Lines with Target Anchor Dots
    private func drawExactLeaderLines(ctx: GraphicsContext, frontCX: CGFloat, backCX: CGFloat, w: CGFloat, topY: CGFloat) {
        let lineColor = AppTheme.textTertiary.opacity(0.36)
        func fp(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: frontCX + dx, y: topY + dy) }
        func bp(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: backCX + dx, y: topY + dy) }

        let routes: [[CGPoint]] = [
            // Front-Left
            [CGPoint(x: 34, y: 52), CGPoint(x: frontCX - 28, y: 52), fp(-10, 49)],          // 上胸
            [CGPoint(x: 34, y: 72), CGPoint(x: frontCX - 28, y: 72), fp(-11, 59)],          // 中胸
            [CGPoint(x: 34, y: 92), CGPoint(x: frontCX - 28, y: 92), fp(-10, 69)],          // 下胸
            [CGPoint(x: 39, y: 116), fp(-32, 81)],                                          // 二头外
            [CGPoint(x: 39, y: 136), fp(-26, 88)],                                          // 二头内
            [CGPoint(x: 34, y: 168), CGPoint(x: frontCX - 24, y: 168), fp(-6, 115)],        // 腹部 (routes cleanly under left hand!)
            [CGPoint(x: 34, y: 206), fp(-14, 168)],                                         // 股四

            // Center Corridor (staggered, zero crossing)
            [CGPoint(x: w * 0.495 - 14, y: 46), fp(24, 52)],                                // 前束
            [CGPoint(x: w * 0.495 - 14, y: 66), fp(31, 56)],                                // 中束
            [CGPoint(x: w * 0.51 + 14, y: 88), bp(-28, 56)],                                // 后束
            [CGPoint(x: w * 0.51 + 14, y: 110), bp(-29, 82)],                               // 三头
            [CGPoint(x: w * 0.495 - 14, y: 134), fp(35, 113)],                              // 小臂
            [CGPoint(x: w * 0.51 + 14, y: 162), CGPoint(x: backCX - 26, y: 162), bp(-8, 115)], // 下背 (routes cleanly under back-left hand!)
            [CGPoint(x: w * 0.50 - 14, y: 252), fp(13, 232)],                               // 小腿

            // Back-Right
            [CGPoint(x: w - 34, y: 54), bp(10, 48)],                                        // 斜方
            [CGPoint(x: w - 34, y: 96), bp(16, 84)],                                        // 背阔
            [CGPoint(x: w - 34, y: 148), bp(14, 134)],                                      // 上臀
            [CGPoint(x: w - 34, y: 170), bp(14, 149)],                                      // 下臀
            [CGPoint(x: w - 34, y: 206), bp(13, 178)]                                       // 腘绳
        ]

        for pts in routes where pts.count >= 2 {
            var path = Path()
            path.move(to: pts[0])
            for pt in pts.dropFirst() {
                path.addLine(to: pt)
            }
            ctx.stroke(path, with: .color(lineColor), style: StrokeStyle(lineWidth: 0.75, lineCap: .round, lineJoin: .round))

            // Subtle target dot on the exact muscle belly
            let target = pts.last!
            let dot = Path(ellipseIn: CGRect(x: target.x - 1.8, y: target.y - 1.8, width: 3.6, height: 3.6))
            ctx.fill(dot, with: .color(AppTheme.card))
            ctx.stroke(dot, with: .color(AppTheme.textSecondary.opacity(0.65)), lineWidth: 0.8)
        }
    }
}
