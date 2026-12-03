import Foundation

struct BodyMetricLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date
    var weightKg: Double
    var bodyFatPercent: Double?
    var sleepHours: Double
    var sorenessLevel: Int // 1 (轻松) ~ 5 (非常酸痛)
}

struct MuscleRecoveryStatus: Identifiable {
    var id: MuscleGroup { muscle }
    let muscle: MuscleGroup
    /// 0.0 (极度疲劳/刚练完) ~ 1.0 (满血恢复)
    let recoveryRatio: Double
    let recentVolumeKg: Double
    let hoursSinceLastTrained: Double?
    let aiAdvice: String

    var recoveryPercent: Int {
        Int((recoveryRatio * 100).rounded())
    }

    var statusLabel: String {
        switch recoveryRatio {
        case ..<0.45: return "高疲劳 · 建议休养"
        case 0.45..<0.75: return "恢复中 · 可轻负荷"
        default: return "状态饱满 · 适合冲刺"
        }
    }
}

struct ReadinessAssessment: Codable {
    var score: Int                 // 0 ~ 100
    var overtrainingRiskPercent: Int // 0 ~ 100
    var statusTitle: String
    var recommendation: String
    var warningMessage: String?
    var modelSource: String        // "CoreML ReadinessPredictor" or "端侧融合引擎"
}

struct DailyPlanItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var exerciseName: String
    var targetSets: Int
    var targetReps: String
    var suggestedWeightKg: Double
    var muscle: MuscleGroup
    var isCompleted: Bool = false
}

struct TodayPlan: Codable {
    var title: String
    var subtitle: String
    var isRescueMode: Bool = false
    var estimatedMinutes: Int
    var items: [DailyPlanItem]
    var coachNote: String
}
