//
//  StickerCaseTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct StickerCaseTests {

    /// Words are built rather than pulled from the catalog so a room's count is
    /// exactly what the test asks for. Newest first, as `AppState` keeps them.
    private func words(_ counts: [Word.Room: Int]) -> [Word] {
        counts.flatMap { room, count in
            (0..<count).reversed().map { index in
                Word(hangul: "\(room.rawValue)\(index)",
                     romanization: "ro",
                     gloss: "gloss",
                     room: room,
                     topikLevel: 1,
                     sentence: .init(korean: "문장", english: "Sentence"))
            }
        }
    }

    // MARK: - Earning

    @Test func earnsNothingFromAnEmptyAlbum() {
        #expect(StickerCase.earned(in: []).isEmpty)
    }

    @Test func earnsNothingUntilARoomIsFull() {
        let album = words([.kitchen: AlbumSummary.wordsPerSticker - 1])
        #expect(StickerCase.earned(in: album).isEmpty)
    }

    @Test func earnsOneStickerPerFilledRoom() {
        let album = words([.kitchen: AlbumSummary.wordsPerSticker,
                           .desk: AlbumSummary.wordsPerSticker,
                           .home: 1])
        #expect(StickerCase.earned(in: album).map(\.room) == [.kitchen, .desk])
    }

    /// The glyph is the room's first word — the one that started the collection.
    @Test func takesTheGlyphFromTheOldestWordInTheRoom() {
        let album = words([.kitchen: AlbumSummary.wordsPerSticker])
        #expect(StickerCase.earned(in: album).first?.glyph == "K")
    }

    // MARK: - Slots

    @Test func offersASlotForEveryRoom() {
        #expect(StickerCase.slots(in: []).count == Word.Room.allCases.count)
    }

    @Test func putsEarnedSlotsBeforeLockedOnes() {
        let album = words([.home: AlbumSummary.wordsPerSticker, .kitchen: 2])
        let slots = StickerCase.slots(in: album)
        #expect(slots.first?.room == .home)
        #expect(slots.first?.isEarned == true)
        #expect(slots.dropFirst().allSatisfy { !$0.isEarned })
    }

    @Test func ordersLockedSlotsByHowCloseTheyAre() {
        let album = words([.kitchen: 1, .desk: 4, .home: 2])
        let locked = StickerCase.slots(in: album).filter { !$0.isEarned }
        #expect(locked.prefix(3).map(\.room) == [.desk, .home, .kitchen])
    }

    @Test func readsProgressAgainstTheStickerTotal() {
        let album = words([.kitchen: 3])
        let kitchen = StickerCase.slots(in: album).first { $0.room == .kitchen }
        #expect(kitchen?.progress == "3/\(AlbumSummary.wordsPerSticker)")
    }

    /// A full room is a sticker, so its slot never reports past the total.
    @Test func doesNotCountProgressPastTheTotal() {
        let album = words([.kitchen: AlbumSummary.wordsPerSticker + 3])
        let kitchen = StickerCase.slots(in: album).first { $0.room == .kitchen }
        #expect(kitchen?.progress == "\(AlbumSummary.wordsPerSticker)/\(AlbumSummary.wordsPerSticker)")
    }

    // MARK: - Wearing

    @Test func wearsNothingWhenNothingIsPinned() {
        let earned = StickerCase.earned(in: words([.kitchen: AlbumSummary.wordsPerSticker]))
        #expect(Avatar().worn(from: earned) == nil)
    }

    @Test func wearsThePinnedSticker() {
        let earned = StickerCase.earned(in: words([.kitchen: AlbumSummary.wordsPerSticker]))
        let avatar = Avatar(pinnedSticker: Word.Room.kitchen.rawValue)
        #expect(avatar.worn(from: earned)?.room == .kitchen)
    }

    /// Pinning survives in storage, but a sticker the album no longer holds
    /// comes off rather than showing something unearned.
    @Test func dropsAPinnedStickerTheAlbumNoLongerHolds() {
        let earned = StickerCase.earned(in: words([.kitchen: AlbumSummary.wordsPerSticker]))
        let avatar = Avatar(pinnedSticker: Word.Room.desk.rawValue)
        #expect(avatar.worn(from: earned) == nil)
    }
}
