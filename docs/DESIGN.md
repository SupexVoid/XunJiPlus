# 训记Plus (XunJiPlus) — 产品架构与详细设计文档

## 1. 用户画像与内置 4 周演示案例

- **典型用户**：大学生小李（21 岁，男，176 cm，训记ID `8653409`，坚持力量训练第 9 周，目标减脂保肌、突破大三项）。
- **内置真实感样本数据**：
  - 近 4 周体重从 `70.2 kg` 稳步降至 `68.4 kg`，腰围减少 `1.6 cm`，胸围增长 `1.1 cm`。
  - 杠铃卧推连续 3 周卡在 `60 kg × 8` 平台期，深蹲 `90 kg × 6`，罗马尼亚硬拉 `105 kg × 5`。
  - 当月历史月历包含 10+ 次多分化训练记录（`胸加中束`、`背加后束`、`腿`、`肩`），昨晚仅睡 `5.6 小时`、肌肉酸痛 `4/5` 且蛋白尚有缺口 → 端侧 CoreML 模型实时预测过劳风险并提示主动防护。

## 2. 系统总体架构

```mermaid
flowchart TB
    subgraph UI["SwiftUI Presentation Layer (悬浮 5-Tab 液态玻璃栏 + 蓝圆训练按钮)"]
        T0["训练首页 TodayView\n饮食4环 · 模版集 · AI计划/急救"]
        T1["统计 BodyView\n19肌群热力图 · SBD · 多动作1RM"]
        T2["动作 ExerciseLibraryView\n动作库 · %1RM · Vision纠错入口"]
        T3["历史 HistoryCalendarView\n双色徽章满屏月历 · 再次开练"]
        T4["我的 ProfileView\nPRO横幅 · RM计算器 · 轻断食 · 备忘录"]
        LIVE["实时训练全屏页 TrainView\nW/D/F · 超级组 · 热身 · SSE私教 · 战报"]
    end

    subgraph VM["State & Domain Layer (@MainActor)"]
        STORE["AppStore (ObservableObject)\nJSON持久化 · 疲劳衰减引擎 · 1RM/容量/SBD统计"]
    end

    subgraph SVC["Services & On-Device / Cloud AI Layer"]
        ZHIPU["ZhipuAIService\nGLM-4-Flash (SSE) + GLM-4V-Flash\n+ 离线演示兜底引擎"]
        COREML["ReadinessMLEngine\nCreateML ReadinessPredictor.mlmodel\n5维端侧过劳预警推理"]
        VISION["PoseAnalyzerService\nAVAssetImageGenerator +\nVNDetectHumanBodyPoseRequest (19点)"]
        AUDIO["VoiceCoachService\nSpeech + AVAudioEngine +\nAVSpeechSynthesizer (3人设)"]
        IMG["WorkoutCardRenderer\nCore Graphics + Core Image\n战报海报 & 餐食增强"]
    end

    UI --> STORE
    STORE --> ZHIPU
    STORE --> COREML
    STORE --> VISION
    STORE --> AUDIO
    STORE --> IMG
```

## 3. 核心模块详细设计

1. **状态与数据持久化（`AppStore` + `PersistedSnapshot`）**：采用单一数据源模式，所有训练记录、自定义模版、饮食/饮水、体测围度、个人资料、备忘录以原子写入方式持久化到沙盒 JSON，并支持一键导出 JSON 备份。
2. **19 细分解剖肌群疲劳衰减模型**：将全身细分为上/中/下胸、前/中/后束、二头外/内、三头、小臂、腹、斜方、背阔、下背、上/下臀、股四、腘绳、小腿 19 个部位；主肌群权重 `1.0`、协同肌群权重 `0.42`，按各肌群恢复周期（42h/60h/72h）随时间线性衰减计算恢复度并生成 AI 换课建议。
3. **端侧 CoreML 准备度预测流水线**：使用 `ml/TrainReadinessModel.swift` 在 macOS 上基于 Apple `CreateML` (`MLBoostedTreeRegressor`) 训练并生成 `ReadinessPredictor.mlmodel`，编译为 `.mlmodelc` 随 App 打包，在端侧 CPU/ANE 上基于 5 维特征实时输出 0–100 准备度分与过劳风险百分比。
4. **动作视频骨骼检测流水线**：在 `Task.detached` 后台线程中使用 `AVAssetImageGenerator` 按帧抽图并调用 `VNDetectHumanBodyPoseRequest` 识别 19 关键点，计算膝角、髋角、躯干前倾角并做状态机计数，对异常帧在 `Canvas` 中动态高亮警示与绘制膝角弧线。
5. **端云协同多模态对话与识图**：`ZhipuAIService` 通过 `URLSession.shared.bytes(for:)` 解析 SSE `text/event-stream` 实现打字机流式私教反馈；饮食拍照先在后台用 `Core Image (CIColorControls)` 缩放增强再传 `glm-4v-flash` 输出结构化营养 JSON；无网或未填 Key 时无缝降级至高拟真本地引擎确保演示 100% 稳定。

---

> 完整 5 分钟答辩节奏、PPT 逐页大纲、AI 辅助开发复盘与竞品对比见 [docs/DEFENSE_5MIN.md](DEFENSE_5MIN.md)。
