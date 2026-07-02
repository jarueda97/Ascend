import SwiftUI

@main
struct AscendApp: App {
    var body: some Scene {
        WindowGroup {
            // El Rebrote prototype flow (creator → mapa → historia → workout → …).
            // Use `-screen <name>` to jump to a screen, or `-rep-spike` for the raw
            // P0 camera screen.
            if CommandLine.arguments.contains("-rep-spike") {
                RepCounterView().preferredColorScheme(.dark)
            } else {
                AscendFlowView()
            }
        }
    }
}
