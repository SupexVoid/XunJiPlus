import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var resetAlertShown: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $store.useLiveZhipuAPI) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("启用智谱 AI 真实网络 API")
                                .font(.subheadline.bold())
                            Text("关闭时自动使用零延迟智能演示模式（答辩防断网兜底）")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AppTheme.mint)

                    SecureField("输入智谱 API Key（open.bigmodel.cn）", text: $store.zhipuAPIKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    LabeledContent("文本 / 流式模型", value: "glm-4-flash")
                    LabeledContent("食物识图模型", value: "glm-4v-flash")
                } header: {
                    Text("智谱 GLM 大模型配置")
                } footer: {
                    Text("智谱 Key 仅保存在本机 UserDefaults，绝不会上传到 GitHub。若现场网络异常，系统会自动降级到本地智能引擎确保流畅演示。")
                }

                Section("AI 私教人设与语音") {
                    Picker("默认教练风格", selection: $store.selectedPersona) {
                        ForEach(CoachPersona.allCases) { persona in
                            Text(persona.rawValue).tag(persona)
                        }
                    }
                    Toggle("组间自动语音鼓励（AVFoundation）", isOn: $store.voiceEncouragementEnabled)
                        .tint(AppTheme.mint)
                }

                Section("课堂答辩演示工具") {
                    Button(role: .destructive) {
                        store.resetToSampleData()
                        resetAlertShown = true
                    } label: {
                        Label("一键重置 4 周样本数据（大学生小李）", systemImage: "arrow.counterclockwise.circle.fill")
                    }
                }

                Section("项目技术栈声明") {
                    LabeledContent("AI (b)", value: "智谱 GLM + CoreML + Vision")
                    LabeledContent("并发网络 (d)", value: "Swift Concurrency + SSE")
                    LabeledContent("多媒体 (e)", value: "AVFoundation + CoreImage/Graphics")
                }
            }
            .navigationTitle("训记Plus 设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundStyle(AppTheme.mint)
                }
            }
            .alert("样本数据已重置", isPresented: $resetAlertShown) {
                Button("好的", role: .cancel) {}
            } message: {
                Text("已恢复小李近 4 周卧推 60kg 平台期训练记录、体重睡眠趋势与今日待补蛋白样本，随时可重新演示！")
            }
        }
    }
}
