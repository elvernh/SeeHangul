//
//  PracticePathRail.swift
//  SeeHangul
//
//  The winding column of nodes through the room the learner is working on.
//  Mastered words are ticked, exactly one node is live, and the set test sits
//  at the bottom until the room is finished.
//

import SwiftUI

struct PracticePathRail: View {
    let nodes: [PracticePathNode]
    let tap: (PracticePathNode) -> Void

    var body: some View {
        VStack(spacing: 16) {
            ForEach(nodes) { node in
                VStack(spacing: 8) {
                    button(for: node)
                    Text(node.caption)
                        .font(AppFont.ui(11, .bold))
                        .foregroundStyle(caption(for: node.state))
                }
                .offset(x: node.offset)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func button(for node: PracticePathNode) -> some View {
        let size: CGFloat = node.state == .now ? 84 : 62

        return Button {
            tap(node)
        } label: {
            Circle()
                .fill(fill(for: node.state))
                .frame(width: size, height: size)
                .overlay {
                    // The live node wears the handoff's inset ring.
                    if node.state == .now {
                        Circle().strokeBorder(Color.bg.opacity(0.65), lineWidth: 5)
                    }
                }
                .overlay {
                    Text(node.glyph)
                        .font(node.state == .now ? AppFont.hangul(30) : AppFont.ui(24, .bold))
                        .foregroundStyle(glyph(for: node.state))
                }
                .shadow(color: shadow(for: node.state),
                        radius: node.state == .now ? 10 : 6,
                        y: node.state == .now ? 8 : 4)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!node.isTappable)
        .accessibilityIdentifier("practice.node")
        .accessibilityLabel(node.caption)
        .accessibilityHint(node.state == .locked ? "Locked" : "Practise this")
    }

    private func fill(for state: PracticePathNode.State) -> Color {
        switch state {
        case .done: .sage
        case .now: .brand
        case .locked: Color.ink.opacity(0.07)
        }
    }

    private func glyph(for state: PracticePathNode.State) -> Color {
        state == .locked ? Color.ink.opacity(0.3) : .neutral100
    }

    private func caption(for state: PracticePathNode.State) -> Color {
        switch state {
        case .done: Color.ink.opacity(0.5)
        case .now: .accent700
        case .locked: Color.ink.opacity(0.3)
        }
    }

    private func shadow(for state: PracticePathNode.State) -> Color {
        switch state {
        case .now: Color.accent700.opacity(0.32)
        case .done: Color.ink.opacity(0.1)
        case .locked: .clear
        }
    }
}
