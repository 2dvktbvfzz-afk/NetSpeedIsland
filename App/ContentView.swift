import SwiftUI

struct ContentView: View {
    @ObservedObject var bridge: SpeedBridge

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0B1020), Color(hex: 0x121A33)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 26) {
                // 圆形仪表
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 18)
                    Circle()
                        .trim(from: 0, to: 0.72)
                        .stroke(
                            AngularGradient(colors: [.cyan, .blue, .purple, .cyan],
                                            center: .center),
                            style: StrokeStyle(lineWidth: 18, lineCap: .round)
                        )
                        .rotationEffect(.degrees(126))
                        .opacity(bridge.isRunning ? 1 : 0.25)
                        .animation(.easeInOut(duration: 0.4), value: bridge.isRunning)

                    VStack(spacing: 8) {
                        Text(bridge.downText)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.down")
                                .font(.system(size: 11, weight: .bold))
                            Text("下载")
                                .font(.system(size: 12))
                        }
                        .foregroundStyle(.cyan)
                    }
                }
                .frame(width: 240, height: 240)
                .padding(.top, 24)

                HStack(spacing: 14) {
                    statCard(icon: "arrow.down.circle.fill",
                             title: "下载",
                             value: bridge.downText,
                             tint: .cyan)
                    statCard(icon: "arrow.up.circle.fill",
                             title: "上传",
                             value: bridge.upText,
                             tint: .orange)
                }
                .padding(.horizontal, 22)

                Button {
                    bridge.toggle()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: bridge.isRunning ? "stop.fill" : "play.fill")
                        Text(bridge.isRunning ? "停止灵动岛" : "开始灵动岛")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(bridge.isRunning
                                  ? AnyShapeStyle(Color.red.opacity(0.85))
                                  : AnyShapeStyle(LinearGradient(colors: [.cyan, .blue],
                                                                 startPoint: .leading,
                                                                 endPoint: .trailing)))
                    )
                    .foregroundStyle(.white)
                }
                .padding(.horizontal, 22)

                Text(bridge.liveActivityState)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.55))

                // 诊断：最后一次采样时间。锁屏一段时间后回来看这里，
                // 如果时间停了 = 进程被系统挂起；时间在走 = 只是灵动岛被限流
                VStack(spacing: 4) {
                    Text("最后采样 \(bridge.lastUpdate)")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.55))
                    Text("后台状态：\(bridge.lastGap)")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.55))
                    if !bridge.logPath.isEmpty {
                        Text(bridge.logPath)
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.3))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }

                Spacer()
            }
        }
        .preferredColorScheme(.dark)
    }

    private func statCard(icon: String, title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(tint)
                Text(title).font(.caption).foregroundStyle(.white.opacity(0.6))
            }
            Text(value)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

#Preview {
    ContentView(bridge: SpeedBridge())
}
