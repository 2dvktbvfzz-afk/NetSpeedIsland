import Foundation

/// 通过 getifaddrs 读取各网卡的累计收发字节数，做差得到实时速率。
/// 不需要任何特殊权限（Network Extension 也不用）。
final class SpeedMonitor {

    private var lastIn: UInt64 = 0
    private var lastOut: UInt64 = 0
    private var lastTime: TimeInterval = 0
    private let lock = NSLock()

    /// 返回 (下载 B/s, 上传 B/s)
    func sample() -> (down: Double, up: Double) {
        lock.lock()
        defer { lock.unlock() }

        let (inB, outB) = Self.totals()
        let now = Date().timeIntervalSince1970

        defer {
            lastIn = inB
            lastOut = outB
            lastTime = now
        }

        // 第一次采样，只记录基线
        guard lastTime > 0 else { return (0, 0) }

        let dt = now - lastTime
        guard dt > 0.001 else { return (0, 0) }

        // 计数器回绕（重启/切换网络）时直接重置
        let dIn  = inB  >= lastIn  ? Double(inB  - lastIn)  : 0
        let dOut = outB >= lastOut ? Double(outB - lastOut) : 0

        return (dIn / dt, dOut / dt)
    }

    private static func totals() -> (UInt64, UInt64) {
        var inBytes: UInt64 = 0
        var outBytes: UInt64 = 0

        var addrs: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addrs) == 0, let head = addrs else { return (0, 0) }
        defer { freeifaddrs(addrs) }

        var cursor: UnsafeMutablePointer<ifaddrs>? = head
        while let ia = cursor {
            defer { cursor = ia.pointee.ifa_next }

            guard let addr = ia.pointee.ifa_addr,
                  addr.pointee.sa_family == UInt8(AF_LINK) else { continue }

            let name = String(cString: ia.pointee.ifa_name)
            // 只统计物理网络：Wi-Fi(en*) 和 蜂窝(pdp_ip*)，排除 lo0 / utun / awdl 等
            guard name.hasPrefix("en") || name.hasPrefix("pdp_ip") else { continue }

            guard let raw = ia.pointee.ifa_data else { continue }
            let data = raw.assumingMemoryBound(to: if_data.self).pointee
            inBytes  &+= UInt64(data.ifi_ibytes)
            outBytes &+= UInt64(data.ifi_obytes)
        }

        return (inBytes, outBytes)
    }

    /// 字节数格式化成人类可读
    static func format(_ bytesPerSecond: Double) -> String {
        guard bytesPerSecond.isFinite, bytesPerSecond >= 0 else { return "0 B/s" }
        let units = ["B/s", "KB/s", "MB/s", "GB/s"]
        var value = bytesPerSecond
        var idx = 0
        while value >= 1024, idx < units.count - 1 {
            value /= 1024
            idx += 1
        }
        if idx == 0 {
            return String(format: "%.0f %@", value, units[idx])
        }
        return String(format: value >= 100 ? "%.0f %@" : "%.2f %@", value, units[idx])
    }
}
