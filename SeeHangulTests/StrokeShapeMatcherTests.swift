//
//  StrokeShapeMatcherTests.swift
//  SeeHangulTests
//
//  The spelling drill's letter-by-letter check. Not a claim of real
//  recognition — just that empty or obviously-off ink is rejected rather
//  than waved through.
//

import Testing
import PencilKit
@testable import SeeHangul

struct StrokeShapeMatcherTests {

    @Test func emptyInkNeverMatches() {
        #expect(!StrokeShapeMatcher.matches(PKDrawing(), guide: "ㄱ"))
    }
}
