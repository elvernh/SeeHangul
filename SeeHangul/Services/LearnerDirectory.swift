//
//  LearnerDirectory.swift
//  SeeHangul
//
//  Where one learner's things live on disk: their database, and the photos they
//  took. Captures stay as JPEGs in a folder rather than as blobs in a table —
//  the database is for what the app has to query, and nothing queries a photo.
//

import Foundation
import UIKit

enum LearnerDirectory {
    /// Everything this app writes lives under here, learners included.
    static var base: URL {
        let url = URL.applicationSupportDirectory.appending(path: "SeeHangul", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// `nil` when nobody is signed in — there is nowhere to read or write.
    static func directory(for scope: UserScope?) -> URL? {
        guard let scope else { return nil }
        let url = base
            .appending(path: "Users", directoryHint: .isDirectory)
            .appending(path: scope.id, directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func photosDirectory(for scope: UserScope?) -> URL? {
        guard let url = directory(for: scope)?.appending(path: "Scans", directoryHint: .isDirectory) else {
            return nil
        }
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Writes a capture and returns the filename to reference it by.
    static func writePhoto(_ image: UIImage, scope: UserScope?) -> String? {
        guard let photos = photosDirectory(for: scope),
              let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        let name = "\(UUID().uuidString).jpg"
        do {
            try data.write(to: photos.appending(path: name), options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    static func readPhoto(_ name: String, scope: UserScope?) -> UIImage? {
        guard let photos = photosDirectory(for: scope) else { return nil }
        return UIImage(contentsOfFile: photos.appending(path: name).path(percentEncoded: false))
    }

    static func removePhotos(scope: UserScope?) {
        guard let photos = photosDirectory(for: scope) else { return }
        try? FileManager.default.removeItem(at: photos)
    }
}
