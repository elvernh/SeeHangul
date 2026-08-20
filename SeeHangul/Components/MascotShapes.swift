//
//  MascotShapes.swift
//  SeeHangul
//
//  Primitives the mascot is drawn from. The design canvas describes Ssiat with
//  CSS `border-radius` percentages and single-edge borders; these shapes are the
//  SwiftUI equivalents.
//

import SwiftUI

/// A rounded rectangle whose four corners each carry their own elliptical radii,
/// matching CSS `border-radius: a b c d / e f g h`.
struct EllipticalCornerShape: Shape {
    struct Corner {
        var rx: CGFloat
        var ry: CGFloat

        static let zero = Corner(rx: 0, ry: 0)

        /// Corner radii expressed as a fraction of the box, as CSS percentages are.
        static func fraction(_ x: CGFloat, _ y: CGFloat, in size: CGSize) -> Corner {
            Corner(rx: size.width * x, ry: size.height * y)
        }
    }

    var topLeading: Corner
    var topTrailing: Corner
    var bottomTrailing: Corner
    var bottomLeading: Corner

    /// Circular-arc Bézier constant.
    private let k: CGFloat = 0.5523

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let tl = topLeading, tr = topTrailing, br = bottomTrailing, bl = bottomLeading
        var p = Path()

        p.move(to: CGPoint(x: tl.rx, y: 0))
        p.addLine(to: CGPoint(x: w - tr.rx, y: 0))
        p.addCurve(to: CGPoint(x: w, y: tr.ry),
                   control1: CGPoint(x: w - tr.rx * (1 - k), y: 0),
                   control2: CGPoint(x: w, y: tr.ry * (1 - k)))
        p.addLine(to: CGPoint(x: w, y: h - br.ry))
        p.addCurve(to: CGPoint(x: w - br.rx, y: h),
                   control1: CGPoint(x: w, y: h - br.ry * (1 - k)),
                   control2: CGPoint(x: w - br.rx * (1 - k), y: h))
        p.addLine(to: CGPoint(x: bl.rx, y: h))
        p.addCurve(to: CGPoint(x: 0, y: h - bl.ry),
                   control1: CGPoint(x: bl.rx * (1 - k), y: h),
                   control2: CGPoint(x: 0, y: h - bl.ry * (1 - k)))
        p.addLine(to: CGPoint(x: 0, y: tl.ry))
        p.addCurve(to: CGPoint(x: tl.rx, y: 0),
                   control1: CGPoint(x: 0, y: tl.ry * (1 - k)),
                   control2: CGPoint(x: tl.rx * (1 - k), y: 0))
        p.closeSubpath()

        return p.offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

/// A single elliptical arc spanning the width of its box — the smile (`bottom`)
/// and the excited eye (`top`). Equivalent to a one-edge CSS border on a box
/// with two fully rounded corners.
struct ArcShape: Shape {
    enum Edge { case top, bottom }

    var edge: Edge
    var lineWidth: CGFloat

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let rx = w / 2
        // The stroke sits inside the box, as a CSS border does.
        let ry = rect.height - lineWidth / 2
        let inset = lineWidth / 2
        let k: CGFloat = 0.5523
        var p = Path()

        switch edge {
        case .bottom:
            p.move(to: CGPoint(x: inset, y: 0))
            p.addCurve(to: CGPoint(x: rx, y: ry),
                       control1: CGPoint(x: inset, y: ry * k),
                       control2: CGPoint(x: rx - rx * k, y: ry))
            p.addCurve(to: CGPoint(x: w - inset, y: 0),
                       control1: CGPoint(x: rx + rx * k, y: ry),
                       control2: CGPoint(x: w - inset, y: ry * k))
        case .top:
            let base = rect.height
            p.move(to: CGPoint(x: inset, y: base))
            p.addCurve(to: CGPoint(x: rx, y: base - ry),
                       control1: CGPoint(x: inset, y: base - ry * k),
                       control2: CGPoint(x: rx - rx * k, y: base - ry))
            p.addCurve(to: CGPoint(x: w - inset, y: base),
                       control1: CGPoint(x: rx + rx * k, y: base - ry),
                       control2: CGPoint(x: w - inset, y: base - ry * k))
        }

        return p.offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

/// The four-point sparkle that pops next to an excited Ssiat.
struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let points: [(CGFloat, CGFloat)] = [
            (0.5, 0), (0.6, 0.4), (1, 0.5), (0.6, 0.6),
            (0.5, 1), (0.4, 0.6), (0, 0.5), (0.4, 0.4),
        ]
        var p = Path()
        for (i, pt) in points.enumerated() {
            let point = CGPoint(x: rect.minX + w * pt.0, y: rect.minY + h * pt.1)
            i == 0 ? p.move(to: point) : p.addLine(to: point)
        }
        p.closeSubpath()
        return p
    }
}
