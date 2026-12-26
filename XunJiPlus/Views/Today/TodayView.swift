import SwiftUI

enum TrainingHomeSegment: String, CaseIterable, Identifiable {
    case official = "官方计划"
    case personal = "个人模版"
    case aiPlan = "个人计划(AI)"

    var id: String { rawValue }
}

/// 1:1 Replica of XunJi's "训练" Home Screen:
/// - Top right "朋友" + 4-dot Quick Tools Grid
/// - Collapsible "饮食记录" Card (Calorie header + 4 pastel rings w/ top dots + 6 quick action icons)
/// - 3-Tab Underline Switcher: 官方计划 | 个人模版 | 个人计划(AI)
/// - 2-Column "我的模版集" Cards with blue gear icon + exercise summary list
/// - Seamless integration of XunJiPlus CoreML Readiness & Anti-Quit AI Rescue inside "个人计划(AI)"
struct TodayView: View {
    @EnvironmentObject var store: AppStore

    @State private var activeSegment: TrainingHomeSegment = .personal
    @State private var templatesExpanded: Bool = true
    @State private var showQuickToolsSheet: Bool = false
    @State private var showFriendsSheet: Bool = false
    @State private var showQuickWeightSheet: Bool = false
    @State private var showNewTemplateSheet: Bool = false
    @State private var inspectingTemplate: WorkoutTemplatePreset? = nil
    @State private var showReadinessDetail: Bool = false
    @State private var waterToastVisible: Bool = false

    @State private var quickWeight: Double = 68.4
    @State private var quickSleep: Double = 7.0
    @State private var newTemplateTitle: String = ""

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    topActionBar

                    if store.dietCardVisible {
                        dietRecordSection
                    } else {
                        restoreDietBar
                    }

                    segmentHeaderRow

                    switch activeSegment {
                    case .personal:
                        personalTemplatesSection
                    case .official:
                        officialPlansSection
                    case .aiPlan:
                        aiPersonalPlanSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 108)
            }

            if waterToastVisible {
                VStack {
                    Text("已记录饮水 +250 ml（今日 \(store.todayWaterMl) ml）")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(AppTheme.macroWater))
                        .padding(.top, 12)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showFriendsSheet) {
            friendsSheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showQuickToolsSheet) {
            quickToolsSheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showQuickWeightSheet) {
            quickWeightEntrySheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showNewTemplateSheet) {
            saveTemplateSheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $inspectingTemplate) { tpl in
            templateDetailSheet(tpl)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showReadinessDetail) {
            CoreMLReadinessDetailSheet()
                .environmentObject(store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Top Right Bar ("朋友" + 4-Dot Grid)
    private var topActionBar: some View {
        HStack {
            Spacer()
            HStack(spacing: 18) {
                Button {
                    showFriendsSheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 16, weight: .semibold))
                        Text("朋友")
                            .font(.system(size: 15, weight: .medium))
                    }
                    .foregroundStyle(AppTheme.textPrimary)
                }

                Button {
                    showQuickToolsSheet = true
                } label: {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Exact XunJi "饮食记录" Card (4 Pastel Rings + 6 Quick Buttons)
    private var dietRecordSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("饮食记录")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        store.dietCardVisible = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.07)))
                }
            }

            VStack(spacing: 14) {
                // Tappable calorie & 4-ring header -> opens full DietView (AI Photo Scan + Gap Fillers)
                Button {
                    store.isDietSheetPresented = true
                } label: {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(String(store.totalCaloriesToday))
                                .font(.system(size: 18, weight: .bold).monospacedDigit())
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("/ 目标 \(String(store.nutritionTargets.calories)) 大卡")
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                            HStack(spacing: 3) {
                                Image(systemName: "camera.viewfinder")
                                    .font(.caption2)
                                Text("AI识图/补缺口")
                                    .font(.caption2.weight(.medium))
                            }
                            .foregroundStyle(AppTheme.accent)
                        }

                        HStack(spacing: 8) {
                            macroMiniRing(
                                value: Int(store.totalProteinToday),
                                target: Int(store.nutritionTargets.proteinG),
                                label: "蛋白(g)",
                                color: AppTheme.macroProtein
                            )
                            macroMiniRing(
                                value: Int(store.totalCarbsToday),
                                target: Int(store.nutritionTargets.carbsG),
                                label: "碳水(g)",
                                color: AppTheme.macroCarbs
                            )
                            macroMiniRing(
                                value: Int(store.totalFatToday),
                                target: Int(store.nutritionTargets.fatG),
                                label: "脂肪(g)",
                                color: AppTheme.macroFat
                            )
                            macroMiniRing(
                                value: store.todayWaterMl,
                                target: store.nutritionTargets.waterMl,
                                label: "饮水(ml)",
                                color: AppTheme.macroWater
                            )
                        }
                    }
                }
                .buttonStyle(.plain)

                Divider().opacity(0.28)

                // Exact 6 Quick Action Buttons Row
                HStack(spacing: 0) {
                    quickDietIcon(title: "早餐", systemImage: "square.tophalf.filled") {
                        store.isDietSheetPresented = true
                    }
                    quickDietIcon(title: "午餐", systemImage: "fork.knife") {
                        store.isDietSheetPresented = true
                    }
                    quickDietIcon(title: "晚餐", systemImage: "bell") {
                        store.isDietSheetPresented = true
                    }
                    quickDietIcon(title: "加餐", systemImage: "leaf") {
                        store.isDietSheetPresented = true
                    }
                    quickDietIcon(title: "饮水", systemImage: "cup.and.saucer") {
                        store.addWater(ml: 250)
                        withAnimation(.spring(response: 0.3)) { waterToastVisible = true }
                        Task {
                            try? await Task.sleep(nanoseconds: 1_800_000_000)
                            withAnimation { waterToastVisible = false }
                        }
                    }
                    quickDietIcon(title: "记体重", systemImage: "scalemass") {
                        quickWeight = store.latestBodyMetric.weightKg
                        quickSleep = store.latestBodyMetric.sleepHours
                        showQuickWeightSheet = true
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(AppTheme.card)
                    .shadow(color: .black.opacity(0.03), radius: 10, y: 3)
            )
        }
    }

    private var restoreDietBar: some View {
        Button {
            withAnimation { store.dietCardVisible = true }
        } label: {
            HStack {
                Label("展开今日饮食记录（\(store.totalCaloriesToday) / \(store.nutritionTargets.calories) 大卡）", systemImage: "fork.knife")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.card))
        }
    }

    private func macroMiniRing(value: Int, target: Int, label: String, color: Color) -> some View {
        let ratio = target > 0 ? Double(value) / Double(target) : 0
        let pct = Int(min(ratio * 100.0, 999).rounded())
        return VStack(spacing: 6) {
            ZStack {
                // Soft pastel outer halo
                Circle()
                    .stroke(color.opacity(0.14), lineWidth: 8)
                Circle()
                    .stroke(color.opacity(0.24), lineWidth: 4.5)
                Circle()
                    .trim(from: 0, to: min(max(ratio, 0.01), 1.0))
                    .stroke(color, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                // Signature 12-o'clock top colored dot
                Circle()
                    .fill(color)
                    .frame(width: 4.5, height: 4.5)
                    .offset(y: -33)

                VStack(spacing: 1) {
                    Text(String(value))
                        .font(.system(size: 14, weight: .bold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("\(String(value))/\(String(target))")
                        .font(.system(size: 8.5).monospacedDigit())
                        .foregroundStyle(AppTheme.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .padding(.horizontal, 4)
            }
            .frame(width: 66, height: 66)

            VStack(spacing: 1) {
                Text(label)
                    .font(.system(size: 11.5))
                    .foregroundStyle(AppTheme.textSecondary)
                Text("\(pct)%")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func quickDietIcon(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(height: 22)
                Text(title)
                    .font(.system(size: 11.5))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 3-Tab Bold Underline Switcher ("官方计划 | 个人模版 | 个人计划(AI)")
    private var segmentHeaderRow: some View {
        HStack(alignment: .bottom, spacing: 22) {
            ForEach(TrainingHomeSegment.allCases) { seg in
                let active = activeSegment == seg
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        activeSegment = seg
                    }
                } label: {
                    VStack(spacing: 6) {
                        Text(seg.rawValue)
                            .font(.system(size: active ? 22 : 16, weight: active ? .bold : .medium))
                            .foregroundStyle(active ? AppTheme.textPrimary : AppTheme.textSecondary)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(active ? AppTheme.accentBright : Color.clear)
                            .frame(width: 22, height: 3.5)
                    }
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    // MARK: - Exact XunJi "我的模版集(N)" 2-Column Grid
    private var personalTemplatesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        templatesExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: templatesExpanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                        Text("我的模版集(\(store.personalTemplates.count))")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    newTemplateTitle = ""
                    showNewTemplateSheet = true
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(AppTheme.accentBright)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(AppTheme.accentBright.opacity(0.12)))
                }
            }

            if templatesExpanded {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(store.personalTemplates) { tpl in
                        templateGridCard(tpl)
                    }
                }
            }
        }
    }

    // MARK: - Official Split Plans 2-Column Grid
    private var officialPlansSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("经典分化计划(\(SampleData.officialTemplates.count))")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("点击卡片直接开练")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textTertiary)
            }

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(SampleData.officialTemplates) { tpl in
                    templateGridCard(tpl)
                }
            }
        }
    }

    private func templateGridCard(_ tpl: WorkoutTemplatePreset) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 6) {
                Text(tpl.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                Spacer()
                Button {
                    inspectingTemplate = tpl
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(AppTheme.accentBright)
                }
            }

            Text(tpl.exerciseSummaryText)
                .font(.system(size: 13.5))
                .foregroundStyle(AppTheme.textSecondary)
                .lineSpacing(4)
                .lineLimit(4)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 144, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: .black.opacity(0.025), radius: 8, y: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .onTapGesture {
            store.applyWorkoutTemplate(tpl, openLogger: true)
        }
    }

    // MARK: - "个人计划(AI)" — CoreML Readiness + Anti-Quit Rescue + AI Strategy Note
    private var aiPersonalPlanSection: some View {
        let r = store.readinessAssessment
        return VStack(spacing: 14) {
            // CoreML Readiness & Overtraining Card
            Button {
                showReadinessDetail = true
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        CircularProgressRing(
                            progress: Double(r.score) / 100.0,
                            color: r.score < 65 ? AppTheme.amber : AppTheme.accent,
                            lineWidth: 6
                        )
                        .frame(width: 56, height: 56)
                        Text("\(r.score)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.textPrimary)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(r.statusTitle)
                                .font(.subheadline.bold())
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("CoreML")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(AppTheme.accent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(AppTheme.accent.opacity(0.12)))
                        }
                        Text("过劳风险 \(r.overtrainingRiskPercent)% · 昨晚睡眠 \(String(format: "%.1f", store.latestBodyMetric.sleepHours))h")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                        Text("点击查看 5 维端侧模型输入特征 ›")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.accent)
                    }
                    Spacer()
                }
                .glassCard(cornerRadius: 18, padding: 16)
            }
            .buttonStyle(.plain)

            // AI Hero Workout Plan Card (with Coach Note + Anti-Quit Rescue Sync!)
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    Image("HeroWorkout")
                        .resizable()
                        .scaledToFill()
                        .frame(height: 148)
                        .clipped()
                        .overlay(
                            LinearGradient(
                                colors: [.clear, .black.opacity(0.72)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(store.todayPlan.isRescueMode ? "反摆烂轻量恢复" : "AI 个性化今日计划")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))
                            Text("连续 \(store.streakDays) 天")
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(AppTheme.accentBright))
                        }
                        Text(store.todayPlan.title)
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        Text("\(store.todayPlan.items.count) 个动作 · 约 \(store.todayPlan.estimatedMinutes) 分钟")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.82))
                    }
                    .padding(16)
                }

                VStack(alignment: .leading, spacing: 14) {
                    // AI Strategy / Empathy Coach Note (now always visible!)
                    if !store.todayPlan.coachNote.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: store.todayPlan.isRescueMode ? "heart.fill" : "sparkles")
                                .font(.caption)
                                .foregroundStyle(store.todayPlan.isRescueMode ? AppTheme.coral : AppTheme.accent)
                                .padding(.top, 2)
                            Text(store.todayPlan.coachNote)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineSpacing(3)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill((store.todayPlan.isRescueMode ? AppTheme.coral : AppTheme.accent).opacity(0.08))
                        )
                    }

                    VStack(spacing: 9) {
                        ForEach(store.todayPlan.items) { item in
                            HStack {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.caption)
                                    .foregroundStyle(item.isCompleted ? AppTheme.accent : AppTheme.textTertiary)
                                Text(item.exerciseName)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                Text("\(item.targetSets) 组 · \(item.targetReps)")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                    }

                    Button {
                        store.isActiveWorkoutPresented = true
                    } label: {
                        Text(store.todayPlan.isRescueMode ? "开始 12 分钟保底微训练" : "开始今日训练")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 13).fill(AppTheme.accentBright))
                    }

                    HStack {
                        Button {
                            Task {
                                if store.todayPlan.isRescueMode {
                                    await store.regenerateSmartPlan()
                                } else {
                                    await store.triggerAntiQuitRescueMode()
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                if store.isRefreshingPlan {
                                    ProgressView().scaleEffect(0.7)
                                }
                                Text(store.todayPlan.isRescueMode ? "恢复完整力量计划" : "今天太累了？切换 12 分钟拉伸")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(store.todayPlan.isRescueMode ? AppTheme.accent : AppTheme.textSecondary)
                            }
                        }
                        .disabled(store.isRefreshingPlan)

                        Spacer()

                        if !store.todayPlan.isRescueMode {
                            Button {
                                Task { await store.regenerateSmartPlan() }
                            } label: {
                                Label("AI 重排", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(AppTheme.accent)
                            }
                            .disabled(store.isRefreshingPlan)
                        }
                    }
                }
                .padding(16)
            }
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(AppTheme.card)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border, lineWidth: 0.6))
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    // MARK: - Supporting Sheets
    private var quickToolsSheet: some View {
        NavigationStack {
            List {
                Section("AI 核心助手") {
                    Button {
                        showQuickToolsSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            store.isVoiceSheetPresented = true
                        }
                    } label: {
                        Label("AI 语音胶囊（一句话记组 / 饮食 / 体重）", systemImage: "mic.fill")
                            .foregroundStyle(AppTheme.accent)
                    }
                    Button {
                        showQuickToolsSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            store.isFormCheckPresented = true
                        }
                    } label: {
                        Label("AI 动作视频骨骼纠错（Vision 19 关键点）", systemImage: "figure.strengthtraining.traditional")
                            .foregroundStyle(AppTheme.accent)
                    }
                }
                Section("力量工具") {
                    Button {
                        showQuickToolsSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            store.isPlateCalcPresented = true
                        }
                    } label: {
                        Label("杠铃配片计算器", systemImage: "scalemass")
                    }
                    Button {
                        showQuickToolsSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            store.isSettingsPresented = true
                        }
                    } label: {
                        Label("外观主题与智谱 AI 设置", systemImage: "slider.horizontal.3")
                    }
                }
            }
            .navigationTitle("快捷工具")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { showQuickToolsSheet = false }
                }
            }
        }
    }

    private var friendsSheet: some View {
        NavigationStack {
            List {
                Section("我的训练搭子（本周容量榜）") {
                    friendRow(name: "\(store.userProfile.nickname)（我）", volume: Int(store.weeklyVolumeKg), streak: store.streakDays, highlight: true)
                    friendRow(name: "陈同学 · 卧推 80kg", volume: 26420, streak: 21, highlight: false)
                    friendRow(name: "林学长 · 深蹲党", volume: 21850, streak: 9, highlight: false)
                }
                Section("分享我的训记ID") {
                    HStack {
                        Text("训记ID")
                        Spacer()
                        Text(store.userProfile.xunjiID)
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
            .navigationTitle("训练搭子")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { showFriendsSheet = false }
                }
            }
        }
    }

    private func friendRow(name: String, volume: Int, streak: Int, highlight: Bool) -> some View {
        HStack {
            Circle()
                .fill(highlight ? AppTheme.accent : AppTheme.cardElevated)
                .frame(width: 34, height: 34)
                .overlay(
                    Text(String(name.prefix(1)))
                        .font(.subheadline.bold())
                        .foregroundStyle(highlight ? .white : AppTheme.textPrimary)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.weight(.semibold))
                Text("连续打卡 \(streak) 天").font(.caption2).foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
            Text("\(volume) kg")
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(highlight ? AppTheme.accent : AppTheme.textPrimary)
        }
    }

    private var quickWeightEntrySheet: some View {
        NavigationStack {
            Form {
                Section("快速记录今日体重与睡眠") {
                    Stepper("体重：\(String(format: "%.1f", quickWeight)) kg", value: $quickWeight, in: 35...150, step: 0.1)
                    Stepper("昨晚睡眠：\(String(format: "%.1f", quickSleep)) 小时", value: $quickSleep, in: 3...12, step: 0.5)
                }
            }
            .navigationTitle("记体重")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { showQuickWeightSheet = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        store.logBodyMetric(weightKg: quickWeight, sleepHours: quickSleep, soreness: store.latestBodyMetric.sorenessLevel)
                        showQuickWeightSheet = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var saveTemplateSheet: some View {
        NavigationStack {
            Form {
                Section("将当前训练保存为新模版") {
                    TextField("模版名称（如：推日 · 胸肩强化）", text: $newTemplateTitle)
                    Text("将包含当前正在进行的 \(store.groupedActiveExercises.count) 个动作与组数配置。")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .navigationTitle("新建个人模版")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { showNewTemplateSheet = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        store.saveCurrentWorkoutAsTemplate(title: newTemplateTitle)
                        showNewTemplateSheet = false
                    }
                    .disabled(newTemplateTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func templateDetailSheet(_ tpl: WorkoutTemplatePreset) -> some View {
        NavigationStack {
            List {
                Section("模版动作清单（共 \(tpl.exercises.count) 个动作 · 约 \(tpl.estimatedMinutes) 分钟）") {
                    ForEach(tpl.exercises) { item in
                        HStack {
                            Text(item.name)
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(item.sets) 组 × \(item.reps) 次 · \(Int(item.weight))kg")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
                Section {
                    Button {
                        inspectingTemplate = nil
                        store.applyWorkoutTemplate(tpl, openLogger: true)
                    } label: {
                        Label("载入此模版开始训练", systemImage: "play.fill")
                            .foregroundStyle(AppTheme.accent)
                            .fontWeight(.semibold)
                    }
                    if !tpl.isOfficial {
                        Button("删除此模版", role: .destructive) {
                            store.deletePersonalTemplate(id: tpl.id)
                            inspectingTemplate = nil
                        }
                    }
                }
            }
            .navigationTitle(tpl.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { inspectingTemplate = nil }
                }
            }
        }
    }
}

/// Reusable CoreML Readiness Detail Sheet displaying all 5 live on-device input features.
struct CoreMLReadinessDetailSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let r = store.readinessAssessment
        let inp = store.readinessInputs

        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 18) {
                            ZStack {
                                CircularProgressRing(
                                    progress: Double(r.score) / 100.0,
                                    color: r.score < 65 ? AppTheme.amber : AppTheme.accent,
                                    lineWidth: 8
                                )
                                .frame(width: 74, height: 74)
                                Text("\(r.score)")
                                    .font(.title2.bold())
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(r.statusTitle)
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("过劳风险 \(r.overtrainingRiskPercent)%")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(r.score < 65 ? AppTheme.amber : AppTheme.accent)
                                Text(r.modelSource)
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                        .glassCard(cornerRadius: 18, padding: 16)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("端侧 CoreML 实时输入特征（5 维）")
                                .font(.subheadline.bold())
                                .foregroundStyle(AppTheme.textPrimary)

                            featureRow("昨晚睡眠时长", value: String(format: "%.1f 小时", inp.sleepHours))
                            featureRow("主观肌肉酸痛", value: "\(inp.sorenessLevel) / 5 级")
                            featureRow("近 7 天训练容量", value: "\(Int(inp.weeklyVolumeKg)) kg")
                            featureRow("今日蛋白达标率", value: "\(Int((inp.proteinRatio * 100).rounded()))%")
                            featureRow("近 7 天活跃连训", value: "\(inp.consecutiveDays) 天")
                        }
                        .glassCard(cornerRadius: 18, padding: 16)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("智能恢复建议")
                                .font(.subheadline.bold())
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(r.recommendation)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineSpacing(4)

                            if let warning = r.warningMessage {
                                Text(warning)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.amber)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.amber.opacity(0.10)))
                            }
                        }
                        .glassCard(cornerRadius: 18, padding: 16)
                    }
                    .padding(18)
                }
            }
            .navigationTitle("身体准备度 · CoreML")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func featureRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}
