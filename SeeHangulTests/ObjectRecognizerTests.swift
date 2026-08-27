//
//  ObjectRecognizerTests.swift
//  SeeHangulTests
//

import CoreGraphics
import Testing
@testable import SeeHangul

struct ObjectRecognizerTests {

    @Test func aLandscapeCropCovers45PercentOfEachDimension() throws {
        let size = CGSize(width: 1600, height: 1200)
        let crop = try #require(ObjectRecognizer.centeredCropRect(for: size))

        #expect(crop.width == size.width * 0.45)
        #expect(crop.height == size.height * 0.45)
        #expect(crop.midX == size.width / 2)
        #expect(crop.midY == size.height / 2)
        #expect(CGRect(origin: .zero, size: size).contains(crop))
    }

    @Test func aPortraitCropCovers45PercentOfEachDimension() throws {
        let size = CGSize(width: 1200, height: 1600)
        let crop = try #require(ObjectRecognizer.centeredCropRect(for: size))

        #expect(crop.width == size.width * 0.45)
        #expect(crop.height == size.height * 0.45)
        #expect(crop.midX == size.width / 2)
        #expect(crop.midY == size.height / 2)
        #expect(CGRect(origin: .zero, size: size).contains(crop))
    }

    @Test func aSquareCropStaysCenteredAndInsideTheImage() throws {
        let size = CGSize(width: 1200, height: 1200)
        let crop = try #require(ObjectRecognizer.centeredCropRect(for: size))

        #expect(crop.width == size.width * 0.45)
        #expect(crop.height == size.height * 0.45)
        #expect(crop.midX == size.width / 2)
        #expect(crop.midY == size.height / 2)
        #expect(CGRect(origin: .zero, size: size).contains(crop))
    }

    @Test func anUnrecognisedOutcomeKeepsVisionHints() {
        let hints = ["cup", "goblet"]
        let outcome = ObjectRecognizer.Outcome.unrecognised(hints: hints)

        #expect(outcome == .unrecognised(hints: hints))
    }
}
