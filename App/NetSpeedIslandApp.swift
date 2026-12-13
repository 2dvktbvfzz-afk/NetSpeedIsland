import SwiftUI

@main
struct NetSpeedIslandApp: App {
    @StateObject private var bridge = SpeedBridge()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(bridge: bridge)
                .onChange(of: scenePhase) { phase in
                    // 离开前台时确保音频还在放，回到前台时补一次
                    if phase == .background || phase == .inactive {
                        bridge.refreshAudio()
                    }
                }
        }
    }
}
