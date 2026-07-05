import SwiftUI

/// 播放控制栏
struct PlayerControlsView: View {
    let engine: AudioEngine
    @Binding var style: VisualStyle

    @State private var isDragging = false
    @State private var dragTime: TimeInterval = 0

    var body: some View {
        VStack(spacing: 8) {
            // 进度条
            progressBar

            // 主控制栏
            HStack(spacing: 16) {
                // 播放/暂停按钮
                Button(action: { engine.togglePlay() }) {
                    Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 20))
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .disabled(!engine.isLoaded)

                // 时间显示
                Text(timeString(draggingTime))
                    .font(.monospacedDigit(.system(size: 12))())
                    .foregroundStyle(.secondary)
                    .frame(width: 50, alignment: .trailing)

                Text("/")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)

                Text(timeString(engine.duration))
                    .font(.monospacedDigit(.system(size: 12))())
                    .foregroundStyle(.secondary)
                    .frame(width: 50, alignment: .leading)

                Spacer()

                // 文件名
                Text(engine.isLoaded ? engine.fileName : "未加载")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(engine.isLoaded ? .primary : .secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer()

                // 音量
                HStack(spacing: 6) {
                    Image(systemName: volumeIcon)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Slider(value: $engine.volume, in: 0...1)
                        .frame(width: 80)
                }

                // 打开文件按钮
                Button(action: openFile) {
                    Image(systemName: "folder")
                        .font(.system(size: 14))
                }
                .buttonStyle(.plain)
                .help("打开音频文件")

                // 风格选择
                stylePicker
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - 进度条
    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                // 背景轨道
                Rectangle()
                    .fill(Color.primary.opacity(0.1))
                    .frame(height: 4)
                    .clipShape(Capsule())

                // 已播放部分
                Rectangle()
                    .fill(styleColor)
                    .frame(width: geo.size.width * progressFraction, height: 4)
                    .clipShape(Capsule())

                // 拖拽指示器
                Circle()
                    .fill(styleColor)
                    .frame(width: 12, height: 12)
                    .offset(x: geo.size.width * progressFraction - 6)
                    .opacity(engine.isLoaded ? 1 : 0.3)
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        let fraction = max(0, min(1, value.location.x / geo.size.width))
                        dragTime = fraction * engine.duration
                    }
                    .onEnded { value in
                        let fraction = max(0, min(1, value.location.x / geo.size.width))
                        engine.seek(to: fraction * engine.duration)
                        isDragging = false
                    }
            )
        }
        .frame(height: 16)
    }

    // MARK: - 风格选择器
    private var stylePicker: some View {
        Menu {
            ForEach(VisualStyle.allCases) { s in
                Button(action: { style = s }) {
                    if s == style {
                        Label(s.rawValue, systemImage: "checkmark")
                    } else {
                        Text(s.rawValue)
                    }
                }
            }
        } label: {
            Image(systemName: "paintpalette")
                .font(.system(size: 14))
        }
        .menuStyle(.borderlessButton)
        .frame(width: 30)
        .help("切换视觉风格")
    }

    // MARK: - 计算属性
    private var draggingTime: TimeInterval {
        isDragging ? dragTime : engine.currentTime
    }

    private var progressFraction: CGFloat {
        guard engine.duration > 0 else { return 0 }
        let t = isDragging ? dragTime : engine.currentTime
        return CGFloat(max(0, min(1, t / engine.duration)))
    }

    private var styleColor: Color {
        ColorPalette.palette(for: style).accent
    }

    private var volumeIcon: String {
        if engine.volume == 0 { return "speaker.slash" }
        if engine.volume < 0.33 { return "speaker.wave.1" }
        if engine.volume < 0.66 { return "speaker.wave.2" }
        return "speaker.wave.3"
    }

    // MARK: - 工具函数
    private func timeString(_ t: TimeInterval) -> String {
        let minutes = Int(t) / 60
        let seconds = Int(t) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    private func openFile() {
        let panel = NSOpenPanel()
        panel.title = "选择音频文件"
        panel.allowedContentTypes = [.mp3, .audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            engine.loadFile(url: url)
        }
    }
}
