//
//  TagPill.swift
//  SeeHangul
//
//  The small capsule label the album row and the word-detail tag row are built
//  from. Two sizes only — the row's 10pt and the detail card's 11pt.
//

import SwiftUI

struct TagPill: View {
    var text: String
    var background: Color
    var foreground: Color
    var size: Size = .row

    enum Size {
        case row, detail

        var font: CGFloat { self == .row ? 10 : 11 }
        var horizontalPadding: CGFloat { self == .row ? 11 : 13 }
        var verticalPadding: CGFloat { self == .row ? 6 : 8 }
    }

    var body: some View {
        Text(text)
            .font(AppFont.ui(size.font, .bold))
            .foregroundStyle(foreground)
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, size.verticalPadding)
            .background(background, in: Capsule())
    }
}

/// A room, coloured by `Word.Room`'s palette.
struct RoomTagPill: View {
    var room: Word.Room
    var size: TagPill.Size = .row

    var body: some View {
        TagPill(text: room.label,
                background: room.tagBackground,
                foreground: room.tagForeground,
                size: size)
    }
}

#Preview {
    VStack(spacing: 12) {
        HStack(spacing: 8) {
            ForEach(Word.Room.allCases, id: \.self) { room in
                RoomTagPill(room: room)
            }
        }
        RoomTagPill(room: .kitchen, size: .detail)
    }
    .padding()
    .background(Color.bg)
}
