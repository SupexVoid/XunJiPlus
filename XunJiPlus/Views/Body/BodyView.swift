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

/// Tab 1 ("统计"): 19-Subdivision Anatomical Muscle Heatmap, Weekly Sets Comparison,
/// Big-3 (SBD) Strength Rating, Multi-Exercise 1RM Curve, Weight Curve & AI Body Diagnosis.
struct BodyView: View {
    @EnvironmentObject var store: AppStore

    @State private var selectedRange: StatsRange = .week
    @State private var selectedMuscle: MuscleGroup = .midChest
    @State private var selectedExerciseForCurve: String = "杠铃卧推"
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

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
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

                        // XunJi Signature Weekly Sets Comparison
                        WeeklySetsComparisonCard(comparisons: store.weeklyRegionSetComparisons())

                        // XunJi Big-3 (SBD) Strength Total & Bodyweight Ratio Rating
                        sbdStrengthCard

                        // Multi-Exercise 1RM Progression Curve
                        exercise1RMProgressionSection

                        // Body Weight Curve
                        SmoothTrendChart(
                            title: "体重趋势",
                            subtitle: "近 4 周记录",
                            unit: "kg",
                            values: store.bodyMetrics.map(\.weightKg),
                            labels: store.bodyMetrics.map { dateFormatter.string(from: $0.date) },
                            accentColor: AppTheme.ink
                        )

                        // Body Measurements Snapshot
                        bodyMeasurementsCard

                        // AI Periodic Body Diagnosis
                        Button {
                            showDiagnosisSheet = true
                            Task { await store.refreshBodyDiagnosis() }
                        } label: {
                            HStack {
                                Label("AI 阶段体测分析", systemImage: "sparkles")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.accentBright)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                            .glassCard(cornerRadius: 16, padding: 16)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 110)
                }
            }
            .navigationTitle("数据统计")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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
                            .foregroundStyle(AppTheme.accentBright)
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

    // MARK: - Big-3 (SBD) Strength Total & Rating Card
    private var sbdStrengthCard: some View {
        let sbd = store.sbdSummary
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("三大项力量评级")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("SBD 估算 1RM 总和 · \(String(format: "%.2f", sbd.bwRatio))× 体重")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text(sbd.level)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppTheme.accentBright))
            }

            HStack(spacing: 10) {
                sbdPill(title: "卧推", value: sbd.bench)
                sbdPill(title: "深蹲", value: sbd.squat)
                sbdPill(title: "硬拉", value: sbd.deadlift)
                sbdPill(title: "总和", value: sbd.total, highlight: true)
            }
        }
        .glassCard(cornerRadius: 20, padding: 18)
    }

    private func sbdPill(title: String, value: Double, highlight: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(highlight ? AppTheme.accentBright : AppTheme.textSecondary)
            Text("\(Int(value.rounded()))")
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(highlight ? AppTheme.accentBright : AppTheme.textPrimary)
            Text("kg")
                .font(.system(size: 9))
                .foregroundStyle(AppTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(highlight ? AppTheme.accentBright.opacity(0.10) : AppTheme.cardElevated)
        )
    }

    // MARK: - Multi-Exercise Switchable 1RM Progression Chart
    private var exercise1RMProgressionSection: some View {
        let exercises = store.trackedExerciseNames
        let activeName = exercises.contains(selectedExerciseForCurve) ? selectedExerciseForCurve : (exercises.first ?? "杠铃卧推")
        let pts = store.progressionPoints(for: activeName)

        return VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(exercises.prefix(6), id: \.self) { ex in
                        let selected = ex == activeName
                        Button {
                            selectedExerciseForCurve = ex
                        } label: {
                            Text(ex)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(selected ? .white : AppTheme.textSecondary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(selected ? AppTheme.accentBright : AppTheme.card))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            SmoothTrendChart(
                title: "\(activeName) · 估算 1RM",
                subtitle: "力量进阶曲线",
                unit: "kg",
                values: pts.count >= 2 ? pts.map(\.1) : [pts.first?.1 ?? 60, pts.first?.1 ?? 60],
                labels: pts.count >= 2 ? pts.map { dateFormatter.string(from: $0.0) } : ["起始", "最新"],
                accentColor: AppTheme.accentBright
            )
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
                        .foregroundStyle(AppTheme.accentBright)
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
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { showDiagnosisSheet = false } }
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
                ToolbarItem(placement: .topBarLeading) { Button("取消") { showWeightLogSheet = false } }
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
