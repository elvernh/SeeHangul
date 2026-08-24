//
//  ScanReticleTests.swift
//  SeeHangulTests
//

import CoreGraphics
import Testing
@testable import SeeHangul

struct ScanReticleTests {

    @Test func reticleIsACentredSquareInsideTheVisionUnitRect() {
        let rect = ScanReticle.visionRect
        let unitRect = CGRect(x: 0, y: 0, width: 1, height: 1)

        #expect(rect.width == rect.height)
        #expect(abs(rect.midX - 0.5) < 0.0001)
        #expect(abs(rect.midY - 0.5) < 0.0001)
        #expect(unitRect.contains(rect))
    }
}
