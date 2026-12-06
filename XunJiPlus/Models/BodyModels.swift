import Foundation

struct BodyMetricLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date
    var weightKg: Double
    var bodyFatPercent: Double?
    var sleepHours: Double
    var sorenessLevel: Int // 1 ~ 5
}

struct MuscleRecoveryStatus: Identifiable {
    var id: MuscleGroup { muscle }
    let muscle: MuscleGroup
    /// 0.0 (极度疲劳) ~ 1.0 (完全恢复)
    let recoveryRatio: Double
    /// 0.0 (未练) ~ 1.0 (高强度重点刺激)
    let stimulusLevel: Double
    let completedSets: Int
    let recentVolumeKg: Double
    let hoursSinceLastTrained: Double?
    let aiAdvice: String

    var recoveryPercent: Int {
        Int((recoveryRatio * 100).rounded())
    }

    var intensityLabel: String {
        if stimulusLevel >= 0.55 { return "重点" }
        if stimulusLevel >= 0.20 { return "辅助" }
        return "待练"
    }
}

struct ReadinessAssessment: Codable {
    var score: Int
    var overtrainingRiskPercent: Int
    var statusTitle: String
    var recommendation: String
    var warningMessage: String?
    var modelSource: String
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
