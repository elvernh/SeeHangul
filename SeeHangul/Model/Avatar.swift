//
//  Avatar.swift
//  SeeHangul
//
//  The learner's face in the app: Ssiat wearing one of its expressions, on a
//  colour from the palette, optionally showing off one earned sticker. Pure —
//  the colours themselves live in `Theme.swift`, as every other token does.
//

import Foundation

struct Avatar: Equatable {
    var face: Face = .happy
    var ground: Ground = .sage
    /// `Word.Room.rawValue` of the sticker worn on the avatar. A sticker can be
    /// pinned only once it is earned, and it stops showing if the album loses it.
    var pinnedSticker: String?

    static let `default` = Avatar()

    enum Face: String, CaseIterable, Identifiable {
        case happy, curious, excited, proud, sleepy, oops

        var id: String { rawValue }

        var label: String {
            switch self {
            case .happy: "Happy"
            case .curious: "Curious"
            case .excited: "Excited"
            case .proud: "Proud"
            case .sleepy: "Sleepy"
            case .oops: "Oops"
            }
        }
    }

    enum Ground: String, CaseIterable, Identifiable {
        case sage, sand, cream, moss, ink

        var id: String { rawValue }

        var label: String {
            switch self {
            case .sage: "Sage"
            case .sand: "Sand"
            case .cream: "Cream"
            case .moss: "Moss"
            case .ink: "Ink"
            }
        }
    }

    /// The sticker to draw on the avatar: the pinned one, but only while the
    /// album still holds it. Un-earning a room quietly takes the badge off
    /// rather than leaving a sticker the learner no longer owns.
    func worn(from stickers: [EarnedSticker]) -> EarnedSticker? {
        guard let pinnedSticker else { return nil }
        return stickers.first { $0.id == pinnedSticker }
    }
}
