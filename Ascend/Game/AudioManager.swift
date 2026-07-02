import AVFoundation

/// Central sound + music. Files live in Ascend/Audio/{sfx,music}/ and are looked
/// up by name (any of wav/m4a/mp3/caf/aif). Everything is a graceful no-op until
/// the files exist, so the app runs fine before the SFX/Suno tracks are added.
///
/// Expected files (drop them in and they just work):
///   sfx/rep.*     — one counted rep (stone placed)
///   sfx/impact.*  — clean deep rep / big hit (optional; falls back to rep)
///   sfx/clear.*   — level cleared jingle
///   sfx/cue.*     — form/coach blip (optional)
///   music/workout.* — loop during a workout
///   music/map.*     — loop on the map / menu
@MainActor
final class AudioManager: ObservableObject {
    static let shared = AudioManager()

    @Published var soundEnabled = true
    @Published var musicEnabled = true

    private var pools: [String: [AVAudioPlayer]] = [:]
    private var music: AVAudioPlayer?
    private var currentMusic: String?

    private init() {}

    /// Call once at launch.
    func configure() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    // MARK: SFX

    /// `pitchVary` randomizes playback rate (and pitch) per hit so a sound that
    /// fires rapidly (e.g. the rep clank) doesn't sound machine-gunned.
    func sfx(_ name: String, volume: Float = 1.0, pitchVary: ClosedRange<Float>? = nil) {
        guard soundEnabled, let player = idlePlayer(name) else { return }
        player.volume = volume
        player.rate = pitchVary.map { Float.random(in: $0) } ?? 1.0
        player.currentTime = 0
        player.play()
    }

    /// Prefers `name`, falls back to `fallback` if the first file is missing.
    func sfx(_ name: String, orElse fallback: String, volume: Float = 1.0, pitchVary: ClosedRange<Float>? = nil) {
        if url(for: name) != nil { sfx(name, volume: volume, pitchVary: pitchVary) }
        else { sfx(fallback, volume: volume, pitchVary: pitchVary) }
    }

    private func idlePlayer(_ name: String) -> AVAudioPlayer? {
        if pools[name] == nil {
            guard let u = url(for: name) else { pools[name] = []; return nil }
            pools[name] = (0..<4).compactMap { _ in try? AVAudioPlayer(contentsOf: u) }
            pools[name]?.forEach { $0.enableRate = true; $0.prepareToPlay() }
        }
        guard let pool = pools[name], !pool.isEmpty else { return nil }
        return pool.first { !$0.isPlaying } ?? pool.first
    }

    // MARK: Music

    func playMusic(_ name: String, volume: Float = 0.55) {
        guard musicEnabled else { return }
        if currentMusic == name, music?.isPlaying == true { return }
        guard let u = url(for: name), let player = try? AVAudioPlayer(contentsOf: u) else { return }
        player.numberOfLoops = -1
        player.volume = volume
        player.prepareToPlay()
        player.play()
        music = player
        currentMusic = name
    }

    func stopMusic(fade: Bool = false) {
        music?.stop()
        music = nil
        currentMusic = nil
    }

    // MARK: Lookup

    private func url(for name: String) -> URL? {
        for ext in ["wav", "m4a", "mp3", "caf", "aif", "aiff"] {
            if let u = Bundle.main.url(forResource: name, withExtension: ext) { return u }
        }
        return nil
    }
}
