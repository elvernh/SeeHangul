//
//  ObjectRecognizer.swift
//  SeeHangul
//
//  Vision's on-device classifier names what is in frame; `WordCatalog` decides
//  which Korean word the learner actually sees. Raw model labels never surface.
//

import CoreImage
import UIKit
import Vision

struct ObjectRecognizer {
    enum Outcome: Equatable {
        case recognised(Word, features: [Float]?)
        /// Nothing in the catalog, or nothing confident enough. `hints` carries
        /// the labels Vision did see, which is what a language model gets to
        /// work with before the flow gives up and shows the `oops` state.
        case unrecognised(hints: [String])
    }

    /// Below this, Ssiat shrugs rather than guessing.
    var confidenceThreshold: Float = 0.18
    /// How far down the label list to keep looking for a word we teach.
    var candidateLimit = 25
    /// How many of those labels are worth passing to a language model. Past a
    /// handful they are noise and start pulling the model towards bad guesses.
    var hintLimit = 5

    private static let imageEncoder = CLIPImageEncoder()
    private static let vocabulary = VisualVocabulary.bundled
    private static let context = CIContext(options: [.cacheIntermediates: false])

    /// Returns the captured-image rectangle corresponding to the centred
    /// normalized square used by the viewfinder.
    static func centeredCropRect(for imageSize: CGSize) -> CGRect? {
        guard imageSize.width.isFinite,
              imageSize.height.isFinite,
              imageSize.width > 0,
              imageSize.height > 0 else {
            return nil
        }

        let target = ScanReticle.visionRect
        guard target.width > 0,
              target.height > 0,
              target.minX >= 0,
              target.minY >= 0,
              target.maxX <= 1,
              target.maxY <= 1 else {
            return nil
        }

        let width = imageSize.width * target.width
        let height = imageSize.height * target.height
        return CGRect(x: imageSize.width * target.minX,
                      y: imageSize.height * target.minY,
                      width: width,
                      height: height)
    }

    func recognise(_ image: UIImage) async -> Outcome {
        guard let cgImage = image.cgImage else { return .unrecognised(hints: []) }

        if let result = recogniseWithCLIP(image, cgImage: cgImage) {
            return .recognised(result.word, features: result.features)
        }

        return recogniseWithVision(cgImage: cgImage, orientation: image.cgOrientation)
    }

    private func recogniseWithCLIP(_ image: UIImage,
                                   cgImage: CGImage) -> (word: Word, features: [Float])? {
        guard let imageEncoder = Self.imageEncoder,
              let vocabulary = Self.vocabulary else {
            return nil
        }

        let ciImage = CIImage(cgImage: cgImage).oriented(image.cgOrientation)
        let extent = ciImage.extent
        let imageToEncode: CIImage

        if let crop = Self.centeredCropRect(for: extent.size) {
            imageToEncode = ciImage.cropped(to: crop.offsetBy(dx: extent.minX,
                                                               dy: extent.minY))
        } else {
            imageToEncode = ciImage
        }

        guard let features = imageEncoder.features(for: imageToEncode,
                                                   in: Self.context),
              let match = vocabulary.match(features) else {
            return nil
        }

        return (word: match.word, features: features)
    }

    private func recogniseWithVision(cgImage: CGImage,
                                     orientation: CGImagePropertyOrientation) -> Outcome {
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage,
                                            orientation: orientation,
                                            options: [:])

        do {
            try handler.perform([request])
        } catch {
            return .unrecognised(hints: [])
        }

        guard let observations = request.results else { return .unrecognised(hints: []) }

        let candidates = observations
            .filter { $0.hasMinimumRecall(0.01, forPrecision: 0.7) || $0.confidence >= confidenceThreshold }
            .sorted { $0.confidence > $1.confidence }
            .prefix(candidateLimit)

        for observation in candidates where observation.confidence >= confidenceThreshold {
            if let word = WordCatalog.word(forLabel: observation.identifier) {
                return .recognised(word, features: nil)
            }
        }

        let hints = candidates.prefix(hintLimit).map(\.identifier)
        return .unrecognised(hints: hints)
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
