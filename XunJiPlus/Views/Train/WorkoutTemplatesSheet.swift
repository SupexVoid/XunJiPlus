import SwiftUI

/// XunJi-style Training Split Template Library (PPL / Upper-Lower).
struct WorkoutTemplatesSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    var switchToTrainTab: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        ForEach(SampleData.workoutTemplates) { template in
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 8) {
                                            Text(template.title)
                                                .font(.headline)
                                                .foregroundStyle(AppTheme.textPrimary)
                                            Text(template.tag)
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(AppTheme.accent)
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(Capsule().fill(AppTheme.accent.opacity(0.12)))
                                        }
                                        Text("\(template.exercises.count) 个动作 · 约 \(template.estimatedMinutes) 分钟")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(Array(template.exercises.enumerated()), id: \.offset) { _, item in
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
                                    store.applyWorkoutTemplate(template)
                                    if switchToTrainTab {
                                        store.selectedTab = 1
                                    }
                                    dismiss()
                                } label: {
                                    Text("载入此模板开练")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.inkInverse)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 11)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.ink))
                                }
                            }
                            .glassCard(cornerRadius: 18, padding: 16)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("经典分化模板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
