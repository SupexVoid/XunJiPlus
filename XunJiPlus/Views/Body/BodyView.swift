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

/// Clean XunJi-style Statistics & Body Analytics Screen.
struct BodyView: View {
    @EnvironmentObject var store: AppStore

    @State private var selectedRange: StatsRange = .week
    @State private var selectedMuscle: MuscleGroup = .midLowerChest
    @State private var showWeightLogSheet: Bool = false
    @State private var showDiagnosisSheet: Bool = false
    @State private var inputWeight: Double = 68.3
    @State private var inputSleep: Double = 7.0
    @State private var inputSoreness: Int = 2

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
                    VStack(spacing: 18) {
                        // 周 / 月 / 年 Segmented Control (like XunJi)
                        Picker("统计周期", selection: $selectedRange) {
                            ForEach(StatsRange.allCases) { r in
                                Text(r.rawValue).tag(r)
                            }
                        }
                        .pickerStyle(.segmented)

                        // Detailed 16-part Front/Back Muscle Heatmap (#2)
                        MuscleHeatmapView(
                            statuses: store.muscleRecoveryStatuses(rangeDays: selectedRange.days),
                            rangeTitle: selectedRange.caption,
                            selectedMuscle: $selectedMuscle
                        )

                        // Clean Weight Curve
                        SmoothTrendChart(
                            title: "体重趋势",
                            subtitle: "近 4 周记录",
                            unit: "kg",
                            values: store.bodyMetrics.map(\.weightKg),
                            labels: store.bodyMetrics.map { dateFormatter.string(from: $0.date) },
                            accentColor: AppTheme.ink
                        )

                        // Clean Bench 1RM Curve
                        let benchPts = store.benchProgressionPoints()
                        SmoothTrendChart(
                            title: "卧推估算 1RM",
                            subtitle: "力量进阶曲线",
                            unit: "kg",
                            values: benchPts.map(\.1),
                            labels: benchPts.map { dateFormatter.string(from: $0.0) },
                            accentColor: AppTheme.accent
                        )

                        // Subtle AI Diagnosis trigger button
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
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("统计")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        inputWeight = store.latestBodyMetric.weightKg
                        inputSleep = store.latestBodyMetric.sleepHours
                        inputSoreness = store.latestBodyMetric.sorenessLevel
                        showWeightLogSheet = true
                    } label: {
                        Text("记体重")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
            .sheet(isPresented: $showWeightLogSheet) {
                weightEntrySheet
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showDiagnosisSheet) {
                diagnosisSheet
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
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
                Section("体重") {
                    Stepper("今日体重：\(String(format: "%.1f", inputWeight)) kg", value: $inputWeight, in: 35...150, step: 0.1)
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
                        store.logBodyMetric(weightKg: inputWeight, sleepHours: inputSleep, soreness: inputSoreness)
                        showWeightLogSheet = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
