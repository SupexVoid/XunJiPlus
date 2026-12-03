import SwiftUI

/// Global Natural-Language & Voice Input Overlay (#5 P0 Core).
/// Supports live Speech/AVAudioEngine capture, direct text entry, and
/// one-tap Simulator voice demo presets for bulletproof classroom demos.
struct VoiceCapsuleSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var inputText: String = ""
    @State private var isParsing: Bool = false
    @State private var parsedResult: ParsedVoiceAction?
    @State private var simulatedWavePhase: CGFloat = 0

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        // Header badge
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(AppTheme.mint)
                            Text("智谱 GLM 意图解析 · 支持练 / 吃 / 测一句话入库")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding(.top, 4)

                        // Animated Waveform + Live Mic Button
                        VStack(spacing: 14) {
                            WaveformBarsView(
                                level: store.voiceCoach.isRecording ? store.voiceCoach.audioLevel : (isParsing ? 0.65 : 0.14),
                                isActive: store.voiceCoach.isRecording || isParsing
                            )
                            .frame(height: 54)

                            Button {
                                toggleRecording()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: store.voiceCoach.isRecording ? "stop.circle.fill" : "mic.fill")
                                        .font(.title3.bold())
                                    Text(store.voiceCoach.isRecording ? "停止并交由 AI 解析" : "点击开始语音录入")
                                        .font(.headline)
                                }
                                .foregroundStyle(store.voiceCoach.isRecording ? .white : .black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(store.voiceCoach.isRecording ? AppTheme.fireGradient : AppTheme.heroGradient)
                                )
                            }

                            Text(store.voiceCoach.statusMessage)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .glassCard(highlightBorder: store.voiceCoach.isRecording ? AppTheme.coral.opacity(0.7) : nil)

                        // Text input + Send (mirrors live transcript or manual typing)
                        VStack(alignment: .leading, spacing: 10) {
                            Text("语音转写 / 直接输入")
                                .font(.caption.bold())
                                .foregroundStyle(AppTheme.textSecondary)

                            HStack(spacing: 10) {
                                TextField("例如：刚卧推 62.5 公斤推了 8 个，快力竭了", text: $inputText, axis: .vertical)
                                    .lineLimit(2...3)
                                    .textFieldStyle(.plain)
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.cardElevated))

                                Button {
                                    submitTranscript(inputText)
                                } label: {
                                    if isParsing {
                                        ProgressView().tint(.black)
                                            .frame(width: 48, height: 48)
                                            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.mint))
                                    } else {
                                        Image(systemName: "arrow.up.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(.black)
                                            .frame(width: 48, height: 48)
                                            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.mint))
                                    }
                                }
                                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isParsing)
                            }
                        }
                        .glassCard()

                        // Parsed Structured Result Card
                        if let result = parsedResult {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Label("AI 已自动结构化入库", systemImage: "checkmark.seal.fill")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(AppTheme.mint)
                                    Spacer()
                                    Text(intentLabel(result.intent))
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(AppTheme.mint.opacity(0.18)))
                                        .foregroundStyle(AppTheme.mint)
                                }

                                Text(result.summaryTitle)
                                    .font(.headline)
                                    .foregroundStyle(.white)

                                Text(result.coachReply)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.white.opacity(0.86))

                                Button {
                                    dismiss()
                                } label: {
                                    Text("前往对应页面查看")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.cardElevated))
                                        .foregroundStyle(AppTheme.mint)
                                }
                            }
                            .glassCard(highlightBorder: AppTheme.mint.opacity(0.6))
                            .transition(.scale.combined(with: .opacity))
                        }

                        // One-tap Demo Presets (Zero-friction Simulator presentation)
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label("模拟器一键语音样例（演示专用）", systemImage: "bolt.circle.fill")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(AppTheme.amber)
                                Spacer()
                            }

                            ForEach(SampleData.voicePresets) { preset in
                                Button {
                                    inputText = preset.transcript
                                    submitTranscript(preset.transcript)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: preset.icon)
                                            .font(.body.bold())
                                            .foregroundStyle(AppTheme.mint)
                                            .frame(width: 34, height: 34)
                                            .background(Circle().fill(AppTheme.mint.opacity(0.14)))

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(preset.category)
                                                .font(.caption.bold())
                                                .foregroundStyle(AppTheme.amber)
                                            Text("“\(preset.transcript)”")
                                                .font(.subheadline)
                                                .foregroundStyle(.white)
                                                .multilineTextAlignment(.leading)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
                                }
                                .disabled(isParsing)
                            }
                        }
                        .glassCard()
                    }
                    .padding()
                }
            }
            .navigationTitle("AI 语音免手记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        store.voiceCoach.stopListening()
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.mint)
                }
            }
            .onChange(of: store.voiceCoach.liveTranscript) { _, newValue in
                if !newValue.isEmpty {
                    inputText = newValue
                }
            }
            .onDisappear {
                store.voiceCoach.stopListening()
            }
        }
    }

    private func toggleRecording() {
        if store.voiceCoach.isRecording {
            store.voiceCoach.stopListening()
            let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                submitTranscript(text)
            }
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
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                parsedResult = result
                isParsing = false
            }
        }
    }

    private func intentLabel(_ intent: VoiceIntentType) -> String {
        switch intent {
        case .workout: return "训练记录"
        case .diet: return "饮食热量"
        case .body: return "体重睡眠"
        case .chat: return "教练对话"
        }
    }
}

struct WaveformBarsView: View {
    let level: CGFloat
    let isActive: Bool
    @State private var tick: Double = 0

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.08)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<18, id: \.self) { i in
                    let wave: Double = isActive
                        ? (0.28 + 0.72 * abs(sin(t * 5.2 + Double(i) * 0.55))) * max(Double(level), 0.35)
                        : 0.14 + 0.06 * abs(sin(Double(i) * 0.6))
                    Capsule()
                        .fill(isActive ? AppTheme.heroGradient : LinearGradient(colors: [Color.white.opacity(0.25)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 5, height: max(8, CGFloat(48.0 * wave)))
                }
            }
        }
    }
}
