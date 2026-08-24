//
//  ScanReticle.swift
//  SeeHangul
//

import CoreGraphics

/// The shared camera targeting geometry used by both the detector and overlay.
/// It lives outside the view so the crop the learner points at and the square
/// drawn on screen cannot drift apart.
enum ScanReticle {
    /// The region the dashed square covers, in Vision's normalised space —
    /// origin bottom-left. Square and centred.
    static let visionRect: CGRect = CGRect(x: 0.275,
                                           y: 0.275,
                                           width: 0.45,
                                           height: 0.45)

    /// Rounded-corner radius the square is drawn with.
    static let cornerRadius: CGFloat = 34
}
