//
//  PreviewGeometry.swift
//  SeeHangul
//
//  The preview layer fills the screen with `resizeAspectFill`, so the frame
//  Vision read and the rectangle SwiftUI draws into are not the same shape —
//  part of every frame is cropped away off-screen. This maps between them.
//
//  Kept free of AVFoundation so the arithmetic can be tested directly rather
//  than through a running capture session.
//

import CoreGraphics

struct PreviewGeometry: Equatable {
    /// The on-screen rectangle the preview fills.
    var viewSize: CGSize
    /// The frame the detector read, already upright.
    var frameSize: CGSize

    var isUsable: Bool {
        viewSize.width > 0 && viewSize.height > 0 && frameSize.width > 0 && frameSize.height > 0
    }

    /// A Vision rectangle — normalised, origin bottom-left — in view coordinates.
    func rect(fromVision rect: CGRect) -> CGRect {
        guard isUsable else { return .zero }

        let scale = max(viewSize.width / frameSize.width, viewSize.height / frameSize.height)
        let filled = CGSize(width: frameSize.width * scale, height: frameSize.height * scale)
        let inset = CGPoint(x: (viewSize.width - filled.width) / 2,
                            y: (viewSize.height - filled.height) / 2)

        // Vision counts up from the bottom; everything on screen counts down.
        let top = 1 - rect.maxY

        return CGRect(x: inset.x + rect.minX * filled.width,
                      y: inset.y + top * filled.height,
                      width: rect.width * filled.width,
                      height: rect.height * filled.height)
    }

    /// Where a pin for this object should sit — centred on the object, nudged
    /// towards its top edge so the card sits over the thing rather than
    /// burying it.
    func pinAnchor(forVision rect: CGRect) -> CGPoint {
        let converted = self.rect(fromVision: rect)
        return CGPoint(x: converted.midX, y: converted.minY + converted.height * 0.34)
    }

    /// Anchors for a whole set of pins. Two objects sitting close together
    /// would otherwise stack their cards into an unreadable pile, so anything
    /// crowding the pin above it gets pushed down. Returned in the order given.
    func pinAnchors(forVision rects: [CGRect],
                    minimumGap: CGFloat = 56,
                    crowdingWidth: CGFloat = 170) -> [CGPoint] {
        var anchors = rects.map(pinAnchor(forVision:))

        // Settle from the top down, so each pin only ever moves away from one
        // that is already in its final place.
        for index in anchors.indices.sorted(by: { anchors[$0].y < anchors[$1].y }) {
            for other in anchors.indices where other != index {
                let placed = anchors[other]
                guard placed.y <= anchors[index].y else { continue }
                guard abs(placed.x - anchors[index].x) < crowdingWidth else { continue }
                guard anchors[index].y - placed.y < minimumGap else { continue }
                anchors[index].y = placed.y + minimumGap
            }
        }
        return anchors
    }
}
