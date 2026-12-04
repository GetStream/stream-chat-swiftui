//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat

@MainActor final class PlayedReceiptMarker {
    static let shared = PlayedReceiptMarker()

    @Injected(\.chatClient) private var chatClient

    private let channel: @MainActor (ChannelId) -> ChatChannel?
    private let message: @MainActor (ChannelId, MessageId) -> ChatMessage?
    private var markedMessageIds = Set<MessageId>()

    init(
        channel: (@MainActor (ChannelId) -> ChatChannel?)? = nil,
        message: (@MainActor (ChannelId, MessageId) -> ChatMessage?)? = nil
    ) {
        self.channel = channel ?? { cid in
            InjectedValues[\.chatClient].channelController(for: cid).channel
        }
        self.message = message ?? { cid, messageId in
            InjectedValues[\.chatClient].messageController(cid: cid, messageId: messageId).message
        }
    }

    func messageDidPlay(_ message: ChatMessage) {
        guard
            !message.isSentByCurrentUser,
            !message.currentUserMarks.contains(where: { $0.type == .played }),
            let cid = message.cid
        else { return }
        markPlayed(messageId: message.id, cid: cid)
    }

    func messageDidPlay(messageId: MessageId, cid: ChannelId) {
        if let message = message(cid, messageId) {
            messageDidPlay(message)
        } else {
            markPlayed(messageId: messageId, cid: cid)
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

    private func markPlayed(messageId: MessageId, cid: ChannelId) {
        guard !markedMessageIds.contains(messageId) else { return }
        // Without the channel there is nothing to check, so the server decides.
        if let channel = channel(cid) {
            guard
                channel.config.markTypes.contains(.played),
                channel.ownCapabilities.contains(.sendMessageMark)
            else { return }
        }

        markedMessageIds.insert(messageId)
        chatClient.messageController(cid: cid, messageId: messageId).addMark(.played) { [weak self] error in
            if error != nil {
                self?.markedMessageIds.remove(messageId)
            }
        }
    }
}
