//
//  StrokeShapeMatcher.swift
//  SeeHangul
//
//  A rough, non-OCR check for the spelling drill's letter-by-letter reps.
//  Vision's text recognition reads whole, valid Hangul blocks — a lone jamo
//  like ㄱ or ㅓ isn't one, so `HandwritingRecognizer` can't score it. This
//  checks shape instead: how much of the guide letter's footprint the ink
//  covers, and how much of the ink actually lands on it. Approximate, but a
//  real, computed check — not a pass-everything stand-in.
//

import UIKit
import PencilKit

enum StrokeShapeMatcher {
    /// The square both the guide glyph and the ink are rendered into before
    /// comparing — independent of whatever size the canvas draws on screen.
    static let canvasSize = CGSize(width: 260, height: 260)

    /// How much of the guide's footprint the ink has to cover, and how much of
    /// the ink has to actually land on the guide — loose on both counts, since
    /// this is a shape hint, not a grader.
    private static let coverageThreshold = 0.45
    private static let precisionThreshold = 0.3
    private static let gridSize = 24

    static func matches(_ drawing: PKDrawing,
                        guide: String,
                        canvasSize: CGSize = StrokeShapeMatcher.canvasSize,
                        guideFontSize: CGFloat? = nil) -> Bool {
        guard let guideGrid = alphaGrid(of: renderedGlyph(guide,
                                                          canvasSize: canvasSize,
                                                          fontSize: guideFontSize)),
              let inkGrid = alphaGrid(of: renderedInk(drawing, canvasSize: canvasSize))
        else { return false }

        let guideCells = guideGrid.filter { $0 }.count
        guard guideCells > 0 else { return false }

        var overlap = 0
        var inkCells = 0
        for i in 0..<guideGrid.count {
            if inkGrid[i] { inkCells += 1 }
            if guideGrid[i] && inkGrid[i] { overlap += 1 }
        }
        guard inkCells > 0 else { return false }

        let coverage = Double(overlap) / Double(guideCells)
        let precision = Double(overlap) / Double(inkCells)
        return coverage >= coverageThreshold && precision >= precisionThreshold
    }

    /// A retracing-specific comparison. Each footprint is expanded by one
    /// grid cell before measuring the other, forgiving normal finger offset
    /// and stroke-width differences without allowing unrelated scribbles.
    static func matchesRetracing(_ drawing: PKDrawing,
                                 guide: String,
                                 canvasSize: CGSize,
                                 guideFontSize: CGFloat) -> Bool {
        guard let guideGrid = alphaGrid(of: renderedGlyph(guide,
                                                          canvasSize: canvasSize,
                                                          fontSize: guideFontSize)),
              let inkGrid = alphaGrid(of: renderedInk(drawing, canvasSize: canvasSize))
        else { return false }

        let guideCells = guideGrid.filter { $0 }.count
        let inkCells = inkGrid.filter { $0 }.count
        guard guideCells > 0, inkCells > 0 else { return false }

        guard let guideFootprint = footprint(of: guideGrid),
              let inkFootprint = footprint(of: inkGrid),
              Double(inkFootprint.width) / Double(guideFootprint.width) >= 0.6,
              Double(inkFootprint.height) / Double(guideFootprint.height) >= 0.6,
              Double(inkCells) / Double(guideCells) >= 0.18
        else { return false }

        let nearbyGuide = dilated(guideGrid)
        let nearbyInk = dilated(inkGrid)
        var coveredGuideCells = 0
        var alignedInkCells = 0

        for index in guideGrid.indices {
            if guideGrid[index] && nearbyInk[index] { coveredGuideCells += 1 }
            if inkGrid[index] && nearbyGuide[index] { alignedInkCells += 1 }
        }

        let coverage = Double(coveredGuideCells) / Double(guideCells)
        let precision = Double(alignedInkCells) / Double(inkCells)
        return coverage >= 0.55 && precision >= 0.55
    }

    private static func footprint(of grid: [Bool]) -> (width: Int, height: Int)? {
        var minimumRow = gridSize
        var maximumRow = -1
        var minimumColumn = gridSize
        var maximumColumn = -1

        for row in 0..<gridSize {
            for column in 0..<gridSize where grid[row * gridSize + column] {
                minimumRow = min(minimumRow, row)
                maximumRow = max(maximumRow, row)
                minimumColumn = min(minimumColumn, column)
                maximumColumn = max(maximumColumn, column)
            }
        }

        guard maximumRow >= minimumRow, maximumColumn >= minimumColumn else { return nil }
        return (maximumColumn - minimumColumn + 1, maximumRow - minimumRow + 1)
    }

    private static func dilated(_ grid: [Bool]) -> [Bool] {
        var result = grid
        for row in 0..<gridSize {
            for column in 0..<gridSize where grid[row * gridSize + column] {
                for nearbyRow in max(0, row - 1)...min(gridSize - 1, row + 1) {
                    for nearbyColumn in max(0, column - 1)...min(gridSize - 1, column + 1) {
                        result[nearbyRow * gridSize + nearbyColumn] = true
                    }
                }
            }
        }
        return result
    }

    /// The guide letter, centred in `canvasSize` at the same font the app
    /// draws Hangul with — matched loosely, not pixel-for-pixel, against
    /// whatever the learner traced over.
    private static func renderedGlyph(_ text: String,
                                      canvasSize: CGSize,
                                      fontSize: CGFloat?) -> UIImage {
        UIGraphicsImageRenderer(size: canvasSize).image { _ in
            let resolvedFontSize = fontSize ?? canvasSize.height * 0.72
            let font = UIFont(name: "Jua-Regular", size: resolvedFontSize)
                ?? .systemFont(ofSize: resolvedFontSize)
            let attributed = NSAttributedString(string: text, attributes: [.font: font])
            let size = attributed.size()
            let origin = CGPoint(x: (canvasSize.width - size.width) / 2,
                                 y: (canvasSize.height - size.height) / 2)
            attributed.draw(at: origin)
        }
    }

    private static func renderedInk(_ drawing: PKDrawing, canvasSize: CGSize) -> UIImage {
        drawing.image(from: CGRect(origin: .zero, size: canvasSize), scale: 1)
    }

    /// Downsamples an image's alpha channel into a `gridSize` × `gridSize`
    /// grid — "is there ink (or glyph) roughly here" — by drawing it straight
    /// into a small ARGB context and reading each pixel's alpha byte.
    private static func alphaGrid(of image: UIImage) -> [Bool]? {
        guard let cgImage = image.cgImage else { return nil }

        var pixels = [UInt8](repeating: 0, count: gridSize * gridSize * 4)
        guard let context = CGContext(data: &pixels,
                                      width: gridSize,
                                      height: gridSize,
                                      bitsPerComponent: 8,
                                      bytesPerRow: gridSize * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }

        context.interpolationQuality = .none
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: gridSize, height: gridSize))

        var grid = [Bool](repeating: false, count: gridSize * gridSize)
        for i in 0..<(gridSize * gridSize) {
            grid[i] = pixels[i * 4 + 3] > 40
        }
        return grid
    }
}
