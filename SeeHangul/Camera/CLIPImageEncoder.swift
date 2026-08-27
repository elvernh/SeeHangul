//
//  CLIPImageEncoder.swift
//  SeeHangul
//
//  The image half of MobileCLIP. The model is deliberately loaded on its
//  first use: LiveObjectDetector is owned by the capture queue, so model load
//  and prediction stay off the main actor.
//

import CoreImage
import CoreML
import Foundation

/// Encodes an image with the bundled MobileCLIP image model.
///
/// This object is used by one serial capture queue. `@unchecked Sendable`
/// records that ownership rule for the compiler while allowing the lazy model
/// to be loaded on that queue.
final class CLIPImageEncoder: @unchecked Sendable {
    private struct LoadedModel {
        let model: MLModel
        let imageConstraint: MLImageConstraint
    }

    private let modelURL: URL
    private lazy var loadedModel: LoadedModel? = Self.loadModel(at: modelURL)

    /// Fails without loading the model when the compiled resource is absent.
    init?(bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "mobileclip_blt_image",
                                   withExtension: "mlmodelc") else {
            return nil
        }
        modelURL = url
    }

    /// Returns the model's L2-normalised embedding, or nil if Core ML cannot
    /// load or evaluate the bundled model.
    ///
    /// The whole supplied image is scaled to the dimensions described by the
    /// model. No crop or aspect-ratio adjustment is performed here; the caller
    /// has already chosen the crop that should be named.
    func features(for image: CIImage, in context: CIContext) -> [Float]? {
        guard let loadedModel,
              let extent = Self.validExtent(of: image),
              loadedModel.imageConstraint.pixelsWide > 0,
              loadedModel.imageConstraint.pixelsHigh > 0 else {
            return nil
        }

        let width = loadedModel.imageConstraint.pixelsWide
        let height = loadedModel.imageConstraint.pixelsHigh
        let targetRect = CGRect(x: 0,
                                y: 0,
                                width: CGFloat(width),
                                height: CGFloat(height))
        // Scale both axes by the same factor and centre what is left over.
        // Scaling them independently squashes a wide crop into a square, which
        // is not a picture CLIP was ever trained on.
        let scale = max(CGFloat(width) / extent.width, CGFloat(height) / extent.height)
        let filled = CGSize(width: extent.width * scale, height: extent.height * scale)
        let scaled = image
            .transformed(by: CGAffineTransform(translationX: -extent.minX,
                                               y: -extent.minY))
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            .transformed(by: CGAffineTransform(translationX: (CGFloat(width) - filled.width) / 2,
                                               y: (CGFloat(height) - filled.height) / 2))

        guard let cgImage = context.createCGImage(scaled, from: targetRect),
              let imageValue = try? MLFeatureValue(cgImage: cgImage,
                                                   constraint: loadedModel.imageConstraint,
                                                   options: nil),
              let input = try? MLDictionaryFeatureProvider(dictionary: [
                  "image": imageValue
              ]),
              let output = try? loadedModel.model.prediction(from: input),
              let array = output.featureValue(for: "final_emb_1")?.multiArrayValue else {
            return nil
        }

        let values = (0..<array.count).map { array[$0].floatValue }
        return Self.normalized(values)
    }

    private static func loadModel(at url: URL) -> LoadedModel? {
        let configuration = MLModelConfiguration()
        configuration.computeUnits = .all

        guard let model = try? MLModel(contentsOf: url, configuration: configuration),
              let input = model.modelDescription.inputDescriptionsByName["image"],
              input.type == .image,
              let imageConstraint = input.imageConstraint else {
            return nil
        }

        return LoadedModel(model: model, imageConstraint: imageConstraint)
    }

    private static func validExtent(of image: CIImage) -> CGRect? {
        let extent = image.extent
        guard extent.width.isFinite,
              extent.height.isFinite,
              extent.width > 0,
              extent.height > 0 else {
            return nil
        }
        return extent
    }

    private static func normalized(_ values: [Float]) -> [Float]? {
        let length = sqrtf(values.reduce(Float.zero) { $0 + ($1 * $1) })
        guard length.isFinite, length > 0 else { return nil }
        return values.map { $0 / length }
    }
}
