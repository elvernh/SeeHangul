//
//  CameraPreview.swift
//  SeeHangul
//
//  The live preview layer, filling the screen behind the reticle.
//

import AVFoundation
import SwiftUI

struct CameraPreview: UIViewRepresentable {
    var session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {
        if view.previewLayer.session !== session {
            view.previewLayer.session = session
        }
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

/// Stands in for the feed wherever there is no camera — the simulator, previews.
/// Mirrors the prototype's placeholder rather than showing a black rectangle.
struct CameraFeedPlaceholder: View {
    var body: some View {
        ZStack {
            StripePattern(colors: [Color(red: 0.20, green: 0.18, blue: 0.15),
                                   Color(red: 0.17, green: 0.15, blue: 0.13)],
                          stripeWidth: 14,
                          angle: .degrees(115))

            VStack {
                Spacer()
                Text("CAMERA FEED — PLACEHOLDER")
                    .font(.system(size: 10, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(Color.bg.opacity(0.28))
                    .padding(.bottom, 158)
            }
        }
    }
}
