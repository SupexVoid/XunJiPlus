import SwiftUI

struct BodyView: View {
    @EnvironmentObject var store: AppStore

    @State private var selectedMuscle: MuscleGroup = .chest
    @State private var showWeightLogSheet: Bool = false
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
                    VStack(spacing: 16) {
                        // #2 Interactive Muscle Fatigue Heatmap
                        MuscleHeatmapView(
                            statuses: store.muscleRecoveryStatuses(),
                            selectedMuscle: $selectedMuscle
                        )

                        // Quick Weight & Sleep Check-in Bar
                        weightCheckinBar

                        // 4-Week Weight Curve (Core Graphics)
                        SmoothTrendChart(
                            title: "4 周体重趋势",
                            subtitle: "样本追踪 · 稳步减脂保肌",
                            unit: "kg",
                            values: store.bodyMetrics.map(\.weightKg),
                            labels: store.bodyMetrics.map { dateFormatter.string(from: $0.date) },
                            accentColor: AppTheme.blue
                        )

                        // 4-Week Bench 1RM Curve (Core Graphics)
                        let benchPts = store.benchProgressionPoints()
                        SmoothTrendChart(
                            title: "杠铃卧推估算 1RM 轨迹",
                            subtitle: "突破 60kg 平台期可视化见证",
                            unit: "kg",
                            values: benchPts.map(\.1),
                            labels: benchPts.map { dateFormatter.string(from: $0.0) },
                            accentColor: AppTheme.mint
                        )

                        // AI Periodic Body Diagnosis
                        aiDiagnosisCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 112)
                }
            }
            .navigationTitle("身体 · 热力图与趋势")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showWeightLogSheet) {
                weightEntrySheet
                    .presentationDetents([.medium])
            }
        }
    }

    private var weightCheckinBar: some View {
        let latest = store.latestBodyMetric
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("最新身体记录")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.textSecondary)
                Text("\(String(format: "%.1f", latest.weightKg)) kg · 睡眠 \(String(format: "%.1f", latest.sleepHours))h")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
            }
            Spacer()
            Button {
                inputWeight = latest.weightKg
                inputSleep = latest.sleepHours
                inputSoreness = latest.sorenessLevel
                showWeightLogSheet = true
            } label: {
                Label("记体重/睡眠", systemImage: "plus.circle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppTheme.heroGradient))
            }
        }
        .glassCard(cornerRadius: 18)
    }

    private var aiDiagnosisCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("AI 阶段性体测与计划诊断", systemImage: "brain.head.profile")
                    .font(.headline)
                    .foregroundStyle(AppTheme.purple)
                Spacer()
                Button {
                    Task { await store.refreshBodyDiagnosis() }
                } label: {
                    if store.isLoadingBodyDiagnosis {
                        ProgressView().tint(AppTheme.purple)
                    } else {
                        Text(store.bodyDiagnosisText.isEmpty ? "生成 AI 诊断" : "刷新诊断")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(AppTheme.purple.opacity(0.35)))
                    }
                }
            }

            if store.bodyDiagnosisText.isEmpty {
                Text("点击「生成 AI 诊断」，智谱大模型将综合你近 4 周的体重曲线、卧推 1RM 与恢复数据，给出下周精准调参建议。")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                Text(store.bodyDiagnosisText)
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.9))
                    .lineSpacing(4)
            }
        }
        .glassCard(highlightBorder: AppTheme.purple.opacity(0.4))
    }

    private var weightEntrySheet: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                VStack(spacing: 18) {
                    VStack(spacing: 8) {
                        Text("今日体重 (kg)")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.textSecondary)
                        HStack(spacing: 20) {
                            Button { inputWeight = max(35, inputWeight - 0.1) } label: {
                                Image(systemName: "minus.circle.fill").font(.title).foregroundStyle(AppTheme.textSecondary)
                            }
                            Text(String(format: "%.1f", inputWeight))
                                .font(.system(size: 36, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Button { inputWeight += 0.1 } label: {
                                Image(systemName: "plus.circle.fill").font(.title).foregroundStyle(AppTheme.mint)
                            }
                        }
                    }
                    .glassCard()

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("昨晚睡眠时长").font(.subheadline.bold()).foregroundStyle(.white)
                            Spacer()
                            Text("\(String(format: "%.1f", inputSleep)) 小时").font(.subheadline.bold()).foregroundStyle(AppTheme.blue)
                        }
                        Slider(value: $inputSleep, in: 4.0...10.0, step: 0.5).tint(AppTheme.blue)

                        HStack {
                            Text("主观肌肉酸痛度").font(.subheadline.bold()).foregroundStyle(.white)
                            Spacer()
                            Text("\(inputSoreness) / 5").font(.subheadline.bold()).foregroundStyle(AppTheme.amber)
                        }
                        Stepper("酸痛等级：\(inputSoreness)", value: $inputSoreness, in: 1...5)
                            .labelsHidden()
                    }
                    .glassCard()

                    Button {
                        store.logBodyMetric(weightKg: inputWeight, sleepHours: inputSleep, soreness: inputSoreness)
                        showWeightLogSheet = false
                    } label: {
                        Text("保存并实时更新 CoreML 准备度")
                            .font(.subheadline.bold())
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.heroGradient))
                    }
                }
                .padding()
            }
            .navigationTitle("记录体重与恢复")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("取消") { showWeightLogSheet = false }.foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }
}
