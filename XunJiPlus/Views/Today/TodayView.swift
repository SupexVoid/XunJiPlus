import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        headerRow
                        readinessCard
                        antiQuitRescueBar
                        todayPlanCard
                        quickStatsGrid
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 108)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("训记Plus · AI 私教")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.mint)
                Text("嗨，\(store.userName)，今天稳步变强")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
            }
            Spacer()
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(AppTheme.coral)
                    Text("\(store.streakDays)天")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(AppTheme.cardElevated))

                Button {
                    store.isSettingsPresented = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.body)
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(AppTheme.cardElevated))
                }
            }
        }
    }

    // MARK: - #3 Readiness & Overtraining Prevention Card
    private var readinessCard: some View {
        let r = store.readinessAssessment
        let ringColor: Color = r.score < 65 ? AppTheme.coral : (r.score < 80 ? AppTheme.amber : AppTheme.mint)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                ZStack {
                    CircularProgressRing(progress: Double(r.score) / 100.0, color: ringColor, lineWidth: 9)
                        .frame(width: 72, height: 72)
                    VStack(spacing: 0) {
                        Text("\(r.score)")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("准备度")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(r.statusTitle)
                            .font(.headline)
                            .foregroundStyle(ringColor)
                        Spacer()
                        Text("风险 \(r.overtrainingRiskPercent)%")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(ringColor.opacity(0.18)))
                            .foregroundStyle(ringColor)
                    }

                    Text(r.recommendation)
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.84))
                        .fixedSize(horizontal: false, vertical: true)

                    Text("引擎：\(r.modelSource)")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            if let warning = r.warningMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .foregroundStyle(AppTheme.amber)
                    Text(warning)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.amber)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.amber.opacity(0.12)))
            }
        }
        .glassCard(highlightBorder: r.score < 65 ? AppTheme.coral.opacity(0.55) : nil)
    }

    // MARK: - #4 Anti-Quit Emotional Rescue Bar
    private var antiQuitRescueBar: some View {
        HStack(spacing: 12) {
            Image(systemName: store.todayPlan.isRescueMode ? "heart.fill" : "battery.25")
                .font(.title3)
                .foregroundStyle(store.todayPlan.isRescueMode ? AppTheme.mint : AppTheme.coral)
                .frame(width: 40, height: 40)
                .background(Circle().fill((store.todayPlan.isRescueMode ? AppTheme.mint : AppTheme.coral).opacity(0.15)))

            VStack(alignment: .leading, spacing: 2) {
                Text(store.todayPlan.isRescueMode ? "已开启「12 分钟保底急救模式」" : "今天太累 / 状态差不想练？")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Text(store.todayPlan.isRescueMode ? "不硬卷也不断卡，练完拉伸就算你赢" : "一键无痛降级为 12 分钟微训练，保住连胜火苗")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()

            Button {
                Task {
                    if store.todayPlan.isRescueMode {
                        await store.regenerateSmartPlan()
                    } else {
                        await store.triggerAntiQuitRescueMode()
                    }
                }
            } label: {
                Text(store.todayPlan.isRescueMode ? "恢复原计划" : "急救保底")
                    .font(.caption.bold())
                    .foregroundStyle(store.todayPlan.isRescueMode ? .white : .black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule().fill(store.todayPlan.isRescueMode ? AnyShapeStyle(AppTheme.cardElevated) : AnyShapeStyle(AppTheme.fireGradient))
                    )
            }
            .disabled(store.isRefreshingPlan)
        }
        .glassCard(cornerRadius: 18)
    }

    // MARK: - Today's AI Plan Card
    private var todayPlanCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(store.todayPlan.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                    Text("\(store.todayPlan.subtitle) · 约 \(store.todayPlan.estimatedMinutes) 分钟")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Button {
                    Task { await store.regenerateSmartPlan() }
                } label: {
                    if store.isRefreshingPlan {
                        ProgressView().tint(AppTheme.mint)
                    } else {
                        Label("AI 重排", systemImage: "wand.and.stars")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.mint)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(AppTheme.mint.opacity(0.15)))
                    }
                }
            }

            // Coach note bubble
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: store.selectedPersona.icon)
                    .foregroundStyle(AppTheme.mint)
                    .padding(.top, 2)
                Text(store.todayPlan.coachNote)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.88))
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.cardElevated))

            // Exercise checklist
            VStack(spacing: 8) {
                ForEach(store.todayPlan.items) { item in
                    HStack {
                        Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isCompleted ? AppTheme.mint : AppTheme.textSecondary)
                        Text(item.exerciseName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(item.suggestedWeightKg > 0 ? "\(String(format: "%.1f", item.suggestedWeightKg).replacingOccurrences(of: ".0", with: ""))kg" : "自重")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.mint)
                        Text("· \(item.targetSets)组×\(item.targetReps)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(.vertical, 4)
                }
            }

            Button {
                store.selectedTab = 1
            } label: {
                HStack {
                    Image(systemName: "play.fill")
                    Text("进入今日开练（实时 AI 语音陪练）")
                        .font(.subheadline.bold())
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.heroGradient))
            }
        }
        .glassCard()
    }

    // MARK: - Diet & Body Summary Shortcut Cards
    private var quickStatsGrid: some View {
        HStack(spacing: 12) {
            Button {
                store.selectedTab = 2
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "fork.knife.circle.fill")
                            .foregroundStyle(AppTheme.amber)
                        Text("今日饮食")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(store.totalCaloriesToday)")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("/ \(store.nutritionTargets.calories) kcal")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Text("蛋白还差 \(Int(store.remainingProteinG))g → 点此补齐")
                        .font(.caption2.bold())
                        .foregroundStyle(AppTheme.amber)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(cornerRadius: 18)
            }

            Button {
                store.selectedTab = 3
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "figure.stand")
                            .foregroundStyle(AppTheme.blue)
                        Text("身体与肌群")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(String(format: "%.1f", store.latestBodyMetric.weightKg))
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("kg")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Text("查看肌群疲劳热力图 →")
                        .font(.caption2.bold())
                        .foregroundStyle(AppTheme.blue)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(cornerRadius: 18)
            }
        }
    }
}
