import SwiftUI

enum StatsRange: String, CaseIterable, Identifiable {
    case week = "周"
    case month = "月"
    case year = "年"

    var id: String { rawValue }
    var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .year: return 365
        }
    }
    var caption: String {
        switch self {
        case .week: return "近 7 天"
        case .month: return "近 30 天"
        case .year: return "今年累计"
        }
    }
}

enum BodySubTab: String, CaseIterable {
    case history = "历史"
    case stats = "统计"
}

/// XunJi-style Dual-Tab "历史 | 统计" Analytics, Calendar, 19-Muscle Heatmap & Body Measurements.
struct BodyView: View {
    @EnvironmentObject var store: AppStore

    @State private var subTab: BodySubTab = .stats
    @State private var selectedRange: StatsRange = .week
    @State private var selectedMuscle: MuscleGroup = .midChest
    @State private var showWeightLogSheet: Bool = false
    @State private var showDiagnosisSheet: Bool = false

    @State private var inputWeight: Double = 68.3
    @State private var inputBodyFat: Double = 17.0
    @State private var inputSleep: Double = 7.0
    @State private var inputSoreness: Int = 2
    @State private var inputChest: Double = 96.5
    @State private var inputWaist: Double = 78.2
    @State private var inputArm: Double = 34.8
    @State private var inputThigh: Double = 55.8

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "M/d"
        return f
    }()

    private let fullDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "M月d日 · EEEE"
        f.locale = Locale(identifier: "zh_CN")
        return f
    }()

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // XunJi Signature Top "历史 | 统计" Underline Switcher
                        topModeSwitcher

                        if subTab == .stats {
                            statsContent
                        } else {
                            historyContent
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(subTab == .stats ? "数据统计" : "训练历史")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let m = store.latestBodyMetric
                        inputWeight = m.weightKg
                        inputBodyFat = m.bodyFatPercent ?? 17.0
                        inputSleep = m.sleepHours
                        inputSoreness = m.sorenessLevel
                        inputChest = m.chestCm ?? 96.5
                        inputWaist = m.waistCm ?? 78.2
                        inputArm = m.armCm ?? 34.8
                        inputThigh = m.thighCm ?? 55.8
                        showWeightLogSheet = true
                    } label: {
                        Text("记数据")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
            .sheet(isPresented: $showWeightLogSheet) {
                weightEntrySheet
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showDiagnosisSheet) {
                diagnosisSheet
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Top "历史 | 统计" Underline Switcher
    private var topModeSwitcher: some View {
        HStack(spacing: 40) {
            ForEach(BodySubTab.allCases, id: \.self) { tab in
                let active = subTab == tab
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        subTab = tab
                    }
                } label: {
                    VStack(spacing: 6) {
                        Text(tab.rawValue)
                            .font(.subheadline.weight(active ? .bold : .medium))
                            .foregroundStyle(active ? AppTheme.textPrimary : AppTheme.textSecondary)
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(active ? AppTheme.accent : Color.clear)
                            .frame(width: 24, height: 3)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Stats Mode
    @ViewBuilder
    private var statsContent: some View {
        Picker("统计周期", selection: $selectedRange) {
            ForEach(StatsRange.allCases) { r in
                Text(r.rawValue).tag(r)
            }
        }
        .pickerStyle(.segmented)

        // 19-Subdivision Anatomical Muscle Heatmap (#2)
        MuscleHeatmapView(
            statuses: store.muscleRecoveryStatuses(rangeDays: selectedRange.days),
            rangeTitle: selectedRange.caption,
            selectedMuscle: $selectedMuscle
        )

        // XunJi Signature "组数对比" (Last Week vs This Week)
        WeeklySetsComparisonCard(comparisons: store.weeklyRegionSetComparisons())

        // Weight & Bench 1RM Curves
        SmoothTrendChart(
            title: "体重趋势",
            subtitle: "近 4 周记录",
            unit: "kg",
            values: store.bodyMetrics.map(\.weightKg),
            labels: store.bodyMetrics.map { dateFormatter.string(from: $0.date) },
            accentColor: AppTheme.ink
        )

        let benchPts = store.benchProgressionPoints()
        SmoothTrendChart(
            title: "卧推估算 1RM",
            subtitle: "力量进阶曲线",
            unit: "kg",
            values: benchPts.map(\.1),
            labels: benchPts.map { dateFormatter.string(from: $0.0) },
            accentColor: AppTheme.accent
        )

        Button {
            showDiagnosisSheet = true
            Task { await store.refreshBodyDiagnosis() }
        } label: {
            HStack {
                Label("AI 阶段体测分析", systemImage: "sparkles")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textTertiary)
            }
            .glassCard(cornerRadius: 16, padding: 16)
        }
    }

    // MARK: - History Mode (Calendar + Body Measurements + Session Logs)
    @ViewBuilder
    private var historyContent: some View {
        TrainingCalendarCard(trainedDays: store.trainedDayNumbers(inMonthContaining: Date()))

        bodyMeasurementsCard

        VStack(alignment: .leading, spacing: 12) {
            Text("近期训练记录")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(store.historicalSessions.sorted(by: { $0.date > $1.date })) { session in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(session.title)
                                .font(.subheadline.bold())
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(fullDateFormatter.string(from: session.date))
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(Int(session.totalVolumeKg)) kg")
                                .font(.subheadline.bold().monospacedDigit())
                                .foregroundStyle(AppTheme.accent)
                            Text("\(session.sets.count) 组 · \(session.durationMinutes) 分钟")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    Divider().opacity(0.3)

                    let exerciseNames = Array(NSOrderedSet(array: session.sets.map(\.exerciseName))).compactMap { $0 as? String }
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(exerciseNames, id: \.self) { ex in
                            let exSets = session.sets.filter { $0.exerciseName == ex }
                            if let best = exSets.max(by: { $0.weightKg < $1.weightKg }) {
                                HStack {
                                    Text(ex)
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Spacer()
                                    Text("\(exSets.count)组 · 最高 \(String(format: "%.1f", best.weightKg).replacingOccurrences(of: ".0", with: ""))kg × \(best.reps)")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                            }
                        }
                    }
                }
                .glassCard(cornerRadius: 16, padding: 15)
            }
        }
    }

    private var bodyMeasurementsCard: some View {
        let m = store.latestBodyMetric
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("身体围度")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                if let fat = m.bodyFatPercent {
                    Text("体脂 \(String(format: "%.1f", fat))%")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.accent)
                }
            }

            HStack(spacing: 10) {
                measurePill("胸围", value: m.chestCm ?? 96.5)
                measurePill("腰围", value: m.waistCm ?? 78.2)
                measurePill("臂围", value: m.armCm ?? 34.8)
                measurePill("腿围", value: m.thighCm ?? 55.8)
            }
        }
        .glassCard(cornerRadius: 18, padding: 16)
    }

    private func measurePill(_ label: String, value: Double) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
            Text(String(format: "%.1f", value))
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
            Text("cm")
                .font(.system(size: 9))
                .foregroundStyle(AppTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.cardElevated))
    }

    private var diagnosisSheet: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 14) {
                    if store.isLoadingBodyDiagnosis {
                        ProgressView("分析近 4 周体重与力量数据...")
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 40)
                    } else {
                        Text(store.bodyDiagnosisText)
                            .font(.body)
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineSpacing(6)
                    }
                    Spacer()
                }
                .padding(22)
            }
            .navigationTitle("AI 体测分析")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { showDiagnosisSheet = false }
                }
            }
        }
    }

    private var weightEntrySheet: some View {
        NavigationStack {
            Form {
                Section("体重与体脂") {
                    Stepper("今日体重：\(String(format: "%.1f", inputWeight)) kg", value: $inputWeight, in: 35...150, step: 0.1)
                    Stepper("估算体脂：\(String(format: "%.1f", inputBodyFat)) %", value: $inputBodyFat, in: 5...45, step: 0.2)
                }
                Section("身体围度 (cm)") {
                    Stepper("胸围：\(String(format: "%.1f", inputChest)) cm", value: $inputChest, in: 60...150, step: 0.5)
                    Stepper("腰围：\(String(format: "%.1f", inputWaist)) cm", value: $inputWaist, in: 50...130, step: 0.5)
                    Stepper("臂围：\(String(format: "%.1f", inputArm)) cm", value: $inputArm, in: 20...60, step: 0.2)
                    Stepper("大腿围：\(String(format: "%.1f", inputThigh)) cm", value: $inputThigh, in: 35...90, step: 0.5)
                }
                Section("恢复状态") {
                    Stepper("昨晚睡眠：\(String(format: "%.1f", inputSleep)) 小时", value: $inputSleep, in: 3...12, step: 0.5)
                    Stepper("肌肉酸痛：\(inputSoreness) / 5", value: $inputSoreness, in: 1...5)
                }
            }
            .navigationTitle("记录身体数据")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { showWeightLogSheet = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        store.logBodyMetric(
                            weightKg: inputWeight,
                            sleepHours: inputSleep,
                            soreness: inputSoreness,
                            bodyFatPercent: inputBodyFat,
                            chestCm: inputChest,
                            waistCm: inputWaist,
                            armCm: inputArm,
                            thighCm: inputThigh
                        )
                        showWeightLogSheet = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

/// Minimalist Monthly Workout Check-in Calendar (XunJi History Signature).
struct TrainingCalendarCard: View {
    let trainedDays: Set<Int>

    private let weekdays = ["日", "一", "二", "三", "四", "五", "六"]
    private let cal = Calendar.current

    private var monthTitle: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月"
        return f.string(from: Date())
    }

    private var todayDay: Int {
        cal.component(.day, from: Date())
    }

    private var daysInMonth: Int {
        cal.range(of: .day, in: .month, for: Date())?.count ?? 30
    }

    private var firstWeekdayOffset: Int {
        let comps = cal.dateComponents([.year, .month], from: Date())
        guard let firstDay = cal.date(from: comps) else { return 0 }
        return cal.component(.weekday, from: firstDay) - 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(monthTitle)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("本月已练 \(trainedDays.count) 天")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.accent)
            }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(weekdays, id: \.self) { w in
                    Text(w)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
                }

                ForEach(0..<firstWeekdayOffset, id: \.self) { _ in
                    Color.clear.frame(height: 28)
                }

                ForEach(1...daysInMonth, id: \.self) { day in
                    let isTrained = trainedDays.contains(day)
                    let isToday = day == todayDay
                    VStack(spacing: 2) {
                        Text("\(day)")
                            .font(.caption.weight(isToday || isTrained ? .bold : .regular).monospacedDigit())
                            .foregroundStyle(isToday ? AppTheme.inkInverse : AppTheme.textPrimary)
                            .frame(width: 26, height: 26)
                            .background(
                                Circle().fill(isToday ? AppTheme.ink : Color.clear)
                            )
                        Circle()
                            .fill(isTrained ? AppTheme.accent : Color.clear)
                            .frame(width: 4, height: 4)
                    }
                }
            }
        }
        .glassCard(cornerRadius: 20, padding: 16)
    }
}
