import SwiftUI

// MARK: - 视觉风格枚举
enum VisualStyle: String, CaseIterable, Identifiable {
    case warm  = "温润琥珀"
    case wood  = "经典暖木"
    case cream = "奶白收音机"
    case crt   = "硬核CRT"

    var id: String { rawValue }

    var isCRT: Bool { self == .crt }
}

// MARK: - 配色方案
/// 完全复刻 Python 版 renderer.py 的三套暖色调色板
struct ColorPalette {
    let barLow: Color      // 低能量频段色
    let barMid: Color      // 中能量频段色
    let barHigh: Color     // 高能量频段色
    let barPeak: Color     // 峰值指示条色
    let background: Color  // 背景色
    let wave: Color        // 波形线色
    let text: Color        // 文字色
    let accent: Color      // 强调色（节拍闪烁）
    let glow: Color        // 辉光色

    // RGB 值完全对应 Python 版
    static let warm = ColorPalette(
        barLow:     Color(red: 62/255,  green: 39/255,  blue: 18/255),
        barMid:     Color(red: 210/255, green: 145/255, blue: 50/255),
        barHigh:    Color(red: 255/255, green: 210/255, blue: 120/255),
        barPeak:    Color(red: 255/255, green: 235/255, blue: 180/255),
        background: Color(red: 18/255,  green: 12/255,  blue: 8/255),
        wave:       Color(red: 200/255, green: 150/255, blue: 70/255),
        text:       Color(red: 180/255, green: 140/255, blue: 80/255),
        accent:     Color(red: 190/255, green: 80/255,  blue: 30/255),
        glow:       Color(red: 120/255, green: 80/255,  blue: 30/255)
    )

    static let wood = ColorPalette(
        barLow:     Color(red: 45/255,  green: 28/255,  blue: 16/255),
        barMid:     Color(red: 170/255, green: 100/255, blue: 40/255),
        barHigh:    Color(red: 230/255, green: 175/255, blue: 90/255),
        barPeak:    Color(red: 255/255, green: 220/255, blue: 160/255),
        background: Color(red: 22/255,  green: 14/255,  blue: 8/255),
        wave:       Color(red: 180/255, green: 120/255, blue: 50/255),
        text:       Color(red: 160/255, green: 120/255, blue: 60/255),
        accent:     Color(red: 180/255, green: 70/255,  blue: 25/255),
        glow:       Color(red: 100/255, green: 65/255,  blue: 25/255)
    )

    static let cream = ColorPalette(
        barLow:     Color(red: 80/255,  green: 60/255,  blue: 40/255),
        barMid:     Color(red: 180/255, green: 130/255, blue: 60/255),
        barHigh:    Color(red: 240/255, green: 200/255, blue: 130/255),
        barPeak:    Color(red: 255/255, green: 240/255, blue: 200/255),
        background: Color(red: 35/255,  green: 28/255,  blue: 20/255),
        wave:       Color(red: 200/255, green: 155/255, blue: 75/255),
        text:       Color(red: 170/255, green: 135/255, blue: 75/255),
        accent:     Color(red: 190/255, green: 80/255,  blue: 30/255),
        glow:       Color(red: 130/255, green: 90/255,  blue: 40/255)
    )

    /// CRT 配色：在 warm 基础上微调，偏冷偏绿
    static let crt = ColorPalette(
        barLow:     Color(red: 10/255,  green: 40/255,  blue: 20/255),
        barMid:     Color(red: 30/255,  green: 200/255, blue: 80/255),
        barHigh:    Color(red: 120/255, green: 255/255, blue: 140/255),
        barPeak:    Color(red: 180/255, green: 255/255, blue: 200/255),
        background: Color(red: 5/255,   green: 8/255,   blue: 5/255),
        wave:       Color(red: 50/255,  green: 180/255, blue: 80/255),
        text:       Color(red: 60/255,  green: 160/255, blue: 80/255),
        accent:     Color(red: 100/255, green: 255/255, blue: 120/255),
        glow:       Color(red: 40/255,  green: 120/255, blue: 60/255)
    )

    static func palette(for style: VisualStyle) -> ColorPalette {
        switch style {
        case .warm:  return .warm
        case .wood:  return .wood
        case .cream: return .cream
        case .crt:   return .crt
        }
    }

    // MARK: - 渐变色计算
    /// 根据能量值 [0, 1] 计算三段渐变色
    func gradientColor(value: Float) -> Color {
        let t = CGFloat(max(0, min(1, value)))
        if t < 0.5 {
            return blendColor(from: barLow, to: barMid, t: t * 2)
        } else {
            return blendColor(from: barMid, to: barHigh, t: (t - 0.5) * 2)
        }
    }

    /// 线性插值两色
    private func blendColor(from c1: Color, to c2: Color, t: CGFloat) -> Color {
        let u1 = c1.nsColor
        let u2 = c2.nsColor
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        u1.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        u2.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return Color(
            red:   r1 + (r2 - r1) * t,
            green: g1 + (g2 - g1) * t,
            blue:  b1 + (b2 - b1) * t
        )
    }
}
