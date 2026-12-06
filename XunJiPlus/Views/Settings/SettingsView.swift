import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var resetAlertShown: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section("外观") {
                    Picker("主题模式", selection: $store.appearanceMode) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Toggle("智谱真实 API 模式", isOn: $store.useLiveZhipuAPI)
                        .tint(AppTheme.accent)
                    SecureField("智谱 API Key (open.bigmodel.cn)", text: $store.zhipuAPIKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("智谱 GLM 模型")
                } footer: {
                    Text("关闭时自动使用离线演示引擎；开启后调用 glm-4-flash 与 glm-4v-flash。")
                }

                Section("教练与语音") {
                    Picker("反馈风格", selection: $store.selectedPersona) {
                        ForEach(CoachPersona.allCases) { persona in
                            Text(persona.rawValue).tag(persona)
                        }
                    }
                    Toggle("组间语音播报", isOn: $store.voiceEncouragementEnabled)
                        .tint(AppTheme.accent)
                }

                Section("演示数据") {
                    Button("重置 4 周样本数据", role: .destructive) {
                        store.resetToSampleData()
                        resetAlertShown = true
                    }
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .alert("已重置", isPresented: $resetAlertShown) {
                Button("好的", role: .cancel) {}
            }
        }
    }
}
