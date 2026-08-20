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
    var isShowingSheet = false

    var isHolding: Bool { phase == .holding || phase == .reading }
    var hasCaptured: Bool { phase == .captured }

    var holdHint: String {
        switch phase {
        case .reading: "READING…"
        case .missed: "NOTHING I KNOW YET — TRY GETTING CLOSER"
        default: "HOLD THE SHUTTER ON ANY OBJECT"
        }
    }

    private let recognizer = ObjectRecognizer()
    private var holdTask: Task<Void, Never>?
    private var sheetTask: Task<Void, Never>?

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
        case .recognised(let word):
            self.word = word
            self.capture = photo
            phase = .captured
            sheetTask = Task { [weak self] in
                try? await Task.sleep(for: Self.sheetDelay)
                guard !Task.isCancelled else { return }
                self?.isShowingSheet = true
            }
        case .unrecognised:
            phase = .missed
            sheetTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(2.2))
                guard !Task.isCancelled else { return }
                self?.reset()
            }
        }
    }

    // MARK: - Resetting

    func dismissSheet() {
        isShowingSheet = false
        reset()
    }

    func reset() {
        holdTask?.cancel()
        sheetTask?.cancel()
        holdTask = nil
        sheetTask = nil
        phase = .idle
        word = nil
        capture = nil
    }

    private func demoOutcome(album: AppState) -> ObjectRecognizer.Outcome {
        let pool = WordCatalog.demoWords
        let unseen = pool.first { !album.isSaved($0) }
        guard let word = unseen ?? pool.first else { return .unrecognised }
        return .recognised(word)
    }
}
