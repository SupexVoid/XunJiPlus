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

        // 4 weeks of realistic progression: bench press stuck around 60kg plateau!
        return [
            WorkoutSession(
                title: "上肢推 · 卧推突破日",
                date: daysAgo(26),
                durationMinutes: 52,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], weightKg: 55, reps: 8, rpe: 8.0, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], weightKg: 57.5, reps: 8, rpe: 8.5, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .chest, secondaryMuscles: [.shoulders], weightKg: 20, reps: 10, rpe: 8.0, timestamp: daysAgo(26)),
                    WorkoutSetLog(exerciseName: "绳索下压", primaryMuscle: .triceps, weightKg: 22.5, reps: 12, rpe: 8.0, timestamp: daysAgo(26))
                ],
                aiSummary: "稳定建立 57.5kg 推举基础，肩胛收紧度不错。"
            ),
            WorkoutSession(
                title: "下肢力量 · 深蹲日",
                date: daysAgo(23),
                durationMinutes: 58,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.glutesHamstrings, .core], weightKg: 82.5, reps: 6, rpe: 8.0, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.glutesHamstrings, .core], weightKg: 85, reps: 6, rpe: 8.5, timestamp: daysAgo(23)),
                    WorkoutSetLog(exerciseName: "罗马尼亚硬拉", primaryMuscle: .glutesHamstrings, secondaryMuscles: [.back], weightKg: 75, reps: 8, rpe: 8.0, timestamp: daysAgo(23))
                ],
                aiSummary: "深蹲 85kg 稳步推进，下肢容量充足。"
            ),
            WorkoutSession(
                title: "推日 · 冲击 60kg 卧推",
                date: daysAgo(18),
                durationMinutes: 55,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], weightKg: 60, reps: 7, rpe: 9.0, timestamp: daysAgo(18), isPR: true),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], weightKg: 60, reps: 6, rpe: 9.5, timestamp: daysAgo(18)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .shoulders, weightKg: 10, reps: 12, rpe: 8.5, timestamp: daysAgo(18))
                ],
                aiSummary: "首次摸到 60kg 卧推大关，但第 2 组后段力竭较快。"
            ),
            WorkoutSession(
                title: "拉日 · 背阔肌强化",
                date: daysAgo(14),
                durationMinutes: 48,
                sets: [
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .back, secondaryMuscles: [.biceps], weightKg: 55, reps: 10, rpe: 8.0, timestamp: daysAgo(14)),
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .back, secondaryMuscles: [.biceps], weightKg: 57.5, reps: 9, rpe: 8.5, timestamp: daysAgo(14)),
                    WorkoutSetLog(exerciseName: "哑铃弯举", primaryMuscle: .biceps, weightKg: 12, reps: 10, rpe: 8.0, timestamp: daysAgo(14))
                ],
                aiSummary: "背部发力感明显提升。"
            ),
            WorkoutSession(
                title: "推日 · 60kg 平台期拉锯",
                date: daysAgo(9),
                durationMinutes: 54,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], weightKg: 60, reps: 8, rpe: 9.0, timestamp: daysAgo(9)),
                    WorkoutSetLog(exerciseName: "杠铃卧推", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], weightKg: 60, reps: 7, rpe: 9.5, timestamp: daysAgo(9)),
                    WorkoutSetLog(exerciseName: "上斜哑铃卧推", primaryMuscle: .chest, secondaryMuscles: [.shoulders], weightKg: 22, reps: 9, rpe: 8.5, timestamp: daysAgo(9))
                ],
                aiSummary: "连续两周停在 60kg，建议补足蛋白质与睡眠后尝试 62.5kg 小幅递增。"
            ),
            WorkoutSession(
                title: "下肢高容量日",
                date: daysAgo(4),
                durationMinutes: 62,
                sets: [
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.glutesHamstrings, .core], weightKg: 90, reps: 6, rpe: 9.0, timestamp: daysAgo(4), isPR: true),
                    WorkoutSetLog(exerciseName: "杠铃深蹲", primaryMuscle: .quads, secondaryMuscles: [.glutesHamstrings, .core], weightKg: 90, reps: 5, rpe: 9.5, timestamp: daysAgo(4)),
                    WorkoutSetLog(exerciseName: "罗马尼亚硬拉", primaryMuscle: .glutesHamstrings, secondaryMuscles: [.back], weightKg: 82.5, reps: 8, rpe: 8.5, timestamp: daysAgo(4)),
                    WorkoutSetLog(exerciseName: "悬垂举腿", primaryMuscle: .core, weightKg: 0, reps: 15, rpe: 8.0, timestamp: daysAgo(4))
                ],
                aiSummary: "深蹲解锁 90kg 新纪录！下肢后链疲劳偏高，未来 48h 注意拉伸。"
            ),
            WorkoutSession(
                title: "昨日拉日 · 背与手臂",
                date: daysAgo(1, hour: 19),
                durationMinutes: 55,
                sets: [
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .back, secondaryMuscles: [.biceps], weightKg: 60, reps: 10, rpe: 8.5, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "高位下拉", primaryMuscle: .back, secondaryMuscles: [.biceps], weightKg: 60, reps: 9, rpe: 9.0, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "哑铃弯举", primaryMuscle: .biceps, weightKg: 14, reps: 10, rpe: 8.5, timestamp: daysAgo(1, hour: 19)),
                    WorkoutSetLog(exerciseName: "哑铃侧平举", primaryMuscle: .shoulders, weightKg: 10, reps: 14, rpe: 8.5, timestamp: daysAgo(1, hour: 19))
                ],
                aiSummary: "昨日背部与二头容量较高，今日背阔肌处于恢复中，胸大肌已满血。"
            )
        ]
    }

    static func makeInitialTodaySets(now: Date = Date()) -> [WorkoutSetLog] {
        [
            WorkoutSetLog(
                exerciseName: "杠铃卧推",
                primaryMuscle: .chest,
                secondaryMuscles: [.triceps, .shoulders],
                weightKg: 50,
                reps: 10,
                rpe: 7.0,
                note: "热身组 · 动作流畅",
                timestamp: now.addingTimeInterval(-600),
                isPR: false
            ),
            WorkoutSetLog(
                exerciseName: "杠铃卧推",
                primaryMuscle: .chest,
                secondaryMuscles: [.triceps, .shoulders],
                weightKg: 60,
                reps: 8,
                rpe: 8.5,
                note: "正式组 1 · 稳住节奏",
                timestamp: now.addingTimeInterval(-240),
                isPR: false
            )
        ]
    }

    static func makeTodayMeals(now: Date = Date()) -> [MealLog] {
        let cal = Calendar.current
        let morning = cal.date(bySettingHour: 8, minute: 15, second: 0, of: now) ?? now
        let noon = cal.date(bySettingHour: 12, minute: 20, second: 0, of: now) ?? now
        return [
            MealLog(
                name: "全麦吐司 + 2个水煮蛋 + 无糖豆浆",
                mealType: .breakfast,
                calories: 430,
                proteinG: 24,
                carbsG: 48,
                fatG: 14,
                timestamp: morning,
                aiComment: "优质蛋白起步不错，碳水比例适合上午上课。",
                imageSystemBadge: "sunrise.fill"
            ),
            MealLog(
                name: "二食堂番茄鸡蛋盖浇饭（少油）",
                mealType: .lunch,
                calories: 640,
                proteinG: 22,
                carbsG: 86,
                fatG: 21,
                timestamp: noon,
                aiComment: "碳水够用但蛋白质偏低，今晚练胸后记得补足优质蛋白！",
                imageSystemBadge: "sun.max.fill"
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
            (0,  68.4, 17.0, 5.6, 4) // Recent short sleep + high soreness triggers proactive readiness alert
        ]
        return samples.map { (daysAgo, weight, fat, sleep, sore) in
            BodyMetricLog(
                date: cal.date(byAdding: .day, value: -daysAgo, to: now) ?? now,
                weightKg: weight,
                bodyFatPercent: fat,
                sleepHours: sleep,
                sorenessLevel: sore
            )
        }
    }

    static func makeDefaultTodayPlan() -> TodayPlan {
        TodayPlan(
            title: "胸大肌 & 三头突破计划",
            subtitle: "AI 根据肌群恢复度定制 · 目标冲破 60kg 卧推平台",
            isRescueMode: false,
            estimatedMinutes: 50,
            items: [
                DailyPlanItem(exerciseName: "杠铃卧推", targetSets: 4, targetReps: "6-8次", suggestedWeightKg: 62.5, muscle: .chest),
                DailyPlanItem(exerciseName: "上斜哑铃卧推", targetSets: 3, targetReps: "10次", suggestedWeightKg: 22, muscle: .chest),
                DailyPlanItem(exerciseName: "哑铃侧平举", targetSets: 3, targetReps: "12次", suggestedWeightKg: 10, muscle: .shoulders),
                DailyPlanItem(exerciseName: "绳索下压", targetSets: 3, targetReps: "12次", suggestedWeightKg: 25, muscle: .triceps)
            ],
            coachNote: "昨晚睡了 5.6h 略偏少，热身充分后再冲 62.5kg，组间多歇 30 秒！"
        )
    }

    static let voicePresets: [VoiceSamplePreset] = [
        VoiceSamplePreset(
            category: "语音记组 · 冲 PR",
            icon: "dumbbell.fill",
            transcript: "刚杠铃卧推 62.5 公斤推了 8 个，最后两个快力竭了"
        ),
        VoiceSamplePreset(
            category: "语音记饮食",
            icon: "fork.knife",
            transcript: "刚吃了黑椒鸡胸肉沙拉和一瓶无糖乌龙茶"
        ),
        VoiceSamplePreset(
            category: "语音记体重睡眠",
            icon: "scalemass.fill",
            transcript: "今早空腹体重 68.1 公斤，昨晚睡了 7 个半小时感觉很饱满"
        ),
        VoiceSamplePreset(
            category: "语音记组 · 轻重量",
            icon: "figure.strengthtraining.traditional",
            transcript: "上斜哑铃卧推 22 公斤推了 10 个，体感挺轻松"
        )
    ]

    static let foodPhotoPresets: [SampleFoodPhotoPreset] = [
        SampleFoodPhotoPreset(
            title: "香煎鸡胸肉藜麦能量碗",
            subtitle: "高蛋白低脂 · 健身房经典练后餐",
            emoji: "🥗",
            accentHex: "34D399",
            estimatedMeal: MealLog(
                name: "香煎鸡胸肉藜麦能量碗",
                mealType: .dinner,
                calories: 520,
                proteinG: 44,
                carbsG: 54,
                fatG: 12,
                aiComment: "AI 识图：鸡胸肉约 160g + 藜麦西兰花，练胸后补蛋白非常精准！",
                imageSystemBadge: "camera.viewfinder",
                fromPhotoAI: true
            )
        ),
        SampleFoodPhotoPreset(
            title: "食堂烧鸭腿双拼饭",
            subtitle: "高碳水偏油 · 常见校园餐",
            emoji: "🍗",
            accentHex: "F59E0B",
            estimatedMeal: MealLog(
                name: "食堂烧鸭腿双拼饭",
                mealType: .dinner,
                calories: 780,
                proteinG: 32,
                carbsG: 92,
                fatG: 31,
                aiComment: "AI 识图：鸭皮油脂略高，建议去皮食用，蛋白刚好补上大半缺口。",
                imageSystemBadge: "camera.viewfinder",
                fromPhotoAI: true
            )
        ),
        SampleFoodPhotoPreset(
            title: "大杯全糖芝士波波奶茶",
            subtitle: "高糖预警 · 情绪安慰饮料",
            emoji: "🧋",
            accentHex: "F472B6",
            estimatedMeal: MealLog(
                name: "大杯全糖芝士波波奶茶",
                mealType: .snack,
                calories: 460,
                proteinG: 5,
                carbsG: 68,
                fatG: 18,
                aiComment: "AI 温柔提示：偶尔开心喝一杯完全没关系！晚餐把主食减半并补一份纯蛋白就能轻松拉平~",
                imageSystemBadge: "camera.viewfinder",
                fromPhotoAI: true
            )
        )
    ]
}
