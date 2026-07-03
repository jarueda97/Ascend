import SwiftUI

/// Top-level tab container (post onboarding + paywall). Holds the tab selection
/// and swaps between the sector overworld, the shelter, and the profile. The tab
/// bar lives inside each screen and calls back here to switch.
struct MainView: View {
    @ObservedObject var game: GameState
    @State private var tab = 0   // 0 SECTOR · 1 REFUGIO · 2 PERFIL

    var body: some View {
        Group {
            switch tab {
            case 2: ProfileView(game: game, onTab: select)
            case 1: ShelterView(game: game, onTab: select)
            default: AscendFlowView(game: game, onTab: select)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func select(_ i: Int) { tab = i }
}
