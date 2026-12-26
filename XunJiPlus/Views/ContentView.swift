import SwiftUI

/// Root container implementing XunJi's signature Floating Liquid-Glass 5-Tab Pill
/// + Standalone Floating Blue Circular "训练" Action Button.
struct ContentView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ZStack(alignment: .bottom) {
            // Active Tab Content
            Group {
                switch store.selectedTab {
                case 0:
                    TodayView()
                case 1:
                    BodyView()
                case 2:
                    ExerciseLibraryView()
                case 3:
                    HistoryCalendarView()
                case 4:
                    ProfileView()
                default:
                    TodayView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Signature Floating Bottom Navigation Bar (5-Tab Glass Pill + Blue Circle CTA)
            floatingTabBar
                .padding(.horizontal, 16)
                .padding(.bottom, 6)

            // Top Floating PR Celebration Banner
            if store.showPRBanner {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.accent)
                        Text(store.prBannerText)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(AppTheme.card)
                            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
                    )
                    .overlay(Capsule().stroke(AppTheme.border, lineWidth: 0.8))
                    .padding(.top, 12)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .fullScreenCover(isPresented: $store.isActiveWorkoutPresented) {
            TrainView()
                .environmentObject(store)
        }
        .sheet(isPresented: $store.isDietSheetPresented) {
            DietView()
                .environmentObject(store)
        }
        .sheet(isPresented: $store.isVoiceSheetPresented) {
            VoiceCapsuleSheet()
                .environmentObject(store)
                .presentationDetents([.large, .medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $store.isFormCheckPresented) {
            FormCheckView()
                .environmentObject(store)
        }
        .sheet(isPresented: $store.isSettingsPresented) {
            SettingsView()
                .environmentObject(store)
        }
        .sheet(isPresented: $store.isPlateCalcPresented) {
            PlateCalculatorSheet(initialWeight: store.activeWorkoutSets.first?.weightKg ?? 62.5)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Exact XunJi Floating Glass 5-Tab Bar + Standalone Blue "训练" Circle
    private var floatingTabBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                tabButton(index: 0, title: "训练", icon: "list.clipboard.fill")
                tabButton(index: 1, title: "统计", icon: "chart.bar.fill")
                tabButton(index: 2, title: "动作", icon: "figure.run")
                tabButton(index: 3, title: "历史", icon: "clock.fill")
                tabButton(index: 4, title: "我的", icon: "person.fill")
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().fill(AppTheme.card.opacity(0.72)))
                    .shadow(color: .black.opacity(0.10), radius: 16, y: 6)
            )
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.65), lineWidth: 0.8)
            )

            // Standalone Floating Bright Blue Circular "训练" Button
            Button {
                store.isActiveWorkoutPresented = true
            } label: {
                Text("训练")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 62, height: 62)
                    .background(
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.24, green: 0.59, blue: 1.0),
                                        AppTheme.accentBright
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: AppTheme.accent.opacity(0.36), radius: 12, y: 5)
                    )
            }
        }
    }

    private func tabButton(index: Int, title: String, icon: String) -> some View {
        let isSelected = store.selectedTab == index
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                store.selectedTab = index
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(isSelected ? AppTheme.accentBright : AppTheme.textPrimary.opacity(0.85))
                Text(title)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isSelected ? Color.primary.opacity(0.075) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}
