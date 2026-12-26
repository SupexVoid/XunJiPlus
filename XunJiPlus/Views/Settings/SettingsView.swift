import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var resetAlertShown: Bool = false
    @State private var exportAlertShown: Bool = false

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

                Section("「我的」偏好设置") {
                    Toggle("显示「经期记录」入口", isOn: $store.userProfile.showPeriodTracker)
                        .tint(AppTheme.accentBright)
                        .onChange(of: store.userProfile.showPeriodTracker) { _, _ in store.saveToDisk() }
                    Toggle("Apple 运动健康同步", isOn: $store.userProfile.appleHealthSynced)
                        .tint(AppTheme.accentBright)
                        .onChange(of: store.userProfile.appleHealthSynced) { _, _ in store.saveToDisk() }
                }

                Section {
                    Toggle("智谱真实 API 模式", isOn: $store.useLiveZhipuAPI)
                        .tint(AppTheme.accentBright)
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
                        .tint(AppTheme.accentBright)
                }

                Section("数据主权与演示重置") {
                    Button {
                        UIPasteboard.general.string = store.exportBackupJSONString()
                        exportAlertShown = true
                    } label: {
                        Label("导出 JSON 训练数据备份（复制到剪贴板）", systemImage: "square.and.arrow.up")
                            .foregroundStyle(AppTheme.accentBright)
                    }

                    Button("重置 4 周样本数据", role: .destructive) {
                        store.resetToSampleData()
                        resetAlertShown = true
                    }
                }
            }
            .navigationTitle("偏好设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .alert("已重置", isPresented: $resetAlertShown) {
                Button("好的", role: .cancel) {}
            }
            .alert("备份已复制", isPresented: $exportAlertShown) {
                Button("好的", role: .cancel) {}
            } message: {
                Text("已将完整训练记录、个人模版、饮食与体测 JSON 复制到系统剪贴板。")
            }
        }
    }
}
