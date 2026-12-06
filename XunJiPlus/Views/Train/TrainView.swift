import SwiftUI
import UIKit

/// True XunJi-style Clear Set-by-Set Workout Logger with unobtrusive AI Coach & Voice Helper.
struct TrainView: View {
    @EnvironmentObject var store: AppStore

    @State private var editingSet: WorkoutSetLog?
    @State private var showAddExerciseSheet: Bool = false
    @State private var generatedPoster: UIImage?
    @State private var showPosterSheet: Bool = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        sessionSummaryBar

                        if !store.latestCoachFeedback.isEmpty || store.restSecondsRemaining > 0 {
                            compactCoachToast
                        }

                        // Exercise-grouped set tables (clear at a glance!)
                        ForEach(store.groupedActiveExercises, id: \.name) { group in
                            exerciseCard(name: group.name, muscle: group.primary, sets: group.sets)
                        }

                        // Clean bottom actions
                        HStack(spacing: 12) {
                            Button {
                                showAddExerciseSheet = true
                            } label: {
                                Label("添加动作", systemImage: "plus")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.card))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 0.7))
                            }

                            Button {
                                store.isVoiceSheetPresented = true
                            } label: {
                                Label("语音记组", systemImage: "mic")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.inkInverse)
                                    .frame(width: 124)
                                    .padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.ink))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("训练记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        store.isFormCheckPresented = true
                    } label: {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        generatedPoster = store.finishActiveWorkout()
                        showPosterSheet = true
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                }
            }
            .sheet(item: $editingSet) { set in
                EditSetSheet(set: set) { w, r, rpe in
                    store.updateSet(id: set.id, weightKg: w, reps: r, rpe: rpe)
                } onDelete: {
                    store.deleteSet(id: set.id)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showAddExerciseSheet) {
                AddExerciseSheet { template in
                    store.addExerciseToActiveSession(template)
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showPosterSheet) {
                if let poster = generatedPoster {
                    PosterPreviewSheet(image: poster)
                }
            }
        }
    }

    // MARK: - Minimal Session Summary Strip
    private var sessionSummaryBar: some View {
        HStack {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("容量")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(Int(store.activeSessionVolumeKg)) kg")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                }
                Divider().frame(height: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("已完成")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(store.completedActiveSets.count) / \(store.activeWorkoutSets.count) 组")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
            Spacer()

            if store.restSecondsRemaining > 0 {
                Button {
                    store.stopRestTimer()
                } label: {
                    Label(formatTimer(store.restSecondsRemaining), systemImage: "timer")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(AppTheme.accent.opacity(0.12)))
                }
            } else {
                Button {
                    store.isFormCheckPresented = true
                } label: {
                    Label("动作纠错", systemImage: "video")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(AppTheme.card))
                }
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Subtle 1-2 Line AI Encouragement Strip
    private var compactCoachToast: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.caption)
                .foregroundStyle(AppTheme.accent)
                .padding(.top, 3)

            Text(store.latestCoachFeedback.isEmpty ? "组间休息中，调整呼吸准备下一组。" : store.latestCoachFeedback)
                .font(.caption)
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                store.voiceCoach.speak(store.latestCoachFeedback, persona: store.selectedPersona, enabled: true)
            } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.card)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 0.6))
        )
    }

    // MARK: - XunJi-style Exercise Card with Set Table
    private func exerciseCard(name: String, muscle: MuscleGroup, sets: [WorkoutSetLog]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(name)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Text(muscle.rawValue)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppTheme.accent.opacity(0.10)))
                Spacer()
                Button {
                    store.addEmptySet(to: name)
                } label: {
                    Image(systemName: "plus")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppTheme.cardElevated))
                }
            }

            // Table column headers
            HStack {
                Text("组").frame(width: 26, alignment: .center)
                Text("上次").frame(width: 64, alignment: .center)
                Text("重量 kg").frame(maxWidth: .infinity)
                Text("次数").frame(width: 56, alignment: .center)
                Text("完成").frame(width: 36, alignment: .center)
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(AppTheme.textTertiary)

            Divider().opacity(0.35)

            // Crisp set rows
            VStack(spacing: 8) {
                ForEach(Array(sets.enumerated()), id: \.element.id) { idx, set in
                    HStack {
                        Text("\(idx + 1)")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(set.isCompleted ? AppTheme.accent : AppTheme.textSecondary)
                            .frame(width: 26, alignment: .center)

                        Text(store.previousSetHint(for: name, setIndex: idx))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.textTertiary)
                            .frame(width: 64, alignment: .center)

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
                                        .background(Capsule().fill(AppTheme.accent))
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
                                .frame(width: 56)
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
                                .foregroundStyle(set.isCompleted ? AppTheme.accent : AppTheme.textTertiary)
                                .frame(width: 36, height: 32)
                        }
                    }
                    .opacity(set.isCompleted ? 1.0 : 0.88)
                }
            }
        }
        .glassCard(cornerRadius: 18, padding: 16)
    }

    private func formatWeight(_ w: Double) -> String {
        String(format: "%.1f", w).replacingOccurrences(of: ".0", with: "")
    }

    private func formatTimer(_ sec: Int) -> String {
        String(format: "%02d:%02d", sec / 60, sec % 60)
    }
}

// MARK: - Edit Set Sheet (Weight / Reps / RPE / Delete)
struct EditSetSheet: View {
    let set: WorkoutSetLog
    let onSave: (Double, Int, Double) -> Void
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var weight: Double
    @State private var reps: Int
    @State private var rpe: Double

    init(set: WorkoutSetLog, onSave: @escaping (Double, Int, Double) -> Void, onDelete: @escaping () -> Void) {
        self.set = set
        self.onSave = onSave
        self.onDelete = onDelete
        _weight = State(initialValue: set.weightKg)
        _reps = State(initialValue: set.reps)
        _rpe = State(initialValue: set.rpe)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("重量与次数") {
                    Stepper("重量：\(String(format: "%.1f", weight).replacingOccurrences(of: ".0", with: "")) kg", value: $weight, in: 0...300, step: 2.5)
                    Stepper("次数：\(reps) 次", value: $reps, in: 1...50, step: 1)
                }
                Section("体感强度 RPE \(String(format: "%.1f", rpe))") {
                    Slider(value: $rpe, in: 6.0...10.0, step: 0.5)
                        .tint(AppTheme.accent)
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
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        onSave(weight, reps, rpe)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Add Exercise Sheet
struct AddExerciseSheet: View {
    let onSelect: (ExerciseTemplate) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(ExerciseTemplate.presets) { template in
                Button {
                    onSelect(template)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(template.name)
                                .font(.body.weight(.medium))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(template.primaryMuscle.rawValue)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "plus.circle")
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
            .navigationTitle("选择动作")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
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
                        .padding(.horizontal)

                    if let tip = savedTip {
                        Text(tip)
                            .font(.caption)
                            .foregroundStyle(AppTheme.accent)
                    }

                    Button {
                        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                        savedTip = "已保存至相册"
                    } label: {
                        Text("保存训练卡片")
                            .font(.subheadline.bold())
                            .foregroundStyle(AppTheme.inkInverse)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.ink))
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("训练完成")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
