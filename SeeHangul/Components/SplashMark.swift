//
//  SplashMark.swift
//  SeeHangul
//
//  The launch mark: Ssiat's head-and-sprout rig from the splash handoff
//  (`Design/SeeHangul Learning App Design/SplashMark.dc.html`). It is the app
//  icon's geometry, not the full character — no arms, no feet — authored on the
//  208x208 canvas and scaled by `size / 208`.
//

import SwiftUI

struct SplashMark: View {
    /// Drives the sprout entrance. `false` holds the pre-roll pose.
    var isRisen: Bool = true
    var isLargeLeafOpen: Bool = true
    var isSmallLeafOpen: Bool = true
    /// Eyes and mouth settle a beat after the body lands.
    var isAwake: Bool = true
    var size: CGFloat = 208

    /// The canvas every measurement below is expressed in.
    private static let canvas: CGFloat = 208
    /// The body box inside that canvas — `left/right 16, top 70, bottom 14`.
    private static let body = CGSize(width: 176, height: 124)

    var body: some View {
        stage
            .frame(width: Self.canvas, height: Self.canvas)
            .scaleEffect(size / Self.canvas, anchor: .topLeading)
            // Scale is anchored top-left, so the frame must be too — otherwise
            // the drawing sits off-centre from its own bounds.
            .frame(width: size, height: size, alignment: .topLeading)
            .opacity(isRisen ? 1 : 0)
            .scaleEffect(isRisen ? 1 : 0.96)
            .offset(y: isRisen ? 0 : 34)
            .accessibilityHidden(true)
    }

    private var stage: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            Capsule()
                .fill(Color.sage)
                .frame(width: 9, height: 34)
                .offset(x: 96, y: 44)

            largeLeaf
            smallLeaf
            seedBody
                .frame(width: Self.body.width, height: Self.body.height)
                .offset(x: 16, y: 70)
        }
    }

    // MARK: - Sprout

    /// Fully rounded but for a pointed bottom-left tip, unfurling from that tip.
    private var largeLeaf: some View {
        EllipticalCornerShape(topLeading: .init(rx: 13, ry: 13),
                              topTrailing: .init(rx: 13, ry: 13),
                              bottomTrailing: .init(rx: 13, ry: 13),
                              bottomLeading: .init(rx: 5, ry: 5))
            .fill(Color.sage)
            .frame(width: 44, height: 26)
            .rotationEffect(.degrees(-14))
            .scaleEffect(isLargeLeafOpen ? 1 : 0.2, anchor: .bottomLeading)
            .opacity(isLargeLeafOpen ? 1 : 0)
            .offset(x: 102, y: 30)
    }

    /// The second leaf is pointed at the top-right and unfurls from there.
    private var smallLeaf: some View {
        EllipticalCornerShape(topLeading: .init(rx: 9.5, ry: 9.5),
                              topTrailing: .init(rx: 5, ry: 5),
                              bottomTrailing: .init(rx: 9.5, ry: 9.5),
                              bottomLeading: .init(rx: 9.5, ry: 9.5))
            .fill(Color.sage400)
            .frame(width: 34, height: 19)
            .rotationEffect(.degrees(16))
            .scaleEffect(isSmallLeafOpen ? 1 : 0.2, anchor: .topTrailing)
            .opacity(isSmallLeafOpen ? 1 : 0)
            .offset(x: 56, y: 44)
    }

    // MARK: - Body

    private var seedBody: some View {
        let shape = EllipticalCornerShape(
            topLeading: .fraction(0.48, 0.54, in: Self.body),
            topTrailing: .fraction(0.48, 0.54, in: Self.body),
            bottomTrailing: .fraction(0.44, 0.46, in: Self.body),
            bottomLeading: .fraction(0.44, 0.46, in: Self.body)
        )

        return ZStack(alignment: .topLeading) {
            shape
                .fill(LinearGradient(colors: [.accent500, .accent600],
                                     startPoint: .top, endPoint: .bottom))
                // `inset 0 -14px 22px rgba(143,78,35,.35)` — a warm shadow
                // hugging the underside.
                .overlay {
                    LinearGradient(colors: [.clear, Color.accent700.opacity(0.35)],
                                   startPoint: .center, endPoint: .bottom)
                        .blur(radius: 11)
                        .clipShape(shape)
                }

            cheek.offset(x: 12, y: 56)
            cheek.offset(x: Self.body.width - 12 - 26, y: 56)

            eye.offset(x: 22, y: 18)
            eye.offset(x: Self.body.width - 22 - 36, y: 18)

            mouth.offset(x: Self.body.width / 2 - 15, y: 58)
        }
        .clipped(antialiased: true)
    }

    private var cheek: some View {
        Capsule()
            .fill(Color.accent700.opacity(0.4))
            .frame(width: 26, height: 14)
    }

    // MARK: - Face

    private var eye: some View {
        ZStack(alignment: .topLeading) {
            Circle()
                .fill(Color.neutral100)
                .frame(width: 36, height: 36)
            Circle()
                .fill(Color.ink)
                .frame(width: 20, height: 20)
                .offset(x: 8, y: 7)
            Circle()
                .fill(Color.neutral100)
                .frame(width: 8, height: 8)
                .offset(x: 19, y: 6)
        }
        .frame(width: 36, height: 36, alignment: .topLeading)
        .scaleEffect(isAwake ? 1 : 0.8)
    }

    /// An open, delighted mouth — a 30x34 ellipse with a warm lower lip.
    private var mouth: some View {
        Ellipse()
            .fill(Color.ink)
            .frame(width: 30, height: 34)
            .overlay(alignment: .bottom) {
                Ellipse()
                    .fill(Color.brand.opacity(0.55))
                    .frame(width: 22, height: 8)
                    .offset(y: -2)
                    .blur(radius: 1)
            }
            .scaleEffect(x: isAwake ? 1 : 0.25, y: isAwake ? 1 : 0.18)
    }
}

#Preview {
    SplashMark(size: 229)
        .padding(40)
        .background(Color.bg)
}
