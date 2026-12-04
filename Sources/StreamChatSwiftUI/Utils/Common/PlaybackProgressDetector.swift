//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation

// Audio or video counts as played once its position moves past where playing started.
// Tapping play, loading and buffering don't move the position, and a pause starts over.
struct PlaybackProgressDetector {
    private var startTime: TimeInterval?
    private var didReport = false

    // Returns `true` once per uninterrupted playback.
    mutating func didProgress(isPlaying: Bool, currentTime: TimeInterval) -> Bool {
        guard isPlaying else {
            startTime = nil
            didReport = false
            return false
        }
        guard let startTime else {
            startTime = currentTime
            return false
        }
        guard !didReport, currentTime > startTime else { return false }
        didReport = true
        return true
    }
}
