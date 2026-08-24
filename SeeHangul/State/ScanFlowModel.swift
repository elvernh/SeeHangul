//
//  ScanFlowModel.swift
//  SeeHangul
//
//  Point-and-hold is the capture gesture. Completing the hold captures;
//  releasing early cancels both the ring and the read.
//

import Observation
import UIKit

@Observable
@MainActor
final class ScanFlowModel {
    enum Phase: Equatable {
        case idle
        /// The shutter is held; the ring is filling.
        case holding
        /// The hold completed and Vision is reading the frame.
        case reading
        /// Vision drew a blank and a language model is being asked instead.
        /// The only phase that touches the network.
        case consulting
        case captured
        /// Nothing recognised — Ssiat shrugs.
        case missed
    }

    /// How long the shutter must be held for the capture to complete.
    static let holdDuration: Duration = .milliseconds(850)
    /// How long the captured word and Ssiat hold the viewfinder before the sheet
    /// rises. UI tests stretch it — a snapshot of the running app costs more
    /// than a second, which is most of the moment.
    static var sheetDelay: Duration {
        LaunchFlags.slowsMascotMoment ? .seconds(6) : .milliseconds(1100)
    }

    private(set) var phase: Phase = .idle
    private(set) var word: Word?
    private(set) var capture: UIImage?
    private(set) var features: [Float]?
    var isShowingSheet = false

    /// The camera screen owns this model as local state. The result sheet is
    /// built below that state, so this weak reference lets a correction update
    /// the same flow without changing the screen's existing presentation API.
    @MainActor private(set) static weak var active: ScanFlowModel?

    var isHolding: Bool { phase == .holding || phase == .reading || phase == .consulting }
    var hasCaptured: Bool { phase == .captured }

    var holdHint: String {
        switch phase {
        case .reading: "READING…"
        case .consulting: "LOOKING IT UP…"
        case .missed: "NOTHING I KNOW YET — TRY GETTING CLOSER"
        default: "HOLD THE SHUTTER ON ANY OBJECT"
        }
    }

    private let recognizer = ObjectRecognizer()
    /// Nil when no `GeminiAPIKey` is configured — then a catalog miss is simply
    /// a miss, as it was before the fallback existed.
    private let labeler: ObjectLabeling?
    private var holdTask: Task<Void, Never>?
    private var sheetTask: Task<Void, Never>?

    init(labeler: ObjectLabeling? = GeminiLabeler()) {
        self.labeler = labeler
        Self.active = self
    }

    // MARK: - The hold gesture

    func beginHold(camera: CameraSession, album: AppState) {
        guard phase == .idle || phase == .missed else { return }
        phase = .holding

        holdTask = Task { [weak self] in
            try? await Task.sleep(for: Self.holdDuration)
            guard !Task.isCancelled else { return }
            await self?.completeHold(camera: camera, album: album)
        }
    }

    /// A pin in the live feed was tapped. The word is already named, so this
    /// skips the hold and the read entirely — all that is left is a still for
    /// the album, and the sheet.
    func present(_ word: Word, camera: CameraSession) {
        guard phase == .idle || phase == .missed else { return }
        phase = .reading

        holdTask = Task { [weak self] in
            let photo = await camera.capturePhoto()
            guard !Task.isCancelled else { return }
            self?.reveal(word, photo: photo)
        }
    }

    private func reveal(_ word: Word, photo: UIImage?) {
        self.word = word
        capture = photo
        features = nil
        phase = .captured
        isShowingSheet = true
    }

    /// Releasing before the ring completes cancels the capture.
    func endHold() {
        guard phase == .holding else { return }
        holdTask?.cancel()
        holdTask = nil
        phase = .idle
    }

    private func completeHold(camera: CameraSession, album: AppState) async {
        phase = .reading

        let photo = await camera.capturePhoto()
        let outcome: ObjectRecognizer.Outcome

        if let photo {
            outcome = await recognizer.recognise(photo)
        } else {
            // No camera to read — keep the flow walkable with a word the
            // learner has not collected yet.
            outcome = demoOutcome(album: album)
        }

        guard !Task.isCancelled else { return }

        switch outcome {
        case .recognised(let word, let features):
            succeed(with: word, features: features, photo: photo)

        case .unrecognised(let hints):
            if let photo, let word = await consult(photo: photo, hints: hints) {
                guard !Task.isCancelled else { return }
                succeed(with: word, features: nil, photo: photo)
            } else {
                guard !Task.isCancelled else { return }
                miss()
            }
        }
    }

    /// The catalog had nothing. Ask a language model before giving up — this is
    /// the one moment a capture leaves the device, and only when a key is set.
    private func consult(photo: UIImage, hints: [String]) async -> Word? {
        guard let labeler, let payload = photo.scanPayload() else { return nil }

        phase = .consulting
        return await labeler.label(imageData: payload, hints: hints)
    }

    private func succeed(with word: Word, features: [Float]?, photo: UIImage?) {
        self.word = word
        capture = photo
        self.features = features
        phase = .captured
        sheetTask = Task { [weak self] in
            try? await Task.sleep(for: Self.sheetDelay)
            guard !Task.isCancelled else { return }
            self?.isShowingSheet = true
        }
    }

    private func miss() {
        phase = .missed
        sheetTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            self?.reset()
        }
    }

    // MARK: - Resetting

    func dismissSheet() {
        isShowingSheet = false
        reset()
    }

    func correct(to word: Word) {
        self.word = word
        guard let features else { return }
        ExemplarStore.shared.remember(features, as: word)
    }

    func reset() {
        holdTask?.cancel()
        sheetTask?.cancel()
        holdTask = nil
        sheetTask = nil
        phase = .idle
        word = nil
        capture = nil
        features = nil
    }

    private func demoOutcome(album: AppState) -> ObjectRecognizer.Outcome {
        let pool = WordCatalog.demoWords
        let unseen = pool.first { !album.isSaved($0) }
        guard let word = unseen ?? pool.first else { return .unrecognised(hints: []) }
        return .recognised(word, features: nil)
    }
}
