//
//  LiveObjectDetector.swift
//  SeeHangul
//
//  What the still-capture path does once, this does continuously: find the
//  things in frame, name each one, and say where it is. Saliency draws the
//  boxes; padded crops are named by MobileCLIP or the local Vision fallback.
//
//  Entirely on device. MobileCLIP names the padded crops when its model and
//  vocabulary are available; Vision remains the local fallback until then.
//

import CoreImage
import CoreVideo
import Vision

/// Runs on the capture queue, one frame at a time. Not main-actor bound and not
/// shared across queues — the video output's serial queue owns it.
final class LiveObjectDetector {
    /// How many salient boxes are worth classifying. Each one costs a pass.
    var boxLimit = 4
    /// Boxes smaller than this are specks; larger than this is the whole wall.
    var areaRange: ClosedRange<CGFloat> = 0.015...0.8
    /// Minimum Vision classifier confidence used only by the fallback path.
    /// MobileCLIP uses `VisualVocabulary.scoreFloor` and cosine similarity.
    var confidenceThreshold: Float = 0.16
    /// A little context around the box classifies better than a tight crop.
    var cropPadding: CGFloat = 0.08

    private let context = CIContext(options: [.cacheIntermediates: false])
    private let imageEncoder: CLIPImageEncoder?
    private let vocabulary: VisualVocabulary?

    init() {
        imageEncoder = CLIPImageEncoder()
        vocabulary = VisualVocabulary.bundled
    }

    func detect(in pixelBuffer: CVPixelBuffer,
                orientation: CGImagePropertyOrientation = .up) -> [ObjectSighting] {
        let image = CIImage(cvPixelBuffer: pixelBuffer).oriented(orientation)
        let extent = image.extent
        guard extent.width > 0, extent.height > 0 else { return [] }

        let boxes = salientBoxes(in: pixelBuffer, orientation: orientation)
        // The reticle is a naming candidate, not a position: it exists so that
        // whatever the learner centres gets read even when saliency ignored it.
        // Its box is the square itself, fixed to the middle of the screen, so a
        // pin placed on it cannot follow anything.
        let candidates = [(ScanReticle.visionRect, true)] + boxes.map { ($0.boundingBox, false) }

        var sightings: [ObjectSighting] = []
        var placement: [String: (index: Int, isReticle: Bool)] = [:]

        for (bounds, isReticle) in candidates {
            guard let sighting = classify(bounds, in: image, extent: extent) else { continue }

            guard let existing = placement[sighting.word.hangul] else {
                placement[sighting.word.hangul] = (sightings.count, isReticle)
                sightings.append(sighting)
                continue
            }

            if existing.isReticle, !isReticle {
                // A real object box tracks the thing; take it over the square.
                sightings[existing.index] = sighting
                placement[sighting.word.hangul] = (existing.index, false)
            } else if !existing.isReticle, !isReticle {
                // Two real boxes, same word: keep the one the learner is aiming at.
                let existingOverlap = sightings[existing.index].bounds
                    .intersectionOverUnion(with: ScanReticle.visionRect)
                let newOverlap = sighting.bounds
                    .intersectionOverUnion(with: ScanReticle.visionRect)
                if newOverlap > existingOverlap {
                    sightings[existing.index] = sighting
                }
            }
        }
        return sightings
    }

    // MARK: - Where things are

    private func salientBoxes(in pixelBuffer: CVPixelBuffer,
                              orientation: CGImagePropertyOrientation) -> [VNRectangleObservation] {
        let request = VNGenerateObjectnessBasedSaliencyImageRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer,
                                            orientation: orientation,
                                            options: [:])
        guard (try? handler.perform([request])) != nil,
              let observation = request.results?.first as? VNSaliencyImageObservation,
              let objects = observation.salientObjects else {
            return []
        }

        return objects
            .filter { areaRange.contains($0.boundingBox.width * $0.boundingBox.height) }
            .sorted {
                let firstOverlap = $0.boundingBox
                    .intersectionOverUnion(with: ScanReticle.visionRect)
                let secondOverlap = $1.boundingBox
                    .intersectionOverUnion(with: ScanReticle.visionRect)
                if firstOverlap != secondOverlap {
                    return firstOverlap > secondOverlap
                }
                return $0.confidence > $1.confidence
            }
            .prefix(boxLimit)
            .map { $0 }
    }

    // MARK: - What they are

    private func classify(_ bounds: CGRect,
                          in image: CIImage,
                          extent: CGRect) -> ObjectSighting? {
        let padded = bounds.insetBy(dx: -bounds.width * cropPadding,
                                    dy: -bounds.height * cropPadding)
            .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard !padded.isNull, padded.width > 0, padded.height > 0 else { return nil }

        let pixels = VNImageRectForNormalizedRect(padded,
                                                  Int(extent.width),
                                                  Int(extent.height))
            .offsetBy(dx: extent.minX, dy: extent.minY)
            .intersection(extent)
        guard !pixels.isNull, pixels.width >= 24, pixels.height >= 24 else { return nil }

        let crop = image.cropped(to: pixels)
            .transformed(by: CGAffineTransform(translationX: -pixels.minX, y: -pixels.minY))

        guard let imageEncoder, let vocabulary else {
            return classifyWithVision(crop, bounds: bounds)
        }

        // A failed model evaluation is treated as model unavailability. An
        // evaluated crop that misses both vocabulary gates stays unlabeled.
        guard let features = imageEncoder.features(for: crop, in: context) else {
            return classifyWithVision(crop, bounds: bounds)
        }
        guard let match = vocabulary.match(features) else { return nil }

        return ObjectSighting(word: match.word,
                              bounds: bounds,
                              confidence: match.score)
    }

    private func classifyWithVision(_ crop: CIImage,
                                    bounds: CGRect) -> ObjectSighting? {
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(ciImage: crop, options: [.ciContext: context])
        guard (try? handler.perform([request])) != nil,
              let observations = request.results else {
            return nil
        }

        // Same rule as the still path: the catalog decides, not the model.
        for observation in observations.sorted(by: { $0.confidence > $1.confidence })
        where observation.confidence >= confidenceThreshold {
            if let word = WordCatalog.word(forLabel: observation.identifier) {
                return ObjectSighting(word: word,
                                      bounds: bounds,
                                      confidence: observation.confidence)
            }
        }
        return nil
    }
}
