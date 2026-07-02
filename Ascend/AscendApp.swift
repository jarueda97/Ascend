import SwiftUI

@main
struct AscendApp: App {
    var body: some Scene {
        WindowGroup {
            // P0 spike: straight into the squat-counting workout screen so we can
            // validate rep detection before any game/map UI exists.
            RepCounterView()
                .preferredColorScheme(.dark)
        }
    }
}
