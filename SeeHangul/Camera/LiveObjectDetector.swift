//
//  LiveObjectDetector.swift
//  SeeHangul
//
//  What the still-capture path does once, this does continuously: find the
//  things in frame, name each one, and say where it is. Two Vision passes —
//  saliency to draw the boxes, classification on each box to name it — because
//  Vision's classifier reports what a picture is *of*, not where anything sits.
//
//  Entirely on device. The live feed never leaves the phone; the one call that
//  can is the language-model fallback on a completed hold, in `ScanFlowModel`.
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
    /// Below this the classifier is guessing, and a wrong word glued to an
    /// object is worse than no word at all.
    var confidenceThreshold: Float = 0.16
    /// A little context around the box classifies better than a tight crop.
    var cropPadding: CGFloat = 0.08

    private let context = CIContext(options: [.cacheIntermediates: false])

    func detect(in pixelBuffer: CVPixelBuffer,
                orientation: CGImagePropertyOrientation = .up) -> [ObjectSighting] {
        let image = CIImage(cvPixelBuffer: pixelBuffer).oriented(orientation)
        let extent = image.extent
        guard extent.width > 0, extent.height > 0 else { return [] }

        let boxes = salientBoxes(in: pixelBuffer, orientation: orientation)
        guard !boxes.isEmpty else { return [] }

        var sightings: [ObjectSighting] = []
        var named = Set<String>()

        for box in boxes {
            guard let sighting = classify(box, in: image, extent: extent) else { continue }
            guard named.insert(sighting.word.hangul).inserted else { continue }
            sightings.append(sighting)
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
            .sorted { $0.confidence > $1.confidence }
            .prefix(boxLimit)
            .map { $0 }
    }

    // MARK: - What they are

    private func classify(_ box: VNRectangleObservation,
                          in image: CIImage,
                          extent: CGRect) -> ObjectSighting? {
        let padded = box.boundingBox.insetBy(dx: -box.boundingBox.width * cropPadding,
                                             dy: -box.boundingBox.height * cropPadding)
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
                                      bounds: box.boundingBox,
                                      confidence: observation.confidence)
            }
        }
        return nil
    }
}
