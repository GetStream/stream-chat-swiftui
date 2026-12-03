//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// The view model for the transcript of a voice recording.
///
/// Subclass it and override the `open` members to change what the transcript view shows,
/// or how it requests a transcript and handles a failed request.
@MainActor open class VoiceRecordingTranscriptViewModel {
    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    /// The message containing the voice recording.
    public let message: ChatMessage
    /// The voice recording the transcript belongs to.
    public let attachment: ChatMessageVoiceRecordingAttachment
    /// The channel of the message.
    public let channel: ChatChannel?

    var messageController: ChatMessageController?

    public init(options: VoiceRecordingTranscriptViewOptions) {
        message = options.message
        attachment = options.attachment
        channel = options.channel
    }

    /// The transcript shown, `nil` when the voice recording has none and one can be requested.
    ///
    /// By default it is the transcript of the voice recording.
    open var transcript: VoiceTranscript? {
        attachment.payload.voiceTranscript
    }

    /// Whether the message was sent by the current user.
    public var isSentByCurrentUser: Bool {
        message.isSentByCurrentUser
    }

    /// The number of characters of the transcript shown before it is cut.
    ///
    /// By default it is ``VoiceTranscriptOptions/characterLimit``.
    open var characterLimit: Int {
        utils.messageListConfig.voiceTranscriptOptions.characterLimit
    }

    /// The text listing the languages detected in the transcript, `nil` to show none.
    ///
    /// By default the languages are listed when ``VoiceTranscriptOptions/showLanguages`` is enabled.
    open var languagesText: String? {
        guard utils.messageListConfig.voiceTranscriptOptions.showLanguages else { return nil }
        return transcript?.languagesDescription()
    }

    /// Requests transcripts of the voice recordings of the message that have none.
    open func transcribe() {
        guard let messageController = makeMessageController() else {
            transcriptionFailed(with: ClientError("The message \(message.id) has no channel id."))
            return
        }
        messageController.transcribe { error in
            guard let error, !(error is ClientError.MessageAlreadyTranscribed) else { return }
            self.transcriptionFailed(with: error)
        }
    }

    /// Called when a transcript request fails. By default it logs the error.
    open func transcriptionFailed(with error: Error) {
        log.error("Failed to transcribe the voice recordings of message \(message.id): \(error)")
    }

    /// What the transcript view shows. By default it is derived from ``transcript``.
    open var displayState: VoiceTranscriptDisplayState {
        VoiceTranscriptDisplayState(transcript: transcript)
    }

    func makeMessageController() -> ChatMessageController? {
        if let messageController {
            return messageController
        }
        guard let cid = message.cid ?? channel?.cid else { return nil }
        return chatClient.messageController(cid: cid, messageId: message.id)
    }
}
