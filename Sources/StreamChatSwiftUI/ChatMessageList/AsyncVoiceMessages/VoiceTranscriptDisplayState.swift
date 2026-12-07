//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat

/// What the transcript view of a voice recording shows.
public struct VoiceTranscriptDisplayState: Hashable, Sendable {
    public let rawValue: String
    /// The transcribed text, without leading and trailing whitespace, for ``transcribed(text:)``.
    public let text: String?

    public init(rawValue: String) {
        self.init(rawValue: rawValue, text: nil)
    }

    private init(rawValue: String, text: String?) {
        self.rawValue = rawValue
        self.text = text
    }

    public static let transcribe = Self(rawValue: "transcribe")
    public static let transcribing = Self(rawValue: "transcribing")
    public static let unavailable = Self(rawValue: "unavailable")
    public static let noSpeech = Self(rawValue: "no_speech")

    public static func transcribed(text: String) -> Self {
        Self(rawValue: "transcribed", text: text)
    }
}

extension VoiceTranscriptDisplayState {
    init(transcript: VoiceTranscript?) {
        guard let transcript else {
            self = .transcribe
            return
        }
        switch transcript.status {
        case .pending:
            self = .transcribing
        case .failed:
            self = .unavailable
        case .completed where transcript.hasNoSpeech:
            self = .noSpeech
        default:
            if let text = transcript.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                self = .transcribed(text: text)
            } else {
                self = .unavailable
            }
        }
    }
}
