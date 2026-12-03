import SwiftUI
import UIKit

struct TrainView: View {
    @EnvironmentObject var store: AppStore

    @State private var selectedExercise: ExerciseTemplate = ExerciseTemplate.presets[0]
    @State private var weightKg: Double = 62.5
    @State private var reps: Int = 8
    @State private var rpe: Double = 8.5

    @State private var showFormCheckSheet: Bool = false
    @State private var generatedPoster: UIImage?
    @State private var showPosterSheet: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        topMetricsBar
                        aiCoachLiveCard
                        quickSetLoggerCard
                        todaySetsListCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 112)
                }
            }
            .navigationTitle("开练 · AI 陪练")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showFormCheckSheet = true
                    } label: {
                        Label("动作纠错", systemImage: "figure.strengthtraining.traditional")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.blue)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        generatedPoster = store.finishActiveWorkout()
                        showPosterSheet = true
                    } label: {
                        Text("生成战报")
                            .font(.caption.bold())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(AppTheme.mint))
                    }
                }
            }
            .sheet(isPresented: $showFormCheckSheet) {
                FormCheckView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showPosterSheet) {
                if let poster = generatedPoster {
                    PosterPreviewSheet(image: poster)
                }
            }
        }
    }

    // MARK: - Top Live Session Metrics + Pose Check Banner
    private var topMetricsBar: some View {
        HStack(spacing: 10) {
            miniMetric(title: "本次容量", value: "\(Int(store.activeSessionVolumeKg)) kg", color: AppTheme.mint)
            miniMetric(title: "已完成", value: "\(store.activeWorkoutSets.count) 组", color: AppTheme.blue)
            miniMetric(title: "新破 PR", value: "\(store.activeSessionPRCount)", color: AppTheme.amber)
        }
    }

    private func miniMetric(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.bold())
                .foregroundStyle(AppTheme.textSecondary)
            Text(value)
                .font(.system(size: 19, weight: .black, design: .rounded))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(AppTheme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))
    }

    // MARK: - AI Live Streaming Coach Card (P0 Core Highlight)
    private var aiCoachLiveCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("AI 实时教练反馈", systemImage: store.selectedPersona.icon)
                    .font(.subheadline.bold())
                    .foregroundStyle(AppTheme.mint)

                if store.isStreamingCoach {
                    ProgressView()
                        .scaleEffect(0.75)
                        .tint(AppTheme.mint)
                }

                Spacer()

                if store.restSecondsRemaining > 0 {
                    Button {
                        store.stopRestTimer()
                    } label: {
                        Label("休息 \(store.restSecondsRemaining)s", systemImage: "timer")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.amber)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppTheme.amber.opacity(0.18)))
                    }
                }

                Button {
                    store.voiceEncouragementEnabled.toggle()
                } label: {
                    Image(systemName: store.voiceEncouragementEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.subheadline)
                        .foregroundStyle(store.voiceEncouragementEnabled ? AppTheme.mint : AppTheme.textSecondary)
                }
            }

            // Persona Switcher Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(CoachPersona.allCases) { persona in
                        let isSelected = store.selectedPersona == persona
                        Button {
                            store.selectedPersona = persona
                            store.saveToDisk()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: persona.icon)
                                Text(persona.rawValue)
                            }
                            .font(.caption.bold())
                            .foregroundStyle(isSelected ? .black : Color.white.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule().fill(isSelected ? AppTheme.mint : AppTheme.cardElevated)
                            )
                        }
                    }
                }
            }

            // Live Streamed Message
            Text(store.latestCoachFeedback)
                .font(.subheadline)
                .foregroundStyle(.white)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))

            HStack {
                Button {
                    store.voiceCoach.speak(store.latestCoachFeedback, persona: store.selectedPersona, enabled: true)
                } label: {
                    Label("再听一遍打气语音", systemImage: "play.circle.fill")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.mint)
                }
                Spacer()
                Button {
                    showFormCheckSheet = true
                } label: {
                    Label("AI 视频骨骼动作纠错 →", systemImage: "video.badge.waveform")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.blue)
                }
            }
        }
        .glassCard(highlightBorder: AppTheme.mint.opacity(0.45))
    }

    // MARK: - XunJi-style Fast Set Logger
    private var quickSetLoggerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("快速记一组")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    store.isVoiceSheetPresented = true
                } label: {
                    Label("语音免手记", systemImage: "mic.fill")
                        .font(.caption.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(AppTheme.heroGradient))
                }
            }

            // Exercise horizontal picker
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ExerciseTemplate.presets) { template in
                        let selected = template.name == selectedExercise.name
                        Button {
                            selectedExercise = template
                            weightKg = template.suggestedWeight
                            reps = template.suggestedReps
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(template.name)
                                    .font(.caption.bold())
                                Text(template.primaryMuscle.rawValue)
                                    .font(.caption2)
                                    .opacity(0.75)
                            }
                            .foregroundStyle(selected ? .black : .white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 12).fill(selected ? AppTheme.mint : AppTheme.cardElevated))
                        }
                    }
                }
            }

            // Weight & Reps big steppers
            HStack(spacing: 12) {
                VStack(spacing: 6) {
                    Text("重量 (kg)")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textSecondary)
                    HStack(spacing: 12) {
                        Button { weightKg = max(0, weightKg - 2.5) } label: {
                            Image(systemName: "minus.circle.fill").font(.title2).foregroundStyle(AppTheme.textSecondary)
                        }
                        Text(String(format: "%.1f", weightKg).replacingOccurrences(of: ".0", with: ""))
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(minWidth: 58)
                        Button { weightKg += 2.5 } label: {
                            Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(AppTheme.mint)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))

                VStack(spacing: 6) {
                    Text("次数 (Reps)")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textSecondary)
                    HStack(spacing: 12) {
                        Button { reps = max(1, reps - 1) } label: {
                            Image(systemName: "minus.circle.fill").font(.title2).foregroundStyle(AppTheme.textSecondary)
                        }
                        Text("\(reps)")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(minWidth: 38)
                        Button { reps += 1 } label: {
                            Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(AppTheme.mint)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
            }

            // RPE Slider
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("体感难度 RPE")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    Text(rpeLabel(rpe))
                        .font(.caption.bold())
                        .foregroundStyle(rpe >= 9.0 ? AppTheme.coral : AppTheme.mint)
                }
                Slider(value: $rpe, in: 6.5...10.0, step: 0.5)
                    .tint(rpe >= 9.0 ? AppTheme.coral : AppTheme.mint)
            }

            Button {
                store.logWorkoutSet(
                    exerciseName: selectedExercise.name,
                    weightKg: weightKg,
                    reps: reps,
                    rpe: rpe
                )
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("完成本组 · 获取 AI 鼓励与下组建议")
                        .font(.subheadline.bold())
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.heroGradient))
            }
        }
        .glassCard()
    }

    // MARK: - Today's Completed Sets
    private var todaySetsListCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("今日训练流水（实时联动肌群热力图）")
                .font(.subheadline.bold())
                .foregroundStyle(.white)

            ForEach(Array(store.activeWorkoutSets.enumerated()), id: \.element.id) { idx, set in
                HStack(spacing: 12) {
                    Text("#\(store.activeWorkoutSets.count - idx)")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.mint)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppTheme.mint.opacity(0.14)))

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(set.exerciseName)
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                            if set.isPR {
                                Text("NEW PR")
                                    .font(.system(size: 10, weight: .black))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(AppTheme.amber))
                            }
                        }
                        Text("\(set.primaryMuscle.rawValue) · 估算1RM \(String(format: "%.1f", set.estimated1RM))kg \(set.note.isEmpty ? "" : "· \(set.note)")")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(String(format: "%.1f", set.weightKg).replacingOccurrences(of: ".0", with: ""))kg × \(set.reps)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text("RPE \(String(format: "%.1f", set.rpe))")
                            .font(.caption2.bold())
                            .foregroundStyle(set.rpe >= 9.0 ? AppTheme.coral : AppTheme.mint)
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.cardElevated))
            }
        }
        .glassCard()
    }

    private func rpeLabel(_ value: Double) -> String {
        switch value {
        case ..<7.5: return String(format: "%.1f · 轻松热身", value)
        case 7.5..<8.5: return String(format: "%.1f · 刚好有泵感", value)
        case 8.5..<9.5: return String(format: "%.1f · 很重，还剩1次余力", value)
        default: return String(format: "%.1f · 极限力竭", value)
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
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: AppTheme.mint.opacity(0.25), radius: 18)
                        .padding(.horizontal)

                    if let tip = savedTip {
                        Text(tip)
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.mint)
                    }

                    HStack(spacing: 12) {
                        Button {
                            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                            savedTip = "已尝试保存至相册（Core Image 战报渲染完成）"
                        } label: {
                            Label("保存高清战报", systemImage: "square.and.arrow.down.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.heroGradient))
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("训后 AI 战报卡片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }.foregroundStyle(AppTheme.mint)
                }
            }
        }
    }
}
