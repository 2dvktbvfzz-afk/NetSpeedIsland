import WidgetKit
import SwiftUI
import ActivityKit

@main
struct SpeedWidgetBundle: WidgetBundle {
    var body: some Widget {
        SpeedLiveActivity()
    }
}

struct SpeedLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpeedActivityAttributes.self) { context in
            // 锁屏 / 通知中心样式
            LockScreenView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.55))
                .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in
            DynamicIsland {
                // 展开态
                DynamicIslandExpandedRegion(.leading) {
                    metric(icon: "arrow.down",
                           value: context.state.down,
                           tint: .cyan)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    metric(icon: "arrow.up",
                           value: context.state.up,
                           tint: .orange)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text("实时网速")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.65))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 10) {
                        speedBar(value: context.state.downValue, tint: .cyan)
                        speedBar(value: context.state.upValue, tint: .orange)
                    }
                    .padding(.horizontal, 8)
                }
            } compactLeading: {
                // 紧凑态（左侧）：下载，尽量窄
                HStack(spacing: 1) {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.cyan)
                    Text(compact(context.state.downValue))
                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .fixedSize()
            } compactTrailing: {
                // 紧凑态（右侧）：上传，尽量窄
                HStack(spacing: 1) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.orange)
                    Text(compact(context.state.upValue))
                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .fixedSize()
            } minimal: {
                // 极简态
                Text(compact(context.state.downValue))
                    .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.cyan)
            }
            .widgetURL(URL(string: "netspeedisland://open"))
            .keylineTint(.cyan)
        }
    }

    // MARK: - 小组件

    private func metric(icon: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tint)
                Text(value)
                    .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
            }
        }
    }

    private func speedBar(value: Double, tint: Color) -> some View {
        // 10 MB/s 视为满格
        let ratio = min(max(value / (10 * 1024 * 1024), 0.02), 1.0)
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(tint.opacity(0.9))
                    .frame(width: geo.size.width * ratio)
            }
        }
        .frame(height: 5)
    }

    /// 紧凑显示，最多 4 个字符：0 / 950 / 9.9K / 512K / 2.3M / 120M
    private func compact(_ value: Double) -> String {
        if value < 1024 {
            return "\(Int(value))"
        }
        let kb = value / 1024
        if kb < 1024 {
            return "\(Int(kb))K"
        }
        let mb = kb / 1024
        if mb < 10 {
            return String(format: "%.1fM", mb)
        }
        if mb < 1024 {
            return "\(Int(mb))M"
        }
        return "\(Int(mb / 1024))G"
    }
}

// MARK: - 锁屏样式

struct LockScreenView: View {
    let context: ActivityViewContext<SpeedActivityAttributes>

    var body: some View {
        HStack(spacing: 18) {
            HStack(spacing: 5) {
                Image(systemName: "arrow.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.cyan)
                Text(context.state.down)
                    .font(.system(size: 17, weight: .semibold, design: .rounded).monospacedDigit())
            }
            HStack(spacing: 5) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.orange)
                Text(context.state.up)
                    .font(.system(size: 17, weight: .semibold, design: .rounded).monospacedDigit())
            }
        }
        .foregroundStyle(.white)
        .padding(.vertical, 10)
        .padding(.horizontal, 16)
    }
}
