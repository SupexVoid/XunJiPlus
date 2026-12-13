import Foundation

enum SampleData {
    static let userName = "小李"
    static let streakDays = 14

    static func makeHistoricalSessions(now: Date = Date()) -> [WorkoutSession] {
        let cal = Calendar.current
        func daysAgo(_ d: Int, hour: Int = 18) -> Date {
            let base = cal.date(byAdding: .day, value: -d, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: 30, second: 0, of: base) ?? base
        }

        return [
            WorkoutSession(
                title: "上肢推 · 基础建立",
                date: daysAgo(26),
                durationMinutes: 50,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 55, reps: 8, rpe: 8.0, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 57.5, reps: 8, rpe: 8.5, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.midChest, .frontDelt, .triceps], weightKg: 20, reps: 10, rpe: 8.0, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "绳索下压", primaryMuscle: .triceps, weightKg: 22.5, reps: 12, rpe: 8.0, timestamp: daysAgo(26))
                ],
                aiSummary: "57.5kg 推举节奏稳定。"
            ),
            WorkoutSession(
                title: "下肢力量 · 深蹲",
                date: daysAgo(23),
                durationMinutes: 55,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes, .hamstrings, .lowerBack], weightKg: 82.5, reps: 6, rpe: 8.0, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes, .hamstrings, .lowerBack], weightKg: 85, reps: 6, rpe: 8.5, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "罗马尼亚硬拉", primaryMuscle: .hamstrings, secondaryMuscles: [.lowerGlutes, .lowerBack, .forearms], weightKg: 75, reps: 8, rpe: 8.0, timestamp: daysAgo(23))
                ],
                aiSummary: "深蹲 85kg 稳步推进。"
            ),
            WorkoutSession(
                title: "推日 · 首触 60kg",
                date: daysAgo(18),
                durationMinutes: 52,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 60, reps: 7, rpe: 9.0, timestamp: daysAgo(18), isPR: true),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 60, reps: 6, rpe: 9.5, timestamp: daysAgo(18)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .sideDelt, secondaryMuscles: [.traps], weightKg: 10, reps: 12, rpe: 8.5, timestamp: daysAgo(18))
                ],
                aiSummary: "首次摸到 60kg 卧推。"
            ),
            WorkoutSession(
                title: "拉日 · 背阔强化",
                date: daysAgo(14),
                durationMinutes: 46,
                sets: [
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps, .forearms], weightKg: 55, reps: 10, rpe: 8.0, timestamp: daysAgo(14)),
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps, .forearms], weightKg: 57.5, reps: 9, rpe: 8.5, timestamp: daysAgo(14)),
                    WorkoutSetLog(exerciseName: "哑铃弯举", primaryMuscle: .bicepsInner, secondaryMuscles: [.bicepsOuter, .forearms], weightKg: 12, reps: 10, rpe: 8.0, timestamp: daysAgo(14))
                ],
                aiSummary: "背部发力感清晰。"
            ),
            WorkoutSession(
                title: "推日 · 上中下胸全面刺激",
                date: daysAgo(5),
                durationMinutes: 50,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 8, rpe: 9.0, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 7, rpe: 9.0, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.frontDelt, .triceps], weightKg: 22, reps: 10, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.frontDelt, .triceps], weightKg: 22, reps: 9, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "双杠臂屈伸", primaryMuscle: .lowerChest, secondaryMuscles: [.triceps], weightKg: 0, reps: 10, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "绳索下压", primaryMuscle: .triceps, weightKg: 25, reps: 12, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "悬垂举腿", primaryMuscle: .abs, weightKg: 0, reps: 15, rpe: 8.0, timestamp: daysAgo(5))
                ],
                aiSummary: "上中下胸刺激均衡，准备冲 62.5kg。"
            ),
            WorkoutSession(
                title: "昨日拉日 · 背与手臂",
                date: daysAgo(1, hour: 19),
                durationMinutes: 52,
                sets: [
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps, .forearms], weightKg: 60, reps: 10, rpe: 8.5, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps, .forearms], weightKg: 60, reps: 9, rpe: 9.0, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "面拉", primaryMuscle: .rearDelt, secondaryMuscles: [.traps, .lats], weightKg: 20, reps: 15, rpe: 8.0, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "哑铃弯举", primaryMuscle: .bicepsInner, secondaryMuscles: [.bicepsOuter, .forearms], weightKg: 14, reps: 10, rpe: 8.5, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "锤式弯举", primaryMuscle: .bicepsOuter, secondaryMuscles: [.forearms], weightKg: 12, reps: 12, rpe: 8.0, timestamp: daysAgo(1, hour: 19))
                ],
                aiSummary: "背阔、后束与二头内外侧刺激充分。"
            )
        ]
    }

    static func makeInitialTodaySets(now: Date = Date()) -> [WorkoutSetLog] {
        [
            WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 50, reps: 10, rpe: 7.0, timestamp: now.addingTimeInterval(-600), isPR: false, isCompleted: true, setTag: .warmup),
            WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 60, reps: 8, rpe: 8.5, timestamp: now.addingTimeInterval(-240), isPR: false, isCompleted: true),
            WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 62.5, reps: 8, rpe: 9.0, timestamp: now, isPR: false, isCompleted: false),
            WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.frontDelt, .triceps], weightKg: 22, reps: 10, rpe: 8.0, timestamp: now, isPR: false, isCompleted: false),
            WorkoutSetLog(exerciseName: "双杠臂屈伸", primaryMuscle: .lowerChest, secondaryMuscles: [.triceps], weightKg: 0, reps: 10, rpe: 8.0, timestamp: now, isPR: false, isCompleted: false),
            WorkoutSetLog(exerciseName: "绳索下压", primaryMuscle: .triceps, secondaryMuscles: [], weightKg: 25, reps: 12, rpe: 8.5, timestamp: now, isPR: false, isCompleted: false)
        ]
    }

    static func makeTodayMeals(now: Date = Date()) -> [MealLog] {
        let cal = Calendar.current
        let morning = cal.date(bySettingHour: 8, minute: 15, second: 0, of: now) ?? now
        let noon = cal.date(bySettingHour: 12, minute: 20, second: 0, of: now) ?? now
        return [
            MealLog(
                name: "全麦吐司 · 水煮蛋 · 无糖豆浆",
                mealType: .breakfast,
                calories: 430,
                proteinG: 24,
                carbsG: 48,
                fatG: 14,
                timestamp: morning,
                aiComment: "优质蛋白起步。",
                imageSystemBadge: "sunrise"
            ),
            MealLog(
                name: "嫩煎牛肉时蔬饭",
                mealType: .lunch,
                calories: 640,
                proteinG: 34,
                carbsG: 76,
                fatG: 18,
                timestamp: noon,
                aiComment: "练前碳水充足。",
                imageSystemBadge: "sun.max",
                assetImageName: "MealBeefRice"
            )
        ]
    }

    static func makeBodyMetrics(now: Date = Date()) -> [BodyMetricLog] {
        let cal = Calendar.current
        let samples: [(Int, Double, Double, Double, Int)] = [
            (27, 70.2, 18.6, 7.2, 2),
            (24, 69.9, 18.4, 7.5, 2),
            (21, 69.6, 18.2, 7.0, 3),
            (18, 69.4, 18.0, 6.8, 3),
            (15, 69.1, 17.8, 7.4, 2),
            (12, 69.0, 17.6, 7.1, 2),
            (9,  68.8, 17.4, 6.6, 3),
            (6,  68.6, 17.2, 6.2, 3),
            (3,  68.5, 17.1, 5.9, 4),
            (0,  68.4, 17.0, 5.6, 4)
        ]
        return samples.map { (daysAgo, weight, fat, sleep, sore) in
            let progress = Double(27 - daysAgo) / 27.0
            return BodyMetricLog(
                date: cal.date(byAdding: .day, value: -daysAgo, to: now) ?? now,
                weightKg: weight,
                bodyFatPercent: fat,
                sleepHours: sleep,
                sorenessLevel: sore,
                chestCm: (95.5 + progress * 1.1).roundedTo1Decimal,
                waistCm: (79.8 - progress * 1.6).roundedTo1Decimal,
                armCm: (34.2 + progress * 0.6).roundedTo1Decimal,
                thighCm: (55.0 + progress * 0.8).roundedTo1Decimal
            )
        }
    }

    static func makeDefaultTodayPlan() -> TodayPlan {
        TodayPlan(
            title: "胸肌与三头",
            subtitle: "4 个动作 · 约 45 分钟",
            isRescueMode: false,
            estimatedMinutes: 45,
            items: [
                DailyPlanItem(exerciseName: "杠铃卧推", targetSets: 3, targetReps: "8次", suggestedWeightKg: 62.5, muscle: .midChest),
                DailyPlanItem(exerciseName: "上斜哑铃卧推", targetSets: 3, targetReps: "10次", suggestedWeightKg: 22, muscle: .upperChest),
                DailyPlanItem(exerciseName: "双杠臂屈伸", targetSets: 3, targetReps: "10次", suggestedWeightKg: 0, muscle: .lowerChest),
                DailyPlanItem(exerciseName: "绳索下压", targetSets: 3, targetReps: "12次", suggestedWeightKg: 25, muscle: .triceps)
            ],
            coachNote: "昨晚睡眠偏少，热身充分后再试 62.5kg。"
        )
    }

    static let voicePresets: [VoiceSamplePreset] = [
        VoiceSamplePreset(category: "记组 · 冲 PR", icon: "dumbbell", transcript: "刚杠铃卧推 62.5 公斤推了 8 个，最后两个快力竭了"),
        VoiceSamplePreset(category: "记饮食", icon: "fork.knife", transcript: "刚吃了黑椒鸡胸肉沙拉和一瓶无糖乌龙茶"),
        VoiceSamplePreset(category: "记体重", icon: "scalemass", transcript: "今早空腹体重 68.1 公斤，昨晚睡了 7 个半小时"),
        VoiceSamplePreset(category: "记组 · 上胸", icon: "figure.strengthtraining.traditional", transcript: "上斜哑铃卧推 22 公斤推了 10 个，体感挺轻松")
    ]

    static let workoutTemplates: [WorkoutTemplatePreset] = [
        WorkoutTemplatePreset(
            title: "推日 · 胸肩三头",
            tag: "三分化",
            estimatedMinutes: 50,
            exercises: [
                ("杠铃卧推", 4, 60, 8),
                ("上斜哑铃卧推", 3, 22, 10),
                ("双杠臂屈伸", 3, 0, 10),
                ("哑铃侧平举", 3, 10, 12),
                ("绳索下压", 3, 25, 12)
            ]
        ),
        WorkoutTemplatePreset(
            title: "拉日 · 背阔后束二头",
            tag: "三分化",
            estimatedMinutes: 48,
            exercises: [
                ("高位下拉", 4, 57.5, 10),
                ("杠铃划船", 3, 60, 8),
                ("面拉", 3, 20, 15),
                ("哑铃弯举", 3, 12, 10),
                ("锤式弯举", 3, 12, 12)
            ]
        ),
        WorkoutTemplatePreset(
            title: "腿日 · 臀腿核心",
            tag: "三分化",
            estimatedMinutes: 55,
            exercises: [
                ("杠铃深蹲", 4, 90, 6),
                ("罗马尼亚硬拉", 3, 80, 8),
                ("腿举", 3, 120, 10),
                ("坐姿提踵", 3, 40, 15),
                ("悬垂举腿", 3, 0, 15)
            ]
        ),
        WorkoutTemplatePreset(
            title: "上肢综合强化",
            tag: "上下肢",
            estimatedMinutes: 45,
            exercises: [
                ("杠铃卧推", 3, 60, 8),
                ("高位下拉", 3, 57.5, 10),
                ("坐姿哑铃推举", 3, 18, 10),
                ("蝴蝶机夹胸", 3, 45, 12)
            ]
        )
    ]

    static let foodPhotoPresets: [SampleFoodPhotoPreset] = [
        SampleFoodPhotoPreset(
            title: "香煎鸡胸肉藜麦碗",
            subtitle: "520 kcal · 蛋白 44g",
            assetImageName: nil,
            emoji: "🥗",
            estimatedMeal: MealLog(
                name: "香煎鸡胸肉藜麦碗",
                mealType: .dinner,
                calories: 520,
                proteinG: 44,
                carbsG: 54,
                fatG: 12,
                aiComment: "高蛋白低脂，适合练胸后恢复。",
                imageSystemBadge: "camera.viewfinder",
                assetImageName: nil,
                fromPhotoAI: true
            )
        ),
        SampleFoodPhotoPreset(
            title: "嫩煎牛肉时蔬饭",
            subtitle: "640 kcal · 蛋白 36g",
            assetImageName: "MealBeefRice",
            emoji: "🥩",
            estimatedMeal: MealLog(
                name: "嫩煎牛肉时蔬饭",
                mealType: .dinner,
                calories: 640,
                proteinG: 36,
                carbsG: 74,
                fatG: 18,
                aiComment: "碳蛋均衡，可点击微调份量。",
                imageSystemBadge: "camera.viewfinder",
                assetImageName: "MealBeefRice",
                fromPhotoAI: true
            )
        )
    ]
}

private extension Double {
    var roundedTo1Decimal: Double {
        (self * 10).rounded() / 10
    }
}
