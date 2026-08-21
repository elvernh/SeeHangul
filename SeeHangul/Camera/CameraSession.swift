//
//  CameraSession.swift
//  SeeHangul
//
//  AVCaptureSession wrapper. Everything here runs on device — capture and the
//  Vision pass never touch the network. A capture only leaves the phone when
//  Vision draws a blank and `GeminiLabeler` is configured; see `ScanFlowModel`.
//

import AVFoundation
import Observation
import UIKit

@Observable
@MainActor
final class CameraSession: NSObject {
    enum Status: Equatable {
        case idle
        case running
        /// No camera on this device — the simulator, mostly.
        case unavailable
        case denied
    }

    private(set) var status: Status = .idle

    /// Non-observable so preview-layer wiring never triggers a view update.
    @ObservationIgnored let session = AVCaptureSession()

    @ObservationIgnored private let output = AVCapturePhotoOutput()
    @ObservationIgnored private let videoOutput = AVCaptureVideoDataOutput()
    @ObservationIgnored private let queue = DispatchQueue(label: "com.elvernh.SeeHangul.camera")
    @ObservationIgnored private let frameDetector = FrameDetector()
    @ObservationIgnored private var isConfigured = false
    @ObservationIgnored private var captureContinuation: CheckedContinuation<UIImage?, Never>?

    /// A pass of live detections every time one completes. Ends when the
    /// session goes away.
    @ObservationIgnored var detections: AsyncStream<DetectionFrame> { frameDetector.frames }

    /// Pauses the live pass without tearing the session down, so a hold gets
    /// the whole camera to itself.
    func setLiveDetection(_ enabled: Bool) {
        frameDetector.setEnabled(enabled, on: queue)
    }

    // MARK: - Lifecycle

    func start() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else {
                status = .denied
                return
            }
        default:
            status = .denied
            return
        }

        guard configure() else {
            status = .unavailable
            return
        }

        let session = session
        await withCheckedContinuation { continuation in
            queue.async {
                if !session.isRunning { session.startRunning() }
                continuation.resume()
            }
        }
        status = .running
    }

    func stop() {
        let session = session
        queue.async {
            if session.isRunning { session.stopRunning() }
        }
        if status == .running { status = .idle }
    }

    private func configure() -> Bool {
        guard !isConfigured else { return true }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else {
            return false
        }

        session.beginConfiguration()
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(output) else {
            session.commitConfiguration()
            return false
        }
        session.addInput(input)
        session.addOutput(output)

        // The live pass is a bonus, not a requirement — a device that will not
        // give us video frames still captures stills and still teaches words.
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        videoOutput.setSampleBufferDelegate(frameDetector, queue: queue)
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
            // Deliver frames upright so Vision's boxes line up with the
            // preview without a second coordinate flip.
            if let connection = videoOutput.connection(with: .video),
               connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
        }

        session.commitConfiguration()

        isConfigured = true
        return true
    }

    // MARK: - Capture

    /// One still frame, upright. Returns nil when there is no camera to read.
    func capturePhoto() async -> UIImage? {
        guard status == .running else { return nil }

        return await withCheckedContinuation { continuation in
            captureContinuation = continuation
            let settings = AVCapturePhotoSettings()
            settings.flashMode = .off
            output.capturePhoto(with: settings, delegate: self)
        }
    }

    private func finishCapture(with image: UIImage?) {
        captureContinuation?.resume(returning: image)
        captureContinuation = nil
    }
}

extension CameraSession: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:))
        Task { @MainActor [weak self] in
            self?.finishCapture(with: image)
        }
    }
}
