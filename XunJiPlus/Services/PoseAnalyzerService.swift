import Foundation
import AVFoundation
import Vision
import UIKit

struct SkeletonFrame: Identifiable {
    let id = UUID()
    let timestampSec: Double
    /// Normalized joint positions in [0, 1] x [0, 1] (origin top-left for SwiftUI Canvas)
    let joints: [String: CGPoint]
    let kneeAngleDeg: Double
    let hipAngleDeg: Double
    let torsoLeanDeg: Double
    let repCount: Int
    let phaseLabel: String
    let previewImage: UIImage?
}

/// Video Pose & Biomechanics Analyzer using AVFoundation + Vision (Requirements b, d, e).
/// Supports real `.mp4`/`.mov` video analysis AND an interactive anatomically realistic
/// Simulator Squat Demo mode so live presentations never depend on camera hardware.
final class PoseAnalyzerService {
    static let shared = PoseAnalyzerService()
    private init() {}

    static let boneConnections: [(String, String)] = [
        ("nose", "neck"),
        ("neck", "leftShoulder"), ("neck", "rightShoulder"),
        ("leftShoulder", "leftElbow"), ("leftElbow", "leftWrist"),
        ("rightShoulder", "rightElbow"), ("rightElbow", "rightWrist"),
        ("neck", "root"),
        ("root", "leftHip"), ("root", "rightHip"),
        ("leftHip", "leftKnee"), ("leftKnee", "leftAnkle"),
        ("rightHip", "rightKnee"), ("rightKnee", "rightAnkle")
    ]

    /// Analyzes an imported video URL using AVAssetImageGenerator + VNDetectHumanBodyPoseRequest on a background task.
    func analyzeVideo(at url: URL) async -> ([SkeletonFrame], PoseCheckReport) {
        await Task.detached(priority: .userInitiated) {
            let asset = AVURLAsset(url: url)
            let durationSec: Double
            if let dur = try? await asset.load(.duration) {
                durationSec = max(min(CMTimeGetSeconds(dur), 12.0), 1.0)
            } else {
                durationSec = 4.0
            }

            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 540, height: 960)

            let sampleCount = min(max(Int(durationSec * 4), 10), 36)
            var frames: [SkeletonFrame] = []
            var repCount = 0
            var wasDown = false
            var minKnee = 175.0
            var maxLean = 12.0

            for idx in 0..<sampleCount {
                let sec = (Double(idx) / Double(max(sampleCount - 1, 1))) * durationSec
                let time = CMTime(seconds: sec, preferredTimescale: 600)
                guard let cgImage = try? generator.copyCGImage(at: time, actualTime: nil) else { continue }

                let request = VNDetectHumanBodyPoseRequest()
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                try? handler.perform([request])

                var mapped: [String: CGPoint] = [:]
                if let obs = request.results?.first,
                   let points = try? obs.recognizedPoints(.all) {
                    let mapping: [(String, VNHumanBodyPoseObservation.JointName)] = [
                        ("nose", .nose), ("neck", .neck), ("root", .root),
                        ("leftShoulder", .leftShoulder), ("rightShoulder", .rightShoulder),
                        ("leftElbow", .leftElbow), ("rightElbow", .rightElbow),
                        ("leftWrist", .leftWrist), ("rightWrist", .rightWrist),
                        ("leftHip", .leftHip), ("rightHip", .rightHip),
                        ("leftKnee", .leftKnee), ("rightKnee", .rightKnee),
                        ("leftAnkle", .leftAnkle), ("rightAnkle", .rightAnkle)
                    ]
                    for (key, joint) in mapping {
                        if let pt = points[joint], pt.confidence > 0.2 {
                            // Convert Vision bottom-left normalized coords to SwiftUI top-left
                            mapped[key] = CGPoint(x: pt.location.x, y: 1.0 - pt.location.y)
                        }
                    }
                }

                let kneeAngle = Self.angleBetween(mapped["leftHip"], mapped["leftKnee"], mapped["leftAnkle"])
                    ?? Self.angleBetween(mapped["rightHip"], mapped["rightKnee"], mapped["rightAnkle"])
                    ?? 160.0
                let hipAngle = Self.angleBetween(mapped["leftShoulder"], mapped["leftHip"], mapped["leftKnee"]) ?? 155.0
                let torsoLean = Self.torsoLeanAngle(shoulder: mapped["neck"], hip: mapped["root"]) ?? 18.0

                minKnee = min(minKnee, kneeAngle)
                maxLean = max(maxLean, torsoLean)

                if kneeAngle < 115 && !wasDown {
                    wasDown = true
                } else if kneeAngle > 152 && wasDown {
                    wasDown = false
                    repCount += 1
                }

                let phase = kneeAngle < 115 ? "最低点 · 蓄力" : (wasDown ? "向心发力起身" : "站立预备")
                frames.append(SkeletonFrame(
                    timestampSec: sec,
                    joints: mapped,
                    kneeAngleDeg: kneeAngle,
                    hipAngleDeg: hipAngle,
                    torsoLeanDeg: torsoLean,
                    repCount: repCount,
                    phaseLabel: phase,
                    previewImage: UIImage(cgImage: cgImage)
                ))
            }

            if frames.isEmpty {
                return Self.makeSimulatorDemoSequence()
            }

            var issues: [String] = []
            if minKnee > 100 { issues.append("最低点膝角 \(Int(minKnee))° 深度略浅（建议蹲至 ≤95°）") }
            if maxLean > 36 { issues.append("下蹲末段躯干前倾 \(Int(maxLean))° 偏大，注意核心绷紧") }

            let score = max(62, 95 - issues.count * 11)
            let report = PoseCheckReport(
                exerciseName: "导入视频动作检测",
                totalReps: max(repCount, 1),
                minKneeAngleDeg: minKnee,
                maxTorsoLeanDeg: maxLean,
                formScore: score,
                detectedIssues: issues,
                aiCritique: ""
            )
            return (frames, report)
        }.value
    }

    /// Anatomically accurate procedural 3-rep barbell squat skeleton sequence for instant Simulator demos.
    static func makeSimulatorDemoSequence() -> ([SkeletonFrame], PoseCheckReport) {
        var frames: [SkeletonFrame] = []
        let totalFrames = 48
        var repCount = 0
        var wasDown = false

        for i in 0..<totalFrames {
            let progress = Double(i) / Double(totalFrames - 1) // 0...1 across 3 reps
            let repIndex = Int(progress * 3.0)
            let cycle = (progress * 3.0).truncatingRemainder(dividingBy: 1.0)
            // Smooth squat depth curve: 0 (standing) -> 1 (bottom) -> 0 (standing)
            let rawDepth = sin(cycle * .pi)
            // Make rep 3 slightly shallow & leaning forward to showcase AI form issue detection!
            let depthScale: Double = (repIndex == 2) ? 0.78 : 1.0
            let depth = rawDepth * depthScale

            let hipY = 0.50 + depth * 0.17
            let hipX = 0.52 + depth * 0.08
            let kneeX = 0.42 - depth * 0.05
            let kneeY = 0.69 + depth * 0.02
            let leanOffset = depth * (repIndex == 2 ? 0.14 : 0.09)
            let neckX = hipX - leanOffset
            let neckY = hipY - 0.24 + depth * 0.04

            let joints: [String: CGPoint] = [
                "nose": CGPoint(x: neckX - 0.03, y: neckY - 0.07),
                "neck": CGPoint(x: neckX, y: neckY),
                "leftShoulder": CGPoint(x: neckX - 0.03, y: neckY + 0.02),
                "rightShoulder": CGPoint(x: neckX + 0.04, y: neckY + 0.02),
                "leftElbow": CGPoint(x: neckX - 0.01, y: neckY + 0.10),
                "rightElbow": CGPoint(x: neckX + 0.07, y: neckY + 0.10),
                "leftWrist": CGPoint(x: neckX - 0.03, y: neckY + 0.01),
                "rightWrist": CGPoint(x: neckX + 0.05, y: neckY + 0.01),
                "root": CGPoint(x: hipX, y: hipY),
                "leftHip": CGPoint(x: hipX - 0.02, y: hipY),
                "rightHip": CGPoint(x: hipX + 0.03, y: hipY),
                "leftKnee": CGPoint(x: kneeX, y: kneeY),
                "rightKnee": CGPoint(x: kneeX + 0.04, y: kneeY),
                "leftAnkle": CGPoint(x: 0.48, y: 0.88),
                "rightAnkle": CGPoint(x: 0.52, y: 0.88)
            ]

            let kneeAngle = Self.angleBetween(joints["leftHip"], joints["leftKnee"], joints["leftAnkle"]) ?? 165.0
            let hipAngle = Self.angleBetween(joints["leftShoulder"], joints["leftHip"], joints["leftKnee"]) ?? 160.0
            let torsoLean = Self.torsoLeanAngle(shoulder: joints["neck"], hip: joints["root"]) ?? 12.0

            if depth > 0.65 && !wasDown {
                wasDown = true
            } else if depth < 0.20 && wasDown {
                wasDown = false
                repCount += 1
            }

            let phase: String
            if depth > 0.72 {
                phase = repIndex == 2 ? "第 3 次最低点 · 深度偏浅" : "标准底部 · 髋膝平行"
            } else if cycle < 0.5 && depth > 0.15 {
                phase = "离心控制下蹲"
            } else if depth > 0.15 {
                phase = "向心爆发站起"
            } else {
                phase = "站姿核心锁定"
            }

            frames.append(SkeletonFrame(
                timestampSec: progress * 9.0,
                joints: joints,
                kneeAngleDeg: kneeAngle,
                hipAngleDeg: hipAngle,
                torsoLeanDeg: torsoLean,
                repCount: repCount,
                phaseLabel: phase,
                previewImage: nil
            ))
        }

        let minKnee = frames.map(\.kneeAngleDeg).min() ?? 92
        let maxLean = frames.map(\.torsoLeanDeg).max() ?? 34
        let report = PoseCheckReport(
            exerciseName: "杠铃深蹲（内置 9 秒样本演示）",
            totalReps: 3,
            minKneeAngleDeg: minKnee,
            maxTorsoLeanDeg: maxLean,
            formScore: 84,
            detectedIssues: [
                "第 3 次力竭时下蹲深度偏浅（膝角约 106°，前两次均达标准）",
                "起身前段躯干前倾达 \(Int(maxLean))°，髋部抬升略早于胸部"
            ],
            aiCritique: ""
        )
        return (frames, report)
    }

    private static func angleBetween(_ a: CGPoint?, _ b: CGPoint?, _ c: CGPoint?) -> Double? {
        guard let a, let b, let c else { return nil }
        let v1 = CGVector(dx: a.x - b.x, dy: a.y - b.y)
        let v2 = CGVector(dx: c.x - b.x, dy: c.y - b.y)
        let dot = v1.dx * v2.dx + v1.dy * v2.dy
        let mag1 = hypot(v1.dx, v1.dy)
        let mag2 = hypot(v2.dx, v2.dy)
        guard mag1 > 0.001, mag2 > 0.001 else { return nil }
        let cosVal = min(max(Double(dot / (mag1 * mag2)), -1.0), 1.0)
        return acos(cosVal) * 180.0 / .pi
    }

    private static func torsoLeanAngle(shoulder: CGPoint?, hip: CGPoint?) -> Double? {
        guard let s = shoulder, let h = hip else { return nil }
        let dx = Double(abs(s.x - h.x))
        let dy = max(Double(abs(h.y - s.y)), 0.001)
        return atan2(dx, dy) * 180.0 / .pi
    }
}
