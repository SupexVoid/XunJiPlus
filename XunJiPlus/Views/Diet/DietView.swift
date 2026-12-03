import SwiftUI
import PhotosUI
import UIKit

struct DietView: View {
    @EnvironmentObject var store: AppStore

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var lastScannedImage: UIImage?

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        nutritionSummaryCard
                        aiPhotoScanCard
                        gapFillerCard
                        mealsListCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 112)
                }
            }
            .navigationTitle("饮食 · AI 识图补蛋白")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        lastScannedImage = uiImage
                        await store.analyzeFoodPhoto(uiImage)
                    }
                }
            }
        }
    }

    // MARK: - Nutrition Ring + Macros
    private var nutritionSummaryCard: some View {
        let calProgress = Double(store.totalCaloriesToday) / Double(max(store.nutritionTargets.calories, 1))
        return VStack(spacing: 14) {
            HStack(spacing: 18) {
                ZStack {
                    CircularProgressRing(progress: calProgress, color: AppTheme.mint, lineWidth: 11)
                        .frame(width: 96, height: 96)
                    VStack(spacing: 2) {
                        Text("\(store.remainingCalories)")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("还可摄入 kcal")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    macroBar(title: "蛋白质", current: store.totalProteinToday, target: store.nutritionTargets.proteinG, color: AppTheme.mint)
                    macroBar(title: "碳水化合物", current: store.totalCarbsToday, target: store.nutritionTargets.carbsG, color: AppTheme.blue)
                    macroBar(title: "优质脂肪", current: store.totalFatToday, target: store.nutritionTargets.fatG, color: AppTheme.amber)
                }
            }
        }
        .glassCard()
    }

    private func macroBar(title: String, current: Double, target: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Int(current))g / \(Int(target))g")
                    .font(.caption2.bold())
                    .foregroundStyle(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.1))
                    Capsule()
                        .fill(color)
                        .frame(width: geo.size.width * min(max(current / max(target, 1), 0.03), 1.0))
                }
            }
            .frame(height: 6)
        }
    }

    // MARK: - AI Food Photo Recognition (GLM-4V-Flash + Simulator Sample Presets)
    private var aiPhotoScanCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("AI 拍照 / 选图估算热量", systemImage: "camera.viewfinder")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text("GLM-4V")
                    .font(.caption2.bold())
                    .foregroundStyle(AppTheme.purple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppTheme.purple.opacity(0.2)))
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack {
                        if store.isAnalyzingFoodPhoto {
                            ProgressView().tint(.black)
                        } else {
                            Image(systemName: "photo.on.rectangle.angled")
                        }
                        Text(store.isAnalyzingFoodPhoto ? "AI 识图估算中..." : "从相册选餐食图")
                            .font(.subheadline.bold())
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.heroGradient))
                }

                Button {
                    store.isVoiceSheetPresented = true
                } label: {
                    Image(systemName: "mic.fill")
                        .font(.headline)
                        .foregroundStyle(AppTheme.mint)
                        .frame(width: 48, height: 46)
                        .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
                }
            }

            Text("模拟器快捷演示样图（点击立即体验 AI 识图入库）")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(SampleData.foodPhotoPresets) { preset in
                        Button {
                            var meal = preset.estimatedMeal
                            meal.timestamp = Date()
                            store.addMeal(meal)
                            store.voiceCoach.speak(meal.aiComment, persona: store.selectedPersona, enabled: store.voiceEncouragementEnabled)
                        } label: {
                            HStack(spacing: 8) {
                                Text(preset.emoji).font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.title)
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text("\(preset.estimatedMeal.calories) kcal · 蛋白 \(Int(preset.estimatedMeal.proteinG))g")
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.mint)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
                        }
                    }
                }
            }
        }
        .glassCard()
    }

    // MARK: - #5 Killer Feature: Canteen / Convenience Store Gap Filler
    private var gapFillerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Label("帮我补齐缺口（练 × 吃联动）", systemImage: "wand.and.stars.inverse")
                        .font(.headline)
                        .foregroundStyle(AppTheme.amber)
                    Text("结合今日训练与剩余 \(Int(store.remainingProteinG))g 蛋白缺口推荐")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Button {
                    Task { await store.fetchGapFillers() }
                } label: {
                    if store.isLoadingGapFillers {
                        ProgressView().tint(.black)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(AppTheme.amber))
                    } else {
                        Text(store.gapFillers.isEmpty ? "一键推荐" : "换一批")
                            .font(.caption.bold())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(AppTheme.fireGradient))
                    }
                }
            }

            if store.gapFillers.isEmpty {
                Text("点击「一键推荐」，AI 将按 **大学食堂版 / 便利店版 / 外卖版** 给出落地加餐方案，不再推荐不切实际的牛油果三文鱼。")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(store.gapFillers) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label(item.channel, systemImage: item.icon)
                                    .font(.caption.bold())
                                    .foregroundStyle(AppTheme.amber)
                                Spacer()
                                Text("\(item.priceHint) · \(item.calories) kcal · 蛋白 \(Int(item.proteinG))g")
                                    .font(.caption2.bold())
                                    .foregroundStyle(AppTheme.mint)
                            }
                            Text(item.items)
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                            Text(item.reason)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)

                            Button {
                                let logged = MealLog(
                                    name: "\(item.channel)：\(item.title)",
                                    mealType: .snack,
                                    calories: item.calories,
                                    proteinG: item.proteinG,
                                    carbsG: Double(max(item.calories / 12, 15)),
                                    fatG: 8,
                                    aiComment: "精准补齐蛋白缺口！肌肉修复速度 UP！",
                                    imageSystemBadge: item.icon
                                )
                                store.addMeal(logged)
                            } label: {
                                Text("就吃这个 · 一键记入今日饮食")
                                    .font(.caption.bold())
                                    .foregroundStyle(AppTheme.mint)
                                    .padding(.top, 2)
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
                    }
                }
            }
        }
        .glassCard(highlightBorder: AppTheme.amber.opacity(0.4))
    }

    // MARK: - Today's Meals
    private var mealsListCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今日饮食记录")
                .font(.subheadline.bold())
                .foregroundStyle(.white)

            ForEach(store.todayMeals) { meal in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: meal.imageSystemBadge)
                            .foregroundStyle(meal.fromPhotoAI ? AppTheme.purple : AppTheme.amber)
                        Text(meal.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(meal.calories) kcal")
                            .font(.subheadline.bold())
                            .foregroundStyle(AppTheme.mint)
                    }
                    HStack(spacing: 12) {
                        Text(meal.mealType.rawValue)
                        Text("蛋白 \(Int(meal.proteinG))g")
                        Text("碳水 \(Int(meal.carbsG))g")
                        Text("脂肪 \(Int(meal.fatG))g")
                    }
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)

                    if !meal.aiComment.isEmpty {
                        Text(meal.aiComment)
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.84))
                            .padding(.top, 2)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.cardElevated))
            }
        }
        .glassCard()
    }
}
