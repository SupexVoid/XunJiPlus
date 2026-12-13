import Foundation
import SwiftUI
import UIKit

@MainActor
final class AppStore: ObservableObject {
    // MARK: - Tab & Navigation
    @Published var selectedTab: Int = 0
    @Published var isVoiceSheetPresented: Bool = false
    @Published var isSettingsPresented: Bool = false
    @Published var isFormCheckPresented: Bool = false

    // MARK: - Appearance (Follow System / Light / Dark)
    @Published var appearanceMode: AppearanceMode = .system {
        didSet { UserDefaults.standard.set(appearanceMode.rawValue, forKey: "xunji_appearance") }
    }

    // MARK: - Core Persisted Data
    @Published var userName: String = SampleData.userName
    @Published var streakDays: Int = SampleData.streakDays
    @Published var historicalSessions: [WorkoutSession] = []
    @Published var activeWorkoutSets: [WorkoutSetLog] = []
    @Published var todayMeals: [MealLog] = []
    @Published var nutritionTargets: NutritionTargets = NutritionTargets()
    @Published var bodyMetrics: [BodyMetricLog] = []
    @Published var todayPlan: TodayPlan = SampleData.makeDefaultTodayPlan()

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
            .appendingPathComponent("xunji_plus_store_v4.json")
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
        case "train":
            selectedTab = 1
            latestCoachFeedback = "卧推 60kg × 8 节奏稳健，休息 90 秒后可尝试 62.5kg。"
        case "diet":
            selectedTab = 2
        case "body":
            selectedTab = 3
        case "voice":
            selectedTab = 1
            Task {
                try? await Task.sleep(nanoseconds: 400_000_000)
                self.isVoiceSheetPresented = true
            }
        case "formcheck":
            selectedTab = 1
            Task {
                try? await Task.sleep(nanoseconds: 400_000_000)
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

    var groupedActiveExercises: [(name: String, primary: MuscleGroup, sets: [WorkoutSetLog])] {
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
            return (name: name, primary: primary, sets: list)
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
        bodyMetrics.last ?? BodyMetricLog(date: Date(), weightKg: 68.4, bodyFatPercent: 17.0, sleepHours: 6.5, sorenessLevel: 3)
    }

    var weeklyVolumeKg: Double {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let pastVol = historicalSessions.filter { $0.date >= weekAgo }.reduce(0) { $0 + $1.totalVolumeKg }
        return pastVol + activeSessionVolumeKg
    }

    var readinessAssessment: ReadinessAssessment {
        let metric = latestBodyMetric
        let proteinRatio = totalProteinToday / max(nutritionTargets.proteinG, 1)
        return readinessEngine.evaluate(
            sleepHours: metric.sleepHours,
            sorenessLevel: metric.sorenessLevel,
            weeklyVolumeKg: weeklyVolumeKg,
            proteinCompletionRatio: proteinRatio,
            consecutiveTrainingDays: 5
        )
    }

    func best1RM(for exerciseName: String) -> Double {
        let allHistorical = historicalSessions.flatMap(\.sets)
        let matching = allHistorical.filter { $0.exerciseName == exerciseName }
        return matching.map(\.estimated1RM).max() ?? 0
    }

    func benchProgressionPoints() -> [(Date, Double)] {
        var points: [(Date, Double)] = []
        for session in historicalSessions.sorted(by: { $0.date < $1.date }) {
            let benchSets = session.sets.filter { $0.exerciseName.contains("卧推") }
            if let best = benchSets.map(\.estimated1RM).max() {
                points.append((session.date, best))
            }
        }
        if let todayBest = completedActiveSets.filter({ $0.exerciseName.contains("卧推") }).map(\.estimated1RM).max() {
            points.append((Date(), todayBest))
        }
        return points
    }

    // MARK: - 16-Part Anatomical Muscle Stimulus & Recovery Engine (#2)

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
            let stimulusLevel = min(max(stimulusAccumulator, 0.0), 1.0)
            let advice: String
            if stimulusLevel >= 0.55 {
                advice = "\(muscle.rawValue) 近 \(rangeDays) 天已完成 \(setCount) 组重点刺激，恢复度 \(Int(recoveryRatio * 100))%。"
            } else if stimulusLevel >= 0.20 {
                advice = "\(muscle.rawValue) 近期以辅助协同发力为主，可按需安排专项动作。"
            } else {
                advice = "\(muscle.rawValue) 近 \(rangeDays) 天尚未重点训练，已满血就绪。"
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

    // MARK: - XunJi Weekly Set Comparison (Last Week vs This Week) & History Helpers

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

    // MARK: - Actions: Structured Workout Logging (XunJi Flow)

    func applyWorkoutTemplate(_ template: WorkoutTemplatePreset) {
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
        sessionStartTime = Date()
        todayPlan = TodayPlan(
            title: template.title,
            subtitle: "\(template.exercises.count) 个动作 · 约 \(template.estimatedMinutes) 分钟",
            isRescueMode: false,
            estimatedMinutes: template.estimatedMinutes,
            items: planItems,
            coachNote: "已载入「\(template.title)」经典模板，祝今天顺利突破！"
        )
        saveToDisk()
    }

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
            isCompleted: false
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
                best1RM(for: set.exerciseName),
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
            best1RM(for: exerciseName),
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

        // Fill first pending set of same exercise if available, otherwise append under exercise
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

    func finishActiveWorkout() -> UIImage {
        let done = completedActiveSets
        let muscles = Array(Set(done.map(\.primaryMuscle)))
        let summary = latestCoachFeedback.isEmpty ? "今日训练圆满完成，保持节奏。" : latestCoachFeedback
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
            let session = WorkoutSession(
                title: todayPlan.title,
                date: Date(),
                durationMinutes: max(done.count * 6, 15),
                sets: done,
                aiSummary: summary
            )
            historicalSessions.append(session)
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
            selectedTab = 1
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
            selectedTab = 2
            voiceCoach.speak(parsed.coachReply, persona: selectedPersona, enabled: voiceEncouragementEnabled)
        case .body:
            let weight = parsed.bodyWeightKg ?? latestBodyMetric.weightKg
            let sleep = parsed.sleepHours ?? latestBodyMetric.sleepHours
            logBodyMetric(weightKg: weight, sleepHours: sleep, soreness: 2)
            selectedTab = 3
            voiceCoach.speak(parsed.coachReply, persona: selectedPersona, enabled: voiceEncouragementEnabled)
        case .chat:
            latestCoachFeedback = parsed.coachReply
            voiceCoach.speak(parsed.coachReply, persona: selectedPersona, enabled: voiceEncouragementEnabled)
        }
        return parsed
    }

    // MARK: - Actions: Editable Diet & Macro Targets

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

    func updateNutritionTargets(calories: Int, proteinG: Double, carbsG: Double, fatG: Double) {
        nutritionTargets = NutritionTargets(
            calories: max(1000, calories),
            proteinG: max(40, proteinG),
            carbsG: max(50, carbsG),
            fatG: max(20, fatG)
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

    // MARK: - Actions: Body, Plan & Rescue Mode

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

    func triggerAntiQuitRescueMode() async {
        isRefreshingPlan = true
        todayPlan = await aiService.generateRescuePlan(
            streakDays: streakDays,
            persona: selectedPersona,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        isRefreshingPlan = false
        saveToDisk()
    }

    func regenerateSmartPlan() async {
        isRefreshingPlan = true
        let fatigued = muscleRecoveryStatuses(rangeDays: 3).filter { $0.recoveryRatio < 0.45 }.map(\.muscle)
        todayPlan = await aiService.generatePersonalizedPlan(
            readiness: readinessAssessment,
            fatiguedMuscles: fatigued,
            benchPR: best1RM(for: "杠铃卧推"),
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        isRefreshingPlan = false
        saveToDisk()
    }

    func refreshBodyDiagnosis() async {
        isLoadingBodyDiagnosis = true
        let firstW = bodyMetrics.first?.weightKg ?? 70.2
        let lastW = latestBodyMetric.weightKg
        let benchBest = max(best1RM(for: "杠铃卧推"), completedActiveSets.filter { $0.exerciseName.contains("卧推") }.map(\.estimated1RM).max() ?? 76)
        bodyDiagnosisText = await aiService.generateBodyDiagnosis(
            weightChangeKg: lastW - firstW,
            benchBest1RM: benchBest,
            readiness: readinessAssessment,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        isLoadingBodyDiagnosis = false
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

    // MARK: - Persistence & Reset

    private struct PersistedSnapshot: Codable {
        var historicalSessions: [WorkoutSession]
        var activeWorkoutSets: [WorkoutSetLog]
        var todayMeals: [MealLog]
        var nutritionTargets: NutritionTargets
        var bodyMetrics: [BodyMetricLog]
        var todayPlan: TodayPlan
        var selectedPersona: CoachPersona
    }

    func saveToDisk() {
        let snapshot = PersistedSnapshot(
            historicalSessions: historicalSessions,
            activeWorkoutSets: activeWorkoutSets,
            todayMeals: todayMeals,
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
        self.historicalSessions = snapshot.historicalSessions
        self.activeWorkoutSets = snapshot.activeWorkoutSets
        self.todayMeals = snapshot.todayMeals
        self.nutritionTargets = snapshot.nutritionTargets
        self.bodyMetrics = snapshot.bodyMetrics
        self.todayPlan = snapshot.todayPlan
        self.selectedPersona = snapshot.selectedPersona
        return true
    }

    func resetToSampleData() {
        historicalSessions = SampleData.makeHistoricalSessions()
        activeWorkoutSets = SampleData.makeInitialTodaySets()
        todayMeals = SampleData.makeTodayMeals()
        nutritionTargets = NutritionTargets()
        bodyMetrics = SampleData.makeBodyMetrics()
        todayPlan = SampleData.makeDefaultTodayPlan()
        gapFillers = []
        bodyDiagnosisText = ""
        latestCoachFeedback = ""
        saveToDisk()
    }
}
