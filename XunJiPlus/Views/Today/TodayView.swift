import SwiftUI

/// Minimalist, breathing-room Home Screen (Less is More).
struct TodayView: View {
    @EnvironmentObject var store: AppStore
    @State private var showReadinessDetail: Bool = false
    @State private var showTemplatesSheet: Bool = false

    private var formattedDate: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 · EEEE"
        return f.string(from: Date())
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        headerRow
                        heroWorkoutCard
                        minimalMetricsRow
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 40)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showReadinessDetail) {
                readinessSheet
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showTemplatesSheet) {
                WorkoutTemplatesSheet(switchToTrainTab: true)
                    .environmentObject(store)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Clean Header
    private var headerRow: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(formattedDate)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                Text("训记Plus")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Spacer()
            HStack(spacing: 12) {
                Text("连续 \(store.streakDays) 天")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(AppTheme.card))

                Button {
                    store.isSettingsPresented = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(AppTheme.card))
                }
            }
        }
    }

    // MARK: - Editorial Hero Workout Card
    private var heroWorkoutCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Editorial black-and-white fitness cover photo
            ZStack(alignment: .bottomLeading) {
                Image("HeroWorkout")
                    .resizable()
                    .scaledToFill()
                    .frame(height: 196)
                    .clipped()
                    .overlay(
                        LinearGradient(
                            colors: [.clear, .black.opacity(0.68)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(store.todayPlan.isRescueMode ? "轻量恢复" : "今日计划")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.78))
                    Text(store.todayPlan.title)
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("\(store.todayPlan.items.count) 个动作 · 约 \(store.todayPlan.estimatedMinutes) 分钟")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
                .padding(20)
            }

            // Quiet exercise list + single primary CTA
            VStack(alignment: .leading, spacing: 14) {
                VStack(spacing: 10) {
                    ForEach(store.todayPlan.items) { item in
                        HStack {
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

                Divider().opacity(0.4)

                Button {
                    store.selectedTab = 1
                } label: {
                    Text("开始训练")
                        .font(.headline)
                        .foregroundStyle(AppTheme.inkInverse)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.ink))
                }

                // Subtle, unintrusive Rescue & Re-plan actions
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
                        Text(store.todayPlan.isRescueMode ? "恢复完整训练" : "太累了？切换 12 分钟拉伸")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .disabled(store.isRefreshingPlan)

                    Spacer()

                    Button {
                        showTemplatesSheet = true
                    } label: {
                        Text("模板库")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
            .padding(20)
        }
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(AppTheme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(AppTheme.border, lineWidth: 0.6)
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Quiet 3-Metric Strip
    private var minimalMetricsRow: some View {
        let r = store.readinessAssessment
        return HStack(spacing: 12) {
            Button {
                showReadinessDetail = true
            } label: {
                metricTile(
                    title: "准备度",
                    value: "\(r.score)",
                    unit: r.score < 65 ? "偏疲劳" : "良好",
                    highlight: r.score < 65 ? AppTheme.amber : AppTheme.accent
                )
            }

            Button {
                store.selectedTab = 2
            } label: {
                metricTile(
                    title: "热量",
                    value: "\(store.totalCaloriesToday)",
                    unit: "/ \(store.nutritionTargets.calories)",
                    highlight: AppTheme.textPrimary
                )
            }

            Button {
                store.selectedTab = 3
            } label: {
                metricTile(
                    title: "体重",
                    value: String(format: "%.1f", store.latestBodyMetric.weightKg),
                    unit: "kg",
                    highlight: AppTheme.textPrimary
                )
            }
        }
    }

    private func metricTile(title: String, value: String, unit: String, highlight: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(highlight)
            Text(unit)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 18, padding: 16)
    }

    // MARK: - Readiness Detail Sheet (#3 CoreML tucked cleanly out of the way)
    private var readinessSheet: some View {
        let r = store.readinessAssessment
        return NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 18) {
                        ZStack {
                            CircularProgressRing(progress: Double(r.score) / 100.0, color: r.score < 65 ? AppTheme.amber : AppTheme.accent, lineWidth: 8)
                                .frame(width: 72, height: 72)
                            Text("\(r.score)")
                                .font(.title2.bold())
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.statusTitle)
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("过劳风险 \(r.overtrainingRiskPercent)% · \(r.modelSource)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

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
                            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.amber.opacity(0.1)))
                    }

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("今日身体状态")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { showReadinessDetail = false }
                }
            }
        }
    }
}
