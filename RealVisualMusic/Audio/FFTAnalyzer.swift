import Foundation
import Accelerate
import Observation

/// 实时 FFT 频谱分析器
/// 接收 PCM 采样 → FFT → 频段压缩 → RMS → 节拍检测 → 平滑输出
/// 线程安全：process() 从音频回调线程调用，输出属性通过锁保护
@Observable
final class FFTAnalyzer {

    // MARK: - 公开输出（供视图读取，主线程安全）
    var smoothedBands: [Float] = []
    var peakHold: [Float] = []
    var currentRMS: Float = 0
    var isBeat: Bool = false

    // MARK: - 配置
    let bandCount: Int
    private let fftSize: Int = 2048
    private let smoothingFactor: Float = 0.35
    private let peakDecay: Float = 0.02

    // MARK: - FFT 内部状态
    private let log2n: vDSP_Length
    private let fftSetup: OpaquePointer

    // MARK: - 节拍检测内部状态
    private var energyHistory: [Float] = []
    private var lastBeatTime: TimeInterval = 0
    private let beatMinGap: TimeInterval = 0.2

    // MARK: - 采样缓冲
    private var sampleBuffer: [Float] = []

    // MARK: - 线程安全锁
    private let lock = NSLock()

    // MARK: - 内部中间状态（只在音频线程修改）
    private var _smoothedBands: [Float]
    private var _peakHold: [Float]
    private var _currentRMS: Float = 0
    private var _isBeat: Bool = false

    // MARK: - 初始化
    init(bandCount: Int = 32) {
        self.bandCount = bandCount
        self.log2n = vDSP_Length(log2(Float(fftSize)))
        self.fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))!

        self._smoothedBands = [Float](repeating: 0, count: bandCount)
        self._peakHold = [Float](repeating: 0, count: bandCount)
        self.smoothedBands = [Float](repeating: 0, count: bandCount)
        self.peakHold = [Float](repeating: 0, count: bandCount)
    }

    deinit {
        vDSP_destroy_fftsetup(fftSetup)
    }

    // MARK: - 重置
    func reset() {
        lock.lock()
        defer { lock.unlock() }

        _smoothedBands = [Float](repeating: 0, count: bandCount)
        _peakHold = [Float](repeating: 0, count: bandCount)
        _currentRMS = 0
        _isBeat = false
        energyHistory.removeAll()
        sampleBuffer.removeAll()

        smoothedBands = _smoothedBands
        peakHold = _peakHold
        currentRMS = 0
        isBeat = false
    }

    // MARK: - 主处理入口（在音频回调线程上调用）
    func process(samples: [Float], sampleRate: Float) {
        sampleBuffer.append(contentsOf: samples)

        while sampleBuffer.count >= fftSize {
            let chunk = Array(sampleBuffer[..<fftSize])
            sampleBuffer.removeFirst(fftSize / 2)

            let magnitudes = performFFT(on: chunk)
            let compressed = compressSpectrum(magnitudes)
            let rms = computeRMS(chunk)
            let beat = detectBeat(rms: rms)

            updateVisuals(bands: compressed, rms: rms, beat: beat)
        }

        // 将内部状态同步到公开属性（加锁）
        publishState()
    }

    // MARK: - 状态发布（线程安全）
    private func publishState() {
        lock.lock()
        smoothedBands = _smoothedBands
        peakHold = _peakHold
        currentRMS = _currentRMS
        isBeat = _isBeat
        lock.unlock()
    }

    // MARK: - FFT
    private func performFFT(on samples: [Float]) -> [Float] {
        let n = fftSize
        let halfN = n / 2

        // 1. Hanning 窗
        var windowed = [Float](repeating: 0, count: n)
        var window = [Float](repeating: 0, count: n)
        vDSP_hann_window(&window, vDSP_Length(n), Int32(vDSP_HANN_NORM))
        var inputSamples = samples
        vDSP_vmul(inputSamples, 1, window, 1, &windowed, 1, vDSP_Length(n))

        // 2. 打包为 split complex
        var realPart = [Float](repeating: 0, count: halfN)
        var imagPart = [Float](repeating: 0, count: halfN)

        windowed.withUnsafeBufferPointer { inputBP in
            inputBP.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: halfN) { complexPtr in
                var splitComplex = DSPSplitComplex(realp: &realPart, imagp: &imagPart)
                vDSP_ctoz(complexPtr, 2, &splitComplex, 1, vDSP_Length(halfN))
            }
        }

        // 3. FFT
        var splitComplex = DSPSplitComplex(realp: &realPart, imagp: &imagPart)
        vDSP_fft_zrip(fftSetup, &splitComplex, 1, log2n, FFTDirection(FFT_FORWARD))

        // 4. 计算幅度
        var magnitudes = [Float](repeating: 0, count: halfN)
        vDSP_zvmags(&splitComplex, 1, &magnitudes, 1, vDSP_Length(halfN))

        // 5. 缩放
        var scaleFactor: Float = 2.0 / Float(n)
        vDSP_vsmul(magnitudes, 1, &scaleFactor, &magnitudes, 1, vDSP_Length(halfN))

        // 6. 取平方根得到振幅
        var amplitudes = [Float](repeating: 0, count: halfN)
        vvsqrtf(&amplitudes, magnitudes, [Int32(halfN)])

        return amplitudes
    }

    // MARK: - 频段压缩（对数尺度，低频细、高频粗）
    private func compressSpectrum(_ magnitudes: [Float]) -> [Float] {
        let n = magnitudes.count
        guard n > 0 else { return [Float](repeating: 0, count: bandCount) }

        let logBins = logSpace(from: 1, to: Float(n), count: bandCount + 1)
            .map { idx in Int(max(0, min(Float(n - 1), idx - 1))) }

        // 确保递增且不越界
        var clampedBins = logBins
        for i in 1..<clampedBins.count {
            if clampedBins[i] <= clampedBins[i - 1] {
                clampedBins[i] = clampedBins[i - 1] + 1
            }
            if clampedBins[i] >= n {
                clampedBins[i] = n - 1
            }
        }

        var compressed = [Float](repeating: 0, count: bandCount)
        for i in 0..<bandCount {
            let start = clampedBins[i]
            let end = (i + 1 < clampedBins.count) ? clampedBins[i + 1] : n
            if start < end, start < n {
                let sliceEnd = min(end, n)
                let slice = magnitudes[start..<sliceEnd]
                compressed[i] = slice.reduce(0, +) / Float(slice.count)
            }
        }

        // 归一化到 [0, 1]
        let maxVal = compressed.max() ?? 1
        if maxVal > 0 {
            for i in 0..<compressed.count {
                compressed[i] /= maxVal
            }
        }

        return compressed
    }

    /// 生成对数等间距序列
    private func logSpace(from: Float, to: Float, count: Int) -> [Float] {
        guard count > 1 else { return [from] }
        let logFrom = logf(from)
        let logTo = logf(to)
        return (0..<count).map { i in
            expf(logFrom + (logTo - logFrom) * Float(i) / Float(count - 1))
        }
    }

    // MARK: - RMS 能量
    private func computeRMS(_ samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        var sum: Float = 0
        vDSP_svesq(samples, 1, &sum, vDSP_Length(samples.count))
        return sqrtf(sum / Float(samples.count))
    }

    // MARK: - 节拍检测（能量突变法）
    private func detectBeat(rms: Float) -> Bool {
        energyHistory.append(rms)
        if energyHistory.count > 22 {
            energyHistory.removeFirst(energyHistory.count - 22)
        }

        let now = CACurrentMediaTime()
        guard now - lastBeatTime >= beatMinGap else { return false }
        guard energyHistory.count >= 4 else { return false }

        let recentAvg = energyHistory.suffix(4).reduce(0, +) / 4
        let historyAvg = energyHistory.reduce(0, +) / Float(energyHistory.count)
        let historyStd = sqrtf(
            energyHistory.map { ($0 - historyAvg) * ($0 - historyAvg) }.reduce(0, +) / Float(energyHistory.count)
        )

        let threshold = historyAvg + 1.5 * historyStd
        if recentAvg > threshold && recentAvg > 0.01 {
            lastBeatTime = now
            return true
        }
        return false
    }

    // MARK: - 平滑 + 峰值保持
    private func updateVisuals(bands: [Float], rms: Float, beat: Bool) {
        for i in 0..<bandCount {
            let target = i < bands.count ? bands[i] : 0
            _smoothedBands[i] = _smoothedBands[i] * (1 - smoothingFactor) + target * smoothingFactor

            if _smoothedBands[i] >= _peakHold[i] {
                _peakHold[i] = _smoothedBands[i]
            } else {
                _peakHold[i] = max(0, _peakHold[i] - peakDecay)
            }
        }

        _currentRMS = rms
        _isBeat = beat
    }
}
