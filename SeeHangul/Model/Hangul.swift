//
//  Hangul.swift
//  SeeHangul
//
//  Hangul syllables are composed arithmetically, so the "letter by letter"
//  breakdown is derived rather than authored per word.
//

import Foundation

/// One letter of a word, with the sound it carries.
struct Jamo: Hashable, Identifiable {
    var glyph: String
    var sound: String

    var id: String { glyph + sound }
}

enum Hangul {
    private static let syllableBase: UInt32 = 0xAC00
    private static let syllableCount = 19 * 21 * 28

    /// True when `text` is written in Hangul — syllables plus the spacing and
    /// punctuation a sentence needs, and nothing in another script. Guards the
    /// generated words in `LabelDraft` against answers that came back in
    /// English.
    static func isHangul(_ text: String) -> Bool {
        var sawSyllable = false
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case syllableBase ..< (syllableBase + UInt32(syllableCount)):
                sawSyllable = true
            case 0x3131 ... 0x318E: // Standalone compatibility jamo.
                sawSyllable = true
            default:
                guard CharacterSet.whitespaces.contains(scalar)
                        || CharacterSet.punctuationCharacters.contains(scalar)
                else { return false }
            }
        }
        return sawSyllable
    }

    /// Initial consonants, in composition order.
    private static let initials: [(String, String)] = [
        ("ㄱ", "g"), ("ㄲ", "kk"), ("ㄴ", "n"), ("ㄷ", "d"), ("ㄸ", "tt"),
        ("ㄹ", "r"), ("ㅁ", "m"), ("ㅂ", "b"), ("ㅃ", "pp"), ("ㅅ", "s"),
        ("ㅆ", "ss"), ("ㅇ", "—"), ("ㅈ", "j"), ("ㅉ", "jj"), ("ㅊ", "ch"),
        ("ㅋ", "k"), ("ㅌ", "t"), ("ㅍ", "p"), ("ㅎ", "h"),
    ]

    /// Vowels, in composition order.
    private static let medials: [(String, String)] = [
        ("ㅏ", "a"), ("ㅐ", "ae"), ("ㅑ", "ya"), ("ㅒ", "yae"), ("ㅓ", "eo"),
        ("ㅔ", "e"), ("ㅕ", "yeo"), ("ㅖ", "ye"), ("ㅗ", "o"), ("ㅘ", "wa"),
        ("ㅙ", "wae"), ("ㅚ", "oe"), ("ㅛ", "yo"), ("ㅜ", "u"), ("ㅝ", "wo"),
        ("ㅞ", "we"), ("ㅟ", "wi"), ("ㅠ", "yu"), ("ㅡ", "eu"), ("ㅢ", "ui"),
        ("ㅣ", "i"),
    ]

    /// Final consonants. Index 0 is "no final"; the rest use their released sound.
    private static let finals: [(String, String)?] = [
        nil,
        ("ㄱ", "k"), ("ㄲ", "k"), ("ㄳ", "k"), ("ㄴ", "n"), ("ㄵ", "n"),
        ("ㄶ", "n"), ("ㄷ", "t"), ("ㄹ", "l"), ("ㄺ", "k"), ("ㄻ", "m"),
        ("ㄼ", "l"), ("ㄽ", "l"), ("ㄾ", "l"), ("ㄿ", "p"), ("ㅀ", "l"),
        ("ㅁ", "m"), ("ㅂ", "p"), ("ㅄ", "p"), ("ㅅ", "t"), ("ㅆ", "t"),
        ("ㅇ", "ng"), ("ㅈ", "t"), ("ㅊ", "t"), ("ㅋ", "k"), ("ㅌ", "t"),
        ("ㅍ", "p"), ("ㅎ", "t"),
    ]

    /// Every letter of `word`, in reading order, across all of its syllables.
    static func jamo(of word: String) -> [Jamo] {
        word.unicodeScalars.flatMap { jamo(ofSyllable: $0) }
    }

    /// The three cards the word-detail screen shows: the first three letters.
    static func leadingJamo(of word: String, count: Int = 3) -> [Jamo] {
        Array(jamo(of: word).prefix(count))
    }

    private static func jamo(ofSyllable scalar: Unicode.Scalar) -> [Jamo] {
        let offset = Int(scalar.value) - Int(syllableBase)
        guard offset >= 0, offset < syllableCount else { return [] }

        let initial = initials[offset / (21 * 28)]
        let medial = medials[(offset % (21 * 28)) / 28]
        let final = finals[offset % 28]

        var letters = [Jamo(glyph: initial.0, sound: initial.1),
                       Jamo(glyph: medial.0, sound: medial.1)]
        if let final {
            letters.append(Jamo(glyph: final.0, sound: final.1))
        }
        return letters
    }
}
