import SwiftUI

/// 1:1 Replica of XunJi's "我的" Profile Screen:
/// - Avatar with bottom-right blue ♂ gender badge + Nickname + "修改信息" pill + "训记ID 8653409"
/// - Dark concentric-ring "成为训记PRO." banner with athletic broccoli mascot
/// - Grouped white rounded cards: 挑战 / 经期记录 / 身体数据 / 轻断食 / RM计算器 / 照片墙 / 训记备忘录
/// - Second card group: Apple 运动健康 / 智谱 AI 引擎 / 偏好设置
struct ProfileView: View {
    @EnvironmentObject var store: AppStore

    @State private var showEditProfile = false
    @State private var showProSheet = false
    @State private var showChallengeSheet = false
    @State private var showPeriodSheet = false
    @State private var showBodyDataSheet = false
    @State private var showFastingSheet = false
    @State private var showRMCalculatorSheet = false
    @State private var showPhotoWallSheet = false
    @State private var showMemosSheet = false
    @State private var showHealthSyncSheet = false

    @State private var draftNickname = ""
    @State private var draftIsMale = true

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    profileHeader
                    proBannerCard
                    primaryToolsCard
                    integrationsCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 110)
            }
        }
        .sheet(isPresented: $showEditProfile) { editProfileSheet.presentationDetents([.medium]) }
        .sheet(isPresented: $showProSheet) { proFeatureSheet.presentationDetents([.medium, .large]) }
        .sheet(isPresented: $showChallengeSheet) { challengeSheet.presentationDetents([.medium]) }
        .sheet(isPresented: $showPeriodSheet) { periodTrackerSheet.presentationDetents([.medium]) }
        .sheet(isPresented: $showBodyDataSheet) { bodyDataSheet.presentationDetents([.large]) }
        .sheet(isPresented: $showFastingSheet) { fastingSheet.presentationDetents([.medium]) }
        .sheet(isPresented: $showRMCalculatorSheet) { RMCalculatorSheet().presentationDetents([.large]) }
        .sheet(isPresented: $showPhotoWallSheet) { photoWallSheet.presentationDetents([.large]) }
        .sheet(isPresented: $showMemosSheet) { TrainingMemosSheet().environmentObject(store).presentationDetents([.large]) }
        .sheet(isPresented: $showHealthSyncSheet) { healthSyncSheet.presentationDetents([.medium]) }
    }

    // MARK: - Profile Header (Avatar + ♂ Badge + Nickname + 修改信息 + 训记ID)
    private var profileHeader: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                Image("HeroWorkout")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 66, height: 66)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))

                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 22, height: 22)
                    Text(store.userProfile.isMale ? "♂" : "♀")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(store.userProfile.isMale ? AppTheme.accentBright : AppTheme.macroFat)
                }
                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                .offset(x: 2, y: 2)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(store.userProfile.nickname)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(AppTheme.textPrimary)

                    Button {
                        draftNickname = store.userProfile.nickname
                        draftIsMale = store.userProfile.isMale
                        showEditProfile = true
                    } label: {
                        Text("修改信息")
                            .font(.system(size: 11.5))
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.08)))
                    }
                }

                HStack(spacing: 5) {
                    Text("训记ID")
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(store.userProfile.xunjiID)
                        .font(.system(size: 15, weight: .regular).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 4)
    }

    // MARK: - Exact Dark Concentric-Ring "成为训记PRO." Banner Card
    private var proBannerCard: some View {
        Button {
            showProSheet = true
        } label: {
            ZStack(alignment: .leading) {
                Image("ProBanner")
                    .resizable()
                    .scaledToFill()
                    .frame(height: 126)
                    .clipped()
                    .overlay(
                        LinearGradient(
                            colors: [
                                Color(red: 0.08, green: 0.09, blue: 0.13).opacity(0.82),
                                Color(red: 0.08, green: 0.09, blue: 0.13).opacity(0.25),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                VStack(alignment: .leading, spacing: 6) {
                    Text("成为训记PRO.")
                        .font(.system(size: 25, weight: .heavy))
                        .foregroundStyle(AppTheme.proYellow)

                    Spacer().frame(height: 4)

                    Text("成为 PRO.")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))

                    HStack(spacing: 2) {
                        Text("让你的努力有迹可循")
                            .font(.system(size: 14, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.86))
                }
                .padding(.leading, 20)
                .padding(.vertical, 16)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 126)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.10), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Grouped White Card #1 (Exact 7 Rows matching Screenshot 1)
    private var primaryToolsCard: some View {
        VStack(spacing: 0) {
            menuRow(icon: "star.fill", iconColor: AppTheme.accentBright, title: "挑战") {
                showChallengeSheet = true
            }
            if store.userProfile.showPeriodTracker {
                menuRow(icon: "drop.fill", iconColor: AppTheme.macroFat, title: "经期记录", trailingText: "偏好设置中可关闭") {
                    showPeriodSheet = true
                }
            }
            menuRow(icon: "figure.stand", iconColor: AppTheme.accentBright, title: "身体数据") {
                showBodyDataSheet = true
            }
            menuRow(icon: "clock.fill", iconColor: AppTheme.accentBright, title: "轻断食", trailingText: store.userProfile.fastingActive ? "断食进行中" : nil) {
                showFastingSheet = true
            }
            menuRow(icon: "function", iconColor: Color(red: 0.72, green: 0.45, blue: 0.14), title: "RM计算器", filledBadge: true) {
                showRMCalculatorSheet = true
            }
            menuRow(icon: "camera.fill", iconColor: AppTheme.accentBright, title: "照片墙") {
                showPhotoWallSheet = true
            }
            menuRow(icon: "book.closed.fill", iconColor: AppTheme.accentBright, title: "训记备忘录", trailingText: "\(store.memos.count)条", showDivider: false) {
                showMemosSheet = true
            }
        }
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: .black.opacity(0.025), radius: 8, y: 2)
        )
    }

    // MARK: - Grouped White Card #2 (Health Integrations + Preferences)
    private var integrationsCard: some View {
        VStack(spacing: 0) {
            menuRow(icon: "heart.fill", iconColor: Color(red: 0.96, green: 0.62, blue: 0.18), title: "Apple 运动健康", trailingText: store.userProfile.appleHealthSynced ? "已同步" : nil) {
                showHealthSyncSheet = true
            }
            menuRow(icon: "sparkles", iconColor: AppTheme.accentBright, title: "智谱 AI 引擎", trailingText: store.useLiveZhipuAPI ? "GLM-4 实时" : "离线演示") {
                store.isSettingsPresented = true
            }
            menuRow(icon: "gearshape.fill", iconColor: AppTheme.accentBright, title: "偏好设置", showDivider: false) {
                store.isSettingsPresented = true
            }
        }
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: .black.opacity(0.025), radius: 8, y: 2)
        )
    }

    private func menuRow(
        icon: String,
        iconColor: Color,
        title: String,
        trailingText: String? = nil,
        filledBadge: Bool = false,
        showDivider: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    if filledBadge {
                        Image(systemName: icon)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(RoundedRectangle(cornerRadius: 6).fill(iconColor))
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(iconColor)
                            .frame(width: 24, height: 24)
                    }

                    Text(title)
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(AppTheme.textPrimary)

                    Spacer()

                    if let trailingText {
                        Text(trailingText)
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.textTertiary)
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.textTertiary.opacity(0.7))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)

                if showDivider {
                    Divider()
                        .opacity(0.18)
                        .padding(.leading, 56)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Interactive Sub-Sheets
    private var editProfileSheet: some View {
        NavigationStack {
            Form {
                Section("个人资料") {
                    TextField("昵称", text: $draftNickname)
                    Picker("性别", selection: $draftIsMale) {
                        Text("男 ♂").tag(true)
                        Text("女 ♀").tag(false)
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Text("训记ID")
                        Spacer()
                        Text(store.userProfile.xunjiID).foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
            .navigationTitle("修改信息")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { showEditProfile = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        let clean = draftNickname.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !clean.isEmpty { store.userProfile.nickname = clean }
                        store.userProfile.isMale = draftIsMale
                        store.saveToDisk()
                        showEditProfile = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var proFeatureSheet: some View {
        NavigationStack {
            List {
                Section("训记Plus · AI PRO 专属能力（答辩全量已解锁）") {
                    Label("智谱 GLM-4-Flash 流式情绪私教 & 一句话语音记组", systemImage: "waveform.badge.mic")
                    Label("智谱 GLM-4V-Flash 饮食拍照识热量 + 食堂/便利店补缺口", systemImage: "camera.viewfinder")
                    Label("Apple Vision 19 关键点动作视频骨骼纠错", systemImage: "figure.strengthtraining.traditional")
                    Label("Apple CoreML 端侧身体准备度与过劳预警模型", systemImage: "cpu")
                    Label("19 细分解剖肌群热力图 + 无限自定义分化模版", systemImage: "chart.bar.doc.horizontal")
                }
                Section {
                    Button {
                        showProSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            store.isSettingsPresented = true
                        }
                    } label: {
                        Label("配置智谱 AI API Key（切换实时大模型）", systemImage: "key.fill")
                            .foregroundStyle(AppTheme.accent)
                            .fontWeight(.semibold)
                    }
                }
            }
            .navigationTitle("训记Plus AI PRO")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { showProSheet = false }
                }
            }
        }
    }

    private var challengeSheet: some View {
        NavigationStack {
            List {
                Section("进行中的力量挑战") {
                    challengeRow(title: "14 天不断卡连胜挑战", progress: "\(store.streakDays)/14 天", done: true)
                    challengeRow(title: "击穿卧推 60kg 平台期（目标 62.5kg×8）", progress: store.best1RM(for: "杠铃卧推") > 77 ? "已达成 PR!" : "进行中", done: store.best1RM(for: "杠铃卧推") > 77)
                    challengeRow(title: "单月累计训练容量 100,000 kg", progress: "\(Int(store.historicalSessions.reduce(0) { $0 + $1.totalVolumeKg })) kg", done: false)
                }
            }
            .navigationTitle("挑战与徽章")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { showChallengeSheet = false } }
            }
        }
    }

    private func challengeRow(title: String, progress: String, done: Bool) -> some View {
        HStack {
            Image(systemName: done ? "checkmark.seal.fill" : "flame.fill")
                .foregroundStyle(done ? AppTheme.mint : AppTheme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.medium))
                Text(progress).font(.caption).foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var periodTrackerSheet: some View {
        NavigationStack {
            Form {
                Section("周期恢复提示") {
                    Text("记录生理周期有助于 AI 结合体能波动动态调整力量训练强度与减载建议。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                    Toggle("在「我的」页面显示此入口", isOn: $store.userProfile.showPeriodTracker)
                        .tint(AppTheme.accent)
                        .onChange(of: store.userProfile.showPeriodTracker) { _, _ in store.saveToDisk() }
                }
            }
            .navigationTitle("经期记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("完成") { showPeriodSheet = false } }
            }
        }
    }

    private var bodyDataSheet: some View {
        let m = store.latestBodyMetric
        return NavigationStack {
            List {
                Section("最新体测快照") {
                    LabeledContent("体重", value: String(format: "%.1f kg", m.weightKg))
                    LabeledContent("体脂率", value: String(format: "%.1f%%", m.bodyFatPercent ?? 17.0))
                    LabeledContent("昨晚睡眠", value: String(format: "%.1f 小时", m.sleepHours))
                    LabeledContent("CoreML 身体准备度", value: "\(store.readinessAssessment.score) 分")
                }
                Section("身体围度 (cm)") {
                    LabeledContent("胸围", value: String(format: "%.1f cm", m.chestCm ?? 96.5))
                    LabeledContent("腰围", value: String(format: "%.1f cm", m.waistCm ?? 78.2))
                    LabeledContent("臂围", value: String(format: "%.1f cm", m.armCm ?? 34.8))
                    LabeledContent("大腿围", value: String(format: "%.1f cm", m.thighCm ?? 55.8))
                }
            }
            .navigationTitle("身体数据")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { showBodyDataSheet = false } }
            }
        }
    }

    private var fastingSheet: some View {
        NavigationStack {
            VStack(spacing: 22) {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let elapsed = store.userProfile.fastingStartTime.map { max(ctx.date.timeIntervalSince($0), 0) } ?? 0
                    let targetSec = Double(store.userProfile.fastingTargetHours * 3600)
                    let progress = min(elapsed / max(targetSec, 1), 1.0)
                    let hrs = Int(elapsed) / 3600
                    let mins = (Int(elapsed) % 3600) / 60

                    ZStack {
                        CircularProgressRing(progress: store.userProfile.fastingActive ? progress : 0.02, color: AppTheme.accentBright, lineWidth: 12)
                            .frame(width: 170, height: 170)
                        VStack(spacing: 4) {
                            Text(store.userProfile.fastingActive ? "已断食" : "16:8 轻断食")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            Text(store.userProfile.fastingActive ? String(format: "%02dh %02dm", hrs, mins) : "未开始")
                                .font(.title2.bold().monospacedDigit())
                            Text("目标 \(store.userProfile.fastingTargetHours) 小时")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                    }
                }

                Button {
                    store.toggleFasting()
                } label: {
                    Text(store.userProfile.fastingActive ? "结束本次轻断食" : "开始 16:8 轻断食")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(store.userProfile.fastingActive ? AppTheme.coral : AppTheme.accentBright))
                }
                .padding(.horizontal, 24)

                Spacer()
            }
            .padding(.top, 28)
            .navigationTitle("轻断食")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { showFastingSheet = false } }
            }
        }
    }

    private var photoWallSheet: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    photoCard(asset: "HeroWorkout", title: "第 9 周 · 推日状态", subtitle: "体重 68.4kg · 卧推冲 PR")
                    photoCard(asset: "MealBeefRice", title: "AI 识图 · 牛肉时蔬饭", subtitle: "640 kcal · 蛋白 36g")
                }
                .padding(16)
            }
            .background(AppTheme.bg.ignoresSafeArea())
            .navigationTitle("照片墙")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { showPhotoWallSheet = false } }
            }
        }
    }

    private func photoCard(asset: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(asset)
                .resizable()
                .scaledToFill()
                .frame(height: 160)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 14))
            Text(title).font(.subheadline.bold()).foregroundStyle(AppTheme.textPrimary)
            Text(subtitle).font(.caption2).foregroundStyle(AppTheme.textSecondary)
        }
        .glassCard(cornerRadius: 16, padding: 10)
    }

    private var healthSyncSheet: some View {
        NavigationStack {
            Form {
                Section("Apple Health 双向同步") {
                    Toggle("同步训练热量、时长与体重", isOn: $store.userProfile.appleHealthSynced)
                        .tint(AppTheme.accent)
                        .onChange(of: store.userProfile.appleHealthSynced) { _, _ in store.saveToDisk() }
                    Text("开启后可自动将体重变化与训练时长纳入端侧 CoreML 准备度评估。")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .navigationTitle("运动健康")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("完成") { showHealthSyncSheet = false } }
            }
        }
    }
}

// MARK: - Full XunJi RM Calculator + %1RM Load Table + Quick Plate Calculator
struct RMCalculatorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var weight: Double = 60.0
    @State private var reps: Int = 8
    @State private var showPlateCalc: Bool = false

    private var estimated1RM: Double {
        WorkoutSetLog.epley1RM(weightKg: weight, reps: reps)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 8) {
                            Text("估算极限 1RM（Epley 公式）")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            Text("\(String(format: "%.1f", estimated1RM)) kg")
                                .font(.system(size: 40, weight: .heavy, design: .rounded).monospacedDigit())
                                .foregroundStyle(AppTheme.accentBright)
                        }
                        .frame(maxWidth: .infinity)
                        .glassCard(cornerRadius: 18, padding: 18)

                        VStack(spacing: 12) {
                            Stepper("完成重量：\(String(format: "%.1f", weight).replacingOccurrences(of: ".0", with: "")) kg", value: $weight, in: 10...300, step: 2.5)
                            Stepper("完成次数：\(reps) 次", value: $reps, in: 1...20)
                            Button {
                                showPlateCalc = true
                            } label: {
                                Label("查看 \(String(format: "%.1f", weight).replacingOccurrences(of: ".0", with: ""))kg 杠铃配片方案", systemImage: "scalemass")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.accent)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .glassCard(cornerRadius: 18, padding: 16)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("%1RM 训练负荷速查表")
                                .font(.subheadline.bold())
                            ForEach(WorkoutSetLog.percentageTable(for: estimated1RM), id: \.percent) { row in
                                HStack {
                                    Text("\(row.percent)%")
                                        .font(.subheadline.bold().monospacedDigit())
                                        .foregroundStyle(AppTheme.accent)
                                        .frame(width: 48, alignment: .leading)
                                    Text(row.repsHint)
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                    Spacer()
                                    Text("\(String(format: "%.1f", row.weightKg).replacingOccurrences(of: ".0", with: "")) kg")
                                        .font(.subheadline.bold().monospacedDigit())
                                        .foregroundStyle(AppTheme.textPrimary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .glassCard(cornerRadius: 18, padding: 16)
                    }
                    .padding(18)
                }
            }
            .navigationTitle("RM 计算器")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("完成") { dismiss() } }
            }
            .sheet(isPresented: $showPlateCalc) {
                PlateCalculatorSheet(initialWeight: weight)
                    .presentationDetents([.medium])
            }
        }
    }
}

// MARK: - Persistent XunJi Training Memos Sheet
struct TrainingMemosSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var showAdd = false
    @State private var newTitle = ""
    @State private var newContent = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.memos) { memo in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(memo.title)
                            .font(.subheadline.bold())
                        Text(memo.content)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineSpacing(3)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        store.deleteMemo(id: store.memos[idx].id)
                    }
                }
            }
            .navigationTitle("训记备忘录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showAdd) {
                NavigationStack {
                    Form {
                        TextField("标题（如：深蹲呼吸要点）", text: $newTitle)
                        TextEditor(text: $newContent).frame(minHeight: 140)
                    }
                    .navigationTitle("新建备忘")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) { Button("取消") { showAdd = false } }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("保存") {
                                store.addMemo(title: newTitle, content: newContent)
                                newTitle = ""
                                newContent = ""
                                showAdd = false
                            }
                            .fontWeight(.semibold)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }
}
