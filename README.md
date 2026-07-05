# Real Visual Music 📺🎵 — macOS Native Edition

CRT 怀旧风格音乐律动播放器，原生 macOS 应用。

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

## 代码签名

开发阶段无需签名。Xcode 会使用本地签名自动处理。

如需分发给他人：
1. 加入 Apple Developer Program ($99/年)
2. 在 Xcode 中配置 Team 和 Provisioning Profile
3. Archive → Distribute App → Developer ID

## License

MIT
