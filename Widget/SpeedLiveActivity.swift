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
                // 展开态：左"下载"、右"上传"，底部两条满宽进度条
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 3) {
                        label("下载", icon: "arrow.down", tint: .cyan)
                        Text(context.state.down)
                            .font(.system(size: 16, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                    }
                    .padding(.leading, 2)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 3) {
                        label("上传", icon: "arrow.up", tint: .orange)
                        Text(context.state.up)
                            .font(.system(size: 16, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                    }
                    .padding(.trailing, 2)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 5) {
                        speedBar(value: context.state.downValue, tint: .cyan)
                        speedBar(value: context.state.upValue, tint: .orange)
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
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

    private func label(_ text: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .heavy))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func speedBar(value: Double, tint: Color) -> some View {
        // 10 MB/s 视为满格
        let ratio = min(max(value / (10 * 1024 * 1024), 0.02), 1.0)
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(LinearGradient(colors: [tint.opacity(0.95), tint.opacity(0.6)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * ratio)
            }
        }
        .frame(height: 4)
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
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.cyan)
                    Text(context.state.down)
                        .font(.system(size: 16, weight: .semibold, design: .rounded).monospacedDigit())
                }
                HStack(spacing: 5) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.orange)
                    Text(context.state.up)
                        .font(.system(size: 16, weight: .semibold, design: .rounded).monospacedDigit())
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 4) {
                Capsule().fill(Color.cyan.opacity(0.85))
                    .frame(width: min(120, 4 + context.state.downValue / (1024 * 1024) * 12), height: 3)
                    .frame(maxWidth: 120)
                Capsule().fill(Color.orange.opacity(0.85))
                    .frame(width: min(120, 4 + context.state.upValue / (1024 * 1024) * 12), height: 3)
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(.white)
        .padding(.vertical, 10)
        .padding(.horizontal, 16)
    }
}
