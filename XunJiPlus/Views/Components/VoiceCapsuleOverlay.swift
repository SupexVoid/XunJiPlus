import SwiftUI

/// Minimalist Monochrome Voice Helper Sheet (#5 Auxiliary Hands-Free Logging).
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
                    VStack(spacing: 18) {
                        // Waveform + Single Clean Mic Button
                        VStack(spacing: 16) {
                            WaveformBarsView(
                                level: store.voiceCoach.isRecording ? store.voiceCoach.audioLevel : (isParsing ? 0.6 : 0.14),
                                isActive: store.voiceCoach.isRecording || isParsing
                            )
                            .frame(height: 48)

                            Button {
                                toggleRecording()
                            } label: {
                                Label(store.voiceCoach.isRecording ? "停止并解析" : "按住 / 点击说话", systemImage: store.voiceCoach.isRecording ? "stop.fill" : "mic.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(store.voiceCoach.isRecording ? .white : AppTheme.inkInverse)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(store.voiceCoach.isRecording ? AppTheme.coral : AppTheme.ink)
                                    )
                            }
                        }
                        .glassCard()

                        // Direct input bar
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
                                        .foregroundStyle(AppTheme.inkInverse)
                                        .frame(width: 44, height: 44)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.ink))
                                }
                            }
                            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isParsing)
                        }

                        if let result = parsedResult {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("已入库")
                                        .font(.caption.bold())
                                        .foregroundStyle(AppTheme.accent)
                                    Spacer()
                                    Text(result.summaryTitle)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(AppTheme.textPrimary)
                                }
                                Text(result.coachReply)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            .glassCard()
                        }

                        // Compact Voice Presets
                        VStack(alignment: .leading, spacing: 10) {
                            Text("常用口令示例")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textSecondary)

                            ForEach(SampleData.voicePresets) { preset in
                                Button {
                                    inputText = preset.transcript
                                    submitTranscript(preset.transcript)
                                } label: {
                                    HStack {
                                        Text(preset.transcript)
                                            .font(.subheadline)
                                            .foregroundStyle(AppTheme.textPrimary)
                                            .multilineTextAlignment(.leading)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundStyle(AppTheme.textTertiary)
                                    }
                                    .padding(13)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.card))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border, lineWidth: 0.6))
                                }
                                .disabled(isParsing)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("语音辅助记组")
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
                        .fill(isActive ? AppTheme.accent : AppTheme.textTertiary.opacity(0.45))
                        .frame(width: 4, height: max(6, CGFloat(42.0 * wave)))
                }
            }
        }
    }
}
