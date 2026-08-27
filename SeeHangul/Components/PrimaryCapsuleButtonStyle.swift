//
//  PrimaryCapsuleButtonStyle.swift
//  SeeHangul
//

import SwiftUI

/// Full-width capsule in `accent` with the warm accent-tinted shadow.
/// Pressed state steps one down the ramp, per the design system.
struct PrimaryCapsuleButtonStyle: ButtonStyle {
    var fill: Color = .brand
    var pressedFill: Color = .accent600

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? pressedFill : fill, in: Capsule())
            .contentShape(Capsule())
            .accentButtonShadow()
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PrimaryCapsuleButtonStyle {
    /// The default warm capsule.
    static var primaryCapsule: PrimaryCapsuleButtonStyle { PrimaryCapsuleButtonStyle() }

    /// Inverted for the accent-ground reward screen: `neutral-100` fill, `text` label.
    static var onAccent: PrimaryCapsuleButtonStyle {
        PrimaryCapsuleButtonStyle(fill: .neutral100,
                                  pressedFill: Color.neutral100.opacity(0.86))
    }
}
