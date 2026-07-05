import Foundation
import AVFoundation
import Observation

/// 音频引擎：基于 AVAudioEngine 实现播放与实时 PCM 采样
@Observable
final class AudioEngine {

    // MARK: - 公开状态
    var isPlaying = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var fileName: String = ""
    var isLoaded = false
    var volume: Float = 0.8 {
        didSet { playerNode.volume = volume }
    }

    // MARK: - 内部组件
    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private var audioFile: AVAudioFile?
    private var updateTimer: Timer?
    private var seekOffset: TimeInterval = 0

    /// FFT 分析器（公开，供视图订阅）
    let analyzer = FFTAnalyzer()

    // MARK: - 初始化
    init() {
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: nil)
        playerNode.volume = volume
    }

    deinit {
        stop()
        engine.detach(playerNode)
    }

    // MARK: - 文件加载
    func loadFile(url: URL) {
        stop()

        do {
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing { url.stopAccessingSecurityScopedResource() }
            }

            audioFile = try AVAudioFile(forReading: url)
            duration = Double(audioFile!.length) / audioFile!.processingFormat.sampleRate
            fileName = url.deletingPathExtension().lastPathComponent
            isLoaded = true
            currentTime = 0
            seekOffset = 0

            print("✅ 加载成功: \(fileName) | 时长: \(String(format: "%.1f", duration))s")
        } catch {
            print("❌ 加载失败: \(error.localizedDescription)")
        }
    }

    // MARK: - 播放控制
    func play() {
        guard isLoaded, let audioFile else { return }

        do {
            if !engine.isRunning {
                try engine.start()
            }

            let startFrame = AVAudioFramePosition(seekOffset * audioFile.processingFormat.sampleRate)
            let remaining = AVAudioFrameCount(audioFile.length - startFrame)

            if remaining > 0 {
                playerNode.scheduleSegment(
                    audioFile,
                    startingFrame: startFrame,
                    frameCount: remaining,
                    at: nil,
                    completionHandler: { [weak self] _ in
                        Task { @MainActor in
                            self?.handlePlaybackFinished()
                        }
                    }
                )
            }

            installTap()
            playerNode.play()
            isPlaying = true
            startTimer()
        } catch {
            print("❌ 播放失败: \(error.localizedDescription)")
        }
    }

    func pause() {
        seekOffset = currentPlaybackTime
        playerNode.pause()
        isPlaying = false
        stopTimer()
    }

    func stop() {
        playerNode.stop()
        removeTap()
        isPlaying = false
        seekOffset = 0
        currentTime = 0
        stopTimer()
        analyzer.reset()
    }

    func togglePlay() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func seek(to time: TimeInterval) {
        let wasPlaying = isPlaying
        playerNode.stop()
        removeTap()

        seekOffset = max(0, min(time, duration))
        currentTime = seekOffset

        if wasPlaying {
            play()
        }
    }

    // MARK: - 实时时间追踪
    private var currentPlaybackTime: TimeInterval {
        guard let nodeTime = playerNode.lastRenderTime,
              let playerTime = playerNode.playerTime(forNodeTime: nodeTime) else {
            return seekOffset
        }
        return seekOffset + Double(playerTime.sampleTime) / playerTime.sampleRate
    }

    private func startTimer() {
        stopTimer()
        updateTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isPlaying else { return }
                self.currentTime = self.currentPlaybackTime
            }
        }
    }

    private func stopTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
    }

    @MainActor
    private func handlePlaybackFinished() {
        guard isPlaying else { return }
        isPlaying = false
        seekOffset = 0
        currentTime = 0
        stopTimer()
        analyzer.reset()
    }

    // MARK: - 音频采样 Tap
    private func installTap() {
        removeTap()
        let format = playerNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else { return }

        playerNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self, let floatData = buffer.floatChannelData?[0] else { return }
            let frameLength = Int(buffer.frameLength)
            let samples = Array(UnsafeBufferPointer(start: floatData, count: frameLength))
            self.analyzer.process(samples: samples, sampleRate: Float(format.sampleRate))
        }
    }

    private func removeTap() {
        playerNode.removeTap(onBus: 0)
    }
}
