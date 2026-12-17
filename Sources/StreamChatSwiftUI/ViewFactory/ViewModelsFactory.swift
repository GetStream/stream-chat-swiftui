//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat
import SwiftUI

/// Factory used to create view models.
@MainActor public class ViewModelsFactory {
    private init() { /* Private init */ }

    /// Creates the `ChannelListViewModel`.
    ///
    /// - Parameters:
    ///    - channelListController: possibility to inject custom channel list controller.
    ///    - selectedChannelId: pre-selected channel id (used for deeplinking).
    ///    - searchType: The type of data the channel list should perform a search. By default it searches messages.
    /// - Returns: `ChatChannelListViewModel`.
    public static func makeChannelListViewModel(
        channelListController: ChatChannelListController? = nil,
        selectedChannelId: String? = nil,
        searchType: ChannelListSearchType = .messages
    ) -> ChatChannelListViewModel {
        ChatChannelListViewModel(
            channelListController: channelListController,
            selectedChannelId: selectedChannelId,
            searchType: searchType
        )
    }

    /// Creates the `ChatChannelViewModel`.
    /// - Parameters:
    ///    - channelController: the channel controller.
    ///    - messageController: optional message controller (used in threads).
    ///    - scrollToMessage: the message to scroll to once the channel is shown.
    public static func makeChannelViewModel(
        with channelController: ChatChannelController,
        messageController: ChatMessageController?,
        scrollToMessage: ChatMessage?
    ) -> ChatChannelViewModel {
        ChatChannelViewModel(
            channelController: channelController,
            messageController: messageController,
            scrollToMessage: scrollToMessage
        )
    }

    /// Creates the `ChatChannelViewModel`.
    /// - Parameters:
    ///    - channelController: the channel controller.
    ///    - messageController: optional message controller (used in threads).
    ///    - scrollToMessage: the message to scroll to once the channel is shown.
    ///    - channelCreation: when the channel is created, if it is not created yet.
    ///    - initialChannel: a channel to show right away when the controller has not loaded it from local storage yet.
    public static func makeChannelViewModel(
        with channelController: ChatChannelController,
        messageController: ChatMessageController?,
        scrollToMessage: ChatMessage?,
        channelCreation: ChatChannelCreation,
        initialChannel: ChatChannel? = nil
    ) -> ChatChannelViewModel {
        ChatChannelViewModel(
            channelController: channelController,
            messageController: messageController,
            scrollToMessage: scrollToMessage,
            channelCreation: channelCreation,
            initialChannel: initialChannel
        )
    }

    /// Creates the view model for the more channel actions.
    ///
    /// - Parameters:
    ///   - channel: the provided channel.
    ///   - actions: list of the channel actions.
    /// - Returns: `MoreChannelActionsViewModel`.
    public static func makeMoreChannelActionsViewModel(
        channel: ChatChannel,
        actions: [ChannelAction]
    ) -> MoreChannelActionsViewModel {
        let viewModel = MoreChannelActionsViewModel(
            channel: channel,
            channelActions: actions
        )
        return viewModel
    }

    /// Makes the message composer view model.
    /// - Parameters:
    ///  - channelController: the channel controller.
    ///  - messageController: optional message controller (used in threads).
    ///  - quotedMessage: the quoted message.
    ///  - editedMessage: the edited message.
    ///  - didSaveScheduledMessage: callback called after a scheduled message is saved on the device.
    ///  - willSendMessage: callback called before a message is sent.
    /// - Returns: `MessageComposerViewModel`.
    public static func makeMessageComposerViewModel(
        with channelController: ChatChannelController,
        messageController: ChatMessageController?,
        quotedMessage: Binding<ChatMessage?>?,
        editedMessage: Binding<ChatMessage?>?,
        didSaveScheduledMessage: (@MainActor () -> Void)? = nil,
        willSendMessage: (() -> Void)?
    ) -> MessageComposerViewModel {
        MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController,
            quotedMessage: quotedMessage,
            editedMessage: editedMessage,
            didSaveScheduledMessage: didSaveScheduledMessage,
            willSendMessage: willSendMessage
        )
    }

    /// Makes the reactions overlay view model.
    /// - Parameter message: the chat message.
    /// - Returns: `ReactionsOverlayViewModel`.
    public static func makeReactionsOverlayViewModel(
        message: ChatMessage
    ) -> ReactionsOverlayViewModel {
        ReactionsOverlayViewModel(message: message)
    }

    /// Makes the message actions view model.
    /// - Parameter messageActions: the available message actions.
    /// - Returns: `MessageActionsViewModel`.
    public static func makeMessageActionsViewModel(
        messageActions: [MessageAction]
    ) -> MessageActionsViewModel {
        MessageActionsViewModel(messageActions: messageActions)
    }

    /// Creates the `ChatThreadListViewModel`.
    ///
    /// - Parameters:
    ///    - threadListController: The controller that manages the thread list data.
    /// - Returns: `ChatThreadListViewModel`.
    public static func makeThreadListViewModel(
        threadListController: ChatThreadListController? = nil
    ) -> ChatThreadListViewModel {
        ChatThreadListViewModel(
            threadListController: threadListController
        )
    }

    /// Creates the `ScheduledMessageListViewModel`.
    ///
    /// - Parameters:
    ///    - scheduledMessageListController: The controller that manages the scheduled messages. A controller listing
    ///    all the scheduled messages of the current user is created when `nil`.
    ///    - parentMessageId: The thread whose scheduled replies are listed, `nil` for all the scheduled messages.
    /// - Returns: `ScheduledMessageListViewModel`.
    public static func makeScheduledMessageListViewModel(
        scheduledMessageListController: ScheduledMessageListController? = nil,
        parentMessageId: MessageId? = nil
    ) -> ScheduledMessageListViewModel {
        ScheduledMessageListViewModel(
            scheduledMessageListController: scheduledMessageListController,
            parentMessageId: parentMessageId
        )
    }

    /// Creates the `UnifiedSearchViewModel`.
    ///
    /// - Parameters:
    ///    - controller: The controller searching users, channels and messages. One is created from the chat client
    ///    when `nil`.
    ///    - config: The configuration of the search. The one of `Utils` is used when `nil`.
    /// - Returns: `UnifiedSearchViewModel`.
    public static func makeUnifiedSearchViewModel(
        controller: ChatUnifiedSearchController? = nil,
        config: UnifiedSearchConfig? = nil
    ) -> UnifiedSearchViewModel {
        UnifiedSearchViewModel(controller: controller, config: config)
    }
}
