import SwiftUI

@main
struct StreamDemoApp: App {
    var body: some Scene {
        WindowGroup {
            CoordinatedView(coordinator: StreamCoordinator())
        }
    }
}
