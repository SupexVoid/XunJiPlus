import SwiftUI

/// Tab 2 ("动作"): Complete XunJi Exercise Atlas + Highlighted Apple Vision AI Skeleton Form Check Entry.
struct ExerciseLibraryView: View {
    @EnvironmentObject var store: AppStore

    @State private var searchText: String = ""
    @State private var selectedRegion: MajorBodyRegion? = nil
    @State private var historyExerciseName: String? = nil
    @State private var showCustomSheet: Bool = false
    @State private var addedToast: String? = nil

    @State private var customName: String = ""
    @State private var customMuscle: MuscleGroup = .midChest
    @State private var customWeight: Double = 30
    @State private var customReps: Int = 10

    private var filteredExercises: [ExerciseTemplate] {
        ExerciseTemplate.presets.filter { item in
            let matchRegion = selectedRegion == nil || item.primaryMuscle.majorRegion == selectedRegion
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchSearch = q.isEmpty
                || item.name.localizedCaseInsensitiveContains(q)
                || item.primaryMuscle.rawValue.localizedCaseInsensitiveContains(q)
            return matchRegion && matchSearch
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        visionFormCheckBanner
                        searchBar
                        regionChipsRow
                        exerciseListCards
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 110)
                }

                if let toast = addedToast {
                    VStack {
                        Text(toast)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(AppTheme.accentBright))
                            .padding(.top, 10)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .navigationTitle("动作库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCustomSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(AppTheme.accentBright)
                    }
                }
            }
            .sheet(isPresented: Binding(
                get: { historyExerciseName != nil },
                set: { if !$0 { historyExerciseName = nil } }
            )) {
                if let name = historyExerciseName {
                    ExerciseHistorySheet(exerciseName: name)
                        .environmentObject(store)
                        .presentationDetents([.medium, .large])
                        .presentationDragIndicator(.visible)
                }
            }
            .sheet(isPresented: $showCustomSheet) {
                NavigationStack {
                    Form {
                        Section("新建自定义动作并加入今日训练") {
                            TextField("动作名称（如：史密斯上斜推）", text: $customName)
                            Picker("主练肌群", selection: $customMuscle) {
                                ForEach(MuscleGroup.allCases) { m in
                                    Text(m.rawValue).tag(m)
                                }
                            }
                            Stepper("默认重量：\(Int(customWeight)) kg", value: $customWeight, in: 0...250, step: 2.5)
                            Stepper("默认次数：\(customReps) 次", value: $customReps, in: 1...30)
                        }
                    }
                    .navigationTitle("自定义动作")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) { Button("取消") { showCustomSheet = false } }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("保存") {
                                store.addCustomExercise(name: customName, primary: customMuscle, weight: customWeight, reps: customReps)
                                customName = ""
                                showCustomSheet = false
                                store.isActiveWorkoutPresented = true
                            }
                            .disabled(customName.trimmingCharacters(in: .whitespaces).isEmpty)
                            .fontWeight(.semibold)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    // MARK: - Highlighted AI Vision Skeleton Form Check Card (#1)
    private var visionFormCheckBanner: some View {
        Button {
            store.isFormCheckPresented = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.accentBright.opacity(0.14))
                        .frame(width: 50, height: 50)
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.title3.bold())
                        .foregroundStyle(AppTheme.accentBright)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("AI 动作视频骨骼纠错")
                            .font(.subheadline.bold())
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Vision 19点")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppTheme.accentBright))
                    }
                    Text("逐帧骨骼线 · 实时膝/髋角检测 · 生物力学纠错建议")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.textTertiary)
            }
            .glassCard(cornerRadius: 18, padding: 14, highlightBorder: AppTheme.accentBright.opacity(0.35))
        }
        .buttonStyle(.plain)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.textTertiary)
            TextField("搜索动作或细分肌群（如：上胸、深蹲）", text: $searchText)
                .font(.subheadline)
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.card))
    }

    private var regionChipsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                regionChip(title: "全部", region: nil)
                ForEach(MajorBodyRegion.allCases) { r in
                    regionChip(title: r.rawValue, region: r)
                }
            }
        }
    }

    private func regionChip(title: String, region: MajorBodyRegion?) -> some View {
        let active = selectedRegion == region
        return Button {
            selectedRegion = region
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : AppTheme.textPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(active ? AppTheme.accentBright : AppTheme.card))
        }
        .buttonStyle(.plain)
    }

    private var exerciseListCards: some View {
        VStack(spacing: 10) {
            ForEach(filteredExercises) { item in
                let best = store.best1RM(for: item.name)
                HStack(spacing: 12) {
                    Button {
                        historyExerciseName = item.name
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Text(item.name)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text(item.primaryMuscle.rawValue)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(AppTheme.accentBright)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(AppTheme.accentBright.opacity(0.10)))
                            }
                            HStack(spacing: 8) {
                                if !item.secondaryMuscles.isEmpty {
                                    Text("协同：\(item.secondaryMuscles.prefix(2).map(\.rawValue).joined(separator: "·"))")
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                if best > 0 {
                                    Text("历史 1RM \(String(format: "%.1f", best))kg")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(AppTheme.mint)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.addExerciseToActiveSession(item)
                        withAnimation { addedToast = "已添加「\(item.name)」至今日训练" }
                        Task {
                            try? await Task.sleep(nanoseconds: 1_800_000_000)
                            withAnimation { addedToast = nil }
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.accentBright)
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16).fill(AppTheme.card))
            }
        }
    }
}
