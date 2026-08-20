//
//  GoogleGlyph.swift
//  SeeHangul
//
//  The four-colour "G". Drawn rather than shipped as an asset, like every other
//  mark in this app. Swap it for Google's official artwork before release —
//  their branding terms ask for the supplied file, not a redrawing.
//

import SwiftUI

struct GoogleGlyph: View {
    var size: CGFloat = 18

    // Proportions taken off the official mark on a 48pt grid: a ring of
    // thickness 9 at radius 17.5, and a bar from the centre to the right edge.
    private var thickness: CGFloat { size * 9 / 48 }
    private var radius: CGFloat { size * 17.5 / 48 }

    var body: some View {
        ZStack {
            arc(from: 210, to: 310, color: .googleRed)      // top
            arc(from: 150, to: 210, color: .googleYellow)   // left
            arc(from: 56, to: 150, color: .googleGreen)     // bottom
            arc(from: 310, to: 416, color: .googleBlue)     // right, through 0°

            // The crossbar, running in from the ring to the centre.
            Capsule(style: .continuous)
                .fill(Color.googleBlue)
                .frame(width: size * 20.7 / 48, height: thickness)
                .offset(x: size * 10.4 / 48, y: size * 0.25 / 48)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func arc(from start: Double, to end: Double, color: Color) -> some View {
        RingArc(start: .degrees(start), end: .degrees(end), radius: radius)
            .stroke(color, style: StrokeStyle(lineWidth: thickness, lineCap: .butt))
    }
}

/// One clockwise arc of the ring. Angles are screen angles: 0° points right.
private struct RingArc: Shape {
    let start: Angle
    let end: Angle
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: rect.midX, y: rect.midY),
                    radius: radius,
                    startAngle: start,
                    endAngle: end,
                    clockwise: false)
        return path
    }
}

private extension Color {
    static let googleBlue = Color(red: 66 / 255, green: 133 / 255, blue: 244 / 255)
    static let googleRed = Color(red: 234 / 255, green: 67 / 255, blue: 53 / 255)
    static let googleYellow = Color(red: 251 / 255, green: 188 / 255, blue: 5 / 255)
    static let googleGreen = Color(red: 52 / 255, green: 168 / 255, blue: 83 / 255)
}

#Preview {
    HStack(spacing: 20) {
        GoogleGlyph(size: 18)
        GoogleGlyph(size: 48)
        GoogleGlyph(size: 96)
    }
    .padding()
    .background(Color.neutral100)
}
