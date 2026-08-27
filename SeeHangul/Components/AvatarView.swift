//
//  AvatarView.swift
//  SeeHangul
//
//  The learner's avatar: Ssiat on a coloured disc, with the pinned sticker
//  riding the bottom-right edge. Used at hero size on Profile and at thumb size
//  in the editor's face picker.
//

import SwiftUI

struct AvatarView: View {
    var avatar: Avatar
    /// Already resolved against the album — pass `nil` for no badge.
    var sticker: EarnedSticker?
    var size: CGFloat = 96
    /// The hero breathes; the pickers hold still so the grid does not shimmer.
    var isAnimated: Bool = false

    var body: some View {
        disc
            .overlay(alignment: .bottomTrailing) {
                if let sticker {
                    badge(sticker)
                        .offset(x: size * 0.04, y: size * 0.04)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(label)
    }

    private var disc: some View {
        Circle()
            .fill(avatar.ground.color)
            .frame(width: size, height: size)
            .overlay {
                // Ssiat is authored on a 200pt canvas and is 216 wide with its
                // arms out. Drawn at 0.84× the disc it fits whole, sprout and
                // feet included; the nudge centres the drawing, not the canvas.
                Mascot(expression: avatar.face.expression,
                       loop: isAnimated ? .breathe : .none,
                       size: size * 0.84)
                    .offset(y: -size * 0.017)
            }
            .clipShape(Circle())
    }

    private func badge(_ sticker: EarnedSticker) -> some View {
        Text(sticker.glyph)
            .font(AppFont.hangul(size * 0.2))
            .foregroundStyle(sticker.room.stickerForeground)
            .frame(width: size * 0.36, height: size * 0.36)
            .background(sticker.room.stickerBackground, in: Circle())
            .overlay { Circle().strokeBorder(Color.bg, lineWidth: size * 0.035) }
    }

    private var label: String {
        guard let sticker else { return "Your avatar, \(avatar.face.label)" }
        return "Your avatar, \(avatar.face.label), wearing the \(sticker.room.label) sticker"
    }
}

extension Avatar.Face {
    var expression: Mascot.Expression {
        switch self {
        case .happy: .happy
        case .curious: .curious
        case .excited: .excited
        case .proud: .proud
        case .sleepy: .sleepy
        case .oops: .oops
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        AvatarView(avatar: Avatar(),
                   sticker: EarnedSticker(room: .kitchen, glyph: "컵"),
                   size: 108)

        HStack(spacing: 12) {
            ForEach(Avatar.Ground.allCases) { ground in
                AvatarView(avatar: Avatar(face: .excited, ground: ground), sticker: nil, size: 58)
            }
        }
    }
    .padding(40)
    .background(Color.bg)
}
