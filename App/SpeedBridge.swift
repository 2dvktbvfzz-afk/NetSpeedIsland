import Foundation
import ActivityKit
import Combine

/// 采样 + 灵动岛刷新
/// 省电策略：
///  1. 自适应间隔：有流量 1 秒、没流量自动降到 3 秒
///  2. Timer 带 tolerance，交给系统合并唤醒
///  3. 数值几乎没变化时，不调用 activity.update()（省掉跨进程刷新）
///  4. 主界面文字没变就不发 @Published（省掉 SwiftUI 重绘）
@MainActor
final class SpeedBridge: ObservableObject {

    @Published private(set) var downText = "0 B/s"
    @Published private(set) var upText = "0 B/s"
    @Published private(set) var isRunning = false
    @Published private(set) var liveActivityState = "未启动"
    /// 最近一次采样成功的时间，用来判断后台有没有被系统挂起
    @Published private(set) var lastUpdate = "—"
    @Published private(set) var logPath = ""
    /// 上一次 tick 与这次之间的空档；>10 秒说明进程在后台被挂起过
    @Published private(set) var lastGap = "正常"

    private let monitor = SpeedMonitor()
    private let audio = KeepAliveAudio()
    private var timer: Timer?
    private var activity: Activity<SpeedActivityAttributes>?

    private var currentInterval: TimeInterval = 0
    private var lastDown: Double = 0
    private var lastUp: Double = 0
    private var lastKey = ""
    private var idleCount = 0
    private var logCounter = 0
    private var lastTickTime: Date?
    private let clock: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    private let busyInterval: TimeInterval = 1.0     // 有流量
    private let idleInterval: TimeInterval = 3.0     // 基本没流量
    private let idleToSlow = 5                       // 连续 5 次空闲才降频

    // MARK: - 控制

    func start() {
        guard !isRunning else { return }
        isRunning = true
        idleCount = 0
        lastDown = 0
        lastUp = 0
        lastKey = ""

        _ = monitor.sample()        // 先建立基线，避免第一帧爆一个巨大值
        audio.start()
        requestActivity()
        reschedule(busyInterval)
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        timer?.invalidate()
        timer = nil
        currentInterval = 0
        audio.stop()

        Task {
            await activity?.end(nil, dismissalPolicy: .immediate)
            activity = nil
            liveActivityState = "未启动"
        }
    }

    func toggle() {
        isRunning ? stop() : start()
    }

    /// 前后台切换时补一次：确保静音音频还在播放，App 才不会被系统挂起
    func refreshAudio() {
        guard isRunning else { return }
        audio.restartIfNeeded()
    }

    // MARK: - Live Activity

    private func requestActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            liveActivityState = "系统未开启实时活动"
            return
        }
        let attrs = SpeedActivityAttributes(startedAt: Date())
        let state = SpeedActivityAttributes.ContentState(
            down: "0 B/s", up: "0 B/s",
            downValue: 0, upValue: 0, sampledAt: Date()
        )
        do {
            activity = try Activity.request(
                attributes: attrs,
                content: .init(state: state, staleDate: nil),
                pushType: nil
            )
            liveActivityState = "灵动岛运行中"
        } catch {
            liveActivityState = "启动失败: \(error.localizedDescription)"
        }
    }

    // MARK: - 定时器

    private func reschedule(_ interval: TimeInterval) {
        guard interval != currentInterval else { return }
        currentInterval = interval
        timer?.invalidate()

        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        // 允许系统把多次唤醒合并，明显省电
        t.tolerance = interval * 0.2
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        let now = Date()
        if let prev = lastTickTime {
            let gap = now.timeIntervalSince(prev)
            if gap > 10 { lastGap = "中断 \(Int(gap)) 秒" }
        }
        lastTickTime = now

        // 自愈：音频被系统停了就重新拉起来；灵动岛被系统收掉就重新申请
        audio.tick()
        if isRunning, activity == nil {
            requestActivity()
        }

        let (down, up) = monitor.sample()

        let dText = SpeedMonitor.format(down)
        let uText = SpeedMonitor.format(up)
        markAlive(down: dText, up: uText)

        // 主界面：文字变了才刷新
        if dText != downText { downText = dText }
        if uText != upText { upText = uText }

        // 灵动岛：文字变化，或速率变化超过 15% / 2KB 才推
        let key = dText + "|" + uText
        let bigChange =
            abs(down - lastDown) > max(lastDown * 0.15, 2048) ||
            abs(up - lastUp) > max(lastUp * 0.15, 2048)

        if key != lastKey || bigChange {
            lastKey = key
            lastDown = down
            lastUp = up
            push(down: dText, up: uText, downValue: down, upValue: up)
        }

        // 自适应降频
        if down + up < 1024 {
            idleCount += 1
            if idleCount >= idleToSlow { reschedule(idleInterval) }
        } else {
            idleCount = 0
            reschedule(busyInterval)
        }
    }

    /// 记录"还活着"的时间点：灵动岛停住时，回 App 看这个值就知道进程有没有被挂起
    private func markAlive(down: String, up: String) {
        lastUpdate = clock.string(from: Date())
        logCounter += 1
        guard logCounter % 30 == 0 else { return }

        let url = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("speed.log")
        logPath = url.path
        let line = "\(Date())  \(down)  \(up)\n"
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(line.data(using: .utf8) ?? Data())
            try? handle.close()
        } else {
            try? line.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private func push(down: String, up: String, downValue: Double, upValue: Double) {
        guard let current = activity else { return }
        let state = SpeedActivityAttributes.ContentState(
            down: down, up: up,
            downValue: downValue, upValue: upValue,
            sampledAt: Date()
        )
        Task {
            await current.update(.init(state: state, staleDate: Date().addingTimeInterval(300)))
        }
    }
}
