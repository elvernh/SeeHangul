//
//  CameraPermission.swift
//  SeeHangul
//
//  Onboarding 2 asks for the camera before the camera screen ever opens, so the
//  request lives outside `CameraSession`.
//

import AVFoundation

enum CameraPermission {
    /// Shows the system sheet when the answer is still unknown. Returns the
    /// resulting decision; onboarding moves on either way.
    @discardableResult
    static func request() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            true
        case .notDetermined:
            await AVCaptureDevice.requestAccess(for: .video)
        default:
            false
        }
    }
}
