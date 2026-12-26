import Foundation

struct BodyMetricLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date
    var weightKg: Double
    var bodyFatPercent: Double?
    var sleepHours: Double
    var sorenessLevel: Int // 1 ~ 5
    var chestCm: Double?
    var waistCm: Double?
    var armCm: Double?
    var thighCm: Double?
}

struct WeeklyRegionSetComparison: Identifiable {
    var id: MajorBodyRegion { region }
    let region: MajorBodyRegion
    let lastWeekSets: Int
    let thisWeekSets: Int
}

struct TemplateExerciseItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var sets: Int
    var weight: Double
    var reps: Int
}

struct WorkoutTemplatePreset: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var tag: String
    var estimatedMinutes: Int
    var exercises: [TemplateExerciseItem]
    var isOfficial: Bool = false
    var isCustom: Bool = false

    var exerciseSummaryText: String {
        exercises.map(\.name).joined(separator: ",")
    }
}

struct TrainingMemo: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var content: String
    var updatedAt: Date = Date()
}

struct UserProfile: Codable {
    var nickname: String = "小李"
    var xunjiID: String = "8653409"
    var isMale: Bool = true
    var showPeriodTracker: Bool = true
    var appleHealthSynced: Bool = true
    var fastingActive: Bool = false
    var fastingStartTime: Date? = nil
    var fastingTargetHours: Int = 16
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
