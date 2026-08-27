//
//  WordSource.swift
//  SeeHangul
//
//  Where an album entry's vocabulary comes from. The catalog ships with the
//  binary and is the same for everyone; a discovered word was named by the
//  labeler for this learner alone and lives in their own store.
//

import Foundation

enum WordSource: String, Codable, CaseIterable, Sendable {
    /// `WordCatalog` has the word. Nothing about it is stored per learner.
    case catalog
    /// The labeler named something the catalog does not cover. The vocabulary
    /// itself is the learner's, so it is stored alongside their album.
    case discovered
}
