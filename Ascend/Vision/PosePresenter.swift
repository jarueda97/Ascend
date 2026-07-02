import Foundation
import Combine

/// Publishes the latest pose for the skeleton overlay. Kept separate from the
/// camera coordinator so the overlay redraws at pose FPS without forcing the
/// whole screen to re-render.
@MainActor
final class PosePresenter: ObservableObject {
    @Published private(set) var snapshot: PoseSnapshot?

    func ingest(_ snap: PoseSnapshot) { snapshot = snap }
    func reset() { snapshot = nil }
}
