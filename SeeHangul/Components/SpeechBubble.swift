//
//  SpeechBubble.swift
//  SeeHangul
//

import SwiftUI


/// Radius 22 all round, with a 6pt notch at the bottom-left where it points
/// back at Ssiat.
struct SpeechBubble<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(
                EllipticalCornerShape(topLeading: .init(rx: 22, ry: 22),
                                      topTrailing: .init(rx: 22, ry: 22),
                                      bottomTrailing: .init(rx: 22, ry: 22),
                                      bottomLeading: .init(rx: 6, ry: 6))
                    .fill(Color.bg)
            )
    }
}
