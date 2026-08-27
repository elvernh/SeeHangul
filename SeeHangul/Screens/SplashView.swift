//
//  SplashView.swift
//  SeeHangul
//
//  The Sprout launch animation from the splash handoff — the seed rises, both
//  leaves unfurl, the wordmark settles under it and three dots carry the wait.
//  Every metric scales off `width / 320`, as the design sheet specifies.
//

import SwiftUI

struct SplashView: View {
    /// The full Sprout loop. The app never blocks on it — it reads mid-frame.
    static let duration: Double = 2.8
    /// How long the splash holds before the app is allowed to cut in: long
    /// enough for the mascot to land and the wordmark to settle.
    static let minimumHold: Duration = .seconds(1.9)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isRisen = false
    @State private var isLargeLeafOpen = false
    @State private var isSmallLeafOpen = false
    @State private var isAwake = false
    @State private var isWordmarkIn = false
    @State private var isPulsing = false

    var body: some View {
        GeometryReader { proxy in
            let k = proxy.size.width / 320

            ZStack {
                ground(in: proxy.size)
                halo(k: k)
                    .position(x: proxy.size.width / 2, y: proxy.size.height * 0.41)

                VStack(spacing: 26 * k) {
                    SplashMark(isRisen: isRisen,
                               isLargeLeafOpen: isLargeLeafOpen,
                               isSmallLeafOpen: isSmallLeafOpen,
                               isAwake: isAwake,
                               size: 208 * k * 1.1)
                    wordmark(k: k)
                }

                dots(k: k)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 48 * k)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .accessibilityElement()
        .accessibilityLabel("SeeHangul")
        .onAppear(perform: play)
    }

    // MARK: - Ground

    /// `radial-gradient(115% 78% at 50% 32%, neutral-100, bg 72%)`.
    private func ground(in size: CGSize) -> some View {
        RadialGradient(colors: [.neutral100, .bg],
                       center: UnitPoint(x: 0.5, y: 0.32),
                       startRadius: 0,
                       endRadius: size.width * 1.15 * 0.72)
            .background(Color.bg)
    }

    private func halo(k: CGFloat) -> some View {
        Circle()
            .fill(Color.sage.opacity(0.14))
            .frame(width: 260 * k, height: 260 * k)
    }

    // MARK: - Wordmark

    private func wordmark(k: CGFloat) -> some View {
        VStack(spacing: 9 * k) {
            Text("SeeHangul")
                .font(AppFont.display(34 * k))
                .foregroundStyle(Color.ink)
            Text("한글을 눈으로")
                .font(AppFont.hangul(14 * k))
                .foregroundStyle(Color.ink.opacity(0.55))
        }
        .opacity(isWordmarkIn ? 1 : 0)
        .offset(y: isWordmarkIn ? 0 : 14 * k)
    }

    // MARK: - Dots

    private func dots(k: CGFloat) -> some View {
        HStack(spacing: 7 * k) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.brand)
                    .frame(width: 7 * k, height: 7 * k)
                    .opacity(dotOpacity)
                    .animation(reduceMotion ? nil
                               : .easeInOut(duration: 0.55)
                                   .repeatForever()
                                   .delay(Double(index) * 0.16),
                               value: isPulsing)
            }
        }
    }

    private var dotOpacity: Double {
        if reduceMotion { return 0.6 }
        return isPulsing ? 1 : 0.25
    }

    // MARK: - Timeline

    /// Sprout, at the 2.8s reference duration. Overshoot lives in the curve —
    /// `cubic-bezier(.34, 1.4, .5, 1)` carries every element past 1 and back.
    private func play() {
        guard !reduceMotion else {
            // Reduce Motion ships the end state: no entrance, no pulse.
            isRisen = true
            isLargeLeafOpen = true
            isSmallLeafOpen = true
            isAwake = true
            isWordmarkIn = true
            return
        }

        withAnimation(overshoot(0.73)) { isRisen = true }
        withAnimation(overshoot(1.03).delay(0.20)) { isLargeLeafOpen = true }
        withAnimation(overshoot(1.03).delay(0.40)) { isSmallLeafOpen = true }
        withAnimation(overshoot(1.18).delay(0.78)) { isAwake = true }
        withAnimation(.easeOut(duration: 0.78).delay(0.84)) { isWordmarkIn = true }
        // The dots carry their own per-circle animation, stagger included.
        isPulsing = true
    }

    private func overshoot(_ duration: Double) -> Animation {
        .timingCurve(0.34, 1.4, 0.5, 1, duration: duration)
    }
}

#Preview {
    SplashView()
}
