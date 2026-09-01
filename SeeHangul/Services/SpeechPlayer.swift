//
//  SpeechPlayer.swift
//  SeeHangul
//
//  Stopgap pronunciation. Recorded native audio per word is still budgeted for;
//  until then every audio button speaks through AVSpeechSynthesizer.
//

import AVFoundation

@MainActor
final class SpeechPlayer {
    static let shared = SpeechPlayer()

    private let synthesizer = AVSpeechSynthesizer()

    private init() {}

    /// `slowly` is the turtle button: a listening question the learner missed
    /// once wants the syllables pulled apart, not just repeated.
    func speak(_ korean: String, slowly: Bool = false) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true, options: [])

        let utterance = AVSpeechUtterance(string: korean)
        utterance.voice = AVSpeechSynthesisVoice(language: "ko-KR")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slowly ? 0.4 : 0.9)
        synthesizer.speak(utterance)
    }
}
