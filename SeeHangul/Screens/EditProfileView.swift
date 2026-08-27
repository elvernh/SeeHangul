//
//  EditProfileView.swift
//  SeeHangul
//
//  Profile's editor: the name, Ssiat's face, the disc it sits on, and which
//  earned sticker to wear. Nothing here can be got wrong — every choice is a
//  pick from a closed set, and the preview at the top shows the result.
//

import SwiftUI

struct EditProfileView: View {
    /// Stickers the learner actually owns. An empty case hides the pin row.
    let stickers: [EarnedSticker]
    let initialName: String
    let initialAvatar: Avatar
    let onSave: (String, Avatar) -> Void
    let onCancel: () -> Void

    @State private var name: String
    @State private var avatar: Avatar

    init(stickers: [EarnedSticker],
         initialName: String,
         initialAvatar: Avatar,
         onSave: @escaping (String, Avatar) -> Void,
         onCancel: @escaping () -> Void) {
        self.stickers = stickers
        self.initialName = initialName
        self.initialAvatar = initialAvatar
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: initialName)
        _avatar = State(initialValue: initialAvatar)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    preview

                    AuthField(label: "NAME",
                              placeholder: "What should Ssiat call you?",
                              text: $name,
                              contentType: .givenName,
                              submitLabel: .done)

                    picker("Face") { faces }
                    picker("Colour") { grounds }

                    if !stickers.isEmpty {
                        picker("Sticker") { pins }
                    }

                    Spacer().frame(height: 8)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
            .background(Color.bg.ignoresSafeArea())
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                        .font(AppFont.ui(15, .medium))
                        .foregroundStyle(Color.ink.opacity(0.6))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { onSave(name, avatar) }
                        .font(AppFont.ui(15, .bold))
                        .foregroundStyle(Color.accent700)
                }
            }
        }
    }

    // MARK: - Preview

    private var preview: some View {
        VStack(spacing: 12) {
            AvatarView(avatar: avatar,
                       sticker: avatar.worn(from: stickers),
                       size: 132,
                       isAnimated: true)
                .animation(.easeOut(duration: 0.2), value: avatar)

            Text(name.trimmingCharacters(in: .whitespaces).isEmpty ? initialName : name)
                .font(AppFont.display(22))
                .foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .background(Color.neutral100, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
    }

    // MARK: - Pickers

    private var faces: some View {
        FlowRow(spacing: 12) {
            ForEach(Avatar.Face.allCases) { face in
                let isSelected = avatar.face == face
                Button {
                    avatar.face = face
                } label: {
                    VStack(spacing: 7) {
                        AvatarView(avatar: Avatar(face: face, ground: avatar.ground),
                                   sticker: nil,
                                   size: 66)
                            .accessibilityHidden(true)
                        Text(face.label)
                            .font(AppFont.ui(11, .semibold))
                            .foregroundStyle(Color.ink.opacity(isSelected ? 0.8 : 0.45))
                    }
                    .padding(8)
                    .background {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(isSelected ? Color.neutral100 : .clear)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(isSelected ? Color.brand : .clear, lineWidth: 2)
                    }
                    // The avatar inside is decorative and not hit-testable, so
                    // the tile has to carry the button's tap area itself.
                    .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(face.label) face")
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
    }

    private var grounds: some View {
        HStack(spacing: 14) {
            ForEach(Avatar.Ground.allCases) { ground in
                let isSelected = avatar.ground == ground
                Button {
                    avatar.ground = ground
                } label: {
                    Circle()
                        .fill(ground.color)
                        .frame(width: 44, height: 44)
                        .overlay {
                            Circle().strokeBorder(Color.ink.opacity(0.12), lineWidth: 1)
                        }
                        .padding(5)
                        .overlay {
                            Circle().strokeBorder(isSelected ? Color.brand : .clear, lineWidth: 2)
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(ground.label) background")
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
    }

    /// "None" first, then one chip per earned sticker.
    private var pins: some View {
        FlowRow(spacing: 10) {
            pin(label: "None", glyph: nil, isSelected: avatar.pinnedSticker == nil) {
                avatar.pinnedSticker = nil
            }

            ForEach(stickers) { sticker in
                pin(label: sticker.room.label,
                    glyph: sticker,
                    isSelected: avatar.pinnedSticker == sticker.id) {
                    avatar.pinnedSticker = sticker.id
                }
            }
        }
    }

    private func pin(label: String,
                     glyph: EarnedSticker?,
                     isSelected: Bool,
                     select: @escaping () -> Void) -> some View {
        Button(action: select) {
            HStack(spacing: 9) {
                if let glyph {
                    Text(glyph.glyph)
                        .font(AppFont.hangul(15))
                        .foregroundStyle(glyph.room.stickerForeground)
                        .frame(width: 30, height: 30)
                        .background(glyph.room.stickerBackground, in: Circle())
                }
                Text(label)
                    .font(AppFont.ui(13, .semibold))
                    .foregroundStyle(Color.ink.opacity(isSelected ? 0.85 : 0.55))
            }
            .padding(.leading, glyph == nil ? 18 : 7)
            .padding(.trailing, 18)
            .padding(.vertical, 7)
            .frame(minHeight: 44)
            .background(Color.neutral100, in: Capsule())
            .overlay {
                Capsule().strokeBorder(isSelected ? Color.brand : .clear, lineWidth: 2)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func picker<Content: View>(_ title: String,
                                       @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title.uppercased())
                .font(AppFont.ui(11, .semibold))
                .tracking(1.1)
                .foregroundStyle(Color.ink.opacity(0.45))

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    EditProfileView(stickers: [EarnedSticker(room: .kitchen, glyph: "컵"),
                               EarnedSticker(room: .desk, glyph: "책")],
                    initialName: "Mira",
                    initialAvatar: Avatar(),
                    onSave: { _, _ in },
                    onCancel: {})
}
