//
//  HandwritingRecognizer.swift
//  SeeHangul
//
//  Reads a hand-drawn word back as text. Vision's text recognition is built for
//  print, not handwriting, so the reading it returns is rough — `Quiz`
//  compares only the Hangul and forgives spacing.
//

import Vision
import UIKit

enum HandwritingRecognizer {
    /// The best Korean reading Vision can make of `image`, or an empty string
    /// when it finds nothing it can read.
    static func read(_ image: UIImage) async -> String {
        guard let cgImage = image.cgImage else { return "" }

        return await withCheckedContinuation { continuation in
            var resumed = false
            let finish: (String) -> Void = { text in
                guard !resumed else { return }
                resumed = true
                continuation.resume(returning: text)
            }

            let request = VNRecognizeTextRequest { request, _ in
                let text = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined()
                finish(text ?? "")
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ko-KR"]
            request.usesLanguageCorrection = false

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do { try handler.perform([request]) }
                catch { finish("") }
            }
        }
    }
}
