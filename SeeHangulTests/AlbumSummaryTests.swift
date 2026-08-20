//
//  AlbumSummaryTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct AlbumSummaryTests {

    /// Words are built rather than pulled from the catalog so a room's count is
    /// exactly what the test asks for.
    private func words(_ counts: [Word.Room: Int]) -> [Word] {
        counts.flatMap { room, count in
            (0..<count).map { index in
                Word(hangul: "\(room.rawValue)\(index)",
                     romanization: "ro",
                     gloss: "gloss",
                     room: room,
                     topikLevel: 1,
                     sentence: .init(korean: "문장", english: "Sentence"))
            }
        }
    }

    // MARK: - Chips

    @Test func offersNoRoomChipsForAnEmptyAlbum() {
        #expect(AlbumSummary.rooms(in: []).isEmpty)
    }

    @Test func offersOneChipPerRoomPresent() {
        let rooms = AlbumSummary.rooms(in: words([.kitchen: 2, .desk: 1]))
        #expect(rooms == [.kitchen, .desk])
    }

    @Test func ordersChipsByTheRoomCaseOrderNotByInsertion() {
        let rooms = AlbumSummary.rooms(in: words([.street: 1, .kitchen: 1, .cafe: 1]))
        #expect(rooms == [.kitchen, .cafe, .street])
    }

    // MARK: - Filtering

    @Test func filteringByRoomKeepsOnlyThatRoom() {
        let album = words([.kitchen: 2, .desk: 3])
        let kitchen = AlbumSummary.words(album, in: .kitchen)
        #expect(kitchen.count == 2)
        #expect(kitchen.allSatisfy { $0.room == .kitchen })
    }

    @Test func filteringByNoRoomKeepsEverythingInOrder() {
        let album = words([.kitchen: 2])
        #expect(AlbumSummary.words(album, in: nil).map(\.id) == album.map(\.id))
    }

    // MARK: - Stickers

    @Test func aRoomOneWordShortEarnsNoSticker() {
        #expect(AlbumSummary.stickerCount(in: words([.kitchen: 4])) == 0)
    }

    @Test func aFullRoomEarnsASticker() {
        #expect(AlbumSummary.stickerCount(in: words([.kitchen: 5])) == 1)
    }

    @Test func eachFullRoomEarnsItsOwnSticker() {
        let album = words([.kitchen: 6, .desk: 5, .cafe: 1])
        #expect(AlbumSummary.stickerCount(in: album) == 2)
    }

    // MARK: - Subtitle

    @Test func subtitleCountsObjectsAndStickers() {
        #expect(AlbumSummary.subtitle(for: words([.kitchen: 5])) == "5 objects named · 1 sticker earned")
    }

    @Test func subtitleReadsSingularForOneObject() {
        #expect(AlbumSummary.subtitle(for: words([.kitchen: 1])) == "1 object named · 0 stickers earned")
    }

    @Test func subtitleHoldsUpForAnEmptyAlbum() {
        #expect(AlbumSummary.subtitle(for: []) == "0 objects named · 0 stickers earned")
    }
}
