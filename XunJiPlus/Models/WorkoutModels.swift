import Foundation

enum MuscleGroup: String, CaseIterable, Codable, Identifiable {
    case chest = "胸大肌"
    case back = "背阔肌"
    case shoulders = "三角肌"
    case biceps = "肱二头肌"
    case triceps = "肱三头肌"
    case core = "核心腹肌"
    case quads = "股四头肌"
    case glutesHamstrings = "臀腿后链"
    case calves = "小腿肌群"

    var id: String { rawValue }

    var englishLabel: String {
        switch self {
        case .chest: return "Chest"
        case .back: return "Back"
        case .shoulders: return "Shoulders"
        case .biceps: return "Biceps"
        case .triceps: return "Triceps"
        case .core: return "Core"
        case .quads: return "Quads"
        case .glutesHamstrings: return "Glutes & Hams"
        case .calves: return "Calves"
        }
    }

    var isFrontPrimary: Bool {
        switch self {
        case .chest, .shoulders, .biceps, .core, .quads:
            return true
        case .back, .triceps, .glutesHamstrings, .calves:
            return false
        }
    }

    var typicalRecoveryHours: Double {
        switch self {
        case .quads, .glutesHamstrings, .back: return 72
        case .chest, .shoulders: return 60
        case .biceps, .triceps, .core, .calves: return 42
        }
    }
}

struct WorkoutSetLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var exerciseName: String
    var primaryMuscle: MuscleGroup
    var secondaryMuscles: [MuscleGroup] = []
    var weightKg: Double
    var reps: Int
    var rpe: Double // 6.0 ~ 10.0
    var note: String = ""
    var timestamp: Date = Date()
    var isPR: Bool = false

    /// Epley formula for estimated 1-Rep Max
    var estimated1RM: Double {
        guard reps > 1 else { return weightKg }
        return (weightKg * (1.0 + Double(reps) / 30.0) * 10).rounded() / 10
    }

    var volumeKg: Double {
        weightKg * Double(reps)
    }
}

struct WorkoutSession: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var date: Date
    var durationMinutes: Int
    var sets: [WorkoutSetLog]
    var aiSummary: String = ""

    var totalVolumeKg: Double {
        sets.reduce(0) { $0 + $1.volumeKg }
    }

    var averageRPE: Double {
        guard !sets.isEmpty else { return 0 }
        return sets.reduce(0) { $0 + $1.rpe } / Double(sets.count)
    }

    var prCount: Int {
        sets.filter(\.isPR).count
    }

    var trainedMuscles: [MuscleGroup] {
        var unique: [MuscleGroup] = []
        for s in sets {
            if !unique.contains(s.primaryMuscle) {
                unique.append(s.primaryMuscle)
            }
        }
        return unique
    }
}

struct ExerciseTemplate: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let primaryMuscle: MuscleGroup
    let secondaryMuscles: [MuscleGroup]
    let suggestedWeight: Double
    let suggestedReps: Int

    static let presets: [ExerciseTemplate] = [
        ExerciseTemplate(name: "杠铃卧推", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], suggestedWeight: 60, suggestedReps: 8),
        ExerciseTemplate(name: "上斜哑铃卧推", primaryMuscle: .chest, secondaryMuscles: [.shoulders, .triceps], suggestedWeight: 22, suggestedReps: 10),
        ExerciseTemplate(name: "高位下拉", primaryMuscle: .back, secondaryMuscles: [.biceps], suggestedWeight: 55, suggestedReps: 10),
        ExerciseTemplate(name: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.glutesHamstrings, .core], suggestedWeight: 90, suggestedReps: 6),
        ExerciseTemplate(name: "罗马尼亚硬拉", primaryMuscle: .glutesHamstrings, secondaryMuscles: [.back, .core], suggestedWeight: 80, suggestedReps: 8),
        ExerciseTemplate(name: "哑铃侧平举", primaryMuscle: .shoulders, secondaryMuscles: [], suggestedWeight: 10, suggestedReps: 12),
        ExerciseTemplate(name: "绳索下压", primaryMuscle: .triceps, secondaryMuscles: [], suggestedWeight: 25, suggestedReps: 12),
        ExerciseTemplate(name: "哑铃弯举", primaryMuscle: .biceps, secondaryMuscles: [], suggestedWeight: 12, suggestedReps: 10),
        ExerciseTemplate(name: "悬垂举腿", primaryMuscle: .core, secondaryMuscles: [], suggestedWeight: 0, suggestedReps: 15)
    ]

    static func inferMuscle(for exerciseName: String) -> (MuscleGroup, [MuscleGroup]) {
        let lower = exerciseName.lowercased()
        if lower.contains("卧推") || lower.contains("飞鸟") || lower.contains("夹胸") || lower.contains("俯卧撑") || lower.contains("bench") {
            return (.chest, [.triceps, .shoulders])
        } else if lower.contains("深蹲") || lower.contains("腿举") || lower.contains("腿屈伸") || lower.contains("squat") {
            return (.quads, [.glutesHamstrings, .core])
        } else if lower.contains("硬拉") || lower.contains("臀推") || lower.contains("腿弯举") || lower.contains("deadlift") {
            return (.glutesHamstrings, [.back, .core])
        } else if lower.contains("下拉") || lower.contains("划船") || lower.contains("引体") || lower.contains("背") {
            return (.back, [.biceps])
        } else if lower.contains("推举") || lower.contains("侧平举") || lower.contains("肩") {
            return (.shoulders, [.triceps])
        } else if lower.contains("弯举") || lower.contains("二头") {
            return (.biceps, [])
        } else if lower.contains("三头") || lower.contains("下压") || lower.contains("臂屈伸") {
            return (.triceps, [])
        } else if lower.contains("腹") || lower.contains("举腿") || lower.contains("平板") || lower.contains("核心") {
            return (.core, [])
        } else if lower.contains("提踵") || lower.contains("小腿") {
            return (.calves, [])
        }
        return (.chest, [.core])
    }
}
