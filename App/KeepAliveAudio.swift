import AVFoundation

/// 后台保活：用 AVAudioEngine 连续输出极低电平的宽带噪声。
///
/// 为什么不播放"静音"：
///   全 0 波形会被 iOS 判定为"没有真正在播放"，App 后台会被挂起。
///   这里生成 -62 dBFS 左右的白噪声（振幅 0.0008）：
///     · 能量不为零，系统认定音频会话处于活跃播放状态
///     · 手机扬声器上完全听不出（比环境噪声低得多）
final class KeepAliveAudio {

    private let engine = AVAudioEngine()
    private var node: AVAudioPlayerNode?
    private var observers: [NSObjectProtocol] = []
    private var wanted = false

    private let amplitude: Float = 0.0008   // ≈ -62 dBFS

    init() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil, queue: .main
        ) { [weak self] note in
            guard
                let info = note.userInfo,
                let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                let type = AVAudioSession.InterruptionType(rawValue: raw)
            else { return }
            if type == .ended { self?.restartIfNeeded() }
        })
        observers.append(center.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.restartIfNeeded()
        })
        observers.append(center.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine, queue: .main
        ) { [weak self] _ in
            self?.restartIfNeeded()
        })
    }

    deinit {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    /// 供 UI / 自愈逻辑查询
    var isPlaying: Bool {
        engine.isRunning && (node?.isPlaying ?? false)
    }

    func start() {
        wanted = true
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            try prepare()
            if !engine.isRunning { try engine.start() }
            node?.play()
        } catch {
            NSLog("KeepAliveAudio start failed: \(error.localizedDescription)")
        }
    }

    func restartIfNeeded() {
        guard wanted else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            try prepare()
            if !engine.isRunning { try engine.start() }
            if node?.isPlaying != true { node?.play() }
        } catch {
            NSLog("KeepAliveAudio restart failed: \(error.localizedDescription)")
        }
    }

    /// 轻量心跳，定时器每轮调用
    func tick() {
        guard wanted else { return }
        if !isPlaying { restartIfNeeded() }
    }

    func stop() {
        wanted = false
        node?.stop()
        if engine.isRunning { engine.stop() }
        try? AVAudioSession.sharedInstance()
            .setActive(false, options: [.notifyOthersOnDeactivation])
    }

    // MARK: - 构建

    private func prepare() throws {
        if node != nil { return }

        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
        let frames = AVAudioFrameCount(44_100 * 2)   // 2 秒，循环播放

        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
            throw NSError(domain: "KeepAliveAudio", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "buffer alloc failed"])
        }
        buffer.frameLength = frames

        if let channels = buffer.floatChannelData {
            for c in 0..<Int(format.channelCount) {
                let p = channels[c]
                for i in 0..<Int(frames) {
                    p[i] = amplitude * Float.random(in: -1...1)
                }
            }
        }

        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        player.scheduleBuffer(buffer, at: nil, options: [.loops], completionHandler: nil)
        node = player
    }
}
