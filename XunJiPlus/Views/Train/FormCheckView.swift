import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct PickedVideoFile: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let copyURL = FileManager.default.temporaryDirectory.appendingPathComponent("pose_\(UUID().uuidString).mov")
            try FileManager.default.copyItem(at: received.file, to: copyURL)
            return Self(url: copyURL)
        }
    }
}

/// #1 Highlight: AI Video Skeleton Form Checker (AVFoundation + Vision + Zhipu AI)
/// with warning-highlighted biomechanical anomaly frames, knee-angle arc & detected issues breakdown.
struct FormCheckView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedVideoItem: PhotosPickerItem?
    @State private var frames: [SkeletonFrame] = []
    @State private var currentIndex: Int = 0
    @State private var isPlaying: Bool = false
    @State private var isAnalyzing: Bool = false
    @State private var report: PoseCheckReport?
    @State private var aiCritique: String = ""
    @State private var playbackTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        HStack(spacing: 10) {
                            PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                                Label("上传动作视频", systemImage: "video.badge.plus")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.accentBright))
                            }

                            Button {
                                runBuiltInSquatDemo()
                            } label: {
                                Label("深蹲演示", systemImage: "play")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .frame(width: 118)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.card))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 0.7))
                            }
                        }

                        skeletonViewport

                        if !frames.isEmpty {
                            HStack(spacing: 12) {
                                Button { togglePlay() } label: {
                                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                        .font(.body)
                                        .foregroundStyle(AppTheme.textPrimary)
                                        .frame(width: 32, height: 32)
                                }

                                Slider(
                                    value: Binding(
                                        get: { Double(currentIndex) },
                                        set: { currentIndex = Int($0) }
                                    ),
                                    in: 0...Double(max(frames.count - 1, 1)),
                                    step: 1
                                )
                                .tint(AppTheme.accentBright)

                                Text(String(format: "%.1fs", currentFrame?.timestampSec ?? 0))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .frame(width: 34)
                            }
                            .glassCard(cornerRadius: 14, padding: 12)
                        }

                        if let report {
                            reportCard(report)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("AI 动作视频骨骼纠错")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        stopPlayback()
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedVideoItem) { _, newItem in
                guard let newItem else { return }
                loadPickedVideo(newItem)
            }
            .onAppear {
                if frames.isEmpty { runBuiltInSquatDemo() }
            }
            .onDisappear { stopPlayback() }
        }
    }

    private var currentFrame: SkeletonFrame? {
        guard !frames.isEmpty, currentIndex < frames.count else { return nil }
        return frames[currentIndex]
    }

    private func isAnomalyFrame(_ frame: SkeletonFrame) -> Bool {
        frame.phaseLabel.contains("偏浅") || frame.torsoLeanDeg > 31
    }

    private var skeletonViewport: some View {
        let anomaly = currentFrame.map { isAnomalyFrame($0) } ?? false
        return ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(red: 0.08, green: 0.09, blue: 0.12))

            if let img = currentFrame?.previewImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .opacity(0.7)
            }

            if let frame = currentFrame {
                SkeletonOverlayCanvas(frame: frame, isWarning: anomaly)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }

            if let frame = currentFrame {
                VStack {
                    HStack {
                        HStack(spacing: 5) {
                            if anomaly {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.amber)
                            }
                            Text(frame.phaseLabel)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(anomaly ? AppTheme.coral.opacity(0.85) : .black.opacity(0.55)))

                        Spacer()
                        Text("\(frame.repCount) 次")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(AppTheme.accentBright))
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        hudPill(label: "膝角", value: "\(Int(frame.kneeAngleDeg))°", warn: anomaly)
                        hudPill(label: "髋角", value: "\(Int(frame.hipAngleDeg))°", warn: false)
                        hudPill(label: "前倾", value: "\(Int(frame.torsoLeanDeg))°", warn: frame.torsoLeanDeg > 31)
                    }
                }
                .padding(14)
            }

            if isAnalyzing {
                ZStack {
                    Color.black.opacity(0.55).clipShape(RoundedRectangle(cornerRadius: 20))
                    ProgressView("Vision 骨骼解析中...")
                        .tint(.white)
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(height: 330)
    }

    private func hudPill(label: String, value: String, warn: Bool) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.72))
            Text(value)
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(warn ? AppTheme.proYellow : .white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 10).fill(.black.opacity(0.55)))
    }

    private func reportCard(_ r: PoseCheckReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(r.exerciseName)
                        .font(.subheadline.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("\(r.totalReps) 次 · 最小膝角 \(Int(r.minKneeAngleDeg))° · 最大前倾 \(Int(r.maxTorsoLeanDeg))°")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("\(r.formScore) 分")
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.accentBright)
            }

            if !r.detectedIssues.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(r.detectedIssues, id: \.self) { issue in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(AppTheme.amber)
                                .padding(.top, 2)
                            Text(issue)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.amber.opacity(0.08)))
            }

            Divider().opacity(0.35)

            Text(aiCritique.isEmpty ? "正在生成生物力学纠错建议..." : aiCritique)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
                .lineSpacing(4)
        }
        .glassCard(cornerRadius: 18, padding: 16)
    }

    private func runBuiltInSquatDemo() {
        stopPlayback()
        isAnalyzing = true
        aiCritique = ""
        Task {
            try? await Task.sleep(nanoseconds: 250_000_000)
            let (seq, rep) = PoseAnalyzerService.makeSimulatorDemoSequence()
            self.frames = seq
            self.report = rep
            self.currentIndex = 0
            self.isAnalyzing = false
            self.startPlayback()

            self.aiCritique = await ZhipuAIService.shared.generatePoseCritique(
                exerciseName: rep.exerciseName,
                reps: rep.totalReps,
                minKneeAngle: rep.minKneeAngleDeg,
                maxTorsoLean: rep.maxTorsoLeanDeg,
                issues: rep.detectedIssues,
                apiKey: store.zhipuAPIKey,
                useLiveAPI: store.useLiveZhipuAPI
            )
        }
    }

    private func loadPickedVideo(_ item: PhotosPickerItem) {
        stopPlayback()
        isAnalyzing = true
        aiCritique = ""
        Task {
            if let picked = try? await item.loadTransferable(type: PickedVideoFile.self) {
                let (seq, rep) = await PoseAnalyzerService.shared.analyzeVideo(at: picked.url)
                self.frames = seq
                self.report = rep
                self.currentIndex = 0
                self.isAnalyzing = false
                self.startPlayback()

                self.aiCritique = await ZhipuAIService.shared.generatePoseCritique(
                    exerciseName: rep.exerciseName,
                    reps: rep.totalReps,
                    minKneeAngle: rep.minKneeAngleDeg,
                    maxTorsoLean: rep.maxTorsoLeanDeg,
                    issues: rep.detectedIssues,
                    apiKey: store.zhipuAPIKey,
                    useLiveAPI: store.useLiveZhipuAPI
                )
            } else {
                self.isAnalyzing = false
            }
        }
    }

    private func togglePlay() {
        if isPlaying { stopPlayback() } else { startPlayback() }
    }

    private func startPlayback() {
        stopPlayback()
        guard !frames.isEmpty else { return }
        isPlaying = true
        playbackTask = Task {
            while !Task.isCancelled && isPlaying {
                try? await Task.sleep(nanoseconds: 140_000_000)
                if !Task.isCancelled {
                    currentIndex = (currentIndex + 1) % max(frames.count, 1)
                }
            }
        }
    }

    private func stopPlayback() {
        isPlaying = false
        playbackTask?.cancel()
        playbackTask = nil
    }
}

struct SkeletonOverlayCanvas: View {
    let frame: SkeletonFrame
    let isWarning: Bool

    var body: some View {
        let boneColor = isWarning ? AppTheme.amber : AppTheme.accentBright
        Canvas { ctx, size in
            // Draw knee biomechanical angle arc highlight
            if let hip = frame.joints["leftHip"],
               let knee = frame.joints["leftKnee"],
               let ankle = frame.joints["leftAnkle"] {
                let pHip = CGPoint(x: hip.x * size.width, y: hip.y * size.height)
                let pKnee = CGPoint(x: knee.x * size.width, y: knee.y * size.height)
                let pAnkle = CGPoint(x: ankle.x * size.width, y: ankle.y * size.height)
                let a1 = atan2(pHip.y - pKnee.y, pHip.x - pKnee.x)
                let a2 = atan2(pAnkle.y - pKnee.y, pAnkle.x - pKnee.x)
                var arc = Path()
                arc.addArc(center: pKnee, radius: 22, startAngle: .radians(a1), endAngle: .radians(a2), clockwise: false)
                ctx.stroke(arc, with: .color((isWarning ? AppTheme.coral : AppTheme.proYellow).opacity(0.85)), lineWidth: 2.2)
            }

            for (fromKey, toKey) in PoseAnalyzerService.boneConnections {
                guard let a = frame.joints[fromKey], let b = frame.joints[toKey] else { continue }
                let p1 = CGPoint(x: a.x * size.width, y: a.y * size.height)
                let p2 = CGPoint(x: b.x * size.width, y: b.y * size.height)
                var bone = Path()
                bone.move(to: p1)
                bone.addLine(to: p2)
                ctx.stroke(bone, with: .color(boneColor), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
            }

            for (key, pt) in frame.joints {
                let pos = CGPoint(x: pt.x * size.width, y: pt.y * size.height)
                let isKeyAngle = key == "leftKnee" || key == "leftHip"
                let r: CGFloat = isKeyAngle ? 6 : 4
                let dot = Path(ellipseIn: CGRect(x: pos.x - r, y: pos.y - r, width: r * 2, height: r * 2))
                ctx.fill(dot, with: .color(isKeyAngle && isWarning ? AppTheme.coral : .white))
                ctx.stroke(dot, with: .color(boneColor), lineWidth: 1.5)
            }
        }
    }
}
