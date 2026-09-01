//
//  CrosshairGuide.swift
//  SeeHangul
//
//  A dashed reticle behind a traced letter or word — the way a stroke-order
//  card marks centre and mid-lines. A hint at proportion, not a ruled grid.
//  Shared by the tracing and spelling drills' canvases.
//

import SwiftUI

struct CrosshairGuide: View {
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let dash = StrokeStyle(lineWidth: 1, dash: [5, 5])

            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: width / 2, y: 0))
                    path.addLine(to: CGPoint(x: width / 2, y: height))
                }
                .stroke(Color.ink.opacity(0.12), style: dash)

                Path { path in
                    path.move(to: CGPoint(x: 0, y: height / 2))
                    path.addLine(to: CGPoint(x: width, y: height / 2))
                }
                .stroke(Color.ink.opacity(0.12), style: dash)
            }
        }
    }
}
