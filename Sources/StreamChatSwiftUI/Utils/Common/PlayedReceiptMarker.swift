//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat

// Coordinates sending `.played` marks across voice recordings, audio files, and the media viewer.
//
// Held on `Utils` rather than `ChatMessageController` (which is created per call) so `markedMessageIds`
// can deduplicate in-flight requests and replays across screens — including gallery videos whose message
// is not cached locally — and resets when `chatClient.currentUserId` changes or `Utils` is recreated.
@MainActor final class PlayedReceiptMarker {
    @Injected(\.chatClient) private var chatClient

    private let channelProvider: (@MainActor (ChannelId) -> ChatChannel?)?
    private let messageProvider: (@MainActor (ChannelId, MessageId) -> ChatMessage?)?
    private var markedUserId: UserId?
    private var markedMessageIds = Set<MessageId>()

    init(
        channel: (@MainActor (ChannelId) -> ChatChannel?)? = nil,
        message: (@MainActor (ChannelId, MessageId) -> ChatMessage?)? = nil
    ) {
        channelProvider = channel
        messageProvider = message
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
        if let message = message(cid: cid, messageId: messageId) {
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
        let currentUserId = chatClient.currentUserId
        if markedUserId != currentUserId {
            markedMessageIds.removeAll()
            markedUserId = currentUserId
        }
        guard !markedMessageIds.contains(messageId) else { return }
        // Without the channel there is nothing to check, so the server decides.
        if let channel = channel(for: cid) {
            guard
                channel.config.markTypes.contains(.played),
                channel.ownCapabilities.contains(.sendMessageMark)
            else { return }
        }

        markedMessageIds.insert(messageId)
        chatClient.messageController(cid: cid, messageId: messageId).addMark(.played) { [weak self] error in
            if error != nil, self?.markedUserId == currentUserId {
                self?.markedMessageIds.remove(messageId)
            }
        }
    }

    private var dataStore: DataStore {
        ClientDataStoreProvider(client: chatClient).dataStore
    }

    private func channel(for cid: ChannelId) -> ChatChannel? {
        if let channelProvider {
            return channelProvider(cid)
        }
        return dataStore.channel(cid: cid)
    }

    private func message(cid: ChannelId, messageId: MessageId) -> ChatMessage? {
        if let messageProvider {
            return messageProvider(cid, messageId)
        }
        return dataStore.message(id: messageId)
    }
}

private struct ClientDataStoreProvider: DataStoreProvider {
    let client: ChatClient
}
