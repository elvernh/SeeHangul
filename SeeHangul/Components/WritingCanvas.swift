//
//  WritingCanvas.swift
//  SeeHangul
//
//  A PencilKit surface for the writing drill: finger or pencil, one ink, no
//  tool picker. The drawing is bound out so the question body can render it for
//  recognition and clear it.
//

import SwiftUI
import PencilKit

struct WritingCanvas: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    var isEnabled: Bool = true

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: UIColor(Color.ink), width: 10)
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.delegate = context.coordinator
        canvas.drawing = drawing
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        // `PKDrawing` is not `Equatable`; compare the serialised form so a
        // "Clear" from the parent lands but the delegate's own updates don't
        // bounce back.
        if canvas.drawing.dataRepresentation() != drawing.dataRepresentation() {
            canvas.drawing = drawing
        }
        canvas.isUserInteractionEnabled = isEnabled
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        private let parent: WritingCanvas
        init(_ parent: WritingCanvas) { self.parent = parent }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            parent.drawing = canvasView.drawing
        }
    }
}
