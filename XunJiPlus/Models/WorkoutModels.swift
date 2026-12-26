import Foundation

/// Precision 19-subdivision anatomical muscle groups (XunJi atlas grade).
/// Splits Chest into Upper / Mid / Lower, Delts into Front / Side / Rear,
/// Biceps into Outer / Inner, Glutes into Upper / Lower, Back into Traps / Lats / Lower Back.
enum MuscleGroup: String, CaseIterable, Codable, Identifiable {
    // Chest (3 subdivisions)
    case upperChest = "上胸"
    case midChest = "中胸"
    case lowerChest = "下胸"

    // Shoulders (3 subdivisions)
    case frontDelt = "前束"
    case sideDelt = "中束"
    case rearDelt = "后束"

    // Arms (4 subdivisions)
    case bicepsOuter = "二头外"
    case bicepsInner = "二头内"
    case triceps = "三头"
    case forearms = "小臂"

    // Core
    case abs = "腹部"

    // Back (3 subdivisions)
    case traps = "斜方"
    case lats = "背阔"
    case lowerBack = "下背"

    // Glutes & Legs (5 subdivisions)
    case upperGlutes = "上臀"
    case lowerGlutes = "下臀"
    case quads = "股四"
    case hamstrings = "腘绳"
    case calves = "小腿"

    var id: String { rawValue }

    var isFrontPrimary: Bool {
        switch self {
        case .upperChest, .midChest, .lowerChest, .frontDelt, .sideDelt, .bicepsOuter, .bicepsInner, .forearms, .abs, .quads:
            return true
        case .traps, .rearDelt, .triceps, .lats, .lowerBack, .upperGlutes, .lowerGlutes, .hamstrings, .calves:
            return false
        }
    }

    var typicalRecoveryHours: Double {
        switch self {
        case .quads, .hamstrings, .upperGlutes, .lowerGlutes, .lats, .lowerBack: return 72
        case .upperChest, .midChest, .lowerChest, .frontDelt, .traps: return 60
        case .sideDelt, .rearDelt, .bicepsOuter, .bicepsInner, .triceps, .forearms, .abs, .calves: return 42
        }
    }
}

enum SetTag: String, CaseIterable, Codable, Identifiable {
    case normal = "正式"
    case warmup = "热身"
    case drop = "递减"
    case failure = "力竭"

    var id: String { rawValue }

    var shortBadge: String {
        switch self {
        case .normal: return ""
        case .warmup: return "W"
        case .drop: return "D"
        case .failure: return "F"
        }
    }
}

enum MajorBodyRegion: String, CaseIterable, Identifiable {
    case chest = "胸"
    case back = "背"
    case shoulders = "肩"
    case arms = "手臂"
    case core = "核心"
    case legs = "腿臀"

    var id: String { rawValue }
}

extension MuscleGroup {
    var majorRegion: MajorBodyRegion {
        switch self {
        case .upperChest, .midChest, .lowerChest: return .chest
        case .traps, .lats, .lowerBack: return .back
        case .frontDelt, .sideDelt, .rearDelt: return .shoulders
        case .bicepsOuter, .bicepsInner, .triceps, .forearms: return .arms
        case .abs: return .core
        case .upperGlutes, .lowerGlutes, .quads, .hamstrings, .calves: return .legs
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
    var setTag: SetTag = .normal
    var supersetGroupId: String? = nil

    var estimated1RM: Double {
        guard reps > 1 else { return weightKg }
        return (weightKg * (1.0 + Double(reps) / 30.0) * 10).rounded() / 10
    }

    var volumeKg: Double {
        weightKg * Double(reps)
    }

    static func epley1RM(weightKg: Double, reps: Int) -> Double {
        guard reps > 1 else { return weightKg }
        return (weightKg * (1.0 + Double(reps) / 30.0) * 10).rounded() / 10
    }

    static func percentageTable(for oneRM: Double) -> [(percent: Int, weightKg: Double, repsHint: String)] {
        let rows: [(Int, String)] = [
            (100, "1 RM"),
            (95, "2 次"),
            (90, "3–4 次"),
            (85, "5–6 次"),
            (80, "7–8 次"),
            (75, "9–10 次"),
            (70, "11–12 次"),
            (65, "14–15 次")
        ]
        return rows.map { pct, hint in
            let raw = oneRM * Double(pct) / 100.0
            let snapped = (raw / 2.5).rounded() * 2.5
            return (pct, max(snapped, 0), hint)
        }
    }
}

struct WorkoutSession: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var shortTag: String = ""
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

    /// Compact XunJi-style black badge label for calendar cells (e.g. "胸加中束", "背加后束", "腿", "肩").
    var calendarBadgeLabel: String {
        if !shortTag.isEmpty { return shortTag }
        if title.count <= 4 { return title }
        let regions = Array(NSOrderedSet(array: sets.map { $0.primaryMuscle.majorRegion.rawValue }))
            .compactMap { $0 as? String }
        if regions.isEmpty { return "训练" }
        if regions.count == 1 { return regions[0] }
        return String(regions.prefix(2).joined(separator: "+").prefix(4))
    }

    var formattedCalendarVolume: String {
        let vol = totalVolumeKg
        if abs(vol.rounded() - vol) < 0.05 {
            return "\(Int(vol.rounded()))"
        }
        return String(format: "%.1f", vol)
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
        ExerciseTemplate(name: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], suggestedWeight: 60, suggestedReps: 8),
        ExerciseTemplate(name: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.midChest, .frontDelt, .triceps], suggestedWeight: 22, suggestedReps: 10),
        ExerciseTemplate(name: "双杠臂屈伸", primaryMuscle: .lowerChest, secondaryMuscles: [.midChest, .triceps, .frontDelt], suggestedWeight: 0, suggestedReps: 10),
        ExerciseTemplate(name: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps, .forearms], suggestedWeight: 55, suggestedReps: 10),
        ExerciseTemplate(name: "宽距下拉", primaryMuscle: .lats, secondaryMuscles: [.rearDelt, .bicepsInner], suggestedWeight: 57.5, suggestedReps: 10),
        ExerciseTemplate(name: "引体向上", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .forearms], suggestedWeight: 0, suggestedReps: 8),
        ExerciseTemplate(name: "绳索直臂下压", primaryMuscle: .lats, secondaryMuscles: [.triceps], suggestedWeight: 25, suggestedReps: 12),
        ExerciseTemplate(name: "窄握把手下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsOuter, .lowerBack], suggestedWeight: 55, suggestedReps: 10),
        ExerciseTemplate(name: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes, .hamstrings, .lowerBack], suggestedWeight: 90, suggestedReps: 6),
        ExerciseTemplate(name: "坐姿腿屈伸", primaryMuscle: .quads, secondaryMuscles: [], suggestedWeight: 45, suggestedReps: 12),
        ExerciseTemplate(name: "坐姿髋内收", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes], suggestedWeight: 40, suggestedReps: 15),
        ExerciseTemplate(name: "坐姿髋外展", primaryMuscle: .upperGlutes, secondaryMuscles: [.lowerGlutes], suggestedWeight: 45, suggestedReps: 15),
        ExerciseTemplate(name: "罗马尼亚硬拉", primaryMuscle: .hamstrings, secondaryMuscles: [.lowerGlutes, .lowerBack, .forearms], suggestedWeight: 80, suggestedReps: 8),
        ExerciseTemplate(name: "哑铃侧平举", primaryMuscle: .sideDelt, secondaryMuscles: [.traps], suggestedWeight: 10, suggestedReps: 12),
        ExerciseTemplate(name: "绳索下压", primaryMuscle: .triceps, secondaryMuscles: [], suggestedWeight: 25, suggestedReps: 12),
        ExerciseTemplate(name: "锤式弯举", primaryMuscle: .bicepsOuter, secondaryMuscles: [.forearms], suggestedWeight: 12, suggestedReps: 10),
        ExerciseTemplate(name: "哑铃弯举", primaryMuscle: .bicepsInner, secondaryMuscles: [.bicepsOuter, .forearms], suggestedWeight: 12, suggestedReps: 10),
        ExerciseTemplate(name: "悬垂举腿", primaryMuscle: .abs, secondaryMuscles: [.forearms], suggestedWeight: 0, suggestedReps: 15),
        ExerciseTemplate(name: "站姿绳索卷腹", primaryMuscle: .abs, secondaryMuscles: [], suggestedWeight: 35, suggestedReps: 15),
        ExerciseTemplate(name: "面拉", primaryMuscle: .rearDelt, secondaryMuscles: [.traps, .lats], suggestedWeight: 20, suggestedReps: 15),
        ExerciseTemplate(name: "蝴蝶机反向飞鸟", primaryMuscle: .rearDelt, secondaryMuscles: [.traps], suggestedWeight: 35, suggestedReps: 12),
        ExerciseTemplate(name: "蝴蝶机夹胸", primaryMuscle: .midChest, secondaryMuscles: [.upperChest], suggestedWeight: 45, suggestedReps: 12),
        ExerciseTemplate(name: "杠铃划船", primaryMuscle: .lats, secondaryMuscles: [.lowerBack, .traps, .bicepsInner], suggestedWeight: 60, suggestedReps: 8),
        ExerciseTemplate(name: "坐姿哑铃推举", primaryMuscle: .frontDelt, secondaryMuscles: [.sideDelt, .triceps], suggestedWeight: 18, suggestedReps: 10),
        ExerciseTemplate(name: "腿举", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes], suggestedWeight: 120, suggestedReps: 10),
        ExerciseTemplate(name: "坐姿提踵", primaryMuscle: .calves, secondaryMuscles: [], suggestedWeight: 40, suggestedReps: 15),
        ExerciseTemplate(name: "杠铃臀推", primaryMuscle: .upperGlutes, secondaryMuscles: [.lowerGlutes, .hamstrings], suggestedWeight: 80, suggestedReps: 10)
    ]

    static func inferMuscle(for exerciseName: String) -> (MuscleGroup, [MuscleGroup]) {
        let lower = exerciseName.lowercased()
        if lower.contains("上斜") {
            return (.upperChest, [.midChest, .frontDelt, .triceps])
        } else if lower.contains("下斜") || lower.contains("臂屈伸") || lower.contains("下胸") {
            return (.lowerChest, [.midChest, .triceps, .frontDelt])
        } else if lower.contains("卧推") || lower.contains("夹胸") || lower.contains("俯卧撑") || lower.contains("bench") {
            return (.midChest, [.upperChest, .lowerChest, .frontDelt, .triceps])
        } else if lower.contains("反向飞鸟") || lower.contains("面拉") || lower.contains("后束") {
            return (.rearDelt, [.traps, .lats])
        } else if lower.contains("飞鸟") {
            return (.midChest, [.upperChest, .frontDelt])
        } else if lower.contains("深蹲") || lower.contains("腿举") || lower.contains("腿屈伸") || lower.contains("髋内收") || lower.contains("squat") {
            return (.quads, [.upperGlutes, .lowerGlutes, .hamstrings, .lowerBack])
        } else if lower.contains("硬拉") || lower.contains("腿弯举") || lower.contains("deadlift") {
            return (.hamstrings, [.lowerGlutes, .lowerBack, .forearms])
        } else if lower.contains("臀推") || lower.contains("外展") || lower.contains("臀") {
            return (.upperGlutes, [.lowerGlutes, .hamstrings])
        } else if lower.contains("下拉") || lower.contains("划船") || lower.contains("引体") || lower.contains("直臂下压") || lower.contains("背") {
            return (.lats, [.bicepsInner, .traps, .lowerBack])
        } else if lower.contains("耸肩") || lower.contains("斜方") {
            return (.traps, [.forearms])
        } else if lower.contains("侧平举") {
            return (.sideDelt, [.traps])
        } else if lower.contains("推举") || lower.contains("肩") {
            return (.frontDelt, [.sideDelt, .triceps])
        } else if lower.contains("锤式") {
            return (.bicepsOuter, [.forearms])
        } else if lower.contains("弯举") || lower.contains("二头") {
            return (.bicepsInner, [.bicepsOuter, .forearms])
        } else if lower.contains("三头") || lower.contains("下压") {
            return (.triceps, [])
        } else if lower.contains("腹") || lower.contains("举腿") || lower.contains("平板") || lower.contains("核心") {
            return (.abs, [])
        } else if lower.contains("提踵") || lower.contains("小腿") {
            return (.calves, [])
        }
        return (.midChest, [.triceps])
    }
}
