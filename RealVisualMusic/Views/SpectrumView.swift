import SwiftUI

/// 频谱可视化核心视图
/// 使用 TimelineView + Canvas 实现 60fps 实时绘制
struct SpectrumView: View {
    let analyzer: FFTAnalyzer
    let style: VisualStyle
    let palette: ColorPalette

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                drawSpectrum(context: context, size: size, date: timeline.date)
            }
        }
        .background(palette.background)
        // 暖色效果叠加
        .modifier(WarmEffectModifier(style: style, isBeat: analyzer.isBeat))
        // CRT 效果叠加
        .modifier(CRTEffectModifier(style: style))
        // 节拍闪烁
        .overlay {
            if analyzer.isBeat {
                palette.accent.opacity(0.08)
                    .allowsHitTesting(false)
            }
        }
    }

    // MARK: - 频谱绘制
    private func drawSpectrum(context: GraphicsContext, size: CGSize, date: Date) {
        let bands = analyzer.smoothedBands
        let peaks = analyzer.peakHold
        let rms = analyzer.currentRMS

        guard !bands.isEmpty else {
            drawIdleScreen(context: context, size: size, date: date)
            return
        }

        let w = size.width
        let h = size.height

        // 布局参数
        let marginX: CGFloat = 30
        let marginBottom: CGFloat = 35
        let marginTop: CGFloat = 50
        let barAreaW = w - 2 * marginX
        let barAreaH = h - marginTop - marginBottom
        let barCount = bands.count
        let gap: CGFloat = 3
        let barW = max(2, (barAreaW - CGFloat(barCount - 1) * gap) / CGFloat(barCount))
        let radius = min(barW / 2, 4)

        // 背景参考线
        for frac: CGFloat in [0.25, 0.5, 0.75, 1.0] {
            let y = h - marginBottom - frac * barAreaH
            let lineColor = palette.wave.opacity(0.15)
            context.stroke(
                Path { p in
                    p.move(to: CGPoint(x: marginX, y: y))
                    p.addLine(to: CGPoint(x: w - marginX, y: y))
                },
                with: .color(lineColor),
                lineWidth: 1
            )
        }

        // 频谱柱
        for i in 0..<barCount {
            let val = CGFloat(bands[i])
            let peakVal = CGFloat(i < peaks.count ? peaks[i] : 0)

            let x = marginX + CGFloat(i) * (barW + gap) + gap / 2
            let barH = max(2, val * barAreaH)
            let yTop = h - marginBottom - barH
            let yBot = h - marginBottom

            // 渐变填充
            let barColor = palette.gradientColor(value: Float(val))
            let barRect = CGRect(x: x, y: yTop, width: barW, height: barH)
            context.fill(
                Path(roundedRect: barRect, cornerRadius: radius),
                with: .color(barColor)
            )

            // 峰值指示条
            let peakY = h - marginBottom - peakVal * barAreaH
            let peakRect = CGRect(x: x, y: peakY - 2, width: barW, height: 2)
            context.fill(
                Path(roundedRect: peakRect, cornerRadius: 1),
                with: .color(palette.barPeak)
            )
        }

        // 顶部 RMS 波形
        let waveCenter = marginTop - 15
        let waveAmplitude = max(2, CGFloat(rms) * 600)
        let wavePhase = date.timeIntervalSinceReferenceDate * 2.0
        var wavePoints: [CGPoint] = []
        for px in stride(from: marginX, to: w - marginX, by: 2) {
            let t = (px - marginX) / max(1, w - 2 * marginX)
            let y = CGFloat(waveCenter) + waveAmplitude * sin(t * 6 * .pi + CGFloat(rms) * 30 + CGFloat(wavePhase))
            wavePoints.append(CGPoint(x: px, y: y))
        }
        if wavePoints.count > 1 {
            context.stroke(
                Path { p in
                    p.move(to: wavePoints[0])
                    for pt in wavePoints.dropFirst() {
                        p.addLine(to: pt)
                    }
                },
                with: .color(palette.wave),
                lineWidth: 2
            )
        }

        // 底部装饰线
        let decoY = h - marginBottom + 8
        context.stroke(
            Path { p in
                p.move(to: CGPoint(x: marginX, y: decoY))
                p.addLine(to: CGPoint(x: w - marginX, y: decoY))
            },
            with: .color(palette.wave.opacity(0.6)),
            lineWidth: 1
        )

        // 底部小圆点装饰
        let dotY = decoY + 8
        for dx in stride(from: CGFloat(0), to: w - 2 * marginX, by: 12) {
            let dotX = marginX + dx
            let brightness = 0.3 + 0.7 * (dx / max(1, w - 2 * marginX))
            let dotColor = blendColors(palette.background, palette.accent,
                                       t: brightness * CGFloat(rms) * 3)
            context.fill(
                Path(ellipseIn: CGRect(x: dotX - 1, y: dotY - 1, width: 2, height: 2)),
                with: .color(dotColor)
            )
        }

        // 风格名称文字
        let styleName = style.rawValue
        let text = Text(styleName)
            .font(.monospacedSystemFont(size: 10, weight: .regular))
            .foregroundStyle(palette.text.opacity(0.6))
        context.draw(text, at: CGPoint(x: marginX + 50, y: h - 16))
    }

    // MARK: - 待机画面
    private func drawIdleScreen(context: GraphicsContext, size: CGSize, date: Date) {
        let w = size.width
        let h = size.height
        let phase = date.timeIntervalSinceReferenceDate

        // 静态频谱柱（微弱呼吸效果）
        let barCount = 32
        let marginX: CGFloat = 30
        let marginBottom: CGFloat = 35
        let marginTop: CGFloat = 50
        let barAreaH = h - marginTop - marginBottom
        let gap: CGFloat = 3
        let barW = max(2, (w - 2 * marginX - CGFloat(barCount - 1) * gap) / CGFloat(barCount))

        for i in 0..<barCount {
            let breath = 0.03 + 0.02 * sin(phase * 0.5 + Double(i) * 0.3)
            let barH = max(2, CGFloat(breath) * barAreaH)
            let x = marginX + CGFloat(i) * (barW + gap) + gap / 2
            let yTop = h - marginBottom - barH

            context.fill(
                Path(roundedRect: CGRect(x: x, y: yTop, width: barW, height: barH), cornerRadius: 2),
                with: .color(palette.barLow.opacity(0.5))
            )
        }

        // 提示文字
        let hint = Text("拖入 MP3 文件或点击打开")
            .font(.system(size: 16, weight: .light))
            .foregroundStyle(palette.text.opacity(0.4))
        context.draw(hint, at: CGPoint(x: w / 2, y: h / 2))
    }

    // MARK: - 工具函数
    private func blendColors(_ c1: Color, _ c2: Color, t: CGFloat) -> Color {
        let t = max(0, min(1, t))
        let u1 = c1.nsColor
        let u2 = c2.nsColor
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        u1.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        u2.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return Color(
            red:   r1 + (r2 - r1) * t,
            green: g1 + (g2 - g1) * t,
            blue:  b1 + (b2 - b1) * t,
            opacity: a1 + (a2 - a1) * t
        )
    }
}

// MARK: - Color 扩展
extension Color {
    var nsColor: NSColor {
        NSColor(self)
    }
}
