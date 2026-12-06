import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $store.selectedTab) {
                TodayView()
                    .tabItem {
                        Label("今日", systemImage: "house")
                    }
                    .tag(0)

                TrainView()
                    .tabItem {
                        Label("训练", systemImage: "dumbbell")
                    }
                    .tag(1)

                DietView()
                    .tabItem {
                        Label("饮食", systemImage: "fork.knife")
                    }
                    .tag(2)

                BodyView()
                    .tabItem {
                        Label("统计", systemImage: "chart.bar.doc.horizontal")
                    }
                    .tag(3)
            }
            .tint(AppTheme.ink)

            if store.showPRBanner {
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
                .transition(.move(edge: .top).combined(with: .opacity))
            }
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
    }
}
