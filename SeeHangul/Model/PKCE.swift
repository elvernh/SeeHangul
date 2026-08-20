//
//  PKCE.swift
//  SeeHangul
//
//  Proof Key for Code Exchange (RFC 7636). A public client — which any iOS app
//  is — has no secret to prove itself with, so the code exchange is bound to a
//  one-time verifier instead.
//

import CryptoKit
import Foundation

struct PKCE: Equatable {
    let verifier: String
    let challenge: String
    /// Always `S256`; the plain method is not offered.
    let method = "S256"

    init(verifier: String = PKCE.makeVerifier()) {
        self.verifier = verifier
        self.challenge = PKCE.challenge(for: verifier)
    }

    /// 43–128 characters from the unreserved set, per the RFC.
    static func makeVerifier(byteCount: Int = 48) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        return base64URL(Data(bytes))
    }

    static func challenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return base64URL(Data(digest))
    }

    /// base64url without padding — `+/=` are not URL-safe.
    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func decodeBase64URL(_ string: String) -> Data? {
        var padded = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        padded += String(repeating: "=", count: (4 - padded.count % 4) % 4)
        return Data(base64Encoded: padded)
    }
}
