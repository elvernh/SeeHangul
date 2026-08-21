//
//  AuthConfig.swift
//  SeeHangul
//
//  Provider credentials. The Google client id is not a secret in the strict
//  sense — it ships inside every iOS app that uses it — but it is per-project
//  configuration, so it stays out of the repository.
//
//  Drop an `AuthSecrets.plist` into `SeeHangul/Resources/` with a
//  `GoogleClientID` string to switch Google sign-in on. It is gitignored.
//

import Foundation

enum AuthConfig {
    /// `nil` until an `AuthSecrets.plist` with a client id is in the bundle.
    static var googleClientID: String? { Secrets.string("GoogleClientID") }

    static var isGoogleConfigured: Bool { googleClientID != nil }
}
