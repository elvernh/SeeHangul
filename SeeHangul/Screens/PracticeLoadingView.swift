//
//  PracticeLoadingView.swift
//  SeeHangul
//
//  The Sprout mark and carrier dots from `SplashView`, shown for a beat while
//  a practice session is drawn together. Same rig, same overshoot timeline —
//  only the wordmark is swapped for a caption that names the wait.
//

import SwiftUI

struct PracticeLoadingView: View {
    /// How long the loader holds before the session is allowed to cut in: long
    /// enough for the mark to land, the caption to settle, and the fun fact
    /// underneath it to actually be read.
    static let minimumHold: Duration = .seconds(2.8)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isRisen = false
    @State private var isLargeLeafOpen = false
    @State private var isSmallLeafOpen = false
    @State private var isAwake = false
    @State private var isCaptionIn = false
    @State private var isPulsing = false
    /// Picked once when the loader is created, so a fresh session shows a
    /// different fact than the last one.
    @State private var fact = KoreanFunFact.random()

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
                    caption(k: k)
                }

                dots(k: k)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 48 * k)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .accessibilityElement()
        .accessibilityLabel("Getting your practice ready. Did you know? \(fact)")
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

    // MARK: - Caption

    private func caption(k: CGFloat) -> some View {
        VStack(spacing: 22 * k) {
            VStack(spacing: 9 * k) {
                Text("Getting your practice ready")
                    .font(AppFont.ui(15 * k, .bold))
                    .foregroundStyle(Color.ink)
                Text("연습 준비 중")
                    .font(AppFont.hangul(13 * k))
                    .foregroundStyle(Color.ink.opacity(0.55))
            }
            funFact(k: k)
        }
        .opacity(isCaptionIn ? 1 : 0)
        .offset(y: isCaptionIn ? 0 : 14 * k)
    }

    /// A "did you know?" line to read during the fixed hold — a different
    /// one each time the loader comes up.
    private func funFact(k: CGFloat) -> some View {
        VStack(spacing: 5 * k) {
            Text("DID YOU KNOW?")
                .font(AppFont.ui(10 * k, .bold))
                .tracking(1.1)
                .foregroundStyle(Color.sage700)
            Text(fact)
                .font(AppFont.ui(12.5 * k))
                .lineSpacing(3)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink.opacity(0.6))
        }
        .frame(maxWidth: 260 * k)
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

    /// The Sprout entrance, matched to `SplashView`. Overshoot lives in the
    /// curve — `cubic-bezier(.34, 1.4, .5, 1)`.
    private func play() {
        guard !reduceMotion else {
            isRisen = true
            isLargeLeafOpen = true
            isSmallLeafOpen = true
            isAwake = true
            isCaptionIn = true
            return
        }

        withAnimation(overshoot(0.73)) { isRisen = true }
        withAnimation(overshoot(1.03).delay(0.20)) { isLargeLeafOpen = true }
        withAnimation(overshoot(1.03).delay(0.40)) { isSmallLeafOpen = true }
        withAnimation(overshoot(1.18).delay(0.78)) { isAwake = true }
        withAnimation(.easeOut(duration: 0.78).delay(0.84)) { isCaptionIn = true }
        isPulsing = true
    }

    private func overshoot(_ duration: Double) -> Animation {
        .timingCurve(0.34, 1.4, 0.5, 1, duration: duration)
    }
}

#Preview {
    PracticeLoadingView()
}
