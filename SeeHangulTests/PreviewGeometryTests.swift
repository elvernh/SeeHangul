//
//  PreviewGeometryTests.swift
//  SeeHangulTests
//

import CoreGraphics
import Testing
@testable import SeeHangul

struct PreviewGeometryTests {

    /// A frame the same shape as the view: no cropping, so the maths is a
    /// straight scale and a Y flip.
    private let matched = PreviewGeometry(viewSize: CGSize(width: 200, height: 400),
                                          frameSize: CGSize(width: 100, height: 200))

    @Test func anEmptyGeometryDrawsNothing() {
        let empty = PreviewGeometry(viewSize: .zero, frameSize: .zero)
        #expect(!empty.isUsable)
        #expect(empty.rect(fromVision: CGRect(x: 0, y: 0, width: 1, height: 1)) == .zero)
    }

    @Test func aFullFrameBoxFillsTheView() {
        let rect = matched.rect(fromVision: CGRect(x: 0, y: 0, width: 1, height: 1))
        #expect(rect == CGRect(x: 0, y: 0, width: 200, height: 400))
    }

    @Test func visionsBottomLeftOriginBecomesTheViewsTopLeft() {
        // Bottom half in Vision's space is the bottom half on screen.
        let rect = matched.rect(fromVision: CGRect(x: 0, y: 0, width: 1, height: 0.5))
        #expect(rect.minY == 200)
        #expect(rect.height == 200)
    }

    @Test func aWiderFrameIsCroppedLeftAndRight() {
        // 400x200 frame inside a 200x400 view: fills vertically, overhangs.
        let geometry = PreviewGeometry(viewSize: CGSize(width: 200, height: 400),
                                       frameSize: CGSize(width: 400, height: 200))
        let rect = geometry.rect(fromVision: CGRect(x: 0, y: 0, width: 1, height: 1))

        #expect(rect.height == 400)
        #expect(rect.width == 800)
        // Centred, so the same amount falls off each side.
        #expect(rect.minX == -300)
        #expect(rect.midX == 100)
    }

    @Test func aTallerFrameIsCroppedTopAndBottom() {
        let geometry = PreviewGeometry(viewSize: CGSize(width: 400, height: 200),
                                       frameSize: CGSize(width: 200, height: 400))
        let rect = geometry.rect(fromVision: CGRect(x: 0, y: 0, width: 1, height: 1))

        #expect(rect.width == 400)
        #expect(rect.height == 800)
        #expect(rect.midY == 100)
    }

    // MARK: - Laying several out

    @Test func pinsThatDoNotCrowdAreLeftWhereTheyAre() {
        let rects = [CGRect(x: 0.0, y: 0.7, width: 0.2, height: 0.2),
                     CGRect(x: 0.7, y: 0.1, width: 0.2, height: 0.2)]
        let laid = matched.pinAnchors(forVision: rects)
        #expect(laid == rects.map(matched.pinAnchor(forVision:)))
    }

    @Test func aPinCrowdingTheOneAboveItIsPushedDown() {
        // Same column, boxes almost on top of each other.
        let rects = [CGRect(x: 0.4, y: 0.50, width: 0.2, height: 0.2),
                     CGRect(x: 0.4, y: 0.47, width: 0.2, height: 0.2)]
        let laid = matched.pinAnchors(forVision: rects, minimumGap: 56)

        #expect(abs(laid[1].y - laid[0].y) >= 56)
    }

    @Test func layoutKeepsTheOrderItWasGiven() {
        let rects = [CGRect(x: 0.4, y: 0.50, width: 0.2, height: 0.2),
                     CGRect(x: 0.4, y: 0.47, width: 0.2, height: 0.2),
                     CGRect(x: 0.4, y: 0.44, width: 0.2, height: 0.2)]
        let laid = matched.pinAnchors(forVision: rects)

        #expect(laid.count == rects.count)
        // The x of each pin still belongs to the box it came from.
        for (anchor, rect) in zip(laid, rects) {
            #expect(anchor.x == matched.rect(fromVision: rect).midX)
        }
    }

    @Test func pinsFarApartHorizontallyMayShareAHeight() {
        let rects = [CGRect(x: 0.0, y: 0.5, width: 0.2, height: 0.2),
                     CGRect(x: 0.8, y: 0.5, width: 0.2, height: 0.2)]
        let laid = matched.pinAnchors(forVision: rects, minimumGap: 56, crowdingWidth: 40)
        #expect(laid[0].y == laid[1].y)
    }

    @Test func thePinSitsOverTheObjectNotBelowIt() {
        let bounds = CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5)
        let anchor = matched.pinAnchor(forVision: bounds)
        let rect = matched.rect(fromVision: bounds)

        #expect(anchor.x == rect.midX)
        #expect(anchor.y > rect.minY)
        #expect(anchor.y < rect.midY)
    }
}
