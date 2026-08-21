//
//  ObjectLabeling.swift
//  SeeHangul
//
//  The second opinion. Vision names what the catalog already covers; anything
//  else goes to a labeler, which is free to come back empty. Nothing here
//  throws — from the scan flow's point of view a failed lookup and an
//  unnameable object are the same thing: a miss.
//

import UIKit

protocol ObjectLabeling: Sendable {
    /// A word for whatever is in the frame, or nil when nothing teachable came
    /// back. `hints` are Vision's own guesses, passed along because the model
    /// reads them as useful context and ignores them when they are wrong.
    ///
    /// Takes encoded bytes rather than a `UIImage` so the request can be built
    /// off the main actor.
    func label(imageData: Data, hints: [String]) async -> Word?
}

extension UIImage {
    /// A JPEG small enough to post on a phone connection. Full-resolution
    /// captures are several megabytes and buy the model no accuracy.
    func scanPayload(maxDimension: CGFloat = 768, quality: CGFloat = 0.7) -> Data? {
        let longest = max(size.width, size.height)
        guard longest > 0 else { return nil }

        let scale = min(1, maxDimension / longest)
        guard scale < 1 else { return jpegData(compressionQuality: quality) }

        let target = CGSize(width: (size.width * scale).rounded(),
                            height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}
