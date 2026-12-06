import Foundation

/// Detailed 16-subdivision anatomical muscle groups inspired by XunJi (训记).
enum MuscleGroup: String, CaseIterable, Codable, Identifiable {
    // Front
    case upperChest = "上胸"
    case midLowerChest = "中下胸"
    case frontDelt = "前束"
    case sideDelt = "中束"
    case biceps = "二头"
    case forearms = "小臂"
    case abs = "腹部"
    case quads = "股四"

    // Back
    case traps = "斜方"
    case rearDelt = "后束"
    case triceps = "三头"
    case back = "背部"
    case lowerBack = "下背"
    case glutes = "臀部"
    case hamstrings = "腘绳"
    case calves = "小腿"

    var id: String { rawValue }

    var isFrontPrimary: Bool {
        switch self {
        case .upperChest, .midLowerChest, .frontDelt, .sideDelt, .biceps, .forearms, .abs, .quads:
            return true
        case .traps, .rearDelt, .triceps, .back, .lowerBack, .glutes, .hamstrings, .calves:
            return false
        }
    }

    var typicalRecoveryHours: Double {
        switch self {
        case .quads, .hamstrings, .glutes, .back, .lowerBack: return 72
        case .upperChest, .midLowerChest, .frontDelt, .traps: return 60
        case .sideDelt, .rearDelt, .biceps, .triceps, .forearms, .abs, .calves: return 42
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
    var isCompleted: Bool = true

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
        ExerciseTemplate(name: "杠铃卧推", primaryMuscle: .midLowerChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], suggestedWeight: 60, suggestedReps: 8),
        ExerciseTemplate(name: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.frontDelt, .triceps], suggestedWeight: 22, suggestedReps: 10),
        ExerciseTemplate(name: "高位下拉", primaryMuscle: .back, secondaryMuscles: [.biceps, .traps, .forearms], suggestedWeight: 55, suggestedReps: 10),
        ExerciseTemplate(name: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.glutes, .hamstrings, .lowerBack], suggestedWeight: 90, suggestedReps: 6),
        ExerciseTemplate(name: "罗马尼亚硬拉", primaryMuscle: .hamstrings, secondaryMuscles: [.glutes, .lowerBack, .forearms], suggestedWeight: 80, suggestedReps: 8),
        ExerciseTemplate(name: "哑铃侧平举", primaryMuscle: .sideDelt, secondaryMuscles: [.traps], suggestedWeight: 10, suggestedReps: 12),
        ExerciseTemplate(name: "绳索下压", primaryMuscle: .triceps, secondaryMuscles: [], suggestedWeight: 25, suggestedReps: 12),
        ExerciseTemplate(name: "哑铃弯举", primaryMuscle: .biceps, secondaryMuscles: [.forearms], suggestedWeight: 12, suggestedReps: 10),
        ExerciseTemplate(name: "悬垂举腿", primaryMuscle: .abs, secondaryMuscles: [.forearms], suggestedWeight: 0, suggestedReps: 15),
        ExerciseTemplate(name: "面拉", primaryMuscle: .rearDelt, secondaryMuscles: [.traps, .back], suggestedWeight: 20, suggestedReps: 15)
    ]

    static func inferMuscle(for exerciseName: String) -> (MuscleGroup, [MuscleGroup]) {
        let lower = exerciseName.lowercased()
        if lower.contains("上斜") {
            return (.upperChest, [.frontDelt, .triceps])
        } else if lower.contains("卧推") || lower.contains("飞鸟") || lower.contains("夹胸") || lower.contains("俯卧撑") || lower.contains("bench") {
            return (.midLowerChest, [.upperChest, .frontDelt, .triceps])
        } else if lower.contains("深蹲") || lower.contains("腿举") || lower.contains("腿屈伸") || lower.contains("squat") {
            return (.quads, [.glutes, .hamstrings, .lowerBack])
        } else if lower.contains("硬拉") || lower.contains("腿弯举") || lower.contains("deadlift") {
            return (.hamstrings, [.glutes, .lowerBack, .forearms])
        } else if lower.contains("臀推") || lower.contains("臀") {
            return (.glutes, [.hamstrings])
        } else if lower.contains("面拉") || lower.contains("后束") {
            return (.rearDelt, [.traps, .back])
        } else if lower.contains("下拉") || lower.contains("划船") || lower.contains("引体") || lower.contains("背") {
            return (.back, [.biceps, .traps, .lowerBack])
        } else if lower.contains("耸肩") || lower.contains("斜方") {
            return (.traps, [.forearms])
        } else if lower.contains("侧平举") {
            return (.sideDelt, [.traps])
        } else if lower.contains("推举") || lower.contains("肩") {
            return (.frontDelt, [.sideDelt, .triceps])
        } else if lower.contains("弯举") || lower.contains("二头") {
            return (.biceps, [.forearms])
        } else if lower.contains("三头") || lower.contains("下压") || lower.contains("臂屈伸") {
            return (.triceps, [])
        } else if lower.contains("腹") || lower.contains("举腿") || lower.contains("平板") || lower.contains("核心") {
            return (.abs, [])
        } else if lower.contains("提踵") || lower.contains("小腿") {
            return (.calves, [])
        }
        return (.midLowerChest, [.triceps])
    }
}
