import Foundation
import ActivityKit

/// 灵动岛 Live Activity 的数据模型（App 与 Widget 共用）
struct SpeedActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// 下载速度的显示文本，比如 "2.31 MB/s"
        var down: String
        /// 上传速度的显示文本
        var up: String
        /// 下载速度数值（Byte/s），给图形用
        var downValue: Double
        /// 上传速度数值（Byte/s）
        var upValue: Double
        /// 采样时间
        var sampledAt: Date
    }

    /// 活动开始时间，用来算已运行时长
    var startedAt: Date
}
