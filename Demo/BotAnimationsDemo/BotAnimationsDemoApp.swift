import SwiftUI

@main
struct BotAnimationsDemoApp: App {
    var body: some Scene {
        WindowGroup("Bot Studio") {
            StudioView()
        }
        #if os(macOS)
        .defaultSize(width: 1120, height: 800)
        .windowStyle(.hiddenTitleBar)
        #endif
    }
}
