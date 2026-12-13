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
                // 紧凑态（左侧）：下载
                HStack(spacing: 2) {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.cyan)
                    Text(short(context.state.down))
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                }
            } compactTrailing: {
                // 紧凑态（右侧）：上传
                HStack(spacing: 2) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.orange)
                    Text(short(context.state.up))
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                }
            } minimal: {
                // 极简态
                Text(short(context.state.down))
                    .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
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

    /// "2.31 MB/s" -> "2.31M"
    private func short(_ text: String) -> String {
        text.replacingOccurrences(of: "/s", with: "")
            .replacingOccurrences(of: "KB", with: "K")
            .replacingOccurrences(of: "MB", with: "M")
            .replacingOccurrences(of: "GB", with: "G")
            .replacingOccurrences(of: " ", with: "")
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
