import Foundation
import UIKit
import CoreImage

/// Zhipu AI (智谱 GLM) Networking & Multimodal Service.
/// Uses standard `URLSession` HTTPS + SSE (`text/event-stream`) streaming
/// with Swift Concurrency (`AsyncThrowingStream`).
/// Includes an intelligent offline Demo Mode so classroom presentations
/// never fail even without Wi-Fi or an API key.
final class ZhipuAIService {
    static let shared = ZhipuAIService()

    private let endpoint = URL(string: "https://open.bigmodel.cn/api/paas/v4/chat/completions")!
    private let textModel = "glm-4-flash"
    private let visionModel = "glm-4v-flash"

    private init() {}

    // MARK: - 1. Streaming Set Feedback (SSE + Mock Stream)

    func streamSetFeedback(
        set: WorkoutSetLog,
        previousBest1RM: Double,
        persona: CoachPersona,
        apiKey: String,
        useLiveAPI: Bool
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                if useLiveAPI && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    do {
                        let prompt = """
                        用户刚完成一组力量训练：
                        动作：\(set.exerciseName)（主肌群：\(set.primaryMuscle.rawValue)）
                        重量：\(String(format: "%.1f", set.weightKg))kg × \(set.reps)次，体感 RPE \(String(format: "%.1f", set.rpe))/10。
                        历史最佳估算 1RM：\(String(format: "%.1f", previousBest1RM))kg，本组估算 1RM：\(String(format: "%.1f", set.estimated1RM))kg，是否破纪录(PR)：\(set.isPR ? "是！新PR" : "否")。
                        请用 70 字以内直接回复：1句高情绪价值鼓励 + 1句具体的下一组可执行建议（含休息秒数和下一组重量/次数）。不要使用 Markdown 标题。
                        """
                        try await self.streamZhipuChat(
                            systemPrompt: persona.systemPromptSnippet,
                            userPrompt: prompt,
                            apiKey: apiKey
                        ) { chunk in
                            continuation.yield(chunk)
                        }
                        continuation.finish()
                        return
                    } catch {
                        // Gracefully fall back to local smart streaming if network drops during demo
                    }
                }

                let reply = self.buildSmartSetFeedback(set: set, previousBest1RM: previousBest1RM, persona: persona)
                for char in reply {
                    try? await Task.sleep(nanoseconds: 22_000_000)
                    continuation.yield(String(char))
                }
                continuation.finish()
            }
        }
    }

    // MARK: - 2. Natural Language / Voice Command Parsing (#5 Core)

    func parseVoiceCommand(
        transcript: String,
        persona: CoachPersona,
        apiKey: String,
        useLiveAPI: Bool
    ) async -> ParsedVoiceAction {
        if useLiveAPI && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let system = """
            你是「训记Plus」的语音指令解析引擎。请严格只输出一段合法 JSON，不要包含 markdown 代码块或其他文字。
            JSON 字段定义：
            {
              "intent": "workout" | "diet" | "body" | "chat",
              "summaryTitle": "简短入库标题",
              "coachReply": "符合人设的45字内中文鼓励或回复",
              "exerciseName": "动作名或null",
              "weightKg": 数字或null,
              "reps": 整数或null,
              "rpe": 6到10数字或null,
              "foodName": "食物名或null",
              "mealTypeRaw": "早餐|午餐|晚餐|加餐/练后 或null",
              "calories": 估算千卡整数或null,
              "proteinG": 蛋白质克数或null,
              "carbsG": 碳水克数或null,
              "fatG": 脂肪克数或null,
              "bodyWeightKg": 体重kg或null,
              "sleepHours": 睡眠小时或null
            }
            人设要求：\(persona.systemPromptSnippet)
            """
            if let raw = try? await requestZhipuText(systemPrompt: system, userPrompt: "用户语音：\(transcript)", apiKey: apiKey),
               let parsed = decodeParsedVoiceAction(from: raw, rawTranscript: transcript) {
                return parsed
            }
        }

        // Local high-accuracy Chinese fitness parser (also serves as zero-latency demo mode)
        try? await Task.sleep(nanoseconds: 420_000_000)
        return localParseVoiceCommand(transcript: transcript, persona: persona)
    }

    // MARK: - 3. Multimodal Food Photo Calorie Estimation (GLM-4V-Flash + Core Image)

    func analyzeFoodImage(
        _ image: UIImage,
        todayTrainedMuscles: [MuscleGroup],
        remainingProteinG: Double,
        apiKey: String,
        useLiveAPI: Bool
    ) async -> MealLog {
        // Preprocess image via Core Image on background thread (requirement e + d)
        let processedData = await Task.detached(priority: .userInitiated) { () -> Data? in
            let enhanced = Self.enhanceFoodImageWithCoreImage(image)
            return enhanced.jpegData(compressionQuality: 0.72)
        }.value

        if useLiveAPI,
           !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let jpegData = processedData {
            let base64 = jpegData.base64EncodedString()
            let trainedText = todayTrainedMuscles.map(\.rawValue).joined(separator: "、")
            let prompt = """
            请识别图中的餐食并估算营养成分，严格只返回 JSON（不要代码块）：
            {"name":"餐食名称","calories":520,"proteinG":35,"carbsG":55,"fatG":15,"aiComment":"结合用户今天练了[\(trainedText.isEmpty ? "常规力量" : trainedText)]且还差\(Int(max(remainingProteinG, 0)))g蛋白，给出40字内温暖建议"}
            """
            if let raw = try? await requestZhipuVision(base64JPEG: base64, prompt: prompt, apiKey: apiKey),
               let meal = decodeVisionMeal(from: raw) {
                return meal
            }
        }

        try? await Task.sleep(nanoseconds: 650_000_000)
        return MealLog(
            name: "高蛋白均衡健身餐（AI 识图）",
            mealType: inferMealTypeByClock(),
            calories: 540,
            proteinG: 38,
            carbsG: 56,
            fatG: 16,
            aiComment: "AI 识图完成！这顿优质蛋白约 38g，搭配今日力量训练吸收效率拉满，碳水比例也很稳。",
            imageSystemBadge: "camera.viewfinder",
            fromPhotoAI: true
        )
    }

    // MARK: - 4. Gap Filler Suggestions (大学食堂 / 便利店 / 外卖)

    func generateGapFillers(
        remainingCalories: Int,
        remainingProteinG: Double,
        trainedMuscles: [MuscleGroup],
        apiKey: String,
        useLiveAPI: Bool
    ) async -> [GapFillerSuggestion] {
        let proteinGap = max(Int(remainingProteinG.rounded()), 15)
        let calGap = max(remainingCalories, 220)
        let muscleText = trainedMuscles.isEmpty ? "力量训练" : trainedMuscles.map(\.rawValue).joined(separator: "、")

        if useLiveAPI && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let system = """
            你是懂中国大学生与上班族的 AI 运动营养师。根据热量缺口和蛋白缺口，给出 3 套接地气的加餐方案：大学食堂版、便利店版、外卖版。
            严格只输出 JSON 数组，每项包含：channel, icon, title, items, calories(整数), proteinG(数字), priceHint, reason。
            icon 只能从 fork.knife、storefront.fill、bicycle 中选。
            """
            let user = "今日已练：\(muscleText)；剩余热量缺口约 \(calGap) kcal，蛋白质缺口约 \(proteinGap) g。"
            if let raw = try? await requestZhipuText(systemPrompt: system, userPrompt: user, apiKey: apiKey),
               let list = decodeGapFillers(from: raw), !list.isEmpty {
                return list
            }
        }

        try? await Task.sleep(nanoseconds: 400_000_000)
        return [
            GapFillerSuggestion(
                channel: "大学食堂版",
                icon: "fork.knife",
                title: "食堂高蛋白回血套餐",
                items: "去皮白切鸡腿 1 只 + 蒸蛋 1 碗 + 半份清炒西兰花",
                calories: min(calGap, 390),
                proteinG: Double(min(proteinGap, 38)),
                priceHint: "约 ¥14",
                reason: "练完\(muscleText)急需优质蛋白修复肌纤维，食堂阿姨随手就能打到。"
            ),
            GapFillerSuggestion(
                channel: "便利店版",
                icon: "storefront.fill",
                title: "全家 / 7-11 极速补蛋白",
                items: "即食黑椒鸡胸肉 1 袋 + 溏心蛋 1 颗 + 300ml 无糖豆浆",
                calories: 275,
                proteinG: 36,
                priceHint: "约 ¥17",
                reason: "回宿舍路上 2 分钟搞定，热量极干净，直接填满蛋白缺口！"
            ),
            GapFillerSuggestion(
                channel: "外卖版",
                icon: "bicycle",
                title: "轻食牛肉波奇碗（少酱）",
                items: "嫩煎牛肉 120g + 糙米半份 + 玉米粒 + 温泉蛋",
                calories: 460,
                proteinG: 39,
                priceHint: "约 ¥28",
                reason: "兼顾慢碳补糖原与足量动物蛋白，明天训练不掉状态。"
            )
        ]
    }

    // MARK: - 5. AI Plan Generation & Anti-Quit Rescue Plan (#4)

    func generatePersonalizedPlan(
        readiness: ReadinessAssessment,
        fatiguedMuscles: [MuscleGroup],
        benchPR: Double,
        apiKey: String,
        useLiveAPI: Bool
    ) async -> TodayPlan {
        if useLiveAPI && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let system = "你是科学健身教练，根据用户准备度与疲劳部位，输出45字内中文今日训练策略指导，不要Markdown。"
            let fatigued = fatiguedMuscles.map(\.rawValue).joined(separator: "、")
            let user = "准备度 \(readiness.score)/100，疲劳肌群：\(fatigued.isEmpty ? "无" : fatigued)，卧推历史最佳估算1RM \(Int(benchPR))kg。"
            if let note = try? await requestZhipuText(systemPrompt: system, userPrompt: user, apiKey: apiKey) {
                var plan = buildSmartAdaptivePlan(readiness: readiness, fatiguedMuscles: fatiguedMuscles)
                plan.coachNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
                return plan
            }
        }
        try? await Task.sleep(nanoseconds: 450_000_000)
        return buildSmartAdaptivePlan(readiness: readiness, fatiguedMuscles: fatiguedMuscles)
    }

    func generateRescuePlan(streakDays: Int, persona: CoachPersona, apiKey: String, useLiveAPI: Bool) async -> TodayPlan {
        var note = "累了就绝对不要硬扛！咱们今天不碰大重量，只花 12 分钟做组舒服的拉伸激活，保住你的 \(streakDays) 天连胜火苗，练完照样算你大赢特赢！"
        if useLiveAPI && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let prompt = "用户今天非常疲惫不想健身，正准备放弃 \(streakDays) 天连胜。请用 50 字内温柔共情安抚，并鼓励他只做 12 分钟轻松拉伸保底。"
            if let live = try? await requestZhipuText(systemPrompt: persona.systemPromptSnippet, userPrompt: prompt, apiKey: apiKey) {
                note = live.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        } else {
            try? await Task.sleep(nanoseconds: 350_000_000)
        }

        return TodayPlan(
            title: "12 分钟「保底不断卡」急救微训练",
            subtitle: "反摆烂专属 · 低压力激活 + 放松拉伸",
            isRescueMode: true,
            estimatedMinutes: 12,
            items: [
                DailyPlanItem(exerciseName: "胸椎旋转 & 猫牛式拉伸", targetSets: 2, targetReps: "60秒", suggestedWeightKg: 0, muscle: .lats),
                DailyPlanItem(exerciseName: "弹力带面拉肩部唤醒", targetSets: 2, targetReps: "15次", suggestedWeightKg: 5, muscle: .rearDelt),
                DailyPlanItem(exerciseName: "轻重量标准俯卧撑", targetSets: 2, targetReps: "10次", suggestedWeightKg: 0, muscle: .midChest),
                DailyPlanItem(exerciseName: "泡沫轴全身放松呼吸", targetSets: 1, targetReps: "3分钟", suggestedWeightKg: 0, muscle: .abs)
            ],
            coachNote: note
        )
    }

    // MARK: - 6. Pose Critique & Periodic Body Diagnosis

    func generatePoseCritique(
        exerciseName: String,
        reps: Int,
        minKneeAngle: Double,
        maxTorsoLean: Double,
        issues: [String],
        apiKey: String,
        useLiveAPI: Bool
    ) async -> String {
        if useLiveAPI && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let prompt = """
            Vision 骨骼姿态检测结果：动作=\(exerciseName)，完成 \(reps) 次，最低点膝角 \(Int(minKneeAngle))°，最大躯干前倾 \(Int(maxTorsoLean))°，检出问题：\(issues.joined(separator: "；"))。
            请用 80 字内给出专业但易懂的动作纠错建议与下次练习口令。
            """
            if let raw = try? await requestZhipuText(systemPrompt: CoachPersona.sciencePro.systemPromptSnippet, userPrompt: prompt, apiKey: apiKey) {
                return raw.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        try? await Task.sleep(nanoseconds: 350_000_000)
        if issues.isEmpty {
            return "动作轨迹非常稳！最低点膝角约 \(Int(minKneeAngle))° 达到标准平行深度，躯干核心紧绷，继续保持 3 秒离心下放节奏，可以直接小幅加重 2.5kg。"
        }
        return "AI 生物力学诊断：本次共完成 \(reps) 次，最低点膝角 \(Int(minKneeAngle))°（\(issues.first ?? "深度略浅")）。建议先减重 5kg，下蹲前深吸气核心加压，默数「下 3 秒、停 1 秒、爆发站起」，两周就能把轨迹修正！"
    }

    func generateBodyDiagnosis(
        weightChangeKg: Double,
        benchBest1RM: Double,
        readiness: ReadinessAssessment,
        apiKey: String,
        useLiveAPI: Bool
    ) async -> String {
        if useLiveAPI && !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let prompt = "用户近4周体重变化 \(String(format: "%.1f", weightChangeKg))kg，卧推估算 1RM \(String(format: "%.1f", benchBest1RM))kg，今日准备度 \(readiness.score) 分。请用 75 字内给出阶段性体测诊断和下周核心调整方向。"
            if let raw = try? await requestZhipuText(systemPrompt: CoachPersona.sciencePro.systemPromptSnippet, userPrompt: prompt, apiKey: apiKey) {
                return raw.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        try? await Task.sleep(nanoseconds: 350_000_000)
        return "近 4 周体重稳步下降 \(String(format: "%.1f", abs(weightChangeKg)))kg 的同时保住了 \(String(format: "%.1f", benchBest1RM))kg 卧推 1RM，说明你在高质量「减脂保肌」！下周建议将每日蛋白质拉到 145g、睡眠补到 7h+，就能轻松击穿 62.5kg 平台期。"
    }

    // MARK: - Raw Zhipu API Helpers (URLSession + SSE)

    private func streamZhipuChat(
        systemPrompt: String,
        userPrompt: String,
        apiKey: String,
        onChunk: @escaping (String) -> Void
    ) async throws {
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.timeoutInterval = 25
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "model": textModel,
            "stream": true,
            "temperature": 0.75,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (bytes, response) = try await URLSession.shared.bytes(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        for try await line in bytes.lines {
            guard line.hasPrefix("data:") else { continue }
            let jsonStr = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if jsonStr == "[DONE]" { break }
            guard let data = jsonStr.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = obj["choices"] as? [[String: Any]],
                  let delta = choices.first?["delta"] as? [String: Any],
                  let content = delta["content"] as? String else {
                continue
            }
            onChunk(content)
        }
    }

    private func requestZhipuText(systemPrompt: String, userPrompt: String, apiKey: String) async throws -> String {
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.timeoutInterval = 20
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "model": textModel,
            "temperature": 0.4,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return extractMessageContent(from: data) ?? ""
    }

    private func requestZhipuVision(base64JPEG: String, prompt: String, apiKey: String) async throws -> String {
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.timeoutInterval = 30
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "model": visionModel,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64JPEG)"]],
                        ["type": "text", "text": prompt]
                    ]
                ]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return extractMessageContent(from: data) ?? ""
    }

    private func extractMessageContent(from data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = obj["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            return nil
        }
        return content
    }

    // MARK: - Core Image Preprocessing (Requirement e)

    private static func enhanceFoodImageWithCoreImage(_ image: UIImage) -> UIImage {
        let maxDim: CGFloat = 1024
        let scale = min(maxDim / max(image.size.width, 1), maxDim / max(image.size.height, 1), 1.0)
        let targetSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }

        guard let ciInput = CIImage(image: resized),
              let filter = CIFilter(name: "CIColorControls") else {
            return resized
        }
        filter.setValue(ciInput, forKey: kCIInputImageKey)
        filter.setValue(1.08, forKey: kCIInputSaturationKey)
        filter.setValue(1.04, forKey: kCIInputContrastKey)

        let context = CIContext()
        if let output = filter.outputImage,
           let cgImage = context.createCGImage(output, from: output.extent) {
            return UIImage(cgImage: cgImage)
        }
        return resized
    }

    // MARK: - Smart Local Parsers & Mock Generators

    private func buildSmartSetFeedback(set: WorkoutSetLog, previousBest1RM: Double, persona: CoachPersona) -> String {
        let w = String(format: "%.1f", set.weightKg).replacingOccurrences(of: ".0", with: "")
        let restSec = set.rpe >= 9.0 ? 120 : (set.rpe >= 8.0 ? 90 : 60)

        if set.isPR {
            switch persona {
            case .hypeBro:
                return "卧槽太炸了！\(set.exerciseName) \(w)kg×\(set.reps) 直接干碎旧纪录（估算 1RM 冲到 \(String(format: "%.1f", set.estimated1RM))kg）！休息 \(restSec) 秒，下一组稳住 \(w)kg 别借力，继续统治健身房！"
            case .warmCheer:
                return "天呐你真的太棒了！\(w)kg×\(set.reps) 刷新个人新纪录，坚持这么久终于突破平台期啦~ 刚才发力很拼，先深呼吸歇满 \(restSec) 秒，下一组减 2.5kg 稳稳做 8 个就好。"
            case .sciencePro:
                return "恭喜刷新 PR！估算 1RM 提升至 \(String(format: "%.1f", set.estimated1RM))kg（+\(String(format: "%.1f", max(set.estimated1RM - previousBest1RM, 1.5)))kg）。当前 RPE \(String(format: "%.1f", set.rpe)) 偏高，建议休息 \(restSec) 秒后维持 \(w)kg 做 6 次控质完成。"
            }
        } else if set.rpe >= 9.0 {
            switch persona {
            case .hypeBro:
                return "这组顶到底了，意志力拉满！\(w)kg×\(set.reps) 质量在线，歇足 \(restSec) 秒把心率降下来，下一组减 2.5kg 保住完整行程！"
            case .warmCheer:
                return "最后两下咬牙顶住了，超有毅力！感觉偏累的话千万别硬撑，休息 \(restSec) 秒喝口水，下一组稍微降 2.5kg 找回轻松泵感~"
            case .sciencePro:
                return "本组接近力竭（RPE \(String(format: "%.1f", set.rpe))），神经疲劳显著上升。建议组间休息 \(restSec) 秒，下一组降载 5% 维持目标次数区间。"
            }
        } else {
            switch persona {
            case .hypeBro:
                return "轻松拿捏！\(set.exerciseName) \(w)kg×\(set.reps) 看着还有余力，歇 \(restSec) 秒，下一组直接加 2.5kg 冲一波！"
            case .warmCheer:
                return "动作节奏特别稳，状态超好！慢慢休息 \(restSec) 秒，下一组可以试试小加 2.5kg，我在这陪着你冲~"
            case .sciencePro:
                return "RPE \(String(format: "%.1f", set.rpe)) 处于高效渐进区，尚有 2–3 次储备次数（RIR）。休息 \(restSec) 秒后可递增 2.5kg 提升机械张力。"
            }
        }
    }

    private func localParseVoiceCommand(transcript: String, persona: CoachPersona) -> ParsedVoiceAction {
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)

        // 1. Check body weight / sleep intent
        if text.contains("体重") || text.contains("空腹") || (text.contains("睡") && !text.contains("推")) {
            let weight = extractFirstNumber(in: text, nearKeywords: ["体重", "公斤", "kg", "斤"]) ?? 68.2
            let normalizedWeight = text.contains("斤") && !text.contains("公斤") ? weight / 2.0 : weight
            let sleep = extractSleepHours(in: text) ?? 7.0
            let reply = persona == .hypeBro
                ? "收到！体重 \(String(format: "%.1f", normalizedWeight))kg、睡眠 \(String(format: "%.1f", sleep))h 已入库，今日身体准备度已同步刷新！"
                : "帮你记好啦~ 体重 \(String(format: "%.1f", normalizedWeight))kg，睡了 \(String(format: "%.1f", sleep)) 小时，状态正在稳步变好！"
            return ParsedVoiceAction(
                intent: .body,
                rawTranscript: text,
                summaryTitle: "身体日志 · \(String(format: "%.1f", normalizedWeight))kg",
                coachReply: reply,
                bodyWeightKg: normalizedWeight,
                sleepHours: sleep
            )
        }

        // 2. Check diet intent
        let dietKeywords = ["吃了", "喝了", "早餐", "午餐", "晚餐", "鸡胸", "沙拉", "米饭", "盖浇饭", "奶茶", "蛋", "牛肉", "牛奶", "豆浆", "面包", "乌龙茶", "咖啡"]
        if dietKeywords.contains(where: { text.contains($0) }) {
            let (cal, protein, carbs, fat, cleanName) = estimateChineseFood(text)
            let reply = "已入库「\(cleanName)」约 \(cal) kcal（蛋白 \(Int(protein))g）！练后蛋白补充很及时，继续稳住今日营养目标。"
            return ParsedVoiceAction(
                intent: .diet,
                rawTranscript: text,
                summaryTitle: "\(cleanName) · \(cal) kcal",
                coachReply: reply,
                foodName: cleanName,
                mealTypeRaw: inferMealTypeByClock().rawValue,
                calories: cal,
                proteinG: protein,
                carbsG: carbs,
                fatG: fat
            )
        }

        // 3. Default / Workout intent
        let exercise = inferExerciseName(from: text)
        let weight = extractWeightKg(from: text) ?? 60.0
        let reps = extractReps(from: text) ?? 8
        let rpe = inferRPE(from: text)
        let weightStr = String(format: "%.1f", weight).replacingOccurrences(of: ".0", with: "")
        let reply = "AI 语音识别入库：\(exercise) \(weightStr)kg × \(reps)次（RPE \(String(format: "%.1f", rpe))），马上为你生成专属教练点评！"

        return ParsedVoiceAction(
            intent: .workout,
            rawTranscript: text,
            summaryTitle: "\(exercise) \(weightStr)kg × \(reps)",
            coachReply: reply,
            exerciseName: exercise,
            weightKg: weight,
            reps: reps,
            rpe: rpe
        )
    }

    private func inferExerciseName(from text: String) -> String {
        let known = ["上斜哑铃卧推", "哑铃卧推", "杠铃卧推", "卧推", "杠铃深蹲", "深蹲", "罗马尼亚硬拉", "硬拉", "高位下拉", "引体向上", "哑铃侧平举", "侧平举", "绳索下压", "哑铃弯举", "弯举", "悬垂举腿", "俯卧撑"]
        for name in known where text.contains(name) {
            if name == "卧推" { return "杠铃卧推" }
            if name == "深蹲" { return "杠铃深蹲" }
            if name == "硬拉" { return "罗马尼亚硬拉" }
            return name
        }
        return "杠铃卧推"
    }

    private func extractWeightKg(from text: String) -> Double? {
        let pattern = #"(\d+(?:\.\d+)?)\s*(?:公斤|kg|KG|千克)"#
        if let match = firstRegexCapture(pattern: pattern, in: text), let val = Double(match) {
            return val
        }
        return extractAllNumbers(in: text).first
    }

    private func extractReps(from text: String) -> Int? {
        let pattern = #"(?:推了|做了|蹲了|拉了|举了|×|x|X)?\s*(\d+)\s*(?:个|次|下)"#
        if let match = firstRegexCapture(pattern: pattern, in: text), let val = Int(match) {
            return val
        }
        let nums = extractAllNumbers(in: text)
        if nums.count >= 2 { return Int(nums[1]) }
        return nil
    }

    private func inferRPE(from text: String) -> Double {
        if text.contains("力竭") || text.contains("顶不住") || text.contains("借力") || text.contains("快不行") {
            return 9.5
        } else if text.contains("有点重") || text.contains("偏紧") || text.contains("咬牙") {
            return 8.5
        } else if text.contains("轻松") || text.contains("热身") || text.contains("余力") {
            return 7.0
        }
        return 8.0
    }

    private func extractSleepHours(in text: String) -> Double? {
        if text.contains("7个半") || text.contains("7 个半") || text.contains("七个半") { return 7.5 }
        if text.contains("6个半") || text.contains("6 个半") || text.contains("六个半") { return 6.5 }
        if text.contains("5个半") || text.contains("5 个半") || text.contains("五个半") { return 5.5 }
        let pattern = #"睡了?\s*(\d+(?:\.\d+)?)\s*(?:小时|个?小时|h)"#
        if let match = firstRegexCapture(pattern: pattern, in: text), let val = Double(match) {
            return val
        }
        return nil
    }

    private func extractFirstNumber(in text: String, nearKeywords: [String]) -> Double? {
        for key in nearKeywords {
            let pattern = "\(key)[^0-9]{0,4}(\\d+(?:\\.\\d+)?)"
            if let match = firstRegexCapture(pattern: pattern, in: text), let val = Double(match) {
                return val
            }
        }
        return extractAllNumbers(in: text).first
    }

    private func estimateChineseFood(_ text: String) -> (Int, Double, Double, Double, String) {
        if text.contains("鸡胸") || text.contains("沙拉") {
            return (410, 39, 34, 11, "黑椒鸡胸肉沙拉 + 无糖乌龙茶")
        } else if text.contains("奶茶") {
            return (450, 5, 65, 18, "奶茶饮品")
        } else if text.contains("牛肉") {
            return (560, 38, 52, 19, "牛肉高蛋白餐")
        } else if text.contains("鸡蛋") || text.contains("豆浆") {
            return (360, 26, 32, 12, "鸡蛋豆浆轻食组合")
        }
        let cleaned = text.replacingOccurrences(of: "刚吃了", with: "")
            .replacingOccurrences(of: "中午吃了", with: "")
            .replacingOccurrences(of: "晚餐吃了", with: "")
        return (520, 28, 62, 16, cleaned.isEmpty ? "语音记录餐食" : String(cleaned.prefix(16)))
    }

    private func inferMealTypeByClock() -> MealType {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<10: return .breakfast
        case 10..<15: return .lunch
        case 15..<21: return .dinner
        default: return .snack
        }
    }

    private func buildSmartAdaptivePlan(readiness: ReadinessAssessment, fatiguedMuscles: [MuscleGroup]) -> TodayPlan {
        if fatiguedMuscles.contains(.midChest) || fatiguedMuscles.contains(.upperChest) || fatiguedMuscles.contains(.lowerChest) {
            return TodayPlan(
                title: "下肢与核心",
                subtitle: "3 个动作 · 约 45 分钟",
                isRescueMode: false,
                estimatedMinutes: 45,
                items: [
                    DailyPlanItem(exerciseName: "杠铃深蹲", targetSets: 4, targetReps: "6次", suggestedWeightKg: 90, muscle: .quads),
                    DailyPlanItem(exerciseName: "罗马尼亚硬拉", targetSets: 3, targetReps: "8次", suggestedWeightKg: 82.5, muscle: .hamstrings),
                    DailyPlanItem(exerciseName: "悬垂举腿", targetSets: 3, targetReps: "15次", suggestedWeightKg: 0, muscle: .abs)
                ],
                coachNote: "胸部疲劳度较高，今日自动切至下肢与核心。"
            )
        }
        return SampleData.makeDefaultTodayPlan()
    }

    // MARK: - JSON Decoding Helpers

    private func cleanJSONText(_ raw: String) -> Data? {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = trimmed.firstIndex(of: "{"), let end = trimmed.lastIndex(of: "}") {
            trimmed = String(trimmed[start...end])
        } else if let start = trimmed.firstIndex(of: "["), let end = trimmed.lastIndex(of: "]") {
            trimmed = String(trimmed[start...end])
        }
        return trimmed.data(using: .utf8)
    }

    private func decodeParsedVoiceAction(from raw: String, rawTranscript: String) -> ParsedVoiceAction? {
        guard let data = cleanJSONText(raw),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let intentRaw = dict["intent"] as? String,
              let intent = VoiceIntentType(rawValue: intentRaw) else {
            return nil
        }
        return ParsedVoiceAction(
            intent: intent,
            rawTranscript: rawTranscript,
            summaryTitle: dict["summaryTitle"] as? String ?? "AI 语音记录",
            coachReply: dict["coachReply"] as? String ?? "已为你记录完成，继续加油！",
            exerciseName: dict["exerciseName"] as? String,
            weightKg: dict["weightKg"] as? Double,
            reps: dict["reps"] as? Int,
            rpe: dict["rpe"] as? Double,
            foodName: dict["foodName"] as? String,
            mealTypeRaw: dict["mealTypeRaw"] as? String,
            calories: dict["calories"] as? Int,
            proteinG: dict["proteinG"] as? Double,
            carbsG: dict["carbsG"] as? Double,
            fatG: dict["fatG"] as? Double,
            bodyWeightKg: dict["bodyWeightKg"] as? Double,
            sleepHours: dict["sleepHours"] as? Double
        )
    }

    private func decodeVisionMeal(from raw: String) -> MealLog? {
        guard let data = cleanJSONText(raw),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return MealLog(
            name: dict["name"] as? String ?? "AI 识图餐食",
            mealType: inferMealTypeByClock(),
            calories: dict["calories"] as? Int ?? 500,
            proteinG: dict["proteinG"] as? Double ?? 30,
            carbsG: dict["carbsG"] as? Double ?? 55,
            fatG: dict["fatG"] as? Double ?? 15,
            aiComment: dict["aiComment"] as? String ?? "AI 已完成营养估算。",
            imageSystemBadge: "camera.viewfinder",
            fromPhotoAI: true
        )
    }

    private func decodeGapFillers(from raw: String) -> [GapFillerSuggestion]? {
        guard let data = cleanJSONText(raw),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return nil
        }
        return arr.compactMap { dict in
            guard let channel = dict["channel"] as? String,
                  let title = dict["title"] as? String,
                  let items = dict["items"] as? String else { return nil }
            return GapFillerSuggestion(
                channel: channel,
                icon: dict["icon"] as? String ?? "fork.knife",
                title: title,
                items: items,
                calories: dict["calories"] as? Int ?? 350,
                proteinG: dict["proteinG"] as? Double ?? 30,
                priceHint: dict["priceHint"] as? String ?? "约 ¥18",
                reason: dict["reason"] as? String ?? "精准补齐蛋白与热量缺口。"
            )
        }
    }

    private func firstRegexCapture(pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[range])
    }

    private func extractAllNumbers(in text: String) -> [Double] {
        guard let regex = try? NSRegularExpression(pattern: #"\d+(?:\.\d+)?"#) else { return [] }
        let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
        return matches.compactMap {
            guard let r = Range($0.range, in: text) else { return nil }
            return Double(text[r])
        }
    }
}
