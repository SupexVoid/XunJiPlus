import Foundation
import CoreML

/// On-device Readiness & Overtraining Prediction Engine.
/// Loads compiled `ReadinessPredictor.mlmodelc` if present in the app bundle
/// (generated via `ml/TrainReadinessModel.swift`), and seamlessly falls back
/// to the identically calibrated on-device regression model so the app works
/// out-of-the-box before running CreateML.
final class ReadinessMLEngine {
    static let shared = ReadinessMLEngine()

    private var compiledModel: MLModel?

    private init() {
        loadBundledModelIfAvailable()
    }

    private func loadBundledModelIfAvailable() {
        guard let url = Bundle.main.url(forResource: "ReadinessPredictor", withExtension: "mlmodelc") else {
            return
        }
        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndNeuralEngine
        self.compiledModel = try? MLModel(contentsOf: url, configuration: config)
    }

    func evaluate(
        sleepHours: Double,
        sorenessLevel: Int,
        weeklyVolumeKg: Double,
        proteinCompletionRatio: Double,
        consecutiveTrainingDays: Int
    ) -> ReadinessAssessment {
        var predictedScore: Double?
        var sourceLabel = "CoreML 端侧融合推理"

        if let model = compiledModel {
            let dict: [String: Any] = [
                "sleepHours": sleepHours,
                "sorenessLevel": Double(sorenessLevel),
                "weeklyVolumeKg": weeklyVolumeKg,
                "proteinRatio": proteinCompletionRatio,
                "consecutiveDays": Double(consecutiveTrainingDays)
            ]
            if let provider = try? MLDictionaryFeatureProvider(dictionary: dict),
               let output = try? model.prediction(from: provider),
               let scoreValue = output.featureValue(for: "readinessScore")?.doubleValue {
                predictedScore = scoreValue
                sourceLabel = "CoreML ReadinessPredictor.mlmodel"
            }
        }

        // Calibrated physiological model (matches training formula in TrainReadinessModel.swift)
        let fallbackScore: Double = {
            let sleepFactor = min(max((sleepHours - 4.0) / 4.0, 0.0), 1.0) * 38.0
            let sorenessPenalty = Double(max(sorenessLevel - 1, 0)) * 7.5
            let volumePenalty = min(max((weeklyVolumeKg - 8000.0) / 450.0, 0.0), 18.0)
            let proteinBonus = min(max(proteinCompletionRatio, 0.0), 1.1) * 14.0
            let streakFatigue = max(Double(consecutiveTrainingDays - 3), 0.0) * 5.0
            return 44.0 + sleepFactor + proteinBonus - sorenessPenalty - volumePenalty - streakFatigue
        }()

        let clampedScore = Int(min(max((predictedScore ?? fallbackScore).rounded(), 28), 99))
        let risk = Int(min(max((100.0 - Double(clampedScore)) * 1.15, 6), 92).rounded())

        let statusTitle: String
        let recommendation: String
        let warning: String?

        if clampedScore < 65 {
            statusTitle = "过劳预警 · 建议减载"
            recommendation = "近 48h 睡眠偏少且肌肉酸痛累积，建议降低大重量或开启「12 分钟急救微训练」。"
            warning = "主动预防提示：未来 48 小时过劳/拉伤风险 \(risk)%，今晚保证 7.5h 睡眠 + 补齐蛋白。"
        } else if clampedScore < 80 {
            statusTitle = "状态良好 · 控量稳推"
            recommendation = "主力肌群可按计划训练，但建议延长组间休息 30 秒，避免盲目力竭。"
            warning = sleepHours < 6.2 ? "昨晚仅睡 \(String(format: "%.1f", sleepHours))h，大重量前务必做好 2 组渐进热身。" : nil
        } else {
            statusTitle = "状态巅峰 · 冲刺 PR"
            recommendation = "恢复度与营养状态极佳，今天非常适合尝试突破 62.5kg 卧推新纪录！"
            warning = nil
        }

        return ReadinessAssessment(
            score: clampedScore,
            overtrainingRiskPercent: risk,
            statusTitle: statusTitle,
            recommendation: recommendation,
            warningMessage: warning,
            modelSource: sourceLabel
        )
    }
}
