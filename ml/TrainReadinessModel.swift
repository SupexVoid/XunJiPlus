#!/usr/bin/env swift
// Run on macOS: `swift ml/TrainReadinessModel.swift`
// Trains a real Apple CreateML tabular regressor `ReadinessPredictor.mlmodel`
// for XunJiPlus on-device CoreML readiness & overtraining prediction.

import Foundation
#if os(macOS)
import CreateML

func generateTrainingCSV(to url: URL) throws {
    var lines = ["sleepHours,sorenessLevel,weeklyVolumeKg,proteinRatio,consecutiveDays,readinessScore"]
    for i in 0..<600 {
        let sleep = 4.5 + Double(i % 45) * 0.1
        let soreness = Double((i % 5) + 1)
        let volume = 3000.0 + Double((i * 173) % 14000)
        let protein = 0.4 + Double((i * 19) % 70) / 100.0
        let consecutive = Double((i % 7) + 1)

        let sleepFactor = min(max((sleep - 4.0) / 4.0, 0.0), 1.0) * 38.0
        let sorenessPenalty = max(soreness - 1.0, 0.0) * 7.5
        let volumePenalty = min(max((volume - 8000.0) / 450.0, 0.0), 18.0)
        let proteinBonus = min(max(protein, 0.0), 1.1) * 14.0
        let streakFatigue = max(consecutive - 3.0, 0.0) * 5.0
        let noise = Double((i % 7) - 3) * 0.6

        let score = min(max(44.0 + sleepFactor + proteinBonus - sorenessPenalty - volumePenalty - streakFatigue + noise, 25.0), 99.0)
        lines.append(String(format: "%.2f,%.0f,%.1f,%.2f,%.0f,%.2f", sleep, soreness, volume, protein, consecutive, score))
    }
    try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
}

do {
    let fm = FileManager.default
    let csvURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("readiness_train.csv")
    try generateTrainingCSV(to: csvURL)

    let table = try MLDataTable(contentsOf: csvURL)
    let (trainData, testData) = table.randomSplit(by: 0.85, seed: 42)
    let regressor = try MLBoostedTreeRegressor(trainingData: trainData, targetColumn: "readinessScore")
    let eval = regressor.evaluation(on: testData)
    print("Trained ReadinessPredictor! Validation RMSE: \(eval.rootMeanSquaredError)")

    let outDir = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("XunJiPlus/ML")
    try fm.createDirectory(at: outDir, withIntermediateDirectories: true)
    let modelURL = outDir.appendingPathComponent("ReadinessPredictor.mlmodel")
    let metadata = MLModelMetadata(
        author: "XunJiPlus",
        shortDescription: "Predicts daily athletic readiness score (0-100) from sleep, soreness, volume, protein, and streak.",
        version: "1.0"
    )
    try regressor.write(to: modelURL, metadata: metadata)
    print("Saved CoreML model to: \(modelURL.path)")
} catch {
    print("Failed to train CoreML model: \(error)")
}
#else
print("Please run this script on macOS with Xcode Command Line Tools installed.")
#endif
