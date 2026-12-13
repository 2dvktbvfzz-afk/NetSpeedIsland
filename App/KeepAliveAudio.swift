import AVFoundation

/// 后台保活：循环播放一段"人耳听不见"的极低振幅音频。
///
/// 为什么不用 AVAudioEngine 输出全 0：
///   iOS 对"长时间纯静音"的进程会判定为没有真正在放音，
///   后台一锁屏就被挂起 —— 表现就是灵动岛数字停住、回 App 才恢复。
///   现在改成真实播放一个 ±1LSB 的 WAV（振幅几乎为 0，听不见），
///   系统会稳定认为是"正在播放音频"，App 就不会被挂起。
final class KeepAliveAudio {

    private var player: AVAudioPlayer?
    private var wanted = false
    private var observers: [NSObjectProtocol] = []
    // 20 Hz 次低频：手机扬声器与普通耳机都发不出，纯信号占位用
    private let volume: Float = 0.4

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
    }

    deinit {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    var isPlaying: Bool { player?.isPlaying ?? false }

    func start() {
        wanted = true
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            try ensurePlayer()
            player?.play()
        } catch {
            NSLog("KeepAliveAudio start failed: \(error.localizedDescription)")
        }
    }

    /// 从后台回到前台、或系统打断结束、或切换输出设备时，重新把播放拉起来
    func restartIfNeeded() {
        guard wanted else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            try ensurePlayer()
            if player?.isPlaying != true { player?.play() }
        } catch {
            NSLog("KeepAliveAudio restart failed: \(error.localizedDescription)")
        }
    }

    /// 轻量心跳：定时器每轮调用，只做"没在放就补一下"，不做多余操作
    func tick() {
        guard wanted else { return }
        if player?.isPlaying != true {
            restartIfNeeded()
        }
    }

    func stop() {
        wanted = false
        player?.stop()
        player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    private func ensurePlayer() throws {
        if player != nil { return }
        guard let url = Bundle.main.url(forResource: "silence", withExtension: "wav") else {
            throw NSError(domain: "KeepAliveAudio", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "silence.wav missing"])
        }
        let p = try AVAudioPlayer(contentsOf: url)
        p.numberOfLoops = -1
        p.volume = volume
        p.prepareToPlay()
        player = p
    }
}
