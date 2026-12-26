import SwiftUI

/// XunJi-style Training Split Template Library (Personal + Official PPL / Upper-Lower).
struct WorkoutTemplatesSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    var switchToTrainTab: Bool = false

    private var allTemplates: [WorkoutTemplatePreset] {
        store.personalTemplates + SampleData.officialTemplates
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        ForEach(allTemplates) { template in
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 8) {
                                            Text(template.title)
                                                .font(.headline)
                                                .foregroundStyle(AppTheme.textPrimary)
                                            Text(template.tag)
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(AppTheme.accentBright)
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(Capsule().fill(AppTheme.accentBright.opacity(0.12)))
                                        }
                                        Text("\(template.exercises.count) 个动作 · 约 \(template.estimatedMinutes) 分钟")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(template.exercises) { item in
                                        HStack {
                                            Text(item.name)
                                                .font(.subheadline)
                                                .foregroundStyle(AppTheme.textPrimary)
                                            Spacer()
                                            Text("\(item.sets)组 × \(item.reps)次")
                                                .font(.caption)
                                                .foregroundStyle(AppTheme.textSecondary)
                                        }
                                    }
                                }

                                Button {
                                    store.applyWorkoutTemplate(template, openLogger: switchToTrainTab)
                                    dismiss()
                                } label: {
                                    Text("载入此模板开练")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 11)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.accentBright))
                                }
                            }
                            .glassCard(cornerRadius: 18, padding: 16)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("分化训练模版")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
