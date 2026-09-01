//
//  PracticePathRail.swift
//  SeeHangul
//
//  The winding column of nodes through the room the learner is working on.
//  Cleared levels are ticked, exactly one node is live, and the room boss sits
//  at the bottom until the room is finished. No labels — the icons carry it.
//

import SwiftUI

struct PracticePathRail: View {
    let nodes: [PracticePathNode]
    let tap: (PracticePathNode) -> Void

    var body: some View {
        VStack(spacing: 20) {
            ForEach(nodes) { node in
                button(for: node)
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
                    Image(systemName: node.glyph)
                        .font(.system(size: node.state == .now ? 30 : 22, weight: .semibold))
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

    private func shadow(for state: PracticePathNode.State) -> Color {
        switch state {
        case .now: Color.accent700.opacity(0.32)
        case .done: Color.ink.opacity(0.1)
        case .locked: .clear
        }
    }
}
