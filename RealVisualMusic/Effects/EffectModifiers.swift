import SwiftUI

// MARK: - 暖色后处理效果
/// 复刻 Python 版 effects.py 的 WarmEffect
/// - 柔暖辉光（bloom）
/// - 暖色偏移（R 增 B 减）
/// - 柔和暗角
/// - 胶片颗粒感
struct WarmEffectModifier: ViewModifier {
    let style: VisualStyle
    let isBeat: Bool

    func body(content: Content) -> some View {
        if style.isCRT {
            // CRT 效果由 CRTEffectModifier 处理
            content
        } else {
            content
                // 柔暖辉光（bloom）
                .overlay {
                    content
                        .blur(radius: 3)
                        .opacity(0.2)
                        .allowsHitTesting(false)
                }
                // 暖色偏移
                .colorMultiply(Color(red: 1.03, green: 1.0, blue: 0.87))
                // 柔和暗角
                .overlay {
                    RadialGradient(
                        colors: [.clear, .clear, .black.opacity(0.3)],
                        center: .center,
                        startRadius: 0,
                        endRadius: 300
                    )
                    .allowsHitTesting(false)
                }
                // 微弱胶片颗粒
                .overlay {
                    NoiseOverlay(opacity: 0.03)
                        .allowsHitTesting(false)
                }
                // 节拍柔光闪烁
                .overlay {
                    if isBeat {
                        Color.orange.opacity(0.06)
                            .allowsHitTesting(false)
                    }
                }
        }
    }
}

// MARK: - CRT 后处理效果
/// 复刻 Python 版 crt.py 的 CRTEffect
/// - 扫描线
/// - 暗角
/// - 磷光辉光
/// - 色散
struct CRTEffectModifier: ViewModifier {
    let style: VisualStyle

    func body(content: Content) -> some View {
        if style.isCRT {
            content
                // 磷光辉光
                .overlay {
                    content
                        .blur(radius: 1.5)
                        .opacity(0.3)
                        .allowsHitTesting(false)
                }
                // 色散效果（红蓝偏移用 colorMultiply 模拟）
                .colorMultiply(Color(red: 0.9, green: 1.0, blue: 0.9))
                // 扫描线叠加
                .overlay {
                    ScanlineOverlay()
                        .opacity(0.25)
                        .allowsHitTesting(false)
                }
                // CRT 暗角（更强）
                .overlay {
                    RadialGradient(
                        colors: [.clear, .clear, .black.opacity(0.45)],
                        center: .center,
                        startRadius: 0,
                        endRadius: 300
                    )
                    .allowsHitTesting(false)
                }
                // 高反差（增加对比度）
                .contrast(1.15)
                // CRT 绿色调
                .saturation(0.85)
        } else {
            content
        }
    }
}

// MARK: - 扫描线叠加层
struct ScanlineOverlay: View {
    var body: some View {
        Canvas { context, size in
            let gap: CGFloat = 2
            for y in stride(from: CGFloat(0), to: size.height, by: gap) {
                context.fill(
                    Path(CGRect(x: 0, y: y, width: size.width, height: 1)),
                    with: .color(.black)
                )
            }
        }
    }
}

// MARK: - 噪声叠加层（胶片颗粒）
struct NoiseOverlay: View {
    let opacity: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 8.0, paused: false)) { _ in
            Canvas { context, size in
                // 伪随机噪点（基于位置，避免每帧全随机导致闪烁）
                let scale: CGFloat = 4
                let cols = Int(size.width / scale)
                let rows = Int(size.height / scale)

                for row in 0..<rows {
                    for col in 0..<cols {
                        let hash = simpleHash(row: row, col: col)
                        if hash < 0.3 {  // 只绘制 30% 的噪点
                            let x = CGFloat(col) * scale
                            let y = CGFloat(row) * scale
                            let brightness = CGFloat(hash)
                            context.fill(
                                Path(CGRect(x: x, y: y, width: scale, height: scale)),
                                with: .color(.white.opacity(brightness * opacity))
                            )
                        }
                    }
                }
            }
        }
        .compositingOperation(.overlay)
    }

    /// 简单哈希，产生确定性伪随机值
    private func simpleHash(row: Int, col: Int) -> Double {
        let a = Double(row &* 2654435761)
        let b = Double(col &* 2246822519)
        let v = (a + b).truncatingRemainder(dividingBy: 1.0)
        return abs(v)
    }
}
