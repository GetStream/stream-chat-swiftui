//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat

// Coordinates sending `.played` marks across voice recordings, audio files, and the media viewer.
//
// Held on `Utils` rather than `ChatMessageController` (which is created per call) so `markedMessageIds`
// can deduplicate in-flight requests and replays across screens — including gallery videos whose message
// is not cached locally — and resets when `chatClient.currentUserId` changes or `Utils` is recreated.
// `addMark` skips the messages and channels the stored data shows can't be marked.
@MainActor final class PlayedReceiptMarker {
    @Injected(\.chatClient) private var chatClient

    private var markedUserId: UserId?
    private var markedMessageIds = Set<MessageId>()

    func messageDidPlay(_ message: ChatMessage) {
        guard let cid = message.cid else { return }
        messageDidPlay(messageId: message.id, cid: cid)
    }

    func messageDidPlay(messageId: MessageId, cid: ChannelId) {
        let currentUserId = chatClient.currentUserId
        if markedUserId != currentUserId {
            markedMessageIds.removeAll()
            markedUserId = currentUserId
        }
        guard !markedMessageIds.contains(messageId) else { return }

        markedMessageIds.insert(messageId)
        chatClient.messageController(cid: cid, messageId: messageId).addMark(.played) { [weak self] error in
            if error != nil, self?.markedUserId == currentUserId {
                self?.markedMessageIds.remove(messageId)
            }
        }
    }

    // A gallery can page through the videos of several messages, so the played message is the one the video
    // belongs to, which is not always the message the gallery was opened from.
    func videoDidPlay(attachmentId: AttachmentId?, message: ChatMessage?) {
        if let attachmentId, attachmentId.messageId != message?.id {
            messageDidPlay(messageId: attachmentId.messageId, cid: attachmentId.cid)
        } else if let message {
            messageDidPlay(message)
        }
    }
}
