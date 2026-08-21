//
//  MasteryDots.swift
//  SeeHangul
//
//  Three 14×5 capsules on the album row: how well a word is known, 0–3.
//

import SwiftUI

struct MasteryDots: View {
    /// 0–3. Anything higher fills all three.
    var level: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...Word.maxMastery, id: \.self) { step in
                Capsule()
                    .fill(level >= step ? Color.sage : Color.ink.opacity(0.14))
                    .frame(width: 14, height: 5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mastery \(min(level, Word.maxMastery)) of \(Word.maxMastery)")
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 10) {
        ForEach(0...3, id: \.self) { MasteryDots(level: $0) }
    }
    .padding()
    .background(Color.bg)
}
