import Foundation
import SwiftUI
import UIKit

@MainActor
final class AppStore: ObservableObject {
    // MARK: - Tab & Navigation (5-Tab XunJi Floating Pill + Floating Blue Train CTA)
    /// 0: 训练(首页)  1: 统计  2: 动作  3: 历史  4: 我的
    @Published var selectedTab: Int = 0
    @Published var isActiveWorkoutPresented: Bool = false
    @Published var isDietSheetPresented: Bool = false
    @Published var isVoiceSheetPresented: Bool = false
    @Published var isSettingsPresented: Bool = false
    @Published var isFormCheckPresented: Bool = false
    @Published var isPlateCalcPresented: Bool = false
    @Published var dietCardVisible: Bool = true

    // MARK: - Appearance (Follow System / Light / Dark)
    @Published var appearanceMode: AppearanceMode = .light {
        didSet { UserDefaults.standard.set(appearanceMode.rawValue, forKey: "xunji_appearance") }
    }

    // MARK: - Core Persisted Data
    @Published var userProfile: UserProfile = UserProfile()
    @Published var streakDays: Int = SampleData.streakDays
    @Published var historicalSessions: [WorkoutSession] = []
    @Published var activeWorkoutSets: [WorkoutSetLog] = []
    @Published var personalTemplates: [WorkoutTemplatePreset] = SampleData.personalTemplates
    @Published var memos: [TrainingMemo] = SampleData.makeDefaultMemos()
    @Published var todayMeals: [MealLog] = []
    @Published var todayWaterMl: Int = 1250
    @Published var nutritionTargets: NutritionTargets = NutritionTargets()
    @Published var bodyMetrics: [BodyMetricLog] = []
    @Published var todayPlan: TodayPlan = SampleData.makeDefaultTodayPlan()

    private var cachedSetsBeforeRescue: [WorkoutSetLog]? = nil
    private var lastArchivedSessionID: UUID? = nil

    var userName: String {
        get { userProfile.nickname }
        set {
            userProfile.nickname = newValue
            saveToDisk()
        }
    }

    // MARK: - AI & Coach State
    @Published var selectedPersona: CoachPersona = .sciencePro
    @Published var voiceEncouragementEnabled: Bool = true
    @Published var useLiveZhipuAPI: Bool = false {
        didSet { UserDefaults.standard.set(useLiveZhipuAPI, forKey: "xunji_use_live_api") }
    }
    @Published var zhipuAPIKey: String = "" {
        didSet { UserDefaults.standard.set(zhipuAPIKey, forKey: "xunji_zhipu_key") }
    }

    @Published var latestCoachFeedback: String = ""
    @Published var isStreamingCoach: Bool = false
    @Published var showPRBanner: Bool = false
    @Published var prBannerText: String = ""

    // MARK: - Rest Timer & Live Session Clock
    @Published var restSecondsRemaining: Int = 0
    @Published var sessionStartTime: Date = Date().addingTimeInterval(-14 * 60)
    private var restTimerTask: Task<Void, Never>?

    // MARK: - Diet & Body AI Outputs
    @Published var gapFillers: [GapFillerSuggestion] = []
    @Published var isLoadingGapFillers: Bool = false
    @Published var isAnalyzingFoodPhoto: Bool = false
    @Published var bodyDiagnosisText: String = ""
    @Published var isLoadingBodyDiagnosis: Bool = false
    @Published var isRefreshingPlan: Bool = false

    // MARK: - Shared Services
    let voiceCoach = VoiceCoachService()
    private let aiService = ZhipuAIService.shared
    private let readinessEngine = ReadinessMLEngine.shared

    private var saveURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("xunji_plus_store_v5.json")
    }

    init() {
        self.zhipuAPIKey = UserDefaults.standard.string(forKey: "xunji_zhipu_key") ?? ""
        self.useLiveZhipuAPI = UserDefaults.standard.bool(forKey: "xunji_use_live_api")
        if let raw = UserDefaults.standard.string(forKey: "xunji_appearance"),
           let mode = AppearanceMode(rawValue: raw) {
            self.appearanceMode = mode
        }
        if !loadFromDisk() {
            resetToSampleData()
        }
        applyLaunchDemoScreenIfNeeded()
    }

    private func applyLaunchDemoScreenIfNeeded() {
        let args = CommandLine.arguments
        if let modeIdx = args.firstIndex(of: "-appearance"), modeIdx + 1 < args.count {
            let val = args[modeIdx + 1].lowercased()
            if val == "dark" { appearanceMode = .dark }
            else if val == "light" { appearanceMode = .light }
        }
        guard let idx = args.firstIndex(of: "-demoScreen"), idx + 1 < args.count else { return }
        let screen = args[idx + 1].lowercased()
        switch screen {
        case "today":
            selectedTab = 0
        case "stats", "body":
            selectedTab = 1
        case "exercises":
            selectedTab = 2
        case "history":
            selectedTab = 3
        case "profile":
            selectedTab = 4
        case "train":
            selectedTab = 0
            latestCoachFeedback = "卧推 60kg × 8 节奏稳健！RPE 8.5 仍有余力，休息 90 秒后可尝试 62.5kg 冲刺新 PR。"
            Task {
                try? await Task.sleep(nanoseconds: 350_000_000)
                self.isActiveWorkoutPresented = true
            }
        case "diet":
            selectedTab = 0
            Task {
                try? await Task.sleep(nanoseconds: 350_000_000)
                self.isDietSheetPresented = true
            }
        case "voice":
            selectedTab = 0
            Task {
                try? await Task.sleep(nanoseconds: 350_000_000)
                self.isVoiceSheetPresented = true
            }
        case "formcheck":
            selectedTab = 2
            Task {
                try? await Task.sleep(nanoseconds: 350_000_000)
                self.isFormCheckPresented = true
            }
        default:
            break
        }
    }

    // MARK: - Computed Metrics

    var completedActiveSets: [WorkoutSetLog] {
        activeWorkoutSets.filter(\.isCompleted)
    }

    var groupedActiveExercises: [(name: String, primary: MuscleGroup, supersetId: String?, sets: [WorkoutSetLog])] {
        var order: [String] = []
        var buckets: [String: [WorkoutSetLog]] = [:]
        for set in activeWorkoutSets {
            if buckets[set.exerciseName] == nil {
                order.append(set.exerciseName)
                buckets[set.exerciseName] = []
            }
            buckets[set.exerciseName]?.append(set)
        }
        return order.map { name in
            let list = buckets[name] ?? []
            let primary = list.first?.primaryMuscle ?? ExerciseTemplate.inferMuscle(for: name).0
            let supersetId = list.first?.supersetGroupId
            return (name: name, primary: primary, supersetId: supersetId, sets: list)
        }
    }

    func previousSetHint(for exerciseName: String, setIndex: Int) -> String {
        let pastSessions = historicalSessions.sorted(by: { $0.date > $1.date })
        for session in pastSessions {
            let matching = session.sets.filter { $0.exerciseName == exerciseName }
            if !matching.isEmpty {
                let target = matching[min(setIndex, matching.count - 1)]
                let w = String(format: "%.1f", target.weightKg).replacingOccurrences(of: ".0", with: "")
                return "\(w)×\(target.reps)"
            }
        }
        return "—"
    }

    var totalCaloriesToday: Int {
        todayMeals.reduce(0) { $0 + $1.calories }
    }

    var totalProteinToday: Double {
        todayMeals.reduce(0) { $0 + $1.proteinG }
    }

    var totalCarbsToday: Double {
        todayMeals.reduce(0) { $0 + $1.carbsG }
    }

    var totalFatToday: Double {
        todayMeals.reduce(0) { $0 + $1.fatG }
    }

    var remainingCalories: Int {
        max(nutritionTargets.calories - totalCaloriesToday, 0)
    }

    var remainingProteinG: Double {
        max(nutritionTargets.proteinG - totalProteinToday, 0)
    }

    var activeSessionVolumeKg: Double {
        completedActiveSets.reduce(0) { $0 + $1.volumeKg }
    }

    var activeSessionPRCount: Int {
        completedActiveSets.filter(\.isPR).count
    }

    var latestBodyMetric: BodyMetricLog {
        bodyMetrics.last ?? BodyMetricLog(date: Date(), weightKg: 68.4, bodyFatPercent: 17.0, sleepHours: 5.6, sorenessLevel: 4)
    }

    var weeklyVolumeKg: Double {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let pastVol = historicalSessions.filter { $0.date >= weekAgo }.reduce(0) { $0 + $1.totalVolumeKg }
        return pastVol + activeSessionVolumeKg
    }

    /// Dynamically computes recent 7-day active training frequency for authentic CoreML inference.
    var dynamicConsecutiveTrainingDays: Int {
        let cal = Calendar.current
        let weekAgo = cal.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        var uniqueDays: Set<Date> = []
        for s in historicalSessions where s.date >= weekAgo {
            uniqueDays.insert(cal.startOfDay(for: s.date))
        }
        if !completedActiveSets.isEmpty {
            uniqueDays.insert(cal.startOfDay(for: Date()))
        }
        return max(uniqueDays.count, 1)
    }

    var readinessInputs: (sleepHours: Double, sorenessLevel: Int, weeklyVolumeKg: Double, proteinRatio: Double, consecutiveDays: Int) {
        let metric = latestBodyMetric
        let proteinRatio = totalProteinToday / max(nutritionTargets.proteinG, 1)
        return (
            sleepHours: metric.sleepHours,
            sorenessLevel: metric.sorenessLevel,
            weeklyVolumeKg: weeklyVolumeKg,
            proteinRatio: proteinRatio,
            consecutiveDays: dynamicConsecutiveTrainingDays
        )
    }

    var readinessAssessment: ReadinessAssessment {
        let inp = readinessInputs
        return readinessEngine.evaluate(
            sleepHours: inp.sleepHours,
            sorenessLevel: inp.sorenessLevel,
            weeklyVolumeKg: inp.weeklyVolumeKg,
            proteinCompletionRatio: inp.proteinRatio,
            consecutiveTrainingDays: inp.consecutiveDays
        )
    }

    func best1RM(for exerciseName: String) -> Double {
        let allHistorical = historicalSessions.flatMap(\.sets)
        let matching = allHistorical.filter { $0.exerciseName == exerciseName }
        let histBest = matching.map(\.estimated1RM).max() ?? 0
        let todayBest = completedActiveSets.filter { $0.exerciseName == exerciseName }.map(\.estimated1RM).max() ?? 0
        return max(histBest, todayBest)
    }

    var trackedExerciseNames: [String] {
        let preferred = ["杠铃卧推", "杠铃深蹲", "罗马尼亚硬拉", "高位下拉", "上斜哑铃卧推", "杠铃划船"]
        let allNames = Set(historicalSessions.flatMap(\.sets).map(\.exerciseName) + completedActiveSets.map(\.exerciseName))
        var result = preferred.filter { allNames.contains($0) }
        for n in allNames.sorted() where !result.contains(n) {
            result.append(n)
        }
        return result.isEmpty ? ["杠铃卧推"] : result
    }

    func progressionPoints(for exerciseName: String) -> [(Date, Double)] {
        var points: [(Date, Double)] = []
        for session in historicalSessions.sorted(by: { $0.date < $1.date }) {
            let matching = session.sets.filter { $0.exerciseName == exerciseName }
            if let best = matching.map(\.estimated1RM).max() {
                points.append((session.date, best))
            }
        }
        if let todayBest = completedActiveSets.filter({ $0.exerciseName == exerciseName }).map(\.estimated1RM).max() {
            points.append((Date(), todayBest))
        }
        return points
    }

    func benchProgressionPoints() -> [(Date, Double)] {
        progressionPoints(for: "杠铃卧推")
    }

    /// Big-3 (SBD) total 1RM and bodyweight ratio rating for Analytics tab.
    var sbdSummary: (bench: Double, squat: Double, deadlift: Double, total: Double, bwRatio: Double, level: String) {
        let bench = max(best1RM(for: "杠铃卧推"), 76.0)
        let squat = max(best1RM(for: "杠铃深蹲"), 108.0)
        let deadlift = max(best1RM(for: "罗马尼亚硬拉"), 122.5)
        let total = bench + squat + deadlift
        let bw = max(latestBodyMetric.weightKg, 45.0)
        let ratio = total / bw
        let level: String
        switch ratio {
        case ..<2.5: level = "新手筑基期"
        case 2.5..<3.5: level = "稳定进阶期"
        case 3.5..<4.5: level = "中级力量派"
        case 4.5..<5.5: level = "高阶举铁者"
        default: level = "竞技级大神"
        }
        return (bench, squat, deadlift, total, ratio, level)
    }

    // MARK: - 19-Part Anatomical Muscle Stimulus & Recovery Engine (#2)

    func muscleRecoveryStatuses(rangeDays: Int = 7) -> [MuscleRecoveryStatus] {
        let now = Date()
        let cutoff = Calendar.current.date(byAdding: .day, value: -rangeDays, to: now) ?? now
        let allSets: [(WorkoutSetLog, Date)] = historicalSessions.flatMap { s in
            s.sets.map { ($0, s.date) }
        } + completedActiveSets.map { ($0, $0.timestamp) }

        return MuscleGroup.allCases.map { muscle in
            var fatigueAccumulator = 0.0
            var stimulusAccumulator = 0.0
            var setCount = 0
            var recentVolume = 0.0
            var minHoursAgo: Double? = nil

            for (set, date) in allSets where date >= cutoff {
                let hoursAgo = max(now.timeIntervalSince(date) / 3600.0, 0.05)

                var weightMultiplier = 0.0
                if set.primaryMuscle == muscle {
                    weightMultiplier = 1.0
                    setCount += 1
                } else if set.secondaryMuscles.contains(muscle) {
                    weightMultiplier = 0.42
                }
                guard weightMultiplier > 0 else { continue }

                stimulusAccumulator += 0.28 * weightMultiplier
                recentVolume += set.volumeKg * weightMultiplier
                minHoursAgo = min(minHoursAgo ?? hoursAgo, hoursAgo)

                if hoursAgo <= 96 {
                    let decay = max(1.0 - (hoursAgo / muscle.typicalRecoveryHours), 0.0)
                    fatigueAccumulator += (set.rpe / 10.0) * 0.22 * weightMultiplier * decay
                }
            }

            let recoveryRatio = min(max(1.0 - fatigueAccumulator, 0.18), 1.0)
            let recoveryPct = Int((recoveryRatio * 100).rounded())
            let stimulusLevel = min(max(stimulusAccumulator, 0.0), 1.0)
            let advice: String
            if recoveryRatio < 0.50 {
                advice = "\(muscle.rawValue) 刚承受重点刺激（恢复 \(recoveryPct)%），建议 48h 内避开大重量，改练下肢或拉类肌群。"
            } else if stimulusLevel >= 0.55 {
                advice = "\(muscle.rawValue) 近 \(rangeDays) 天已完成 \(setCount) 组重点刺激，恢复度 \(recoveryPct)%，状态良好。"
            } else if stimulusLevel >= 0.20 {
                advice = "\(muscle.rawValue) 近期以协同辅助发力为主，可安排 3–4 组孤立专项强化。"
            } else {
                advice = "\(muscle.rawValue) 近 \(rangeDays) 天尚未重点训练，已满血就绪，建议纳入下次分化。"
            }

            return MuscleRecoveryStatus(
                muscle: muscle,
                recoveryRatio: recoveryRatio,
                stimulusLevel: stimulusLevel,
                completedSets: setCount,
                recentVolumeKg: recentVolume,
                hoursSinceLastTrained: minHoursAgo,
                aiAdvice: advice
            )
        }
    }

    // MARK: - XunJi Weekly Set Comparison & Calendar Helpers

    func weeklyRegionSetComparisons() -> [WeeklyRegionSetComparison] {
        let now = Date()
        let cal = Calendar.current
        let week1Start = cal.date(byAdding: .day, value: -7, to: now) ?? now
        let week2Start = cal.date(byAdding: .day, value: -14, to: now) ?? now

        let allSets: [(WorkoutSetLog, Date)] = historicalSessions.flatMap { s in
            s.sets.map { ($0, s.date) }
        } + completedActiveSets.map { ($0, $0.timestamp) }

        return MajorBodyRegion.allCases.map { region in
            let thisWeek = allSets.filter { set, date in
                date >= week1Start && set.primaryMuscle.majorRegion == region && set.setTag != .warmup
            }.count
            let lastWeek = allSets.filter { set, date in
                date >= week2Start && date < week1Start && set.primaryMuscle.majorRegion == region && set.setTag != .warmup
            }.count
            return WeeklyRegionSetComparison(region: region, lastWeekSets: lastWeek, thisWeekSets: thisWeek)
        }
    }

    func sessions(onDay date: Date) -> [WorkoutSession] {
        let cal = Calendar.current
        var list = historicalSessions.filter { cal.isDate($0.date, inSameDayAs: date) }
        if cal.isDateInToday(date) && !completedActiveSets.isEmpty && list.isEmpty {
            list.append(WorkoutSession(
                title: todayPlan.title,
                shortTag: todayPlan.isRescueMode ? "拉伸" : "胸加中束",
                date: Date(),
                durationMinutes: max(completedActiveSets.count * 5, 15),
                sets: completedActiveSets,
                aiSummary: latestCoachFeedback
            ))
        }
        return list
    }

    func bodyMetric(onDay date: Date) -> BodyMetricLog? {
        let cal = Calendar.current
        return bodyMetrics.last(where: { cal.isDate($0.date, inSameDayAs: date) })
    }

    func caloriesSummary(onDay date: Date) -> Int? {
        let cal = Calendar.current
        if cal.isDateInToday(date) {
            return totalCaloriesToday
        }
        // Provide realistic historical diet logs on trained days for calendar preview
        if !sessions(onDay: date).isEmpty {
            let dayNum = cal.component(.day, from: date)
            return 1980 + (dayNum % 5) * 85
        }
        return nil
    }

    func trainedDayNumbers(inMonthContaining date: Date) -> Set<Int> {
        let cal = Calendar.current
        var days: Set<Int> = []
        for s in historicalSessions where cal.isDate(s.date, equalTo: date, toGranularity: .month) {
            days.insert(cal.component(.day, from: s.date))
        }
        if !completedActiveSets.isEmpty && cal.isDate(Date(), equalTo: date, toGranularity: .month) {
            days.insert(cal.component(.day, from: Date()))
        }
        return days
    }

    func exerciseHistory(for exerciseName: String) -> [(date: Date, bestSet: WorkoutSetLog, totalSets: Int, totalVolume: Double)] {
        var result: [(date: Date, bestSet: WorkoutSetLog, totalSets: Int, totalVolume: Double)] = []
        for session in historicalSessions.sorted(by: { $0.date > $1.date }) {
            let matching = session.sets.filter { $0.exerciseName == exerciseName }
            if let best = matching.max(by: { $0.estimated1RM < $1.estimated1RM }) {
                let vol = matching.reduce(0) { $0 + $1.volumeKg }
                result.append((session.date, best, matching.count, vol))
            }
        }
        let todayMatching = completedActiveSets.filter { $0.exerciseName == exerciseName }
        if let best = todayMatching.max(by: { $0.estimated1RM < $1.estimated1RM }) {
            let vol = todayMatching.reduce(0) { $0 + $1.volumeKg }
            result.insert((Date(), best, todayMatching.count, vol), at: 0)
        }
        return result
    }

    // MARK: - Actions: Templates, Repeat Session, Superset & Warmup

    func applyWorkoutTemplate(_ template: WorkoutTemplatePreset, openLogger: Bool = false) {
        var newSets: [WorkoutSetLog] = []
        var planItems: [DailyPlanItem] = []

        for item in template.exercises {
            let (primary, secondary) = ExerciseTemplate.inferMuscle(for: item.name)
            planItems.append(DailyPlanItem(
                exerciseName: item.name,
                targetSets: item.sets,
                targetReps: "\(item.reps)次",
                suggestedWeightKg: item.weight,
                muscle: primary
            ))
            for idx in 0..<item.sets {
                newSets.append(WorkoutSetLog(
                    exerciseName: item.name,
                    primaryMuscle: primary,
                    secondaryMuscles: secondary,
                    weightKg: idx == 0 && item.weight >= 40 ? max(item.weight - 10, 20) : item.weight,
                    reps: item.reps,
                    rpe: idx == 0 ? 7.0 : 8.5,
                    timestamp: Date(),
                    isPR: false,
                    isCompleted: false,
                    setTag: idx == 0 && item.weight >= 40 ? .warmup : .normal
                ))
            }
        }

        activeWorkoutSets = newSets
        cachedSetsBeforeRescue = nil
        lastArchivedSessionID = nil
        sessionStartTime = Date()
        todayPlan = TodayPlan(
            title: template.title,
            subtitle: "\(template.exercises.count) 个动作 · 约 \(template.estimatedMinutes) 分钟",
            isRescueMode: false,
            estimatedMinutes: template.estimatedMinutes,
            items: planItems,
            coachNote: "已载入「\(template.title)」模版，专注控制离心节奏，祝今天顺利突破！"
        )
        if openLogger {
            isActiveWorkoutPresented = true
        }
        saveToDisk()
    }

    func repeatHistoricalSession(_ session: WorkoutSession) {
        let cloned: [WorkoutSetLog] = session.sets.map { s in
            WorkoutSetLog(
                exerciseName: s.exerciseName,
                primaryMuscle: s.primaryMuscle,
                secondaryMuscles: s.secondaryMuscles,
                weightKg: s.weightKg,
                reps: s.reps,
                rpe: s.rpe,
                note: s.note,
                timestamp: Date(),
                isPR: false,
                isCompleted: false,
                setTag: s.setTag,
                supersetGroupId: s.supersetGroupId
            )
        }
        activeWorkoutSets = cloned
        cachedSetsBeforeRescue = nil
        lastArchivedSessionID = nil
        sessionStartTime = Date()
        todayPlan = TodayPlan(
            title: session.title,
            subtitle: "\(cloned.count) 组 · 复刻历史训练",
            isRescueMode: false,
            estimatedMinutes: session.durationMinutes,
            items: groupedActiveExercises.map { g in
                DailyPlanItem(
                    exerciseName: g.name,
                    targetSets: g.sets.count,
                    targetReps: "\(g.sets.first?.reps ?? 8)次",
                    suggestedWeightKg: g.sets.first?.weightKg ?? 40,
                    muscle: g.primary
                )
            },
            coachNote: "已复刻历史训练「\(session.title)」，可以在上次基础上尝试递增 2.5kg 或多推 1 次！"
        )
        isActiveWorkoutPresented = true
        saveToDisk()
    }

    func saveCurrentWorkoutAsTemplate(title: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !groupedActiveExercises.isEmpty else { return }
        let items = groupedActiveExercises.map { group in
            let workSet = group.sets.first(where: { $0.setTag != .warmup }) ?? group.sets.first
            return TemplateExerciseItem(
                name: group.name,
                sets: group.sets.count,
                weight: workSet?.weightKg ?? 40,
                reps: workSet?.reps ?? 10
            )
        }
        let template = WorkoutTemplatePreset(
            title: cleanTitle,
            tag: "自定义",
            estimatedMinutes: max(activeWorkoutSets.count * 4, 25),
            exercises: items,
            isOfficial: false,
            isCustom: true
        )
        personalTemplates.insert(template, at: 0)
        saveToDisk()
    }

    func deletePersonalTemplate(id: UUID) {
        personalTemplates.removeAll(where: { $0.id == id })
        saveToDisk()
    }

    func toggleSuperset(for exerciseName: String) {
        let alreadyMarked = activeWorkoutSets.first(where: { $0.exerciseName == exerciseName })?.supersetGroupId != nil
        let newGroup: String? = alreadyMarked ? nil : "超级组 S"
        for i in activeWorkoutSets.indices where activeWorkoutSets[i].exerciseName == exerciseName {
            activeWorkoutSets[i].supersetGroupId = newGroup
        }
        saveToDisk()
    }

    func insertAutoWarmupSets(for exerciseName: String) {
        guard let firstIdx = activeWorkoutSets.firstIndex(where: { $0.exerciseName == exerciseName }) else { return }
        let ref = activeWorkoutSets[firstIdx]
        let workingWeight = activeWorkoutSets
            .filter { $0.exerciseName == exerciseName && $0.setTag != .warmup }
            .map(\.weightKg).max() ?? ref.weightKg
        let base = max(workingWeight, 20.0)
        let ratios: [(Double, Int)] = [(0.50, 10), (0.70, 6), (0.85, 3)]
        let warmups: [WorkoutSetLog] = ratios.map { ratio, reps in
            let w = max(((base * ratio) / 2.5).rounded() * 2.5, 20.0)
            return WorkoutSetLog(
                exerciseName: exerciseName,
                primaryMuscle: ref.primaryMuscle,
                secondaryMuscles: ref.secondaryMuscles,
                weightKg: w,
                reps: reps,
                rpe: 6.5,
                timestamp: Date(),
                isPR: false,
                isCompleted: false,
                setTag: .warmup,
                supersetGroupId: ref.supersetGroupId
            )
        }
        activeWorkoutSets.insert(contentsOf: warmups, at: firstIdx)
        saveToDisk()
    }

    func removeExercise(named exerciseName: String) {
        activeWorkoutSets.removeAll(where: { $0.exerciseName == exerciseName })
        saveToDisk()
    }

    // MARK: - Actions: Structured Workout Logging

    func addCustomExercise(name: String, primary: MuscleGroup, weight: Double, reps: Int) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        for _ in 0..<3 {
            activeWorkoutSets.append(WorkoutSetLog(
                exerciseName: clean,
                primaryMuscle: primary,
                secondaryMuscles: [],
                weightKg: weight,
                reps: reps,
                rpe: 8.0,
                timestamp: Date(),
                isPR: false,
                isCompleted: false
            ))
        }
        saveToDisk()
    }

    func cycleSetTag(id: UUID) {
        guard let idx = activeWorkoutSets.firstIndex(where: { $0.id == id }) else { return }
        let all = SetTag.allCases
        if let cur = all.firstIndex(of: activeWorkoutSets[idx].setTag) {
            activeWorkoutSets[idx].setTag = all[(cur + 1) % all.count]
            saveToDisk()
        }
    }

    func addExerciseToActiveSession(_ template: ExerciseTemplate) {
        for _ in 0..<3 {
            let newSet = WorkoutSetLog(
                exerciseName: template.name,
                primaryMuscle: template.primaryMuscle,
                secondaryMuscles: template.secondaryMuscles,
                weightKg: template.suggestedWeight,
                reps: template.suggestedReps,
                rpe: 8.0,
                timestamp: Date(),
                isPR: false,
                isCompleted: false
            )
            activeWorkoutSets.append(newSet)
        }
        saveToDisk()
    }

    func addEmptySet(to exerciseName: String) {
        let existing = activeWorkoutSets.last(where: { $0.exerciseName == exerciseName })
        let (primary, secondary) = ExerciseTemplate.inferMuscle(for: exerciseName)
        let newSet = WorkoutSetLog(
            exerciseName: exerciseName,
            primaryMuscle: existing?.primaryMuscle ?? primary,
            secondaryMuscles: existing?.secondaryMuscles ?? secondary,
            weightKg: existing?.weightKg ?? 40,
            reps: existing?.reps ?? 10,
            rpe: existing?.rpe ?? 8.0,
            timestamp: Date(),
            isPR: false,
            isCompleted: false,
            supersetGroupId: existing?.supersetGroupId
        )
        if let lastIdx = activeWorkoutSets.lastIndex(where: { $0.exerciseName == exerciseName }) {
            activeWorkoutSets.insert(newSet, at: lastIdx + 1)
        } else {
            activeWorkoutSets.append(newSet)
        }
        saveToDisk()
    }

    func updateSet(id: UUID, weightKg: Double, reps: Int, rpe: Double, tag: SetTag? = nil) {
        guard let idx = activeWorkoutSets.firstIndex(where: { $0.id == id }) else { return }
        activeWorkoutSets[idx].weightKg = max(0, weightKg)
        activeWorkoutSets[idx].reps = max(1, reps)
        activeWorkoutSets[idx].rpe = min(max(rpe, 6.0), 10.0)
        if let tag { activeWorkoutSets[idx].setTag = tag }
        saveToDisk()
    }

    func deleteSet(id: UUID) {
        activeWorkoutSets.removeAll(where: { $0.id == id })
        saveToDisk()
    }

    func toggleSetCompletion(id: UUID) {
        guard let idx = activeWorkoutSets.firstIndex(where: { $0.id == id }) else { return }
        let becomingCompleted = !activeWorkoutSets[idx].isCompleted
        activeWorkoutSets[idx].isCompleted = becomingCompleted
        activeWorkoutSets[idx].timestamp = Date()

        if becomingCompleted {
            let set = activeWorkoutSets[idx]
            let prevBest = max(
                historicalSessions.flatMap(\.sets).filter { $0.exerciseName == set.exerciseName }.map(\.estimated1RM).max() ?? 0,
                completedActiveSets.filter { $0.id != set.id && $0.exerciseName == set.exerciseName }.map(\.estimated1RM).max() ?? 0
            )
            if prevBest > 0 && set.estimated1RM > prevBest + 0.2 {
                activeWorkoutSets[idx].isPR = true
                triggerPRBanner(for: activeWorkoutSets[idx])
            }
            markPlanItemProgress(exerciseName: set.exerciseName)
            startRestTimer(seconds: set.rpe >= 9.0 ? 120 : 90)
            let updatedSet = activeWorkoutSets[idx]
            Task { await streamFeedbackForSet(updatedSet, prevBest: prevBest) }
        } else {
            activeWorkoutSets[idx].isPR = false
        }
        saveToDisk()
    }

    /// Direct log (used by Voice AI helper)
    func logWorkoutSet(
        exerciseName: String,
        weightKg: Double,
        reps: Int,
        rpe: Double,
        note: String = ""
    ) {
        let (primary, secondary) = ExerciseTemplate.inferMuscle(for: exerciseName)
        let prevBest = max(
            historicalSessions.flatMap(\.sets).filter { $0.exerciseName == exerciseName }.map(\.estimated1RM).max() ?? 0,
            completedActiveSets.filter { $0.exerciseName == exerciseName }.map(\.estimated1RM).max() ?? 0
        )

        var newSet = WorkoutSetLog(
            exerciseName: exerciseName,
            primaryMuscle: primary,
            secondaryMuscles: secondary,
            weightKg: weightKg,
            reps: reps,
            rpe: rpe,
            note: note,
            timestamp: Date(),
            isPR: false,
            isCompleted: true
        )
        if prevBest > 0 && newSet.estimated1RM > prevBest + 0.2 {
            newSet.isPR = true
        }

        if let pendingIdx = activeWorkoutSets.firstIndex(where: { $0.exerciseName == exerciseName && !$0.isCompleted }) {
            activeWorkoutSets[pendingIdx] = newSet
        } else if let lastIdx = activeWorkoutSets.lastIndex(where: { $0.exerciseName == exerciseName }) {
            activeWorkoutSets.insert(newSet, at: lastIdx + 1)
        } else {
            activeWorkoutSets.insert(newSet, at: 0)
        }

        markPlanItemProgress(exerciseName: exerciseName)
        saveToDisk()
        startRestTimer(seconds: rpe >= 9.0 ? 120 : 90)

        if newSet.isPR {
            triggerPRBanner(for: newSet)
        }
        Task { await streamFeedbackForSet(newSet, prevBest: prevBest) }
    }

    private func triggerPRBanner(for set: WorkoutSetLog) {
        prBannerText = "新纪录 PR · \(set.exerciseName) 估算 1RM \(String(format: "%.1f", set.estimated1RM)) kg"
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showPRBanner = true
        }
        Task {
            try? await Task.sleep(nanoseconds: 3_800_000_000)
            withAnimation { self.showPRBanner = false }
        }
    }

    private func streamFeedbackForSet(_ set: WorkoutSetLog, prevBest: Double) async {
        isStreamingCoach = true
        latestCoachFeedback = ""

        let stream = aiService.streamSetFeedback(
            set: set,
            previousBest1RM: prevBest,
            persona: selectedPersona,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )

        do {
            for try await chunk in stream {
                latestCoachFeedback += chunk
            }
        } catch {
            latestCoachFeedback = "完成得很扎实，休息 90 秒准备下一组。"
        }
        isStreamingCoach = false
        voiceCoach.speak(latestCoachFeedback, persona: selectedPersona, enabled: voiceEncouragementEnabled)
    }

    /// Re-generates AI feedback immediately when user switches Coach Persona mid-workout.
    func refreshCoachFeedbackForCurrentPersona() {
        guard let lastDone = completedActiveSets.last else { return }
        let prevBest = historicalSessions.flatMap(\.sets)
            .filter { $0.exerciseName == lastDone.exerciseName }
            .map(\.estimated1RM).max() ?? 0
        Task { await streamFeedbackForSet(lastDone, prevBest: prevBest) }
    }

    func finishActiveWorkout() -> UIImage {
        let done = completedActiveSets
        let muscles = Array(Set(done.map(\.primaryMuscle)))
        let summary = latestCoachFeedback.isEmpty ? "今日训练圆满完成，保持渐进超负荷节奏。" : latestCoachFeedback
        let poster = WorkoutCardRenderer.renderPoster(
            userName: userName,
            date: Date(),
            totalVolumeKg: activeSessionVolumeKg,
            setCount: done.count,
            prCount: activeSessionPRCount,
            muscles: muscles,
            streakDays: streakDays,
            coachNote: summary,
            persona: selectedPersona
        )

        if !done.isEmpty {
            let shortLabel = todayPlan.isRescueMode ? "拉伸恢复" : String(todayPlan.title.prefix(4))
            if let existingId = lastArchivedSessionID,
               let idx = historicalSessions.firstIndex(where: { $0.id == existingId }) {
                historicalSessions[idx].sets = done
                historicalSessions[idx].aiSummary = summary
                historicalSessions[idx].durationMinutes = max(Int(Date().timeIntervalSince(sessionStartTime) / 60), 15)
            } else {
                let session = WorkoutSession(
                    title: todayPlan.title,
                    shortTag: shortLabel,
                    date: Date(),
                    durationMinutes: max(Int(Date().timeIntervalSince(sessionStartTime) / 60), 15),
                    sets: done,
                    aiSummary: summary
                )
                lastArchivedSessionID = session.id
                historicalSessions.append(session)
            }
            saveToDisk()
        }
        return poster
    }

    // MARK: - Actions: Voice Helper (#5)

    func handleVoiceTranscript(_ transcript: String) async -> ParsedVoiceAction {
        let parsed = await aiService.parseVoiceCommand(
            transcript: transcript,
            persona: selectedPersona,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )

        switch parsed.intent {
        case .workout:
            let name = parsed.exerciseName ?? "杠铃卧推"
            let weight = parsed.weightKg ?? 60
            let reps = parsed.reps ?? 8
            let rpe = parsed.rpe ?? 8.5
            logWorkoutSet(exerciseName: name, weightKg: weight, reps: reps, rpe: rpe, note: "语音录入")
        case .diet:
            let mealType = MealType(rawValue: parsed.mealTypeRaw ?? "") ?? .dinner
            let meal = MealLog(
                name: parsed.foodName ?? "语音记录餐食",
                mealType: mealType,
                calories: parsed.calories ?? 450,
                proteinG: parsed.proteinG ?? 30,
                carbsG: parsed.carbsG ?? 50,
                fatG: parsed.fatG ?? 14,
                aiComment: parsed.coachReply,
                imageSystemBadge: "waveform"
            )
            addMeal(meal)
            voiceCoach.speak(parsed.coachReply, persona: selectedPersona, enabled: voiceEncouragementEnabled)
        case .body:
            let weight = parsed.bodyWeightKg ?? latestBodyMetric.weightKg
            let sleep = parsed.sleepHours ?? latestBodyMetric.sleepHours
            logBodyMetric(weightKg: weight, sleepHours: sleep, soreness: 2)
            voiceCoach.speak(parsed.coachReply, persona: selectedPersona, enabled: voiceEncouragementEnabled)
        case .chat:
            latestCoachFeedback = parsed.coachReply
            voiceCoach.speak(parsed.coachReply, persona: selectedPersona, enabled: voiceEncouragementEnabled)
        }
        return parsed
    }

    // MARK: - Actions: Diet, Water & AI Food Scan

    func addWater(ml: Int = 250) {
        todayWaterMl = max(0, todayWaterMl + ml)
        saveToDisk()
    }

    func addMeal(_ meal: MealLog) {
        todayMeals.insert(meal, at: 0)
        saveToDisk()
    }

    func updateMeal(_ meal: MealLog) {
        if let idx = todayMeals.firstIndex(where: { $0.id == meal.id }) {
            todayMeals[idx] = meal
            saveToDisk()
        }
    }

    func deleteMeal(id: UUID) {
        todayMeals.removeAll(where: { $0.id == id })
        saveToDisk()
    }

    func updateNutritionTargets(calories: Int, proteinG: Double, carbsG: Double, fatG: Double, waterMl: Int? = nil) {
        nutritionTargets = NutritionTargets(
            calories: max(1000, calories),
            proteinG: max(40, proteinG),
            carbsG: max(50, carbsG),
            fatG: max(20, fatG),
            waterMl: max(800, waterMl ?? nutritionTargets.waterMl)
        )
        saveToDisk()
    }

    func analyzeFoodPhoto(_ image: UIImage) async -> MealLog {
        isAnalyzingFoodPhoto = true
        let trained = Array(Set(completedActiveSets.map(\.primaryMuscle)))
        let meal = await aiService.analyzeFoodImage(
            image,
            todayTrainedMuscles: trained,
            remainingProteinG: remainingProteinG,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        addMeal(meal)
        isAnalyzingFoodPhoto = false
        return meal
    }

    /// Simulator-safe built-in meal photo recognition (runs real Core Image + GLM-4V when asset exists).
    func analyzeSampleFoodPreset(_ preset: SampleFoodPhotoPreset) async -> MealLog {
        isAnalyzingFoodPhoto = true
        if let assetName = preset.assetImageName,
           let uiImage = UIImage(named: assetName),
           useLiveZhipuAPI && !zhipuAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let trained = Array(Set(completedActiveSets.map(\.primaryMuscle)))
            var liveMeal = await aiService.analyzeFoodImage(
                uiImage,
                todayTrainedMuscles: trained,
                remainingProteinG: remainingProteinG,
                apiKey: zhipuAPIKey,
                useLiveAPI: true
            )
            liveMeal.assetImageName = assetName
            addMeal(liveMeal)
            isAnalyzingFoodPhoto = false
            return liveMeal
        }
        try? await Task.sleep(nanoseconds: 550_000_000)
        var meal = preset.estimatedMeal
        meal.id = UUID()
        meal.timestamp = Date()
        addMeal(meal)
        isAnalyzingFoodPhoto = false
        return meal
    }

    func fetchGapFillers() async {
        isLoadingGapFillers = true
        let trained = Array(Set(completedActiveSets.map(\.primaryMuscle)))
        gapFillers = await aiService.generateGapFillers(
            remainingCalories: remainingCalories,
            remainingProteinG: remainingProteinG,
            trainedMuscles: trained,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        isLoadingGapFillers = false
    }

    // MARK: - Actions: Body, Plan, Rescue Mode & Memos

    func logBodyMetric(
        weightKg: Double,
        sleepHours: Double,
        soreness: Int,
        bodyFatPercent: Double? = nil,
        chestCm: Double? = nil,
        waistCm: Double? = nil,
        armCm: Double? = nil,
        thighCm: Double? = nil
    ) {
        let entry = BodyMetricLog(
            date: Date(),
            weightKg: weightKg,
            bodyFatPercent: bodyFatPercent ?? latestBodyMetric.bodyFatPercent,
            sleepHours: sleepHours,
            sorenessLevel: soreness,
            chestCm: chestCm ?? latestBodyMetric.chestCm,
            waistCm: waistCm ?? latestBodyMetric.waistCm,
            armCm: armCm ?? latestBodyMetric.armCm,
            thighCm: thighCm ?? latestBodyMetric.thighCm
        )
        bodyMetrics.append(entry)
        saveToDisk()
    }

    /// Switches to 12-minute anti-quit rescue mode AND synchronizes activeWorkoutSets seamlessly.
    func triggerAntiQuitRescueMode() async {
        isRefreshingPlan = true
        if cachedSetsBeforeRescue == nil {
            cachedSetsBeforeRescue = activeWorkoutSets
        }
        let rescuePlan = await aiService.generateRescuePlan(
            streakDays: streakDays,
            persona: selectedPersona,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        todayPlan = rescuePlan
        activeWorkoutSets = rescuePlan.items.flatMap { item in
            (0..<item.targetSets).map { _ in
                WorkoutSetLog(
                    exerciseName: item.exerciseName,
                    primaryMuscle: item.muscle,
                    secondaryMuscles: [],
                    weightKg: item.suggestedWeightKg,
                    reps: 10,
                    rpe: 6.5,
                    note: "反摆烂微训练",
                    timestamp: Date(),
                    isPR: false,
                    isCompleted: false,
                    setTag: .warmup
                )
            }
        }
        isRefreshingPlan = false
        saveToDisk()
    }

    func regenerateSmartPlan() async {
        isRefreshingPlan = true
        let wasRescue = todayPlan.isRescueMode
        if wasRescue, let restored = cachedSetsBeforeRescue {
            activeWorkoutSets = restored
            cachedSetsBeforeRescue = nil
            todayPlan = SampleData.makeDefaultTodayPlan()
        } else {
            let fatigued = muscleRecoveryStatuses(rangeDays: 3).filter { $0.recoveryRatio < 0.45 }.map(\.muscle)
            let newPlan = await aiService.generatePersonalizedPlan(
                readiness: readinessAssessment,
                fatiguedMuscles: fatigued,
                benchPR: best1RM(for: "杠铃卧推"),
                apiKey: zhipuAPIKey,
                useLiveAPI: useLiveZhipuAPI
            )
            todayPlan = newPlan
            activeWorkoutSets = newPlan.items.flatMap { item in
                (0..<item.targetSets).map { idx in
                    WorkoutSetLog(
                        exerciseName: item.exerciseName,
                        primaryMuscle: item.muscle,
                        secondaryMuscles: ExerciseTemplate.inferMuscle(for: item.exerciseName).1,
                        weightKg: item.suggestedWeightKg,
                        reps: Int(item.targetReps.filter(\.isNumber)) ?? 8,
                        rpe: idx == 0 ? 7.5 : 8.5,
                        timestamp: Date(),
                        isPR: false,
                        isCompleted: false
                    )
                }
            }
        }
        isRefreshingPlan = false
        saveToDisk()
    }

    func refreshBodyDiagnosis() async {
        isLoadingBodyDiagnosis = true
        let firstW = bodyMetrics.first?.weightKg ?? 70.2
        let lastW = latestBodyMetric.weightKg
        let benchBest = max(best1RM(for: "杠铃卧推"), 76)
        bodyDiagnosisText = await aiService.generateBodyDiagnosis(
            weightChangeKg: lastW - firstW,
            benchBest1RM: benchBest,
            readiness: readinessAssessment,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        isLoadingBodyDiagnosis = false
    }

    func addMemo(title: String, content: String) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let c = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty || !c.isEmpty else { return }
        memos.insert(TrainingMemo(title: t.isEmpty ? "训练备忘" : t, content: c), at: 0)
        saveToDisk()
    }

    func deleteMemo(id: UUID) {
        memos.removeAll(where: { $0.id == id })
        saveToDisk()
    }

    func toggleFasting() {
        if userProfile.fastingActive {
            userProfile.fastingActive = false
            userProfile.fastingStartTime = nil
        } else {
            userProfile.fastingActive = true
            userProfile.fastingStartTime = Date().addingTimeInterval(-3 * 3600 - 24 * 60)
        }
        saveToDisk()
    }

    // MARK: - Rest Timer

    func startRestTimer(seconds: Int) {
        restTimerTask?.cancel()
        restSecondsRemaining = seconds
        restTimerTask = Task {
            while !Task.isCancelled && self.restSecondsRemaining > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if !Task.isCancelled && self.restSecondsRemaining > 0 {
                    self.restSecondsRemaining -= 1
                }
            }
        }
    }

    func stopRestTimer() {
        restTimerTask?.cancel()
        restSecondsRemaining = 0
    }

    private func markPlanItemProgress(exerciseName: String) {
        if let idx = todayPlan.items.firstIndex(where: { $0.exerciseName == exerciseName }) {
            todayPlan.items[idx].isCompleted = true
        }
    }

    // MARK: - Persistence, Export & Reset

    private struct PersistedSnapshot: Codable {
        var userProfile: UserProfile
        var historicalSessions: [WorkoutSession]
        var activeWorkoutSets: [WorkoutSetLog]
        var personalTemplates: [WorkoutTemplatePreset]
        var memos: [TrainingMemo]
        var todayMeals: [MealLog]
        var todayWaterMl: Int
        var nutritionTargets: NutritionTargets
        var bodyMetrics: [BodyMetricLog]
        var todayPlan: TodayPlan
        var selectedPersona: CoachPersona
    }

    func exportBackupJSONString() -> String {
        let snapshot = PersistedSnapshot(
            userProfile: userProfile,
            historicalSessions: historicalSessions,
            activeWorkoutSets: activeWorkoutSets,
            personalTemplates: personalTemplates,
            memos: memos,
            todayMeals: todayMeals,
            todayWaterMl: todayWaterMl,
            nutritionTargets: nutritionTargets,
            bodyMetrics: bodyMetrics,
            todayPlan: todayPlan,
            selectedPersona: selectedPersona
        )
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(snapshot), let str = String(data: data, encoding: .utf8) {
            return str
        }
        return "{}"
    }

    func saveToDisk() {
        let snapshot = PersistedSnapshot(
            userProfile: userProfile,
            historicalSessions: historicalSessions,
            activeWorkoutSets: activeWorkoutSets,
            personalTemplates: personalTemplates,
            memos: memos,
            todayMeals: todayMeals,
            todayWaterMl: todayWaterMl,
            nutritionTargets: nutritionTargets,
            bodyMetrics: bodyMetrics,
            todayPlan: todayPlan,
            selectedPersona: selectedPersona
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: saveURL, options: .atomic)
        }
    }

    private func loadFromDisk() -> Bool {
        guard let data = try? Data(contentsOf: saveURL),
              let snapshot = try? JSONDecoder().decode(PersistedSnapshot.self, from: data) else {
            return false
        }
        self.userProfile = snapshot.userProfile
        self.historicalSessions = snapshot.historicalSessions
        self.activeWorkoutSets = snapshot.activeWorkoutSets
        self.personalTemplates = snapshot.personalTemplates
        self.memos = snapshot.memos
        self.todayMeals = snapshot.todayMeals
        self.todayWaterMl = snapshot.todayWaterMl
        self.nutritionTargets = snapshot.nutritionTargets
        self.bodyMetrics = snapshot.bodyMetrics
        self.todayPlan = snapshot.todayPlan
        self.selectedPersona = snapshot.selectedPersona
        return true
    }

    func resetToSampleData() {
        userProfile = UserProfile()
        historicalSessions = SampleData.makeHistoricalSessions()
        activeWorkoutSets = SampleData.makeInitialTodaySets()
        personalTemplates = SampleData.personalTemplates
        memos = SampleData.makeDefaultMemos()
        todayMeals = SampleData.makeTodayMeals()
        todayWaterMl = 1250
        nutritionTargets = NutritionTargets()
        bodyMetrics = SampleData.makeBodyMetrics()
        todayPlan = SampleData.makeDefaultTodayPlan()
        cachedSetsBeforeRescue = nil
        lastArchivedSessionID = nil
        gapFillers = []
        bodyDiagnosisText = ""
        latestCoachFeedback = ""
        saveToDisk()
    }
}
