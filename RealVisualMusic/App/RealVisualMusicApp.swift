import SwiftUI

@main
struct RealVisualMusicApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 960, height: 580)
        .commands {
            // 自定义菜单
            CommandGroup(replacing: .newItem) {
                Button("打开音频文件...") {
                    openFileFromMenu()
                }
                .keyboardShortcut("o")
            }

            CommandMenu("播放") {
                Button("播放/暂停") {
                    // 通过通知中心转发（简单方案）
                    NotificationCenter.default.post(name: .togglePlay, object: nil)
                }
                .keyboardShortcut(.space, modifiers: [])

                Button("快退 5 秒") {
                    NotificationCenter.default.post(name: .seekBackward, object: nil)
                }
                .keyboardShortcut(.leftArrow, modifiers: [])

                Button("快进 5 秒") {
                    NotificationCenter.default.post(name: .seekForward, object: nil)
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
            }

            CommandMenu("视觉风格") {
                ForEach(VisualStyle.allCases) { s in
                    Button(s.rawValue) {
                        NotificationCenter.default.post(
                            name: .changeStyle,
                            object: nil,
                            userInfo: ["style": s]
                        )
                    }
                }
            }
        }
    }

    private func openFileFromMenu() {
        let panel = NSOpenPanel()
        panel.title = "选择音频文件"
        panel.allowedContentTypes = [.mp3, .audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            NotificationCenter.default.post(name: .loadFile, object: nil, userInfo: ["url": url])
        }
    }
}

// MARK: - 通知名称
extension Notification.Name {
    static let togglePlay    = Notification.Name("togglePlay")
    static let seekBackward  = Notification.Name("seekBackward")
    static let seekForward   = Notification.Name("seekForward")
    static let changeStyle   = Notification.Name("changeStyle")
    static let loadFile      = Notification.Name("loadFile")
}
