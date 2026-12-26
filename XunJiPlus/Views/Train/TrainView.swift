import SwiftUI
import UIKit

/// Live XunJi-grade Active Workout Logger launched by the floating blue "训练" button:
/// - Live elapsed session clock & adjustable rest countdown (-15s / +15s)
/// - Set tags (W / Normal / D / F), Superset badge, Auto-Warmup generator & Exercise Menu
/// - Full non-truncated SSE Streaming AI Coach Strip with 1-tap 3-Persona Switcher & TTS
/// - Save-as-Template, Barbell Plate Calculator, Exercise History + %1RM Load Table, Minimalist Poster
struct TrainView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var editingSet: WorkoutSetLog?
    @State private var historyExerciseName: String?
    @State private var showAddExerciseSheet: Bool = false
    @State private var showPlateCalculator: Bool = false
    @State private var plateCalcWeight: Double = 62.5
    @State private var showTemplatesSheet: Bool = false
    @State private var showSaveTemplateSheet: Bool = false
    @State private var newTemplateName: String = ""
    @State private var generatedPoster: UIImage?
    @State private var showPosterSheet: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        sessionSummaryBar

                        if store.restSecondsRemaining > 0 {
                            restTimerBar
                        }

                        aiCoachLiveCard

                        // Exercise-grouped set tables
                        ForEach(store.groupedActiveExercises, id: \.name) { group in
                            exerciseCard(
                                name: group.name,
                                muscle: group.primary,
                                supersetId: group.supersetId,
                                sets: group.sets
                            )
                        }

                        // Clean bottom actions (Add Exercise / Save Template / AI Voice)
                        HStack(spacing: 10) {
                            Button {
                                showAddExerciseSheet = true
                            } label: {
                                Label("添加动作", systemImage: "plus")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.card))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 0.7))
                            }

                            Button {
                                newTemplateName = store.todayPlan.title
                                showSaveTemplateSheet = true
                            } label: {
                                Image(systemName: "square.and.arrow.down")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.accentBright)
                                    .frame(width: 48)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.card))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 0.7))
                            }

                            Button {
                                store.isVoiceSheetPresented = true
                            } label: {
                                Label("语音记组", systemImage: "mic.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 118)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.accentBright))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle(store.todayPlan.isRescueMode ? "12 分钟急救恢复" : "训练记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 14) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.subheadline.bold())
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        Button {
                            showTemplatesSheet = true
                        } label: {
                            Image(systemName: "list.bullet.rectangle")
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        Button {
                            plateCalcWeight = store.activeWorkoutSets.first?.weightKg ?? 62.5
                            showPlateCalculator = true
                        } label: {
                            Image(systemName: "scalemass")
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        generatedPoster = store.finishActiveWorkout()
                        showPosterSheet = true
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(AppTheme.accentBright)
                }
            }
            .sheet(item: $editingSet) { set in
                EditSetSheet(set: set) { w, r, rpe, tag in
                    store.updateSet(id: set.id, weightKg: w, reps: r, rpe: rpe, tag: tag)
                } onOpenPlateCalc: { w in
                    editingSet = nil
                    plateCalcWeight = w
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        showPlateCalculator = true
                    }
                } onDelete: {
                    store.deleteSet(id: set.id)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showAddExerciseSheet) {
                AddExerciseSheet { template in
                    store.addExerciseToActiveSession(template)
                } onAddCustom: { name, muscle, weight, reps in
                    store.addCustomExercise(name: name, primary: muscle, weight: weight, reps: reps)
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showPlateCalculator) {
                PlateCalculatorSheet(initialWeight: plateCalcWeight)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showTemplatesSheet) {
                WorkoutTemplatesSheet()
                    .environmentObject(store)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showSaveTemplateSheet) {
                NavigationStack {
                    Form {
                        Section("存为个人模版") {
                            TextField("模版名称", text: $newTemplateName)
                        }
                    }
                    .navigationTitle("保存模版")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) { Button("取消") { showSaveTemplateSheet = false } }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("保存") {
                                store.saveCurrentWorkoutAsTemplate(title: newTemplateName)
                                showSaveTemplateSheet = false
                            }
                            .disabled(newTemplateName.trimmingCharacters(in: .whitespaces).isEmpty)
                            .fontWeight(.semibold)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            .sheet(isPresented: Binding(
                get: { historyExerciseName != nil },
                set: { if !$0 { historyExerciseName = nil } }
            )) {
                if let name = historyExerciseName {
                    ExerciseHistorySheet(exerciseName: name)
                        .environmentObject(store)
                        .presentationDetents([.medium, .large])
                        .presentationDragIndicator(.visible)
                }
            }
            .sheet(isPresented: $showPosterSheet) {
                if let poster = generatedPoster {
                    PosterPreviewSheet(image: poster)
                }
            }
        }
    }

    // MARK: - Live Session Strip (Duration + Volume + Sets + FormCheck)
    private var sessionSummaryBar: some View {
        HStack {
            HStack(spacing: 14) {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let elapsed = max(Int(ctx.date.timeIntervalSince(store.sessionStartTime)), 0)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("时长")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                        Text(formatTimer(elapsed))
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
                Divider().frame(height: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("容量")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(Int(store.activeSessionVolumeKg)) kg")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(AppTheme.accentBright)
                }
                Divider().frame(height: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("组数")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(store.completedActiveSets.count)/\(store.activeWorkoutSets.count)")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
            Spacer()

            Button {
                store.isFormCheckPresented = true
            } label: {
                Label("动作纠错", systemImage: "video")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(AppTheme.card))
                    .overlay(Capsule().stroke(AppTheme.border, lineWidth: 0.6))
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Adjustable Rest Timer Bar
    private var restTimerBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "timer")
                .foregroundStyle(AppTheme.accentBright)
            Text("组间休息 \(formatTimer(store.restSecondsRemaining))")
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
            Button("-15s") {
                store.startRestTimer(seconds: max(15, store.restSecondsRemaining - 15))
            }
            .font(.caption.bold())
            .foregroundStyle(AppTheme.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(AppTheme.cardElevated))

            Button("+15s") {
                store.startRestTimer(seconds: store.restSecondsRemaining + 15)
            }
            .font(.caption.bold())
            .foregroundStyle(AppTheme.accentBright)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(AppTheme.accentBright.opacity(0.12)))

            Button {
                store.stopRestTimer()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.bold())
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.card)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.accentBright.opacity(0.35), lineWidth: 1))
        )
    }

    // MARK: - Full Non-Truncated AI Coach Card + 1-Tap 3-Persona Switcher
    private var aiCoachLiveCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.accentBright)
                Text("AI 实时私教")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                // Quick 3-Persona Switcher Pills
                HStack(spacing: 4) {
                    ForEach(CoachPersona.allCases) { p in
                        let active = store.selectedPersona == p
                        Button {
                            store.selectedPersona = p
                            store.saveToDisk()
                            store.refreshCoachFeedbackForCurrentPersona()
                        } label: {
                            Text(shortPersonaName(p))
                                .font(.system(size: 10, weight: active ? .bold : .medium))
                                .foregroundStyle(active ? .white : AppTheme.textSecondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(active ? AppTheme.accentBright : AppTheme.cardElevated))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if !store.latestCoachFeedback.isEmpty {
                    Button {
                        store.voiceCoach.speak(store.latestCoachFeedback, persona: store.selectedPersona, enabled: true)
                    } label: {
                        Image(systemName: store.voiceCoach.isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.2")
                            .font(.caption)
                            .foregroundStyle(AppTheme.accentBright)
                    }
                }
            }

            if store.latestCoachFeedback.isEmpty {
                Text("勾选任意完成组或点击底部「语音记组」，智谱 GLM-4 将流式生成情绪鼓励与下组建议。")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineSpacing(3)
            } else {
                Text(store.latestCoachFeedback)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glassCard(cornerRadius: 16, padding: 14)
    }

    private func shortPersonaName(_ p: CoachPersona) -> String {
        switch p {
        case .hypeBro: return "热血"
        case .warmCheer: return "温柔"
        case .sciencePro: return "硬核"
        }
    }

    // MARK: - XunJi-style Exercise Card (Superset Bar + ••• Menu + Set Tags + History)
    private func exerciseCard(name: String, muscle: MuscleGroup, supersetId: String?, sets: [WorkoutSetLog]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Button {
                    historyExerciseName = name
                } label: {
                    HStack(spacing: 6) {
                        Text(name)
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(muscle.rawValue)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(AppTheme.accentBright)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(AppTheme.accentBright.opacity(0.10)))
                        if let supersetId {
                            Text(supersetId)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(AppTheme.macroCarbs))
                        }
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                // XunJi Exercise Quick Menu (Auto Warmup / Superset / History / Remove)
                Menu {
                    Button {
                        store.insertAutoWarmupSets(for: name)
                    } label: {
                        Label("一键生成渐进热身组 (W)", systemImage: "flame")
                    }
                    Button {
                        store.toggleSuperset(for: name)
                    } label: {
                        Label(supersetId == nil ? "标记为超级组 (S)" : "取消超级组标记", systemImage: "link")
                    }
                    Button {
                        historyExerciseName = name
                    } label: {
                        Label("历史记录与 %1RM 负荷表", systemImage: "clock.arrow.circlepath")
                    }
                    Divider()
                    Button(role: .destructive) {
                        store.removeExercise(named: name)
                    } label: {
                        Label("移出本次训练", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppTheme.cardElevated))
                }

                Button {
                    store.addEmptySet(to: name)
                } label: {
                    Image(systemName: "plus")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.accentBright)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppTheme.accentBright.opacity(0.12)))
                }
            }

            HStack {
                Text("组").frame(width: 30, alignment: .center)
                Text("上次").frame(width: 60, alignment: .center)
                Text("重量 kg").frame(maxWidth: .infinity)
                Text("次数").frame(width: 54, alignment: .center)
                Text("完成").frame(width: 34, alignment: .center)
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(AppTheme.textTertiary)

            Divider().opacity(0.35)

            VStack(spacing: 8) {
                ForEach(Array(sets.enumerated()), id: \.element.id) { idx, set in
                    HStack {
                        Button {
                            store.cycleSetTag(id: set.id)
                        } label: {
                            let label = set.setTag == .normal ? "\(idx + 1)" : set.setTag.shortBadge
                            Text(label)
                                .font(.caption.bold().monospacedDigit())
                                .foregroundStyle(tagColor(set.setTag, completed: set.isCompleted))
                                .frame(width: 26, height: 26)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(set.setTag == .normal ? Color.clear : tagColor(set.setTag, completed: true).opacity(0.14))
                                )
                        }
                        .frame(width: 30, alignment: .center)

                        Text(store.previousSetHint(for: name, setIndex: idx))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.textTertiary)
                            .frame(width: 60, alignment: .center)

                        Button {
                            editingSet = set
                        } label: {
                            HStack(spacing: 4) {
                                Text(formatWeight(set.weightKg))
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(AppTheme.textPrimary)
                                if set.isPR {
                                    Text("PR")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 1)
                                        .background(Capsule().fill(AppTheme.accentBright))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 8).fill(AppTheme.cardElevated))
                        }

                        Button {
                            editingSet = set
                        } label: {
                            Text("\(set.reps)")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AppTheme.textPrimary)
                                .frame(width: 54)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 8).fill(AppTheme.cardElevated))
                        }

                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                store.toggleSetCompletion(id: set.id)
                            }
                        } label: {
                            Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(set.isCompleted ? AppTheme.accentBright : AppTheme.textTertiary)
                                .frame(width: 34, height: 32)
                        }
                    }
                    .opacity(set.isCompleted ? 1.0 : 0.88)
                }
            }
        }
        .glassCard(
            cornerRadius: 18,
            padding: 16,
            highlightBorder: supersetId != nil ? AppTheme.macroCarbs.opacity(0.55) : nil
        )
    }

    private func tagColor(_ tag: SetTag, completed: Bool) -> Color {
        switch tag {
        case .normal: return completed ? AppTheme.accentBright : AppTheme.textSecondary
        case .warmup: return AppTheme.amber
        case .drop: return AppTheme.accentBright
        case .failure: return AppTheme.coral
        }
    }

    private func formatWeight(_ w: Double) -> String {
        String(format: "%.1f", w).replacingOccurrences(of: ".0", with: "")
    }

    private func formatTimer(_ sec: Int) -> String {
        String(format: "%02d:%02d", sec / 60, sec % 60)
    }
}

// MARK: - Exercise Personal History, PR & %1RM Load Table Sheet
struct ExerciseHistorySheet: View {
    @EnvironmentObject var store: AppStore
    let exerciseName: String
    @Environment(\.dismiss) private var dismiss

    private let df: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy/M/d"
        return f
    }()

    var body: some View {
        let history = store.exerciseHistory(for: exerciseName)
        let best1RM = history.map(\.bestSet.estimated1RM).max() ?? 0
        let maxWeight = history.map(\.bestSet.weightKg).max() ?? 0

        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("历史最佳估算 1RM")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                Text("\(String(format: "%.1f", best1RM)) kg")
                                    .font(.title2.bold())
                                    .foregroundStyle(AppTheme.accentBright)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 16, padding: 14)

                            VStack(alignment: .leading, spacing: 4) {
                                Text("最大使用重量")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                Text("\(String(format: "%.1f", maxWeight).replacingOccurrences(of: ".0", with: "")) kg")
                                    .font(.title2.bold())
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 16, padding: 14)
                        }

                        if best1RM > 0 {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("%1RM 训练重量速查")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(AppTheme.textPrimary)
                                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                    ForEach(WorkoutSetLog.percentageTable(for: best1RM).prefix(6), id: \.percent) { row in
                                        HStack {
                                            Text("\(row.percent)%")
                                                .font(.caption.bold())
                                                .foregroundStyle(AppTheme.accentBright)
                                            Spacer()
                                            Text("\(String(format: "%.1f", row.weightKg).replacingOccurrences(of: ".0", with: ""))kg · \(row.repsHint)")
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(AppTheme.textSecondary)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(RoundedRectangle(cornerRadius: 8).fill(AppTheme.cardElevated))
                                    }
                                }
                            }
                            .glassCard(cornerRadius: 18, padding: 16)
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("历次训练记录")
                                .font(.subheadline.bold())
                                .foregroundStyle(AppTheme.textPrimary)

                            if history.isEmpty {
                                Text("暂无历史记录，完成今日训练后将自动归档。")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            } else {
                                ForEach(Array(history.enumerated()), id: \.offset) { _, row in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(df.string(from: row.date))
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(AppTheme.textPrimary)
                                            Text("共 \(row.totalSets) 组 · 容量 \(Int(row.totalVolume)) kg")
                                                .font(.caption2)
                                                .foregroundStyle(AppTheme.textSecondary)
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("\(String(format: "%.1f", row.bestSet.weightKg).replacingOccurrences(of: ".0", with: ""))kg × \(row.bestSet.reps)")
                                                .font(.subheadline.bold())
                                                .foregroundStyle(AppTheme.accentBright)
                                            Text("1RM \(String(format: "%.1f", row.bestSet.estimated1RM))kg")
                                                .font(.caption2)
                                                .foregroundStyle(AppTheme.textSecondary)
                                        }
                                    }
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.cardElevated))
                                }
                            }
                        }
                        .glassCard(cornerRadius: 18, padding: 16)
                    }
                    .padding(18)
                }
            }
            .navigationTitle(exerciseName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Edit Set Sheet
struct EditSetSheet: View {
    let set: WorkoutSetLog
    let onSave: (Double, Int, Double, SetTag) -> Void
    let onOpenPlateCalc: (Double) -> Void
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var weight: Double
    @State private var reps: Int
    @State private var rpe: Double
    @State private var tag: SetTag

    init(
        set: WorkoutSetLog,
        onSave: @escaping (Double, Int, Double, SetTag) -> Void,
        onOpenPlateCalc: @escaping (Double) -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.set = set
        self.onSave = onSave
        self.onOpenPlateCalc = onOpenPlateCalc
        self.onDelete = onDelete
        _weight = State(initialValue: set.weightKg)
        _reps = State(initialValue: set.reps)
        _rpe = State(initialValue: set.rpe)
        _tag = State(initialValue: set.setTag)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("组类型") {
                    Picker("组类型", selection: $tag) {
                        ForEach(SetTag.allCases) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section("重量与次数") {
                    Stepper("重量：\(String(format: "%.1f", weight).replacingOccurrences(of: ".0", with: "")) kg", value: $weight, in: 0...300, step: 2.5)
                    Stepper("次数：\(reps) 次", value: $reps, in: 1...50, step: 1)
                    if weight >= 20 {
                        Button {
                            onOpenPlateCalc(weight)
                        } label: {
                            Label("查看杠铃配片方案", systemImage: "scalemass")
                                .foregroundStyle(AppTheme.accentBright)
                        }
                    }
                }
                Section("体感强度 RPE \(String(format: "%.1f", rpe))") {
                    Slider(value: $rpe, in: 6.0...10.0, step: 0.5)
                        .tint(AppTheme.accentBright)
                }
                Section {
                    Button("删除此组", role: .destructive) {
                        onDelete()
                        dismiss()
                    }
                }
            }
            .navigationTitle(set.exerciseName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        onSave(weight, reps, rpe, tag)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Searchable & Region-Filtered Exercise Library + Custom Exercise Sheet
struct AddExerciseSheet: View {
    let onSelect: (ExerciseTemplate) -> Void
    let onAddCustom: (String, MuscleGroup, Double, Int) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var searchText: String = ""
    @State private var selectedRegion: MajorBodyRegion? = nil
    @State private var showCustomForm: Bool = false
    @State private var customName: String = ""
    @State private var customMuscle: MuscleGroup = .midChest
    @State private var customWeight: Double = 30
    @State private var customReps: Int = 10

    private var filtered: [ExerciseTemplate] {
        ExerciseTemplate.presets.filter { item in
            let matchRegion = selectedRegion == nil || item.primaryMuscle.majorRegion == selectedRegion
            let matchSearch = searchText.trimmingCharacters(in: .whitespaces).isEmpty
                || item.name.localizedCaseInsensitiveContains(searchText)
                || item.primaryMuscle.rawValue.localizedCaseInsensitiveContains(searchText)
            return matchRegion && matchSearch
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        regionChip(title: "全部", region: nil)
                        ForEach(MajorBodyRegion.allCases) { r in
                            regionChip(title: r.rawValue, region: r)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }

                List {
                    ForEach(filtered) { template in
                        Button {
                            onSelect(template)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(template.name)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text("\(template.primaryMuscle.rawValue) · 建议 \(String(format: "%.1f", template.suggestedWeight).replacingOccurrences(of: ".0", with: ""))kg")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "plus.circle")
                                    .foregroundStyle(AppTheme.accentBright)
                            }
                        }
                    }

                    Section {
                        Button {
                            showCustomForm = true
                        } label: {
                            Label("自定义新动作", systemImage: "plus.square.dashed")
                                .foregroundStyle(AppTheme.accentBright)
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "搜索动作或部位（如：上胸、深蹲）")
            .navigationTitle("动作库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { dismiss() } }
            }
            .sheet(isPresented: $showCustomForm) {
                NavigationStack {
                    Form {
                        Section("自定义动作") {
                            TextField("动作名称（如：史密斯上斜推）", text: $customName)
                            Picker("主练肌群", selection: $customMuscle) {
                                ForEach(MuscleGroup.allCases) { m in
                                    Text(m.rawValue).tag(m)
                                }
                            }
                            Stepper("默认重量：\(Int(customWeight)) kg", value: $customWeight, in: 0...250, step: 2.5)
                            Stepper("默认次数：\(customReps) 次", value: $customReps, in: 1...30)
                        }
                    }
                    .navigationTitle("新建动作")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) { Button("取消") { showCustomForm = false } }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("添加") {
                                onAddCustom(customName, customMuscle, customWeight, customReps)
                                showCustomForm = false
                                dismiss()
                            }
                            .disabled(customName.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private func regionChip(title: String, region: MajorBodyRegion?) -> some View {
        let active = selectedRegion == region
        return Button {
            selectedRegion = region
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : AppTheme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? AppTheme.accentBright : AppTheme.card))
                .overlay(Capsule().stroke(AppTheme.border, lineWidth: 0.6))
        }
    }
}

struct PosterPreviewSheet: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var savedTip: String?

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                VStack(spacing: 16) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.10), radius: 14, y: 6)
                        .padding(.horizontal)

                    if let tip = savedTip {
                        Text(tip)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.accentBright)
                    }

                    Button {
                        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                        savedTip = "已保存至系统相册"
                    } label: {
                        Text("保存训练战报卡")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.accentBright))
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("训练完成 · 战报")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("完成") { dismiss() } }
            }
        }
    }
}
