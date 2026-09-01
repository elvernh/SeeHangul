//
//  KoreanFunFact.swift
//  SeeHangul
//
//  A "did you know?" line for PracticeLoadingView — something to read during
//  the fixed beat while a session is drawn together.
//

enum KoreanFunFact {
    static let all: [String] = [
        "King Sejong the Great had Hangul created in 1443 so every commoner could learn to read, not just the noble class.",
        "Hangul's consonant shapes trace the shape your mouth and tongue make when you say them — linguists call it one of the most scientific alphabets ever designed.",
        "Korean nouns have no grammatical gender, so there's no masculine or feminine version of a word to memorize.",
        "Korean letters don't sit in a row — they stack into square syllable blocks, like ㅎ + ㅏ + ㄴ becoming 한.",
        "South Korea celebrates Hangul Day every October 9th, a public holiday just for its alphabet.",
        "Korean sentences put the verb last — subject, object, verb — the reverse of English's subject-verb-object order.",
        "Korean has an entire grammar of politeness: the same sentence changes form depending on who you're speaking to.",
        "\"Hangul\" roughly means \"the great script\" — han for great, geul for writing.",
        "Before Hangul, Korean was written with borrowed Chinese characters, which only the educated elite could read.",
        "Korean has absorbed thousands of English loanwords — 핸드폰 (haendeupon, \"hand phone\") is just a cellphone.",
    ]

    static func random() -> String {
        all.randomElement() ?? all[0]
    }
}
