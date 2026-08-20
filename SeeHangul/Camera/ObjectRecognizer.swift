//
//  ObjectRecognizer.swift
//  SeeHangul
//
//  Vision's on-device classifier names what is in frame; `WordCatalog` decides
//  which Korean word the learner actually sees. Raw model labels never surface.
//

import UIKit
import Vision

struct ObjectRecognizer {
    enum Outcome {
        case recognised(Word)
        /// Nothing in the catalog, or nothing confident enough — the `oops` state.
        case unrecognised
    }

    /// Below this, Ssiat shrugs rather than guessing.
    var confidenceThreshold: Float = 0.18
    /// How far down the label list to keep looking for a word we teach.
    var candidateLimit = 25

    func recognise(_ image: UIImage) async -> Outcome {
        guard let cgImage = image.cgImage else { return .unrecognised }

        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage,
                                            orientation: image.cgOrientation,
                                            options: [:])

        do {
            try handler.perform([request])
        } catch {
            return .unrecognised
        }

        guard let observations = request.results else { return .unrecognised }

        let candidates = observations
            .filter { $0.hasMinimumRecall(0.01, forPrecision: 0.7) || $0.confidence >= confidenceThreshold }
            .sorted { $0.confidence > $1.confidence }
            .prefix(candidateLimit)

        for observation in candidates where observation.confidence >= confidenceThreshold {
            if let word = WordCatalog.word(forLabel: observation.identifier) {
                return .recognised(word)
            }
        }
        return .unrecognised
    }
}

private extension UIImage {
    var cgOrientation: CGImagePropertyOrientation {
        switch imageOrientation {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }
}
