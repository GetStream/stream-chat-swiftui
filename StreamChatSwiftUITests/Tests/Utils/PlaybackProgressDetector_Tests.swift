//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChatSwiftUI
import XCTest

final class PlaybackProgressDetector_Tests: XCTestCase {
    func test_whenPositionMovesForwardWhilePlaying_reportsProgress() {
        var detector = PlaybackProgressDetector()

        XCTAssertFalse(detector.didProgress(isPlaying: true, currentTime: 0))
        XCTAssertTrue(detector.didProgress(isPlaying: true, currentTime: 0.25))
    }

    func test_whenPositionDoesNotMove_reportsNoProgress() {
        var detector = PlaybackProgressDetector()

        XCTAssertFalse(detector.didProgress(isPlaying: true, currentTime: 3))
        XCTAssertFalse(detector.didProgress(isPlaying: true, currentTime: 3))
    }

    func test_whenNotPlaying_reportsNoProgress() {
        var detector = PlaybackProgressDetector()

        XCTAssertFalse(detector.didProgress(isPlaying: false, currentTime: 0))
        XCTAssertFalse(detector.didProgress(isPlaying: false, currentTime: 5))
    }

    func test_whilePlaying_reportsProgressOnce() {
        var detector = PlaybackProgressDetector()
        _ = detector.didProgress(isPlaying: true, currentTime: 0)

        XCTAssertTrue(detector.didProgress(isPlaying: true, currentTime: 1))
        XCTAssertFalse(detector.didProgress(isPlaying: true, currentTime: 2))
    }

    func test_afterPause_startsOver() {
        var detector = PlaybackProgressDetector()
        _ = detector.didProgress(isPlaying: true, currentTime: 0)
        _ = detector.didProgress(isPlaying: true, currentTime: 1)

        XCTAssertFalse(detector.didProgress(isPlaying: false, currentTime: 1))
        XCTAssertFalse(detector.didProgress(isPlaying: true, currentTime: 1))
        XCTAssertTrue(detector.didProgress(isPlaying: true, currentTime: 1.5))
    }

    func test_whenPositionMovesBackwards_reportsNoProgress() {
        var detector = PlaybackProgressDetector()

        XCTAssertFalse(detector.didProgress(isPlaying: true, currentTime: 10))
        XCTAssertFalse(detector.didProgress(isPlaying: true, currentTime: 2))
    }
}
