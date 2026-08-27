//
//  LearnedExemplar.swift
//  SeeHangul
//

import Foundation

struct LearnedExemplar: Codable, Equatable, Sendable {
    /// The word the learner chose.
    var hangul: String
    /// The normalised embedding of the crop they corrected.
    var vector: [Float]
    var createdAt: Date
}
