//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat

@MainActor final class PlayedReceiptMarker {
    static let shared = PlayedReceiptMarker()

    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) private var utils

    private let channelCapabilities: @MainActor (ChannelId) -> Set<ChannelCapability>
    private var markedMessageIds = Set<MessageId>()

    init(channelCapabilities: (@MainActor (ChannelId) -> Set<ChannelCapability>)? = nil) {
        self.channelCapabilities = channelCapabilities ?? { cid in
            InjectedValues[\.chatClient].channelController(for: cid).channel?.ownCapabilities ?? []
        }
    }

    func messageDidStartPlaying(_ message: ChatMessage) {
        guard
            utils.messageListConfig.playedReceiptsEnabled,
            !message.isSentByCurrentUser,
            message.hasPlayableAttachment,
            !message.currentUserMarks.contains(.played),
            !markedMessageIds.contains(message.id),
            let cid = message.cid,
            channelCapabilities(cid).contains(.sendMessageMark)
        else { return }

        markedMessageIds.insert(message.id)
        let messageId = message.id
        chatClient.messageController(cid: cid, messageId: messageId).markPlayed { [weak self] error in
            if error != nil {
                self?.markedMessageIds.remove(messageId)
            }
        }
    }
}
