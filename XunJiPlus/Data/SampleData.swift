import Foundation

enum SampleData {
    static let userName = "小李"
    static let xunjiID = "8653409"
    static let streakDays = 14

    /// Builds rich, XunJi-calendar-ready sessions spanning the current month + prior 3 weeks,
    /// preserving the 4-week 60kg bench press plateau story AND displaying authentic volume/split badges!
    static func makeHistoricalSessions(now: Date = Date()) -> [WorkoutSession] {
        let cal = Calendar.current
        func daysAgo(_ d: Int, hour: Int = 18) -> Date {
            let base = cal.date(byAdding: .day, value: -d, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: 30, second: 0, of: base) ?? base
        }

        return [
            WorkoutSession(
                title: "腿日 · 股四与臀部",
                shortTag: "腿",
                date: daysAgo(26),
                durationMinutes: 62,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes, .hamstrings, .lowerBack], weightKg: 82.5, reps: 8, rpe: 8.0, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes, .hamstrings, .lowerBack], weightKg: 85, reps: 8, rpe: 8.5, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "腿举", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes], weightKg: 120, reps: 12, rpe: 8.5, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "腿举", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes], weightKg: 130, reps: 12, rpe: 9.0, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "坐姿腿屈伸", primaryMuscle: .quads, weightKg: 45, reps: 15, rpe: 8.5, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "罗马尼亚硬拉", primaryMuscle: .hamstrings, secondaryMuscles: [.lowerGlutes, .lowerBack], weightKg: 75, reps: 10, rpe: 8.0, timestamp: daysAgo(26))
                ],
                aiSummary: "下肢容量扎实，深蹲稳步建立基础。"
            ),
            WorkoutSession(
                title: "胸加中束 · 推日强化",
                shortTag: "胸加中束",
                date: daysAgo(24),
                durationMinutes: 55,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 55, reps: 10, rpe: 8.0, timestamp: daysAgo(24)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 57.5, reps: 8, rpe: 8.5, timestamp: daysAgo(24)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.midChest, .frontDelt, .triceps], weightKg: 20, reps: 12, rpe: 8.0, timestamp: daysAgo(24)),
                    WorkoutSetLog(exerciseName: "蝴蝶机夹胸", primaryMuscle: .midChest, secondaryMuscles: [.upperChest], weightKg: 45, reps: 12, rpe: 8.5, timestamp: daysAgo(24)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .sideDelt, secondaryMuscles: [.traps], weightKg: 10, reps: 15, rpe: 8.5, timestamp: daysAgo(24)),
                    WorkoutSetLog(exerciseName: "绳索下压", primaryMuscle: .triceps, weightKg: 25, reps: 12, rpe: 8.0, timestamp: daysAgo(24))
                ],
                aiSummary: "57.5kg 推举节奏稳定，侧平举中束泵感充分。"
            ),
            WorkoutSession(
                title: "背加后束 · 宽背打造",
                shortTag: "背加后束",
                date: daysAgo(23),
                durationMinutes: 58,
                sets: [
                    WorkoutSetLog(exerciseName: "宽距下拉", primaryMuscle: .lats, secondaryMuscles: [.rearDelt, .bicepsInner], weightKg: 55, reps: 12, rpe: 8.0, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "宽距下拉", primaryMuscle: .lats, secondaryMuscles: [.rearDelt, .bicepsInner], weightKg: 57.5, reps: 10, rpe: 8.5, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "杠铃划船", primaryMuscle: .lats, secondaryMuscles: [.lowerBack, .traps], weightKg: 60, reps: 10, rpe: 8.5, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "窄握把手下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsOuter], weightKg: 55, reps: 12, rpe: 8.5, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "面拉", primaryMuscle: .rearDelt, secondaryMuscles: [.traps], weightKg: 22.5, reps: 15, rpe: 8.0, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "蝴蝶机反向飞鸟", primaryMuscle: .rearDelt, secondaryMuscles: [.traps], weightKg: 35, reps: 12, rpe: 8.5, timestamp: daysAgo(23))
                ],
                aiSummary: "背阔与后束发力孤立清晰。"
            ),
            WorkoutSession(
                title: "胸加中束 · 首触 60kg",
                shortTag: "胸加中束",
                date: daysAgo(19),
                durationMinutes: 50,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 60, reps: 7, rpe: 9.0, timestamp: daysAgo(19), isPR: true),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .lowerChest, .frontDelt, .triceps], weightKg: 60, reps: 6, rpe: 9.5, timestamp: daysAgo(19)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.frontDelt, .triceps], weightKg: 22, reps: 10, rpe: 8.5, timestamp: daysAgo(19)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .sideDelt, secondaryMuscles: [.traps], weightKg: 10, reps: 14, rpe: 8.5, timestamp: daysAgo(19))
                ],
                aiSummary: "首次摸到 60kg 卧推，进入新阶段。"
            ),
            WorkoutSession(
                title: "背加后束 · 容量进阶",
                shortTag: "背加后束",
                date: daysAgo(17),
                durationMinutes: 56,
                sets: [
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps], weightKg: 60, reps: 10, rpe: 8.5, timestamp: daysAgo(17)),
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps], weightKg: 60, reps: 10, rpe: 9.0, timestamp: daysAgo(17)),
                    WorkoutSetLog(exerciseName: "杠铃划船", primaryMuscle: .lats, secondaryMuscles: [.lowerBack, .traps], weightKg: 65, reps: 10, rpe: 8.5, timestamp: daysAgo(17)),
                    WorkoutSetLog(exerciseName: "罗马尼亚硬拉", primaryMuscle: .hamstrings, secondaryMuscles: [.lowerGlutes, .lowerBack], weightKg: 95, reps: 6, rpe: 8.5, timestamp: daysAgo(17)),
                    WorkoutSetLog(exerciseName: "面拉", primaryMuscle: .rearDelt, secondaryMuscles: [.traps], weightKg: 25, reps: 15, rpe: 8.5, timestamp: daysAgo(17))
                ],
                aiSummary: "硬拉 95kg 稳定拉起，背阔与下背协同良好。"
            ),
            WorkoutSession(
                title: "胸加中束 · 60kg 平台期",
                shortTag: "胸加中束",
                date: daysAgo(15),
                durationMinutes: 54,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 8, rpe: 9.0, timestamp: daysAgo(15)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 7, rpe: 9.0, timestamp: daysAgo(15)),
                    WorkoutSetLog(exerciseName: "蝴蝶机夹胸", primaryMuscle: .midChest, weightKg: 50, reps: 12, rpe: 8.5, timestamp: daysAgo(15)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .sideDelt, weightKg: 10, reps: 15, rpe: 8.5, timestamp: daysAgo(15)),
                    WorkoutSetLog(exerciseName: "绳索下压", primaryMuscle: .triceps, weightKg: 27.5, reps: 12, rpe: 8.5, timestamp: daysAgo(15))
                ],
                aiSummary: "60kg×8 已稳固，下周可尝试冲 62.5kg。"
            ),
            WorkoutSession(
                title: "肩部专攻 · 前中后三束",
                shortTag: "肩",
                date: daysAgo(14),
                durationMinutes: 42,
                sets: [
                    WorkoutSetLog(exerciseName: "坐姿哑铃推举", primaryMuscle: .frontDelt, secondaryMuscles: [.sideDelt, .triceps], weightKg: 18, reps: 10, rpe: 8.5, timestamp: daysAgo(14)),
                    WorkoutSetLog(exerciseName: "坐姿哑铃推举", primaryMuscle: .frontDelt, secondaryMuscles: [.sideDelt, .triceps], weightKg: 20, reps: 8, rpe: 9.0, timestamp: daysAgo(14)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .sideDelt, weightKg: 12, reps: 12, rpe: 9.0, timestamp: daysAgo(14)),
                    WorkoutSetLog(exerciseName: "面拉", primaryMuscle: .rearDelt, weightKg: 22.5, reps: 15, rpe: 8.0, timestamp: daysAgo(14))
                ],
                aiSummary: "三角肌三束刺激饱满。"
            ),
            WorkoutSession(
                title: "腿日 · 深蹲 90kg 突破",
                shortTag: "腿",
                date: daysAgo(10),
                durationMinutes: 58,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes, .hamstrings], weightKg: 90, reps: 6, rpe: 8.5, timestamp: daysAgo(10), isPR: true),
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.upperGlutes, .lowerGlutes, .hamstrings], weightKg: 90, reps: 6, rpe: 9.0, timestamp: daysAgo(10)),
                    WorkoutSetLog(exerciseName: "腿举", primaryMuscle: .quads, weightKg: 130, reps: 12, rpe: 8.5, timestamp: daysAgo(10)),
                    WorkoutSetLog(exerciseName: "罗马尼亚硬拉", primaryMuscle: .hamstrings, secondaryMuscles: [.lowerGlutes, .lowerBack], weightKg: 105, reps: 5, rpe: 9.0, timestamp: daysAgo(10), isPR: true),
                    WorkoutSetLog(exerciseName: "坐姿提踵", primaryMuscle: .calves, weightKg: 40, reps: 15, rpe: 8.0, timestamp: daysAgo(10))
                ],
                aiSummary: "深蹲 90kg×6、硬拉 105kg×5 双双达标！"
            ),
            WorkoutSession(
                title: "胸加中束 · 上中下胸全面刺激",
                shortTag: "胸加中束",
                date: daysAgo(6),
                durationMinutes: 52,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 8, rpe: 9.0, timestamp: daysAgo(6)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 8, rpe: 9.0, timestamp: daysAgo(6)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.frontDelt, .triceps], weightKg: 22, reps: 10, rpe: 8.5, timestamp: daysAgo(6)),
                    WorkoutSetLog(exerciseName: "双杠臂屈伸", primaryMuscle: .lowerChest, secondaryMuscles: [.triceps], weightKg: 0, reps: 10, rpe: 8.5, timestamp: daysAgo(6)),
                    WorkoutSetLog(exerciseName: "蝴蝶机夹胸", primaryMuscle: .midChest, weightKg: 50, reps: 12, rpe: 8.5, timestamp: daysAgo(6)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .sideDelt, weightKg: 10, reps: 15, rpe: 8.5, timestamp: daysAgo(6)),
                    WorkoutSetLog(exerciseName: "悬垂举腿", primaryMuscle: .abs, weightKg: 0, reps: 15, rpe: 8.0, timestamp: daysAgo(6))
                ],
                aiSummary: "上中下胸刺激均衡，准备冲 62.5kg。"
            ),
            WorkoutSession(
                title: "背加后束 · 高容量背阔",
                shortTag: "背加后束",
                date: daysAgo(5),
                durationMinutes: 56,
                sets: [
                    WorkoutSetLog(exerciseName: "宽距下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps], weightKg: 60, reps: 12, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "宽距下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps], weightKg: 62.5, reps: 10, rpe: 9.0, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "杠铃划船", primaryMuscle: .lats, secondaryMuscles: [.lowerBack, .traps], weightKg: 65, reps: 10, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "窄握把手下拉", primaryMuscle: .lats, weightKg: 57.5, reps: 12, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "面拉", primaryMuscle: .rearDelt, weightKg: 25, reps: 15, rpe: 8.5, timestamp: daysAgo(5)),
                    WorkoutSetLog(exerciseName: "哑铃弯举", primaryMuscle: .bicepsInner, secondaryMuscles: [.bicepsOuter], weightKg: 14, reps: 12, rpe: 8.5, timestamp: daysAgo(5))
                ],
                aiSummary: "单次拉日容量新高，背部泵感极佳。"
            ),
            WorkoutSession(
                title: "胸加中束 · 推日精雕",
                shortTag: "胸加中束",
                date: daysAgo(3),
                durationMinutes: 54,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 8, rpe: 8.5, timestamp: daysAgo(3)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .midChest, secondaryMuscles: [.upperChest, .frontDelt, .triceps], weightKg: 60, reps: 8, rpe: 9.0, timestamp: daysAgo(3)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .upperChest, secondaryMuscles: [.frontDelt], weightKg: 24, reps: 10, rpe: 8.5, timestamp: daysAgo(3)),
                    WorkoutSetLog(exerciseName: "蝴蝶机夹胸", primaryMuscle: .midChest, weightKg: 52.5, reps: 12, rpe: 8.5, timestamp: daysAgo(3)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .sideDelt, weightKg: 12, reps: 12, rpe: 8.5, timestamp: daysAgo(3)),
                    WorkoutSetLog(exerciseName: "绳索下压", primaryMuscle: .triceps, weightKg: 27.5, reps: 12, rpe: 8.5, timestamp: daysAgo(3))
                ],
                aiSummary: "60kg 已完全稳住，下一次可以正式冲击 62.5kg 新 PR！"
            ),
            WorkoutSession(
                title: "背加后束 · 背与手臂",
                shortTag: "背加后束",
                date: daysAgo(1, hour: 19),
                durationMinutes: 52,
                sets: [
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps, .forearms], weightKg: 60, reps: 10, rpe: 8.5, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .lats, secondaryMuscles: [.bicepsInner, .traps, .forearms], weightKg: 60, reps: 10, rpe: 9.0, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "绳索直臂下压", primaryMuscle: .lats, secondaryMuscles: [.triceps], weightKg: 27.5, reps: 12, rpe: 8.5, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "面拉", primaryMuscle: .rearDelt, secondaryMuscles: [.traps, .lats], weightKg: 25, reps: 15, rpe: 8.0, timestamp: daysAgo(1, hour: 19)),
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
            title: "胸加中束 · 突破 62.5kg",
            subtitle: "4 个动作 · 约 45 分钟",
            isRescueMode: false,
            estimatedMinutes: 45,
            items: [
                DailyPlanItem(exerciseName: "杠铃卧推", targetSets: 3, targetReps: "8次", suggestedWeightKg: 62.5, muscle: .midChest),
                DailyPlanItem(exerciseName: "上斜哑铃卧推", targetSets: 3, targetReps: "10次", suggestedWeightKg: 22, muscle: .upperChest),
                DailyPlanItem(exerciseName: "双杠臂屈伸", targetSets: 3, targetReps: "10次", suggestedWeightKg: 0, muscle: .lowerChest),
                DailyPlanItem(exerciseName: "绳索下压", targetSets: 3, targetReps: "12次", suggestedWeightKg: 25, muscle: .triceps)
            ],
            coachNote: "昨晚睡眠偏少（5.6h），大重量前请做好 2 组渐进热身，状态稳再冲 62.5kg 新 PR！"
        )
    }

    static let voicePresets: [VoiceSamplePreset] = [
        VoiceSamplePreset(category: "记组 · 冲 PR", icon: "dumbbell", transcript: "刚杠铃卧推 62.5 公斤推了 8 个，最后两个快力竭了"),
        VoiceSamplePreset(category: "记饮食", icon: "fork.knife", transcript: "刚吃了黑椒鸡胸肉沙拉和一瓶无糖乌龙茶"),
        VoiceSamplePreset(category: "记体重", icon: "scalemass", transcript: "今早空腹体重 68.1 公斤，昨晚睡了 7 个半小时"),
        VoiceSamplePreset(category: "记组 · 上胸", icon: "figure.strengthtraining.traditional", transcript: "上斜哑铃卧推 22 公斤推了 10 个，体感挺轻松")
    ]

    /// Personal templates displayed in XunJi's 2-column "我的模版集" grid
    static let personalTemplates: [WorkoutTemplatePreset] = [
        WorkoutTemplatePreset(
            title: "腿[新建]",
            tag: "个人",
            estimatedMinutes: 55,
            exercises: [
                TemplateExerciseItem(name: "杠铃深蹲", sets: 4, weight: 90, reps: 6),
                TemplateExerciseItem(name: "坐姿髋内收", sets: 3, weight: 40, reps: 15),
                TemplateExerciseItem(name: "坐姿髋外展", sets: 3, weight: 45, reps: 15),
                TemplateExerciseItem(name: "站姿绳索卷腹", sets: 3, weight: 35, reps: 15),
                TemplateExerciseItem(name: "坐姿腿屈伸", sets: 3, weight: 45, reps: 12)
            ]
        ),
        WorkoutTemplatePreset(
            title: "背加后束",
            tag: "个人",
            estimatedMinutes: 50,
            exercises: [
                TemplateExerciseItem(name: "引体向上", sets: 3, weight: 0, reps: 8),
                TemplateExerciseItem(name: "宽距下拉", sets: 4, weight: 60, reps: 10),
                TemplateExerciseItem(name: "绳索直臂下压", sets: 3, weight: 25, reps: 12),
                TemplateExerciseItem(name: "窄握把手下拉", sets: 3, weight: 55, reps: 10),
                TemplateExerciseItem(name: "蝴蝶机反向飞鸟", sets: 3, weight: 35, reps: 12)
            ]
        ),
        WorkoutTemplatePreset(
            title: "胸加中束",
            tag: "个人",
            estimatedMinutes: 48,
            exercises: [
                TemplateExerciseItem(name: "杠铃卧推", sets: 4, weight: 62.5, reps: 8),
                TemplateExerciseItem(name: "上斜哑铃卧推", sets: 3, weight: 22, reps: 10),
                TemplateExerciseItem(name: "蝴蝶机夹胸", sets: 3, weight: 50, reps: 12),
                TemplateExerciseItem(name: "哑铃侧平举", sets: 4, weight: 10, reps: 15),
                TemplateExerciseItem(name: "绳索下压", sets: 3, weight: 25, reps: 12)
            ]
        ),
        WorkoutTemplatePreset(
            title: "肩与手臂",
            tag: "个人",
            estimatedMinutes: 42,
            exercises: [
                TemplateExerciseItem(name: "坐姿哑铃推举", sets: 4, weight: 18, reps: 10),
                TemplateExerciseItem(name: "哑铃侧平举", sets: 4, weight: 12, reps: 12),
                TemplateExerciseItem(name: "面拉", sets: 3, weight: 22.5, reps: 15),
                TemplateExerciseItem(name: "哑铃弯举", sets: 3, weight: 14, reps: 10),
                TemplateExerciseItem(name: "锤式弯举", sets: 3, weight: 12, reps: 12)
            ]
        )
    ]

    /// Official split plans for the "官方计划" tab
    static let officialTemplates: [WorkoutTemplatePreset] = [
        WorkoutTemplatePreset(
            title: "经典三分化 · 推日",
            tag: "官方",
            estimatedMinutes: 50,
            exercises: [
                TemplateExerciseItem(name: "杠铃卧推", sets: 4, weight: 60, reps: 8),
                TemplateExerciseItem(name: "上斜哑铃卧推", sets: 3, weight: 22, reps: 10),
                TemplateExerciseItem(name: "双杠臂屈伸", sets: 3, weight: 0, reps: 10),
                TemplateExerciseItem(name: "哑铃侧平举", sets: 3, weight: 10, reps: 12),
                TemplateExerciseItem(name: "绳索下压", sets: 3, weight: 25, reps: 12)
            ],
            isOfficial: true
        ),
        WorkoutTemplatePreset(
            title: "经典三分化 · 拉日",
            tag: "官方",
            estimatedMinutes: 48,
            exercises: [
                TemplateExerciseItem(name: "高位下拉", sets: 4, weight: 57.5, reps: 10),
                TemplateExerciseItem(name: "杠铃划船", sets: 3, weight: 60, reps: 8),
                TemplateExerciseItem(name: "面拉", sets: 3, weight: 20, reps: 15),
                TemplateExerciseItem(name: "哑铃弯举", sets: 3, weight: 12, reps: 10),
                TemplateExerciseItem(name: "锤式弯举", sets: 3, weight: 12, reps: 12)
            ],
            isOfficial: true
        ),
        WorkoutTemplatePreset(
            title: "经典三分化 · 腿日",
            tag: "官方",
            estimatedMinutes: 55,
            exercises: [
                TemplateExerciseItem(name: "杠铃深蹲", sets: 4, weight: 90, reps: 6),
                TemplateExerciseItem(name: "罗马尼亚硬拉", sets: 3, weight: 80, reps: 8),
                TemplateExerciseItem(name: "腿举", sets: 3, weight: 120, reps: 10),
                TemplateExerciseItem(name: "坐姿提踵", sets: 3, weight: 40, reps: 15),
                TemplateExerciseItem(name: "悬垂举腿", sets: 3, weight: 0, reps: 15)
            ],
            isOfficial: true
        ),
        WorkoutTemplatePreset(
            title: "上下肢分化 · 上肢强化",
            tag: "官方",
            estimatedMinutes: 45,
            exercises: [
                TemplateExerciseItem(name: "杠铃卧推", sets: 3, weight: 60, reps: 8),
                TemplateExerciseItem(name: "高位下拉", sets: 3, weight: 57.5, reps: 10),
                TemplateExerciseItem(name: "坐姿哑铃推举", sets: 3, weight: 18, reps: 10),
                TemplateExerciseItem(name: "蝴蝶机夹胸", sets: 3, weight: 45, reps: 12)
            ],
            isOfficial: true
        )
    ]

    static var workoutTemplates: [WorkoutTemplatePreset] {
        personalTemplates + officialTemplates
    }

    static func makeDefaultMemos() -> [TrainingMemo] {
        [
            TrainingMemo(title: "卧推起桥与沉肩要点", content: "肩胛骨后缩下沉锁死在卧推凳上，下放时杠铃触碰下胸线，脚跟踩实地面驱动腿部发力。冲 62.5kg 前务必做 40kg×8 和 52.5kg×4 两组热身。"),
            TrainingMemo(title: "深蹲呼吸与深度检查", content: "用 Vision 骨骼纠错看到第 3 次力竭时膝角略浅（106°），下次下蹲前先吸气收腹做瓦氏呼吸，控制 3 秒离心下放到底部平行。"),
            TrainingMemo(title: "食堂练后补蛋白清单", content: "一食堂二楼去皮白切鸡腿 + 蒸蛋约 38g 蛋白（¥14），宿舍楼下全家黑椒鸡胸 + 无糖豆浆 36g 蛋白（¥17）。")
        ]
    }

    static let foodPhotoPresets: [SampleFoodPhotoPreset] = [
        SampleFoodPhotoPreset(
            title: "嫩煎牛肉时蔬饭（内置示例图）",
            subtitle: "640 kcal · 蛋白 36g · 碳水 74g",
            assetImageName: "MealBeefRice",
            emoji: "🥩",
            estimatedMeal: MealLog(
                name: "嫩煎牛肉时蔬饭（AI 识图）",
                mealType: .dinner,
                calories: 640,
                proteinG: 36,
                carbsG: 74,
                fatG: 18,
                aiComment: "AI 识图完成！优质牛肉蛋白 36g 搭配慢碳米饭，非常适合今日推日后肌糖原回补。",
                imageSystemBadge: "camera.viewfinder",
                assetImageName: "MealBeefRice",
                fromPhotoAI: true
            )
        ),
        SampleFoodPhotoPreset(
            title: "香煎鸡胸肉藜麦碗（高蛋白）",
            subtitle: "520 kcal · 蛋白 44g · 碳水 54g",
            assetImageName: nil,
            emoji: "🥗",
            estimatedMeal: MealLog(
                name: "香煎鸡胸肉藜麦碗（AI 识图）",
                mealType: .dinner,
                calories: 520,
                proteinG: 44,
                carbsG: 54,
                fatG: 12,
                aiComment: "高蛋白低脂搭配，直接填平今日蛋白缺口，减脂保肌效率拉满。",
                imageSystemBadge: "camera.viewfinder",
                assetImageName: nil,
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
