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

/// #1 P1 Highlight: AI Video Skeleton Form Checker (AVFoundation + Vision + Zhipu AI).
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
                        // Top Action Controls
                        HStack(spacing: 10) {
                            Button {
                                runBuiltInSquatDemo()
                            } label: {
                                Label("运行深蹲骨骼演示", systemImage: "play.rectangle.fill")
                                    .font(.caption.bold())
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.heroGradient))
                            }

                            PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                                Label("导入视频检测", systemImage: "video.badge.plus")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
                            }
                        }

                        // Skeleton Canvas + Live Angle HUD
                        skeletonViewport

                        // Playback Controls
                        if !frames.isEmpty {
                            HStack(spacing: 14) {
                                Button {
                                    togglePlay()
                                } label: {
                                    Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                        .font(.title)
                                        .foregroundStyle(AppTheme.mint)
                                }

                                Slider(
                                    value: Binding(
                                        get: { Double(currentIndex) },
                                        set: { currentIndex = Int($0) }
                                    ),
                                    in: 0...Double(max(frames.count - 1, 1)),
                                    step: 1
                                )
                                .tint(AppTheme.mint)

                                Text(String(format: "%.1fs", currentFrame?.timestampSec ?? 0))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .frame(width: 38)
                            }
                            .glassCard(cornerRadius: 16)
                        }

                        // Biomechanics Report + Zhipu AI Critique
                        if let report {
                            reportCard(report)
                        }
                    }
                    .padding()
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
                    .foregroundStyle(AppTheme.mint)
                }
            }
            .onChange(of: selectedVideoItem) { _, newItem in
                guard let newItem else { return }
                loadPickedVideo(newItem)
            }
            .onAppear {
                if frames.isEmpty {
                    runBuiltInSquatDemo()
                }
            }
            .onDisappear {
                stopPlayback()
            }
        }
    }

    private var currentFrame: SkeletonFrame? {
        guard !frames.isEmpty, currentIndex < frames.count else { return nil }
        return frames[currentIndex]
    }

    private var skeletonViewport: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(red: 0.06, green: 0.08, blue: 0.13))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(AppTheme.blue.opacity(0.45), lineWidth: 1.5)
                )

            // Optional real video frame backdrop
            if let img = currentFrame?.previewImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .opacity(0.68)
            }

            // Glowing Vision Skeleton Overlay
            if let frame = currentFrame {
                SkeletonOverlayCanvas(frame: frame)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }

            // Live Biomechanics HUD Overlay
            if let frame = currentFrame {
                VStack {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("VISION 19-KEYPOINT")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(AppTheme.mint)
                            Text(frame.phaseLabel)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Text("计数 \(frame.repCount) 次")
                            .font(.caption.bold())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(AppTheme.mint))
                    }
                    Spacer()
                    HStack(spacing: 10) {
                        hudPill(label: "膝关节角", value: "\(Int(frame.kneeAngleDeg))°", color: frame.kneeAngleDeg < 100 ? AppTheme.mint : AppTheme.amber)
                        hudPill(label: "髋关节角", value: "\(Int(frame.hipAngleDeg))°", color: AppTheme.blue)
                        hudPill(label: "躯干前倾", value: "\(Int(frame.torsoLeanDeg))°", color: frame.torsoLeanDeg > 34 ? AppTheme.coral : AppTheme.mint)
                    }
                }
                .padding(14)
            }

            if isAnalyzing {
                ZStack {
                    Color.black.opacity(0.6).clipShape(RoundedRectangle(cornerRadius: 22))
                    VStack(spacing: 10) {
                        ProgressView().tint(AppTheme.mint)
                        Text("AVFoundation + Vision 正在逐帧解析骨骼...")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .frame(height: 350)
    }

    private func hudPill(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.7))
            Text(value)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.62)))
    }

    private func reportCard(_ r: PoseCheckReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(r.exerciseName)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("共检测 \(r.totalReps) 次 · 最小膝角 \(Int(r.minKneeAngleDeg))° · 最大前倾 \(Int(r.maxTorsoLeanDeg))°")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("\(r.formScore)分")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(r.formScore >= 85 ? AppTheme.mint : AppTheme.amber)
            }

            if !r.detectedIssues.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(r.detectedIssues, id: \.self) { issue in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(AppTheme.amber)
                                .padding(.top, 2)
                            Text(issue)
                                .font(.caption)
                                .foregroundStyle(AppTheme.amber)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.amber.opacity(0.12)))
            }

            VStack(alignment: .leading, spacing: 6) {
                Label("智谱 AI 生物力学纠错建议", systemImage: "sparkles")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.mint)
                Text(aiCritique.isEmpty ? "正在结合骨骼角度生成个性化纠错口令..." : aiCritique)
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .lineSpacing(4)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
        }
        .glassCard()
    }

    private func runBuiltInSquatDemo() {
        stopPlayback()
        isAnalyzing = true
        aiCritique = ""
        Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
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

    var body: some View {
        Canvas { ctx, size in
            // Subtle technical grid
            for i in 1..<8 {
                let y = size.height * CGFloat(i) / 8.0
                var row = Path()
                row.move(to: CGPoint(x: 0, y: y))
                row.addLine(to: CGPoint(x: size.width, y: y))
                ctx.stroke(row, with: .color(Color.white.opacity(0.05)), lineWidth: 1)
            }

            // Bones
            for (fromKey, toKey) in PoseAnalyzerService.boneConnections {
                guard let a = frame.joints[fromKey], let b = frame.joints[toKey] else { continue }
                let p1 = CGPoint(x: a.x * size.width, y: a.y * size.height)
                let p2 = CGPoint(x: b.x * size.width, y: b.y * size.height)
                var bone = Path()
                bone.move(to: p1)
                bone.addLine(to: p2)
                ctx.stroke(bone, with: .color(AppTheme.mint.opacity(0.9)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }

            // Barbell indicator across shoulders for squat demo
            if let ls = frame.joints["leftShoulder"], let rs = frame.joints["rightShoulder"] {
                let cx = ((ls.x + rs.x) / 2.0) * size.width
                let cy = ((ls.y + rs.y) / 2.0) * size.height - 4
                let plate = Path(ellipseIn: CGRect(x: cx - 14, y: cy - 14, width: 28, height: 28))
                ctx.stroke(plate, with: .color(AppTheme.blue.opacity(0.85)), lineWidth: 3)
            }

            // Joints
            for (key, pt) in frame.joints {
                let pos = CGPoint(x: pt.x * size.width, y: pt.y * size.height)
                let isKeyAngle = key == "leftKnee" || key == "leftHip"
                let r: CGFloat = isKeyAngle ? 7 : 4.5
                let dot = Path(ellipseIn: CGRect(x: pos.x - r, y: pos.y - r, width: r * 2, height: r * 2))
                ctx.fill(dot, with: .color(isKeyAngle ? AppTheme.amber : .white))
                ctx.stroke(dot, with: .color(AppTheme.mint), lineWidth: 1.5)
            }
        }
    }
}
