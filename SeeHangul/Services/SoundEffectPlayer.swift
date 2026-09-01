//
//  SoundEffectPlayer.swift
//  SeeHangul
//
//  Short, synthesized feedback tones for a quiz — a chime on a correct
//  answer, a soft buzz on a wrong one, a small fanfare on finishing the
//  session. Players are preloaded so the sound starts the instant an
//  answer locks, alongside the `.sensoryFeedback` haptic in PracticeView.
//

import AVFoundation

@MainActor
final class SoundEffectPlayer {
    static let shared = SoundEffectPlayer()

    enum Effect: String {
        case correct
        case incorrect
        case complete
    }

    private var players: [Effect: AVAudioPlayer] = [:]

    private init() {
        for effect in [Effect.correct, .incorrect, .complete] {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "caf") else { continue }
            players[effect] = try? AVAudioPlayer(contentsOf: url)
            players[effect]?.prepareToPlay()
        }
    }

    func play(_ effect: Effect) {
        guard let player = players[effect] else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true, options: [])
        player.currentTime = 0
        player.play()
    }
}
