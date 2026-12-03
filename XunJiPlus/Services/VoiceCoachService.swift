import Foundation
import AVFoundation
import Speech
import Combine

/// Handles AVFoundation Coach TTS encouragement and Speech/AVAudioEngine live voice input.
@MainActor
final class VoiceCoachService: NSObject, ObservableObject {
    @Published var isRecording: Bool = false
    @Published var isSpeaking: Bool = false
    @Published var liveTranscript: String = ""
    @Published var audioLevel: CGFloat = 0.08
    @Published var statusMessage: String = "按住说话，或点下方预设语音一键体验"

    private let synthesizer = AVSpeechSynthesizer()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: - AVFoundation TTS Coach Voice

    func speak(_ text: String, persona: CoachPersona, enabled: Bool) {
        guard enabled, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        switch persona {
        case .hypeBro:
            utterance.rate = 0.54
            utterance.pitchMultiplier = 1.08
        case .warmCheer:
            utterance.rate = 0.49
            utterance.pitchMultiplier = 1.12
        case .sciencePro:
            utterance.rate = 0.52
            utterance.pitchMultiplier = 0.96
        }
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    // MARK: - Speech + AVAudioEngine Live Recording

    func startListening() {
        stopSpeaking()
        liveTranscript = ""

        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            Task { @MainActor [weak self] in
                guard let self else { return }
                guard authStatus == .authorized else {
                    self.statusMessage = "未授语音识别权限（模拟器可直接点下方语音样例或输入文字）"
                    return
                }
                self.beginAudioCapture()
            }
        }
    }

    private func beginAudioCapture() {
        stopListening()

        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            statusMessage = "语音引擎暂不可用，请点击下方预设语音或直接输入"
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            self.recognitionRequest = request

            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 0 else {
                statusMessage = "当前虚拟机无可用麦克风输入，请使用下方快捷语音样例"
                return
            }

            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                request.append(buffer)
                let rms = Self.computeRMS(buffer: buffer)
                Task { @MainActor [weak self] in
                    self?.audioLevel = min(max(CGFloat(rms) * 8.0, 0.08), 1.0)
                }
            }

            audioEngine.prepare()
            try audioEngine.start()
            isRecording = true
            statusMessage = "正在聆听…说完点击结束即可 AI 自动入库"

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let result {
                        self.liveTranscript = result.bestTranscription.formattedString
                    }
                    if error != nil {
                        self.stopListening()
                    }
                }
            }
        } catch {
            statusMessage = "麦克风未就绪（虚拟机常见），可直接点预设语音或打字演示"
            stopListening()
        }
    }

    func stopListening() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isRecording = false
        audioLevel = 0.08
    }

    private static func computeRMS(buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData?[0] else { return 0 }
        let frameCount = Int(buffer.frameLength)
        guard frameCount > 0 else { return 0 }
        var sum: Float = 0
        for i in 0..<frameCount {
            let sample = channelData[i]
            sum += sample * sample
        }
        return sqrt(sum / Float(frameCount))
    }
}

extension VoiceCoachService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
        }
    }
}
