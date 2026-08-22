//
//  SecondaryCapsuleButtonStyle.swift
//  SeeHangul
//
//  The unshadowed capsules under the OR divider on Sign in.
//

import SwiftUI

struct SecondaryCapsuleButtonStyle: ButtonStyle {
    var fill: Color
    var pressedOpacity: Double = 0.82

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(fill, in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? pressedOpacity : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == SecondaryCapsuleButtonStyle {
    /// `text` fill with a `bg` label — "Continue with Apple".
    static var inkCapsule: SecondaryCapsuleButtonStyle {
        SecondaryCapsuleButtonStyle(fill: .ink)
    }

    /// `neutral-100` fill with a `text` label — "Continue with Google".
    static var neutralCapsule: SecondaryCapsuleButtonStyle {
        SecondaryCapsuleButtonStyle(fill: .neutral100)
    }
}
