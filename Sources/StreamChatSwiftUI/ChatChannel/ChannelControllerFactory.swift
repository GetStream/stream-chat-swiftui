//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Factory for creating channel controllers.
@MainActor class ChannelControllerFactory {
    @Injected(\.chatClient) var chatClient

    var currentChannelController: ChatChannelController?
    private var messageControllers = [String: ChatMessageController]()

    /// Creates a channel controller with the provided channel id. The channel loads with the current user's scheduled
    /// messages in it.
    /// - Parameter channelId: the channel's id.
    /// - Returns: `ChatChannelController`
    func makeChannelController(for channelId: ChannelId) -> ChatChannelController {
        if let currentChannelController, channelId == currentChannelController.cid {
            return currentChannelController
        }
        var channelQuery = ChannelQuery(cid: channelId)
        channelQuery.includeScheduledMessages = true
        let controller = chatClient.channelController(for: channelQuery)
        currentChannelController = controller
        return controller
    }
    
    /// Creates a message controller with the provided channel and message id.
    /// - Parameters:
    ///  - messageId: the message's id.
    ///  - channelId: the channel's id.
    /// - Returns: `ChatMessageController`
    func makeMessageController(
        for messageId: MessageId,
        channelId: ChannelId
    ) -> ChatMessageController {
        if let messageController = messageControllers[messageId] {
            return messageController
        }
        let messageController = chatClient.messageController(
            cid: channelId,
            messageId: messageId
        )
        messageController.synchronize()
        messageControllers[messageId] = messageController
        return messageController
    }

    /// Clears the current active channel controller.
    func clearCurrentController() {
        currentChannelController = nil
        messageControllers = [:]
    }
}
