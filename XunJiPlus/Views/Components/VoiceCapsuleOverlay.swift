import SwiftUI

/// Hands-Free AI Voice Logging Sheet (#5): supports real Speech/AVAudioEngine + Simulator sample presets
/// and renders live mic/permission status clearly.
struct VoiceCapsuleSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var inputText: String = ""
    @State private var isParsing: Bool = false
    @State private var parsedResult: ParsedVoiceAction?

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // Waveform + Single Clean Mic Button + Live Status
                        VStack(spacing: 14) {
                            WaveformBarsView(
                                level: store.voiceCoach.isRecording ? store.voiceCoach.audioLevel : (isParsing ? 0.6 : 0.14),
                                isActive: store.voiceCoach.isRecording || isParsing
                            )
                            .frame(height: 46)

                            Button {
                                toggleRecording()
                            } label: {
                                Label(store.voiceCoach.isRecording ? "停止并解析" : "按住 / 点击说话", systemImage: store.voiceCoach.isRecording ? "stop.fill" : "mic.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(store.voiceCoach.isRecording ? AppTheme.coral : AppTheme.accentBright)
                                    )
                            }

                            Text(store.voiceCoach.statusMessage)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .glassCard()

                        // Direct text input bar
                        HStack(spacing: 10) {
                            TextField("说或输入：卧推 62.5 公斤 8 个", text: $inputText)
                                .textFieldStyle(.plain)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.card))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border, lineWidth: 0.6))

                            Button {
                                submitTranscript(inputText)
                            } label: {
                                if isParsing {
                                    ProgressView().frame(width: 44, height: 44)
                                } else {
                                    Image(systemName: "arrow.up")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.accentBright))
                                }
                            }
                            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isParsing)
                        }

                        if let result = parsedResult {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Label("已自动入库", systemImage: "checkmark.circle.fill")
                                        .font(.caption.bold())
                                        .foregroundStyle(AppTheme.accentBright)
                                    Spacer()
                                    Text(result.summaryTitle)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(AppTheme.textPrimary)
                                }
                                Text(result.coachReply)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .lineSpacing(3)

                                Button {
                                    jumpToResultPage(for: result.intent)
                                } label: {
                                    Text("查看入库记录 ›")
                                        .font(.caption.bold())
                                        .foregroundStyle(AppTheme.accentBright)
                                }
                            }
                            .glassCard(highlightBorder: AppTheme.accentBright.opacity(0.4))
                        }

                        // Compact Voice Presets (1-tap Simulator demo!)
                        VStack(alignment: .leading, spacing: 10) {
                            Text("常用口令示例（点击一键体验）")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textSecondary)

                            ForEach(SampleData.voicePresets) { preset in
                                Button {
                                    inputText = preset.transcript
                                    submitTranscript(preset.transcript)
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: preset.icon)
                                            .font(.caption.bold())
                                            .foregroundStyle(AppTheme.accentBright)
                                            .frame(width: 28, height: 28)
                                            .background(Circle().fill(AppTheme.accentBright.opacity(0.10)))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(preset.category)
                                                .font(.caption2.bold())
                                                .foregroundStyle(AppTheme.accentBright)
                                            Text(preset.transcript)
                                                .font(.subheadline)
                                                .foregroundStyle(AppTheme.textPrimary)
                                                .multilineTextAlignment(.leading)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundStyle(AppTheme.textTertiary)
                                    }
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.card))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border, lineWidth: 0.6))
                                }
                                .disabled(isParsing)
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("AI 语音胶囊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        store.voiceCoach.stopListening()
                        dismiss()
                    }
                }
            }
            .onChange(of: store.voiceCoach.liveTranscript) { _, newValue in
                if !newValue.isEmpty { inputText = newValue }
            }
            .onDisappear { store.voiceCoach.stopListening() }
        }
    }

    private func toggleRecording() {
        if store.voiceCoach.isRecording {
            store.voiceCoach.stopListening()
            let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { submitTranscript(text) }
        } else {
            parsedResult = nil
            store.voiceCoach.startListening()
        }
    }

    private func submitTranscript(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        store.voiceCoach.stopListening()
        isParsing = true
        Task {
            let result = await store.handleVoiceTranscript(clean)
            withAnimation {
                parsedResult = result
                isParsing = false
            }
        }
    }

    private func jumpToResultPage(for intent: VoiceIntentType) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            switch intent {
            case .workout:
                store.isActiveWorkoutPresented = true
            case .diet:
                store.isDietSheetPresented = true
            case .body:
                store.selectedTab = 1
            case .chat:
                break
            }
        }
    }
}

struct WaveformBarsView: View {
    let level: CGFloat
    let isActive: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.08)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<16, id: \.self) { i in
                    let wave: Double = isActive
                        ? (0.28 + 0.72 * abs(sin(t * 5.2 + Double(i) * 0.55))) * max(Double(level), 0.35)
                        : 0.14 + 0.05 * abs(sin(Double(i) * 0.6))
                    Capsule()
                        .fill(isActive ? AppTheme.accentBright : AppTheme.textTertiary.opacity(0.45))
                        .frame(width: 4, height: max(6, CGFloat(42.0 * wave)))
                }
            }
        }
    }
}
