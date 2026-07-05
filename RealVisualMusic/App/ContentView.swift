import SwiftUI
import UniformTypeIdentifiers

/// 主界面
struct ContentView: View {
    @State private var engine = AudioEngine()
    @State private var style: VisualStyle = .wood

    var body: some View {
        VStack(spacing: 0) {
            // 频谱可视化区域
            SpectrumView(
                analyzer: engine.analyzer,
                style: style,
                palette: ColorPalette.palette(for: style)
            )
            .aspectRatio(16/9, contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // 分隔线
            Divider()

            // 播放控制栏
            PlayerControlsView(engine: engine, style: $style)
        }
        .background(ColorPalette.palette(for: style).background)
        // 拖放支持
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers: providers)
        }
        // 键盘快捷键
        .onKeyPress(.space) {
            engine.togglePlay()
            return .handled
        }
        .onKeyPress(.leftArrow) {
            engine.seek(to: max(0, engine.currentTime - 5))
            return .handled
        }
        .onKeyPress(.rightArrow) {
            engine.seek(to: min(engine.duration, engine.currentTime + 5))
            return .handled
        }
        // 菜单通知
        .onReceive(NotificationCenter.default.publisher(for: .togglePlay)) { _ in
            engine.togglePlay()
        }
        .onReceive(NotificationCenter.default.publisher(for: .seekBackward)) { _ in
            engine.seek(to: max(0, engine.currentTime - 5))
        }
        .onReceive(NotificationCenter.default.publisher(for: .seekForward)) { _ in
            engine.seek(to: min(engine.duration, engine.currentTime + 5))
        }
        .onReceive(NotificationCenter.default.publisher(for: .changeStyle)) { notification in
            if let newStyle = notification.userInfo?["style"] as? VisualStyle {
                style = newStyle
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .loadFile)) { notification in
            if let url = notification.userInfo?["url"] as? URL {
                engine.loadFile(url: url)
                engine.play()
            }
        }
    }

    // MARK: - 拖放处理
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        let loadBlock: (Data?, Error?) -> Void = { data, error in
            guard let data = data as? Data else { return }

            // 尝试从 Data 直接解析 URL
            if let url = URL(dataRepresentation: data, relativeTo: nil) {
                let ext = url.pathExtension.lowercased()
                guard ["mp3", "wav", "aac", "m4a", "flac", "ogg"].contains(ext) else { return }
                DispatchQueue.main.async {
                    engine.loadFile(url: url)
                    engine.play()
                }
                return
            }

            // 尝试从字符串解析
            if let urlString = String(data: data, encoding: .utf8),
               let url = URL(string: urlString) {
                let ext = url.pathExtension.lowercased()
                guard ["mp3", "wav", "aac", "m4a", "flac", "ogg"].contains(ext) else { return }
                DispatchQueue.main.async {
                    engine.loadFile(url: url)
                    engine.play()
                }
            }
        }

        if provider.hasItemConformingToTypeIdentifier(UTType.audio.identifier) ||
            provider.hasItemConformingToTypeIdentifier(UTType.mp3.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil, completionHandler: loadBlock)
            return true
        }

        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil, completionHandler: loadBlock)
        return true
    }
}
