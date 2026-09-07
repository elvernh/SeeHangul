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

    private var inkTool: PKInkingTool {
        PKInkingTool(.monoline, color: .black, width: 3)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        // This canvas always sits on the light neutral writing card. Without
        // this, PencilKit adapts black ink to white in dark appearance.
        canvas.overrideUserInterfaceStyle = .light
        canvas.drawingPolicy = .anyInput
        canvas.tool = inkTool
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.delegate = context.coordinator
        canvas.drawing = drawing
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        canvas.overrideUserInterfaceStyle = .light
        canvas.tool = inkTool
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
