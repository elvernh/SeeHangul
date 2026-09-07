//
//  TabBar.swift
//  SeeHangul
//
//  Home, Album, Scan, Practice, Me. The handoff draws the four side items as
//  bare geometry; these are SF Symbols instead, at the same 20pt with the same
//  Figtree 700 labels and the same active/inactive colours.
//

import SwiftUI

enum AppTab: Hashable, CaseIterable {
    case home, album, practice, me

    var title: String {
        switch self {
        case .home: "Learn"
        case .album: "Album"
        case .practice: "Practice"
        case .me: "Me"
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .album: "square.grid.2x2"
        case .practice: "graduationcap"
        case .me: "person"
        }
    }
}

struct TabBar: View {
    @Binding var selection: AppTab
    var onScan: () -> Void = {}

    /// How far the Scan button sits above the bar.
    private let lift: CGFloat = 30

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            item(.home)
            item(.album)
            scanButton
            item(.practice)
            item(.me)
        }
        .padding(.horizontal, 26)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .background(alignment: .top) {
            Rectangle()
                .fill(Color.ink.opacity(0.07))
                .frame(height: 1)
        }
        .background(Color.neutral100)
        // Transparent room above the bar so the raised button stays inside the
        // view's own frame, and stays tappable.
        .padding(.top, lift)
    }

    private func item(_ tab: AppTab) -> some View {
        Button {
            selection = tab
        } label: {
            VStack(spacing: 6) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(height: 20)
                Text(tab.title)
                    .font(AppFont.ui(10, .bold))
            }
            .foregroundStyle(selection == tab ? Color.brand : Color.ink.opacity(0.35))
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selection == tab ? [.isButton, .isSelected] : .isButton)
    }

    private var scanButton: some View {
        Button(action: onScan) {
            VStack(spacing: 6) {
                Image(systemName: "viewfinder")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(Color.neutral100)
                    .frame(width: 64, height: 64)
                    .background(Color.brand, in: Circle())
                    .accentButtonShadow()

                Text("Scan")
                    .font(AppFont.ui(10, .bold))
                    .foregroundStyle(Color.brand)
            }
            .frame(maxWidth: .infinity)
            // Negative padding rather than an offset: the layout frame has to
            // move with the drawing, or the tap lands where the button was.
            .padding(.top, -lift)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Scan")
    }
}

#Preview {
    @Previewable @State var selection = AppTab.home

    VStack {
        Spacer()
        TabBar(selection: $selection)
    }
    .background(Color.bg)
}
