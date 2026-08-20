//
//  StripePattern.swift
//  SeeHangul
//

import SwiftUI


/// The design system's striped fill, used for photo placeholders too.
struct StripePattern: View {
    var colors: [Color]
    var stripeWidth: CGFloat
    var angle: Angle = .degrees(135)

    var body: some View {
        GeometryReader { proxy in
            let span = proxy.size.width + proxy.size.height
            let count = Int(span / stripeWidth) + 2

            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { index in
                    colors[index % colors.count]
                        .frame(width: stripeWidth)
                }
            }
            .frame(width: span, height: span)
            .rotationEffect(angle)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .clipped()
    }
}
