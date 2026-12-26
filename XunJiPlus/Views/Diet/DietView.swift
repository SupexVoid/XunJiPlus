import SwiftUI
import PhotosUI
import UIKit

/// Full Nutrition Screen with Editable Macro Targets, System Photo Picker + Simulator Sample Food AI Scan,
/// and Training-Linked Canteen / Convenience Store / Delivery Gap Fillers.
struct DietView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var editingMeal: MealLog?
    @State private var showAddMealSheet: Bool = false
    @State private var showMacroTargetsSheet: Bool = false
    @State private var showGapFillerSheet: Bool = false
    @State private var showSampleScanSheet: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        nutritionSummaryCard
                        quickActionsBar
                        mealsListSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("饮食与营养")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        Button {
                            showMacroTargetsSheet = true
                        } label: {
                            Text("目标")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.accentBright)
                        }
                        Button {
                            showAddMealSheet = true
                        } label: {
                            Image(systemName: "plus")
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                    }
                }
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        let scanned = await store.analyzeFoodPhoto(uiImage)
                        editingMeal = scanned
                    }
                }
            }
            .sheet(isPresented: $showMacroTargetsSheet) {
                MacroTargetsEditorSheet(targets: store.nutritionTargets) { cal, p, c, f in
                    store.updateNutritionTargets(calories: cal, proteinG: p, carbsG: c, fatG: f)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .sheet(item: $editingMeal) { meal in
                MealEditorSheet(meal: meal, isNew: false) { updated in
                    store.updateMeal(updated)
                } onDelete: {
                    store.deleteMeal(id: meal.id)
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showAddMealSheet) {
                MealEditorSheet(
                    meal: MealLog(name: "", mealType: .dinner, calories: 450, proteinG: 30, carbsG: 50, fatG: 14),
                    isNew: true,
                    onSave: { created in
                        store.addMeal(created)
                    },
                    onDelete: nil
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showGapFillerSheet) {
                GapFillerSheet()
                    .environmentObject(store)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showSampleScanSheet) {
                sampleFoodScanSheet
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Clean Calorie + Editable 3-Macro Card
    private var nutritionSummaryCard: some View {
        let calProgress = Double(store.totalCaloriesToday) / Double(max(store.nutritionTargets.calories, 1))
        return VStack(spacing: 18) {
            HStack(alignment: .center, spacing: 20) {
                ZStack {
                    CircularProgressRing(progress: calProgress, color: AppTheme.accentBright, lineWidth: 8)
                        .frame(width: 92, height: 92)
                    VStack(spacing: 1) {
                        Text("\(store.remainingCalories)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("剩余 kcal")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                VStack(alignment: .leading, spacing: 11) {
                    macroRow("蛋白质", current: store.totalProteinToday, target: store.nutritionTargets.proteinG, tint: AppTheme.macroProtein)
                    macroRow("碳水", current: store.totalCarbsToday, target: store.nutritionTargets.carbsG, tint: AppTheme.macroCarbs)
                    macroRow("脂肪", current: store.totalFatToday, target: store.nutritionTargets.fatG, tint: AppTheme.macroFat)
                }
            }

            Divider().opacity(0.35)

            HStack {
                Text("已摄入 \(store.totalCaloriesToday) / \(store.nutritionTargets.calories) kcal · 饮水 \(store.todayWaterMl)ml")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Button {
                    showMacroTargetsSheet = true
                } label: {
                    Label("调目标", systemImage: "slider.horizontal.3")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.accentBright)
                }
            }
        }
        .glassCard(cornerRadius: 20, padding: 18)
    }

    private func macroRow(_ name: String, current: Double, target: Double, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("\(Int(current)) / \(Int(target)) g")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.border.opacity(0.55))
                    Capsule()
                        .fill(tint)
                        .frame(width: geo.size.width * min(max(current / max(target, 1), 0.02), 1.0))
                }
            }
            .frame(height: 5)
        }
    }

    // MARK: - Dual AI Photo Scan (PhotosPicker + Simulator Sample Meal) & Gap Filler
    private var quickActionsBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack(spacing: 6) {
                        if store.isAnalyzingFoodPhoto {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "camera.viewfinder")
                        }
                        Text(store.isAnalyzingFoodPhoto ? "AI 识别中..." : "相册识热量")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.accentBright))
                }

                Button {
                    showSampleScanSheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "photo.on.rectangle.angled")
                        Text("示例识图")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(AppTheme.accentBright)
                    .frame(width: 112)
                    .padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.accentBright.opacity(0.12)))
                }
            }

            Button {
                showGapFillerSheet = true
                Task { await store.fetchGapFillers() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(AppTheme.accentBright)
                    Text("帮我补齐缺口（大学食堂 / 便利店 / 外卖方案）")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.card))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(AppTheme.border, lineWidth: 0.7))
            }
        }
    }

    // MARK: - Simulator-Safe Sample Food Photo Scanner Sheet
    private var sampleFoodScanSheet: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                VStack(spacing: 14) {
                    Text("选择内置餐食样本，真实体验 Core Image 预处理 + 智谱 GLM-4V 营养估算流程：")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(SampleData.foodPhotoPresets) { preset in
                        Button {
                            showSampleScanSheet = false
                            Task {
                                let scanned = await store.analyzeSampleFoodPreset(preset)
                                editingMeal = scanned
                            }
                        } label: {
                            HStack(spacing: 12) {
                                if let asset = preset.assetImageName {
                                    Image(asset)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 60, height: 60)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                } else {
                                    Text(preset.emoji)
                                        .font(.title)
                                        .frame(width: 60, height: 60)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.cardElevated))
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(preset.title)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text(preset.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "sparkles")
                                    .foregroundStyle(AppTheme.accentBright)
                            }
                            .glassCard(cornerRadius: 16, padding: 12)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(18)
            }
            .navigationTitle("示例餐食 AI 识图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { showSampleScanSheet = false } }
            }
        }
    }

    // MARK: - Clean Editable Meal List
    private var mealsListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("今日记录")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("点击任意项可修改")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textTertiary)
            }

            VStack(spacing: 10) {
                ForEach(store.todayMeals) { meal in
                    Button {
                        editingMeal = meal
                    } label: {
                        HStack(spacing: 14) {
                            if let asset = meal.assetImageName {
                                Image(asset)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 54, height: 54)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            } else {
                                Image(systemName: meal.mealType.icon)
                                    .font(.title3)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .frame(width: 54, height: 54)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated))
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(meal.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .lineLimit(1)
                                Text("蛋白 \(Int(meal.proteinG))g · 碳水 \(Int(meal.carbsG))g · 脂肪 \(Int(meal.fatG))g")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                                if !meal.aiComment.isEmpty {
                                    Text(meal.aiComment)
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.accentBright)
                                        .lineLimit(2)
                                }
                            }
                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(meal.calories)")
                                    .font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("kcal")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AppTheme.card))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppTheme.border, lineWidth: 0.6))
                    }
                }
            }
        }
    }
}

// MARK: - Editable Macro Targets Sheet
struct MacroTargetsEditorSheet: View {
    let onSave: (Int, Double, Double, Double) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var proteinG: Double
    @State private var carbsG: Double
    @State private var fatG: Double
    @State private var calories: Int

    init(targets: NutritionTargets, onSave: @escaping (Int, Double, Double, Double) -> Void) {
        self.onSave = onSave
        _proteinG = State(initialValue: targets.proteinG)
        _carbsG = State(initialValue: targets.carbsG)
        _fatG = State(initialValue: targets.fatG)
        _calories = State(initialValue: targets.calories)
    }

    private func recalculateCalories() {
        calories = Int((proteinG * 4 + carbsG * 4 + fatG * 9).rounded())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("每日三大营养素目标") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("蛋白质")
                            Spacer()
                            Text("\(Int(proteinG)) g").monospacedDigit().foregroundStyle(AppTheme.macroProtein)
                        }
                        Slider(value: $proteinG, in: 60...260, step: 5) { _ in recalculateCalories() }
                            .tint(AppTheme.macroProtein)
                    }
                    VStack(alignment: .leading) {
                        HStack {
                            Text("碳水化合物")
                            Spacer()
                            Text("\(Int(carbsG)) g").monospacedDigit().foregroundStyle(AppTheme.macroCarbs)
                        }
                        Slider(value: $carbsG, in: 80...450, step: 5) { _ in recalculateCalories() }
                            .tint(AppTheme.macroCarbs)
                    }
                    VStack(alignment: .leading) {
                        HStack {
                            Text("脂肪")
                            Spacer()
                            Text("\(Int(fatG)) g").monospacedDigit().foregroundStyle(AppTheme.macroFat)
                        }
                        Slider(value: $fatG, in: 30...130, step: 5) { _ in recalculateCalories() }
                            .tint(AppTheme.macroFat)
                    }
                }

                Section("总热量") {
                    Stepper("每日目标：\(calories) kcal", value: $calories, in: 1200...4200, step: 50)
                }
            }
            .navigationTitle("调整营养目标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        onSave(calories, proteinG, carbsG, fatG)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Edit or Create Meal Sheet
struct MealEditorSheet: View {
    let isNew: Bool
    let onSave: (MealLog) -> Void
    let onDelete: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    @State private var meal: MealLog

    init(meal: MealLog, isNew: Bool, onSave: @escaping (MealLog) -> Void, onDelete: (() -> Void)?) {
        self.isNew = isNew
        self.onSave = onSave
        self.onDelete = onDelete
        _meal = State(initialValue: meal)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("餐食名称（如：鸡胸肉沙拉）", text: $meal.name)
                    Picker("餐次", selection: $meal.mealType) {
                        ForEach(MealType.allCases) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                }

                Section("热量与三大营养素") {
                    Stepper("热量：\(meal.calories) kcal", value: $meal.calories, in: 0...2500, step: 20)
                    Stepper("蛋白质：\(Int(meal.proteinG)) g", value: $meal.proteinG, in: 0...150, step: 2)
                    Stepper("碳水：\(Int(meal.carbsG)) g", value: $meal.carbsG, in: 0...250, step: 5)
                    Stepper("脂肪：\(Int(meal.fatG)) g", value: $meal.fatG, in: 0...100, step: 2)
                }

                if let onDelete {
                    Section {
                        Button("删除这条记录", role: .destructive) {
                            onDelete()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "记录餐食" : "编辑餐食")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        if meal.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            meal.name = "\(meal.mealType.rawValue)记录"
                        }
                        onSave(meal)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Training-Linked Gap Filler Sheet (Displays `item.reason` clearly!)
struct GapFillerSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        Text("当前还差约 \(Int(store.remainingProteinG))g 蛋白质 · \(store.remainingCalories) kcal（已联动今日训练肌群）")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if store.isLoadingGapFillers {
                            ProgressView("正在匹配大学食堂、便利店与外卖方案...")
                                .padding(.top, 40)
                        } else {
                            ForEach(store.gapFillers) { item in
                                VStack(alignment: .leading, spacing: 9) {
                                    HStack {
                                        Label(item.channel, systemImage: item.icon)
                                            .font(.caption.bold())
                                            .foregroundStyle(AppTheme.accentBright)
                                        Spacer()
                                        Text("\(item.priceHint) · \(item.calories) kcal · 蛋白 \(Int(item.proteinG))g")
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    Text(item.items)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.textPrimary)

                                    if !item.reason.isEmpty {
                                        Text(item.reason)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                            .lineSpacing(3)
                                    }

                                    Button {
                                        store.addMeal(MealLog(
                                            name: item.title,
                                            mealType: .snack,
                                            calories: item.calories,
                                            proteinG: item.proteinG,
                                            carbsG: Double(max(item.calories / 12, 15)),
                                            fatG: 8,
                                            aiComment: item.reason,
                                            imageSystemBadge: item.icon
                                        ))
                                        dismiss()
                                    } label: {
                                        Text("一键记入今日饮食")
                                            .font(.caption.bold())
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Capsule().fill(AppTheme.accentBright))
                                    }
                                    .padding(.top, 2)
                                }
                                .glassCard(cornerRadius: 16, padding: 15)
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("缺口补餐建议")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("关闭") { dismiss() } }
            }
        }
    }
}
