# Real Visual Music 📺🎵 — macOS Native Edition

CRT 怀旧风格音乐律动播放器，原生 macOS 应用。

基于 Python 版 `real-visual-music` 核心功能用 SwiftUI 完全重写，零第三方依赖。

## 功能

- 🎵 实时频谱可视化（60fps）
- 📺 四种视觉风格：温润琥珀 / 经典暖木 / 奶白收音机 / 硬核CRT
- 🎬 播放/暂停/拖拽进度/音量调节
- 🖱️ 拖放 MP3 文件直接播放
- ⌨️ 键盘快捷键（空格=播放暂停，←→=快退快进）
- 🎛️ 菜单栏控制

## 技术栈

- **SwiftUI** + **AVFoundation** + **Accelerate**
- AVAudioEngine 实时 PCM 采样
- vDSP 硬件加速 FFT
- SwiftUI Canvas 60fps 频谱绘制
- 零第三方依赖

## 架构一览

13 个文件，1546 行 Swift 代码。

| 模块 | 文件 | 职责 |
|------|------|------|
| **AudioEngine** | Audio/AudioEngine.swift | AVAudioEngine 播放 + installTap 实时 PCM 采样 |
| **FFTAnalyzer** | Audio/FFTAnalyzer.swift | Accelerate vDSP FFT + 对数频段压缩 + RMS + 节拍检测（线程安全） |
| **ColorPalettes** | Rendering/ColorPalettes.swift | warm/wood/cream/crt 四套配色（RGB 值从 Python 版 1:1 复刻） |
| **SpectrumView** | Views/SpectrumView.swift | TimelineView + Canvas 60fps 实时绘制：频谱柱 + 峰值保持 + 波形 + 装饰 |
| **EffectModifiers** | Effects/EffectModifiers.swift | 暖色辉光/暗角/颗粒 + CRT 扫描线/磷光辉光/色散 |
| **PlayerControls** | Views/PlayerControlsView.swift | 播放/暂停/拖拽进度/音量/文件选择/风格切换 |
| **App 入口** | App/RealVisualMusicApp.swift | 菜单栏 + 通知中心快捷键 |

## 项目结构

```
RealVisualMusic/
├── App/
│   ├── RealVisualMusicApp.swift   # 应用入口 + 菜单 + 通知定义
│   └── ContentView.swift          # 主界面 + 拖放 + 快捷键
├── Audio/
│   ├── AudioEngine.swift          # AVAudioEngine 播放 + PCM 采样
│   └── FFTAnalyzer.swift          # Accelerate FFT + 频段压缩 + 节拍检测
├── Rendering/
│   └── ColorPalettes.swift        # 四套配色方案（warm/wood/cream/crt）
├── Views/
│   ├── SpectrumView.swift         # Canvas 60fps 频谱绘制
│   └── PlayerControlsView.swift   # 播放控制栏
├── Effects/
│   └── EffectModifiers.swift      # CRT 扫描线 / 暖色辉光 / 暗角 / 颗粒
└── Assets.xcassets/               # 图标 + 强调色
```

## 系统要求

- macOS 15.0 (Sequoia) 及以上
- Xcode 16.0 及以上

## 构建步骤

### 方式一：使用 XcodeGen（推荐）

```bash
# 1. 安装 XcodeGen（如果还没装）
brew install xcodegen

# 2. 生成 Xcode 项目
cd RealVisualMusic-macOS
xcodegen generate

# 3. 打开并运行
open RealVisualMusic.xcodeproj
# Xcode 中按 ⌘R 运行
```

### 方式二：手动创建 Xcode 项目

1. 打开 Xcode → File → New → Project
2. 选择 macOS → App → Next
3. Product Name: `RealVisualMusic`
4. Interface: SwiftUI
5. Language: Swift
6. Storage: None
7. 取消勾选 "Use Core Data" 和 "Include Tests"
8. 选择项目位置为 `RealVisualMusic-macOS/` 的父目录
9. 删除 Xcode 自动生成的 `ContentView.swift` 和 `RealVisualMusicApp.swift`
10. 将 `RealVisualMusic/` 目录下所有源文件拖入项目
11. 确保 Target Membership 全部勾选
12. Build & Run (⌘R)

### 方式三：命令行构建

```bash
# 使用 xcodegen 生成后
xcodebuild -project RealVisualMusic.xcodeproj \
  -scheme RealVisualMusic \
  -configuration Debug \
  build
```

## 快捷键

| 按键 | 功能 |
|------|------|
| Space | 播放/暂停 |
| ← | 快退 5 秒 |
| → | 快进 5 秒 |
| ⌘O | 打开文件 |

## 与 Python 版的差异

| 特性 | Python 版 | macOS 版 |
|------|----------|---------|
| 输出 | GIF 文件 | 实时画面 |
| 渲染 | PIL 静态图 | SwiftUI Canvas 60fps |
| FFT | numpy | Accelerate vDSP (硬件加速) |
| 音频 | ffmpeg 解码 | AVAudioEngine 原生 |
| 后处理 | numpy 数组运算 | SwiftUI 视图修饰符 |
| 帧率 | 15fps | 60fps |
| 依赖 | librosa/PIL/ffmpeg/soundfile | 零依赖 |

## 环境准备

| 项目 | 说明 | 是否必须 |
|------|------|---------|
| **Xcode 16+** | Mac App Store 免费下载 | 必须 |
| **macOS 15 Sequoia** | 部署目标 | 必须 |
| **Homebrew** | 用于安装 xcodegen | 推荐 |
| **Apple Developer 账号** | 自己用不需要；分发给别人才需要付费账号($99/年) | 按需 |

不需要任何 API key 或付费服务。

## 已知注意事项

1. 首次打开 Xcode 项目时可能提示签名问题，选择 "Sign to Run Locally" 即可
2. 如果禁用沙盒（project.yml 默认未启用），文件访问不受限制
3. 拖放 MP3 后自动开始播放，也可以用菜单 ⌘O 或底部文件夹按钮选文件

## 代码签名

开发阶段无需签名。Xcode 会使用本地签名自动处理。

如需分发给他人：
1. 加入 Apple Developer Program ($99/年)
2. 在 Xcode 中配置 Team 和 Provisioning Profile
3. Archive → Distribute App → Developer ID

## License

MIT
