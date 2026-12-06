import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $store.selectedTab) {
                TodayView()
                    .tabItem {
                        Label("今日", systemImage: "sparkles")
                    }
                    .tag(0)

                TrainView()
                    .tabItem {
                        Label("开练", systemImage: "dumbbell.fill")
                    }
                    .tag(1)

                DietView()
                    .tabItem {
                        Label("饮食", systemImage: "fork.knife")
                    }
                    .tag(2)

                BodyView()
                    .tabItem {
                        Label("身体", systemImage: "figure.stand")
                    }
                    .tag(3)
            }
            .tint(AppTheme.mint)

            // Global Floating AI Voice Capsule (#5 Core Interaction)
            VStack(spacing: 10) {
                if store.showPRBanner {
                    HStack(spacing: 10) {
                        Image(systemName: "trophy.fill")
                            .foregroundStyle(AppTheme.amber)
                        Text(store.prBannerText)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(AppTheme.cardElevated)
                            .overlay(Capsule().stroke(AppTheme.amber.opacity(0.7), lineWidth: 1.5))
                            .shadow(color: AppTheme.amber.opacity(0.35), radius: 14, y: 4)
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                HStack {
                    Spacer()
                    Button {
                        store.isVoiceSheetPresented = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "waveform.and.mic")
                                .font(.system(size: 16, weight: .bold))
                            Text("一句话 AI 记")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .fill(AppTheme.heroGradient)
                                .shadow(color: AppTheme.mint.opacity(0.45), radius: 14, y: 5)
                        )
                    }
                    .padding(.trailing, 18)
                    .padding(.bottom, 62)
                }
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
