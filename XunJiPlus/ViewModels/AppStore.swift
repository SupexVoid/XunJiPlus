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
    @Published var selectedPersona: CoachPersona = .hypeBro
    @Published var voiceEncouragementEnabled: Bool = true
    @Published var useLiveZhipuAPI: Bool = false {
        didSet { UserDefaults.standard.set(useLiveZhipuAPI, forKey: "xunji_use_live_api") }
    }
    @Published var zhipuAPIKey: String = "" {
        didSet { UserDefaults.standard.set(zhipuAPIKey, forKey: "xunji_zhipu_key") }
    }

    @Published var latestCoachFeedback: String = "欢迎回来，小李！前两组卧推热身很稳，下一组冲 62.5kg 直接拿下新 PR，按住下方语音胶囊就能免手记组！"
    @Published var isStreamingCoach: Bool = false
    @Published var showPRBanner: Bool = false
    @Published var prBannerText: String = ""

    // MARK: - Rest Timer
    @Published var restSecondsRemaining: Int = 0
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
            .appendingPathComponent("xunji_plus_store_v1.json")
    }

    init() {
        self.zhipuAPIKey = UserDefaults.standard.string(forKey: "xunji_zhipu_key") ?? ""
        self.useLiveZhipuAPI = UserDefaults.standard.bool(forKey: "xunji_use_live_api")
        if !loadFromDisk() {
            resetToSampleData()
        }
        applyLaunchDemoScreenIfNeeded()
    }

    private func applyLaunchDemoScreenIfNeeded() {
        let args = CommandLine.arguments
        guard let idx = args.firstIndex(of: "-demoScreen"), idx + 1 < args.count else { return }
        let screen = args[idx + 1].lowercased()
        switch screen {
        case "today":
            selectedTab = 0
        case "train":
            selectedTab = 1
        case "diet":
            selectedTab = 2
            Task { await fetchGapFillers() }
        case "body":
            selectedTab = 3
            Task { await refreshBodyDiagnosis() }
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
        activeWorkoutSets.reduce(0) { $0 + $1.volumeKg }
    }

    var activeSessionPRCount: Int {
        activeWorkoutSets.filter(\.isPR).count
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
        if let todayBest = activeWorkoutSets.filter({ $0.exerciseName.contains("卧推") }).map(\.estimated1RM).max() {
            points.append((Date(), todayBest))
        }
        return points
    }

    // MARK: - Muscle Fatigue Heatmap Engine (#2)

    func muscleRecoveryStatuses() -> [MuscleRecoveryStatus] {
        let now = Date()
        let allSets: [(WorkoutSetLog, Date)] = historicalSessions.flatMap { s in
            s.sets.map { ($0, s.date) }
        } + activeWorkoutSets.map { ($0, $0.timestamp) }

        return MuscleGroup.allCases.map { muscle in
            var fatigueAccumulator = 0.0
            var recentVolume = 0.0
            var minHoursAgo: Double? = nil

            for (set, date) in allSets {
                let hoursAgo = max(now.timeIntervalSince(date) / 3600.0, 0.05)
                guard hoursAgo <= 96 else { continue }

                var weightMultiplier = 0.0
                if set.primaryMuscle == muscle {
                    weightMultiplier = 1.0
                } else if set.secondaryMuscles.contains(muscle) {
                    weightMultiplier = 0.45
                }
                guard weightMultiplier > 0 else { continue }

                let decay = max(1.0 - (hoursAgo / muscle.typicalRecoveryHours), 0.0)
                let setStress = (set.rpe / 10.0) * 0.22 * weightMultiplier * decay
                fatigueAccumulator += setStress
                recentVolume += set.volumeKg * weightMultiplier
                minHoursAgo = min(minHoursAgo ?? hoursAgo, hoursAgo)
            }

            let recoveryRatio = min(max(1.0 - fatigueAccumulator, 0.16), 1.0)
            let advice: String
            if recoveryRatio < 0.45 {
                advice = "\(muscle.rawValue) 刚承受高容量刺激，恢复度仅 \(Int(recoveryRatio * 100))%。建议今天避开大重量，补充优质蛋白并做 5 分钟筋膜放松。"
            } else if recoveryRatio < 0.75 {
                advice = "\(muscle.rawValue) 处于超量恢复中（\(Int(recoveryRatio * 100))%），可作为辅助肌群轻量激活，明天将满血。"
            } else {
                advice = "\(muscle.rawValue) 已满血就绪（\(Int(recoveryRatio * 100))%），非常适合安排为主攻部位冲击新重量！"
            }

            return MuscleRecoveryStatus(
                muscle: muscle,
                recoveryRatio: recoveryRatio,
                recentVolumeKg: recentVolume,
                hoursSinceLastTrained: minHoursAgo,
                aiAdvice: advice
            )
        }
    }

    // MARK: - Actions: Logging Workout + Streaming AI Encouragement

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
            activeWorkoutSets.filter { $0.exerciseName == exerciseName }.map(\.estimated1RM).max() ?? 0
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
            isPR: false
        )
        if prevBest > 0 && newSet.estimated1RM > prevBest + 0.2 {
            newSet.isPR = true
        }

        activeWorkoutSets.insert(newSet, at: 0)
        markPlanItemProgress(exerciseName: exerciseName)
        saveToDisk()

        // Start smart rest timer
        startRestTimer(seconds: rpe >= 9.0 ? 120 : (rpe >= 8.0 ? 90 : 60))

        if newSet.isPR {
            prBannerText = "🎉 新纪录 PR！\(exerciseName) 估算 1RM 达到 \(String(format: "%.1f", newSet.estimated1RM)) kg"
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                showPRBanner = true
            }
            Task {
                try? await Task.sleep(nanoseconds: 4_200_000_000)
                withAnimation { self.showPRBanner = false }
            }
        }

        // Stream AI Coach feedback asynchronously
        Task {
            await streamFeedbackForSet(newSet, prevBest: prevBest)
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
            latestCoachFeedback = "这组完成得非常扎实！休息 90 秒调整呼吸，准备拿下下一组！"
        }
        isStreamingCoach = false
        voiceCoach.speak(latestCoachFeedback, persona: selectedPersona, enabled: voiceEncouragementEnabled)
    }

    func finishActiveWorkout() -> UIImage {
        let muscles = Array(Set(activeWorkoutSets.map(\.primaryMuscle)))
        let poster = WorkoutCardRenderer.renderPoster(
            userName: userName,
            date: Date(),
            totalVolumeKg: activeSessionVolumeKg,
            setCount: activeWorkoutSets.count,
            prCount: activeSessionPRCount,
            muscles: muscles,
            streakDays: streakDays,
            coachNote: latestCoachFeedback,
            persona: selectedPersona
        )

        if !activeWorkoutSets.isEmpty {
            let session = WorkoutSession(
                title: todayPlan.title,
                date: Date(),
                durationMinutes: max(activeWorkoutSets.count * 6, 15),
                sets: activeWorkoutSets.reversed(),
                aiSummary: latestCoachFeedback
            )
            historicalSessions.append(session)
            saveToDisk()
        }
        return poster
    }

    // MARK: - Actions: Global Voice Command Execution (#5)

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
            logWorkoutSet(exerciseName: name, weightKg: weight, reps: reps, rpe: rpe, note: "语音免手录入")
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
                imageSystemBadge: "waveform.circle.fill"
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

    // MARK: - Actions: Diet & Gap Filler

    func addMeal(_ meal: MealLog) {
        todayMeals.insert(meal, at: 0)
        saveToDisk()
    }

    func analyzeFoodPhoto(_ image: UIImage) async {
        isAnalyzingFoodPhoto = true
        let trained = Array(Set(activeWorkoutSets.map(\.primaryMuscle)))
        let meal = await aiService.analyzeFoodImage(
            image,
            todayTrainedMuscles: trained,
            remainingProteinG: remainingProteinG,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        addMeal(meal)
        isAnalyzingFoodPhoto = false
        voiceCoach.speak(meal.aiComment, persona: selectedPersona, enabled: voiceEncouragementEnabled)
    }

    func fetchGapFillers() async {
        isLoadingGapFillers = true
        let trained = Array(Set(activeWorkoutSets.map(\.primaryMuscle)))
        gapFillers = await aiService.generateGapFillers(
            remainingCalories: remainingCalories,
            remainingProteinG: remainingProteinG,
            trainedMuscles: trained,
            apiKey: zhipuAPIKey,
            useLiveAPI: useLiveZhipuAPI
        )
        isLoadingGapFillers = false
    }

    // MARK: - Actions: Body, Plan & Rescue Mode (#3, #4)

    func logBodyMetric(weightKg: Double, sleepHours: Double, soreness: Int) {
        let entry = BodyMetricLog(
            date: Date(),
            weightKg: weightKg,
            bodyFatPercent: latestBodyMetric.bodyFatPercent,
            sleepHours: sleepHours,
            sorenessLevel: soreness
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
        voiceCoach.speak(todayPlan.coachNote, persona: selectedPersona, enabled: voiceEncouragementEnabled)
    }

    func regenerateSmartPlan() async {
        isRefreshingPlan = true
        let fatigued = muscleRecoveryStatuses().filter { $0.recoveryRatio < 0.45 }.map(\.muscle)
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
        let benchBest = max(best1RM(for: "杠铃卧推"), activeWorkoutSets.filter { $0.exerciseName.contains("卧推") }.map(\.estimated1RM).max() ?? 76)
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
        var bodyMetrics: [BodyMetricLog]
        var todayPlan: TodayPlan
        var selectedPersona: CoachPersona
    }

    func saveToDisk() {
        let snapshot = PersistedSnapshot(
            historicalSessions: historicalSessions,
            activeWorkoutSets: activeWorkoutSets,
            todayMeals: todayMeals,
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
        self.bodyMetrics = snapshot.bodyMetrics
        self.todayPlan = snapshot.todayPlan
        self.selectedPersona = snapshot.selectedPersona
        return true
    }

    func resetToSampleData() {
        historicalSessions = SampleData.makeHistoricalSessions()
        activeWorkoutSets = SampleData.makeInitialTodaySets()
        todayMeals = SampleData.makeTodayMeals()
        bodyMetrics = SampleData.makeBodyMetrics()
        todayPlan = SampleData.makeDefaultTodayPlan()
        gapFillers = []
        bodyDiagnosisText = ""
        latestCoachFeedback = "欢迎回来，小李！前两组卧推热身很稳，下一组冲 62.5kg 直接拿下新 PR，按住下方语音胶囊就能免手记组！"
        saveToDisk()
    }
}
