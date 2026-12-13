import AVFoundation

/// 后台保活：输出一路"全 0"的音频流。
///
/// 优化点：
///  - 用 AVAudioSourceNode 直接输出静音，不再调度音频缓冲区，CPU 占用接近 0
///  - 采样率 8 kHz、单声道，数据量最小
///  - 会话用 .mixWithOthers，不打断用户正在听的音乐，也不会出声
final class KeepAliveAudio {

    private let engine = AVAudioEngine()
    private var source: AVAudioSourceNode?
    private var running = false

    func start() {
        guard !running else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            guard let format = AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1) else {
                return
            }

            let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
                let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
                for buffer in buffers {
                    guard let data = buffer.mData else { continue }
                    let bytes = Int(buffer.mDataByteSize)
                    data.assumingMemoryBound(to: UInt8.self).update(repeating: 0, count: bytes)
                }
                return noErr
            }

            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = 0.0
            source = node

            try engine.start()
            running = true
        } catch {
            NSLog("KeepAliveAudio start failed: \(error.localizedDescription)")
        }
    }

    func stop() {
        guard running else { return }
        engine.stop()
        if let node = source {
            engine.disconnectNodeOutput(node)
            engine.detach(node)
        }
        source = nil
        running = false
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
