//
//  Mascot.swift
//  SeeHangul
//
//  씨앗 / Ssiat — a seed with a sprout, the thing that grows every time you name
//  an object. Geometry is authored on the 200x200 design canvas from the handoff
//  and scaled by `size / 200`.
//

import SwiftUI

struct Mascot: View {
    enum Expression {
        case happy, curious, excited, proud, sleepy, oops
    }

    enum Loop {
        case bob, breathe, jump, lean, pop, none
    }

    var expression: Expression = .happy
    var loop: Loop = .bob
    var size: CGFloat = 180
    /// Waves the right arm on top of the loop. Meant to be used once, on first launch.
    var wave: Bool = false
    var tag: String?

    /// The canvas every measurement below is expressed in.
    private static let canvas: CGFloat = 200

    var body: some View {
        stage
            .frame(width: Self.canvas, height: Self.canvas)
            .modifier(MascotLoopModifier(loop: loop))
            .scaleEffect(size / Self.canvas, anchor: .topLeading)
            // The scale is anchored top-left, so the frame must be too —
            // otherwise the drawing sits off-centre from its own bounds.
            .frame(width: size, height: size, alignment: .topLeading)
            .accessibilityHidden(true)
    }

    // MARK: - Stage

    private var stage: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            if expression == .sleepy { sleepMarks }
            if expression == .excited { sparkles }

            sprout
            seedBody(in: CGSize(width: 156, height: 138))
                .frame(width: 156, height: 138)
                .offset(x: 22, y: 42)
            arms
            feet

        }
        .overlay(alignment: .bottom) {
            if let tag {
                Text(tag)
                    .font(AppFont.hangul(15))
                    .foregroundStyle(Color.bg)
                    .fixedSize()
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background(Color.ink, in: Capsule())
                    .offset(y: 4)
            }
        }
    }

    // MARK: - Sprout

    private var sprout: some View {
        ZStack(alignment: .topLeading) {
            Capsule()
                .fill(Color.sage)
                .frame(width: 7, height: 26)
                .offset(x: 96.5, y: 18)

            // Large leaf: fully rounded but for a pointed bottom-left tip.
            EllipticalCornerShape(topLeading: .init(rx: 10, ry: 10),
                                  topTrailing: .init(rx: 10, ry: 10),
                                  bottomTrailing: .init(rx: 10, ry: 10),
                                  bottomLeading: .zero)
                .fill(Color.sage)
                .frame(width: 34, height: 20)
                .rotationEffect(.degrees(-14))
                .offset(x: 102, y: 8)

            // Smaller second leaf, pointed at the top-right.
            EllipticalCornerShape(topLeading: .init(rx: 7.5, ry: 7.5),
                                  topTrailing: .zero,
                                  bottomTrailing: .init(rx: 7.5, ry: 7.5),
                                  bottomLeading: .init(rx: 7.5, ry: 7.5))
                .fill(Color.sage400)
                .frame(width: 26, height: 15)
                .rotationEffect(.degrees(16))
                .offset(x: 64, y: 20)
        }
    }

    // MARK: - Body

    private func seedBody(in size: CGSize) -> some View {
        let shape = EllipticalCornerShape(
            topLeading: .fraction(0.48, 0.56, in: size),
            topTrailing: .fraction(0.48, 0.56, in: size),
            bottomTrailing: .fraction(0.44, 0.44, in: size),
            bottomLeading: .fraction(0.44, 0.44, in: size)
        )

        return ZStack(alignment: .topLeading) {
            shape
                .fill(LinearGradient(colors: [.accent500, .accent600],
                                     startPoint: .top, endPoint: .bottom))
                // `inset 0 -10px 18px` — a warm shadow hugging the underside.
                .overlay {
                    LinearGradient(colors: [.clear, Color.accent700.opacity(0.35)],
                                   startPoint: .center, endPoint: .bottom)
                        .blur(radius: 9)
                        .clipShape(shape)
                }

            Capsule()
                .fill(Color.accent200)
                .opacity(0.38)
                .frame(width: 80, height: 52)
                .offset(x: 38, y: 78)

            cheek.offset(x: 20, y: 52)
            cheek.offset(x: 116, y: 52)

            eyes
            mouth

            if expression == .excited {
                EllipticalCornerShape(topLeading: .zero, topTrailing: .zero,
                                      bottomTrailing: .init(rx: 11, ry: 11),
                                      bottomLeading: .init(rx: 11, ry: 11))
                    .fill(Color.accent300)
                    .frame(width: 22, height: 11)
                    .offset(x: 67, y: 80)
            }
        }
        .clipped(antialiased: true)
    }

    private var cheek: some View {
        Capsule()
            .fill(Color.accent700.opacity(0.4))
            .frame(width: 20, height: 11)
    }

    // MARK: - Eyes

    @ViewBuilder
    private var eyes: some View {
        switch expression {
        case .happy, .curious, .oops:
            BlinkingEye(pupilX: 7, highlightX: 14).offset(x: 32, y: 26)
            BlinkingEye(pupilX: 6, highlightX: 13).offset(x: 98, y: 26)
        case .excited:
            ArcShape(edge: .top, lineWidth: 5)
                .stroke(Color.ink, lineWidth: 5)
                .frame(width: 28, height: 15)
                .offset(x: 31, y: 30)
            ArcShape(edge: .top, lineWidth: 5)
                .stroke(Color.ink, lineWidth: 5)
                .frame(width: 28, height: 15)
                .offset(x: 97, y: 30)
        case .proud, .sleepy:
            shutEye.offset(x: 33, y: 38)
            shutEye.offset(x: 99, y: 38)
        }

        if expression == .curious {
            Capsule()
                .fill(Color.ink)
                .frame(width: 26, height: 5)
                .rotationEffect(.degrees(-16))
                .offset(x: 100, y: 17)
        }
    }

    private var shutEye: some View {
        Capsule().fill(Color.ink).frame(width: 24, height: 5)
    }

    // MARK: - Mouth

    @ViewBuilder
    private var mouth: some View {
        switch expression {
        case .happy:
            ArcShape(edge: .bottom, lineWidth: 5)
                .stroke(Color.ink, lineWidth: 5)
                .frame(width: 40, height: 20)
                .offset(x: 58, y: 64)
        case .proud:
            ArcShape(edge: .bottom, lineWidth: 5)
                .stroke(Color.ink, lineWidth: 5)
                .frame(width: 46, height: 24)
                .offset(x: 55, y: 62)
        case .curious:
            Circle().fill(Color.ink)
                .frame(width: 16, height: 16)
                .offset(x: 70, y: 66)
        case .excited:
            EllipticalCornerShape(topLeading: .init(rx: 10, ry: 10),
                                  topTrailing: .init(rx: 10, ry: 10),
                                  bottomTrailing: .init(rx: 21, ry: 17),
                                  bottomLeading: .init(rx: 21, ry: 17))
                .fill(Color.ink)
                .frame(width: 42, height: 34)
                .offset(x: 57, y: 58)
        case .sleepy:
            Circle().strokeBorder(Color.ink, lineWidth: 4)
                .frame(width: 18, height: 18)
                .offset(x: 69, y: 66)
        case .oops:
            Capsule().fill(Color.ink)
                .frame(width: 30, height: 6)
                .offset(x: 63, y: 70)
        }
    }

    // MARK: - Arms and feet

    private var armsUp: Bool { expression == .proud || expression == .excited }

    private var arms: some View {
        ZStack(alignment: .topLeading) {
            arm
                .rotationEffect(.degrees(armsUp ? -58 : 14))
                .offset(x: armsUp ? -6 : -8, y: 96)

            Group {
                if armsUp {
                    arm.rotationEffect(.degrees(58))
                } else if wave {
                    WavingArm { arm }
                } else {
                    arm.rotationEffect(.degrees(-14), anchor: .leading)
                }
            }
            .offset(x: armsUp ? 160 : 162, y: 96)
        }
    }

    private var arm: some View {
        Capsule().fill(Color.accent600).frame(width: 46, height: 17)
    }

    private var feet: some View {
        ZStack(alignment: .topLeading) {
            foot.offset(x: 68, y: 184)
            foot.offset(x: 104, y: 184)
        }
    }

    private var foot: some View {
        Capsule().fill(Color.accent700).frame(width: 28, height: 14)
    }

    // MARK: - Expression extras

    private var sparkles: some View {
        ZStack(alignment: .topLeading) {
            PulsingSparkle(color: .sage, delay: 0)
                .frame(width: 14, height: 14)
                .offset(x: 12, y: 26)
            PulsingSparkle(color: .brand, delay: 0.5)
                .frame(width: 10, height: 10)
                .offset(x: 182, y: 44)
        }
    }

    private var sleepMarks: some View {
        ZStack(alignment: .topLeading) {
            DriftingZ(size: 15, opacity: 0.4, delay: 0).offset(x: 118, y: 14)
            DriftingZ(size: 12, opacity: 0.32, delay: 0.9).offset(x: 112, y: 26)
        }
    }
}

// MARK: - Animated parts

/// The 26pt eye, blinking in the last 8% of a 4.4s cycle.
private struct BlinkingEye: View {
    var pupilX: CGFloat
    var highlightX: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            eye
        } else {
            KeyframeAnimator(initialValue: 1.0, repeating: true) { scaleY in
                eye.scaleEffect(x: 1, y: scaleY)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(1.0, duration: 4.048)
                    LinearKeyframe(0.08, duration: 0.132)
                    LinearKeyframe(0.08, duration: 0.088)
                    LinearKeyframe(1.0, duration: 0.132)
                }
            }
        }
    }

    private var eye: some View {
        ZStack(alignment: .topLeading) {
            Circle().fill(Color.neutral100)
            Circle().fill(Color.ink)
                .frame(width: 13, height: 13)
                .offset(x: pupilX, y: 7)
            Circle().fill(Color.neutral100)
                .frame(width: 5, height: 5)
                .offset(x: highlightX, y: 6)
        }
        .frame(width: 26, height: 26)
    }
}

/// The right arm swinging 18° → −42°, pivoting at the shoulder.
private struct WavingArm<Content: View>: View {
    @ViewBuilder var content: () -> Content

    @State private var raised = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        content()
            .rotationEffect(.degrees(raised ? -42 : 18), anchor: .leading)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                    raised = true
                }
            }
    }
}

private struct PulsingSparkle: View {
    var color: Color
    var delay: Double

    @State private var big = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        SparkleShape()
            .fill(color)
            .opacity(big ? 1 : 0.25)
            .scaleEffect(big ? 1 : 0.7)
            .rotationEffect(.degrees(big ? 35 : 0))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true).delay(delay)) {
                    big = true
                }
            }
    }
}

private struct DriftingZ: View {
    var size: CGFloat
    var opacity: Double
    var delay: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let glyph = Text("z")
            .font(AppFont.ui(size, .bold))
            .foregroundStyle(Color.ink.opacity(opacity))

        if reduceMotion {
            glyph
        } else {
            KeyframeAnimator(initialValue: ZPhase(), repeating: true) { phase in
                glyph
                    .opacity(phase.opacity)
                    .scaleEffect(phase.scale)
                    .offset(x: phase.x, y: phase.y)
            } keyframes: { _ in
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(1, duration: 0.91)
                    LinearKeyframe(0, duration: 1.69)
                }
                KeyframeTrack(\.x) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(16, duration: 2.6)
                }
                KeyframeTrack(\.y) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(-26, duration: 2.6)
                }
                KeyframeTrack(\.scale) {
                    LinearKeyframe(0.7, duration: delay)
                    LinearKeyframe(1.1, duration: 2.6)
                }
            }
        }
    }

    private struct ZPhase {
        var opacity: Double = 0
        var x: CGFloat = 0
        var y: CGFloat = 0
        var scale: CGFloat = 0.7
    }
}

// MARK: - Loops

/// The five idle loops. Kept on its own container so the loop transform and the
/// size scale never fight over the same node.
private struct MascotLoopModifier: ViewModifier {
    var loop: Mascot.Loop

    @State private var advanced = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            switch loop {
            case .jump:
                KeyframeAnimator(initialValue: JumpPose(), repeating: true) { pose in
                    content
                        .scaleEffect(x: 1, y: pose.scaleY, anchor: .bottom)
                        .offset(y: pose.y)
                } keyframes: { _ in
                    KeyframeTrack(\.y) {
                        LinearKeyframe(0, duration: 0.27)
                        CubicKeyframe(-26, duration: 0.405)
                        CubicKeyframe(0, duration: 0.375)
                        LinearKeyframe(0, duration: 0.45)
                    }
                    KeyframeTrack(\.scaleY) {
                        CubicKeyframe(0.9, duration: 0.27)
                        CubicKeyframe(1.06, duration: 0.405)
                        CubicKeyframe(0.94, duration: 0.375)
                        CubicKeyframe(1.0, duration: 0.45)
                    }
                }
            case .bob:
                content
                    .rotationEffect(.degrees(advanced ? -1.5 : 0))
                    .offset(y: advanced ? -9 : 0)
                    .onAppear { run(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) }
            case .breathe:
                content
                    .scaleEffect(advanced ? 1.035 : 1)
                    .onAppear { run(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) }
            case .lean:
                content
                    .rotationEffect(.degrees(advanced ? 6 : -5))
                    .offset(x: advanced ? 5 : -4)
                    .onAppear { run(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) }
            case .pop:
                content
                    .scaleEffect(advanced ? 1 : 0.72)
                    .onAppear { run(.spring(response: 0.42, dampingFraction: 0.58)) }
            case .none:
                content
            }
        }
    }

    private func run(_ animation: Animation) {
        withAnimation(animation) { advanced = true }
    }

    private struct JumpPose {
        var y: CGFloat = 0
        var scaleY: CGFloat = 1
    }
}

// MARK: - Previews

#Preview("Expressions") {
    ScrollView {
        VStack(spacing: 24) {
            Mascot(expression: .happy, loop: .bob, size: 160, wave: true)
            Mascot(expression: .curious, loop: .breathe, size: 160)
            Mascot(expression: .excited, loop: .jump, size: 160)
            Mascot(expression: .proud, loop: .lean, size: 160)
            Mascot(expression: .sleepy, loop: .breathe, size: 160)
            Mascot(expression: .oops, loop: .none, size: 160, tag: "앗!")
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
    .background(Color.bg)
}
