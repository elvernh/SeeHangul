//
//  PracticeLevelTests.swift
//  SeeHangulTests
//

import Testing
@testable import SeeHangul

struct PracticeLevelTests {

    @Test func allCasesAreOrderedEasyMediumHard() {
        #expect(PracticeLevel.allCases == [.easy, .medium, .hard])
    }

    @Test func questionCountClampsToWordCount() {
        #expect(PracticeLevel.easy.questionCount(forAlbumOf: 10) == 3)
        #expect(PracticeLevel.easy.questionCount(forAlbumOf: 2) == 2)
        
        #expect(PracticeLevel.medium.questionCount(forAlbumOf: 10) == 5)
        #expect(PracticeLevel.medium.questionCount(forAlbumOf: 3) == 3)
        
        #expect(PracticeLevel.hard.questionCount(forAlbumOf: 10) == 5)
        #expect(PracticeLevel.hard.questionCount(forAlbumOf: 4) == 4)
    }

    @Test func isUnlockedAtTheBoundary() {
        #expect(PracticeLevel.easy.isUnlocked(forAlbumOf: 0) == false)
        #expect(PracticeLevel.easy.isUnlocked(forAlbumOf: 1) == true)

        #expect(PracticeLevel.medium.isUnlocked(forAlbumOf: 2) == false)
        #expect(PracticeLevel.medium.isUnlocked(forAlbumOf: 3) == true)

        #expect(PracticeLevel.hard.isUnlocked(forAlbumOf: 3) == false)
        #expect(PracticeLevel.hard.isUnlocked(forAlbumOf: 4) == true)
    }

    @Test func wordsNeededReturnsZeroOnceUnlocked() {
        #expect(PracticeLevel.easy.wordsNeeded(forAlbumOf: 0) == 1)
        #expect(PracticeLevel.easy.wordsNeeded(forAlbumOf: 1) == 0)
        #expect(PracticeLevel.easy.wordsNeeded(forAlbumOf: 5) == 0)

        #expect(PracticeLevel.medium.wordsNeeded(forAlbumOf: 1) == 2)
        #expect(PracticeLevel.medium.wordsNeeded(forAlbumOf: 3) == 0)
        #expect(PracticeLevel.medium.wordsNeeded(forAlbumOf: 5) == 0)

        #expect(PracticeLevel.hard.wordsNeeded(forAlbumOf: 2) == 2)
        #expect(PracticeLevel.hard.wordsNeeded(forAlbumOf: 4) == 0)
        #expect(PracticeLevel.hard.wordsNeeded(forAlbumOf: 5) == 0)
    }
}
