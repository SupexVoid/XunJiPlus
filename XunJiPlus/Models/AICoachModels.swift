import Foundation

enum CoachPersona: String, CaseIterable, Codable, Identifiable {
    case hypeBro = "热血铁哥们"
    case warmCheer = "温柔夸夸党"
    case sciencePro = "科学硬核派"

    var id: String { rawValue }

    var tagline: String {
        switch self {
        case .hypeBro: return "激情呐喊 · 冲破平台期"
        case .warmCheer: return "情绪价值拉满 · 温柔陪伴"
        case .sciencePro: return "RPE 与渐进超负荷数据控"
        }
    }

    var icon: String {
        switch self {
        case .hypeBro: return "flame.fill"
        case .warmCheer: return "heart.circle.fill"
        case .sciencePro: return "brain.head.profile"
        }
    }

    var systemPromptSnippet: String {
        switch self {
        case .hypeBro:
            return "你是一位充满热血的健身房铁哥们，语气干脆利落、鼓舞人心，善用短句打气，同时给出具体可执行的下一组重量和休息秒数建议。"
        case .warmCheer:
            return "你是一位温暖细腻、情绪价值拉满的私人健康伴侣，先真诚肯定用户哪怕微小的努力，绝不指责，再温柔给出科学可执行的小建议。"
        case .sciencePro:
            return "你是一位严谨高效的运动科学教练，善于结合 RPE、训练容量、1RM 估算与恢复生理学给出简明专业的数据化建议。"
        }
    }
}

enum VoiceIntentType: String, Codable {
    case workout
    case diet
    case body
    case chat
}

struct ParsedVoiceAction: Codable {
    var intent: VoiceIntentType
    var rawTranscript: String
    var summaryTitle: String
    var coachReply: String

    // Workout fields
    var exerciseName: String?
    var weightKg: Double?
    var reps: Int?
    var rpe: Double?

    // Diet fields
    var foodName: String?
    var mealTypeRaw: String?
    var calories: Int?
    var proteinG: Double?
    var carbsG: Double?
    var fatG: Double?

    // Body fields
    var bodyWeightKg: Double?
    var sleepHours: Double?
}

struct VoiceSamplePreset: Identifiable {
    let id = UUID()
    let category: String
    let icon: String
    let transcript: String
}

struct PoseFrameMetrics: Identifiable {
    let id = UUID()
    let timestampSec: Double
    let kneeAngleDeg: Double
    let hipAngleDeg: Double
    let torsoLeanDeg: Double
    let repCount: Int
    let phaseLabel: String
}

struct PoseCheckReport: Identifiable {
    let id = UUID()
    let exerciseName: String
    let totalReps: Int
    let minKneeAngleDeg: Double
    let maxTorsoLeanDeg: Double
    let formScore: Int
    let detectedIssues: [String]
    let aiCritique: String
}
