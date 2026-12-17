//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat
import SwiftUI

// MARK: - Channel List Options

/// Options for creating the channel list header view modifier.
public final class ChannelListHeaderViewModifierOptions: Sendable {
    /// The title to display in the header.
    public let title: String
    
    public init(title: String) {
        self.title = title
    }
}

/// Options for creating the channel list item.
public final class ChannelListItemOptions<ChannelDestination: View> {
    /// The channel to display.
    public let channel: ChatChannel
    /// The name of the channel.
    public let channelName: String
    /// Whether the item is disabled.
    public let disabled: Bool
    /// Binding to the currently selected channel.
    public let selectedChannel: Binding<ChannelSelectionInfo?>
    /// Binding to the currently swiped channel ID.
    public let swipedChannelId: Binding<String?>
    /// The destination view for channel navigation. If nil, channel navigation is disabled.
    public let channelDestination: (@MainActor (ChannelSelectionInfo) -> ChannelDestination)?
    /// Callback when the item is tapped.
    public let onItemTap: @MainActor (ChatChannel) -> Void
    /// Callback when the trailing right swipe button is tapped.
    public let trailingSwipeRightButtonTapped: @MainActor (ChatChannel) -> Void
    /// Callback when the trailing left swipe button is tapped.
    public let trailingSwipeLeftButtonTapped: @MainActor (ChatChannel) -> Void
    /// Callback when the leading swipe button is tapped.
    public let leadingSwipeButtonTapped: @MainActor (ChatChannel) -> Void
    
    public init(
        channel: ChatChannel,
        channelName: String,
        disabled: Bool,
        selectedChannel: Binding<ChannelSelectionInfo?>,
        swipedChannelId: Binding<String?>,
        channelDestination: (@MainActor (ChannelSelectionInfo) -> ChannelDestination)? = nil,
        onItemTap: @escaping @MainActor (ChatChannel) -> Void,
        trailingSwipeRightButtonTapped: @escaping @MainActor (ChatChannel) -> Void,
        trailingSwipeLeftButtonTapped: @escaping @MainActor (ChatChannel) -> Void,
        leadingSwipeButtonTapped: @escaping @MainActor (ChatChannel) -> Void
    ) {
        self.channel = channel
        self.channelName = channelName
        self.disabled = disabled
        self.selectedChannel = selectedChannel
        self.swipedChannelId = swipedChannelId
        self.channelDestination = channelDestination
        self.onItemTap = onItemTap
        self.trailingSwipeRightButtonTapped = trailingSwipeRightButtonTapped
        self.trailingSwipeLeftButtonTapped = trailingSwipeLeftButtonTapped
        self.leadingSwipeButtonTapped = leadingSwipeButtonTapped
    }
}

/// Options for creating the channel avatar view.
public final class ChannelAvatarViewOptions: Sendable {
    /// The channel to display the avatar for.
    public let channel: ChatChannel
    /// The size of the avatar.
    public let size: CGFloat
    
    /// Whether to show the online presence indicator.
    public let showsIndicator: Bool
    /// Whether to show a circular border around the avatar.
    public let showsBorder: Bool
    
    public init(channel: ChatChannel, size: CGFloat, showsIndicator: Bool = true, showsBorder: Bool = true) {
        self.channel = channel
        self.size = size
        self.showsIndicator = showsIndicator
        self.showsBorder = showsBorder
    }
}

/// Options for creating the channel list background.
public final class ChannelListBackgroundOptions: Sendable {}

/// Options for creating the channel list item background.
public final class ChannelListItemBackgroundOptions: Sendable {
    /// The channel for the item.
    public let channel: ChatChannel
    /// Whether the item is selected.
    public let isSelected: Bool
    
    public init(channel: ChatChannel, isSelected: Bool) {
        self.channel = channel
        self.isSelected = isSelected
    }
}

/// Options for creating the more channel actions view.
public final class MoreChannelActionsViewOptions: Sendable {
    /// The channel to show actions for.
    public let channel: ChatChannel
    /// Binding to the currently swiped channel ID.
    public let swipedChannelId: Binding<String?>
    /// Callback when the actions view is dismissed.
    public let onDismiss: @MainActor () -> Void
    /// Callback when an error occurs.
    public let onError: @MainActor (Error) -> Void
    
    public init(
        channel: ChatChannel,
        swipedChannelId: Binding<String?>,
        onDismiss: @escaping @MainActor () -> Void,
        onError: @escaping @MainActor (Error) -> Void
    ) {
        self.channel = channel
        self.swipedChannelId = swipedChannelId
        self.onDismiss = onDismiss
        self.onError = onError
    }
}

/// Options for getting supported more channel actions.
public final class SupportedMoreChannelActionsOptions: Sendable {
    /// The channel to get actions for.
    public let channel: ChatChannel
    /// Callback when the actions view is dismissed.
    public let onDismiss: @MainActor () -> Void
    /// Callback when an error occurs.
    public let onError: @MainActor (Error) -> Void
    
    public init(
        channel: ChatChannel,
        onDismiss: @escaping @MainActor () -> Void,
        onError: @escaping @MainActor (Error) -> Void
    ) {
        self.channel = channel
        self.onDismiss = onDismiss
        self.onError = onError
    }
}

/// Options for creating the trailing swipe actions view.
public final class TrailingSwipeActionsViewOptions: Sendable {
    /// The channel for the swipe actions.
    public let channel: ChatChannel
    /// The current offset in the X direction.
    public let offsetX: CGFloat
    /// The width of the action buttons.
    public let buttonWidth: CGFloat
    /// Binding to the currently swiped channel ID.
    public let swipedChannelId: Binding<String?>
    /// Callback when the left button is tapped.
    public let leftButtonTapped: @MainActor (ChatChannel) -> Void
    /// Callback when the right button is tapped.
    public let rightButtonTapped: @MainActor (ChatChannel) -> Void
    
    public init(
        channel: ChatChannel,
        offsetX: CGFloat,
        buttonWidth: CGFloat,
        swipedChannelId: Binding<String?>,
        leftButtonTapped: @escaping @MainActor (ChatChannel) -> Void,
        rightButtonTapped: @escaping @MainActor (ChatChannel) -> Void
    ) {
        self.channel = channel
        self.offsetX = offsetX
        self.buttonWidth = buttonWidth
        self.swipedChannelId = swipedChannelId
        self.leftButtonTapped = leftButtonTapped
        self.rightButtonTapped = rightButtonTapped
    }
}

/// Options for creating the leading swipe actions view.
public final class LeadingSwipeActionsViewOptions: Sendable {
    /// The channel for the swipe actions.
    public let channel: ChatChannel
    /// The current offset in the X direction.
    public let offsetX: CGFloat
    /// The width of the action buttons.
    public let buttonWidth: CGFloat
    /// Binding to the currently swiped channel ID.
    public let swipedChannelId: Binding<String?>
    /// Callback when the button is tapped.
    public let buttonTapped: @MainActor (ChatChannel) -> Void
    
    public init(
        channel: ChatChannel,
        offsetX: CGFloat,
        buttonWidth: CGFloat,
        swipedChannelId: Binding<String?>,
        buttonTapped: @escaping @MainActor (ChatChannel) -> Void
    ) {
        self.channel = channel
        self.offsetX = offsetX
        self.buttonWidth = buttonWidth
        self.swipedChannelId = swipedChannelId
        self.buttonTapped = buttonTapped
    }
}

/// Options for creating the channel list top view.
public final class ChannelListTopViewOptions: Sendable {
    public init() {}
}

/// Options for creating the search results view.
public final class SearchResultsViewOptions: Sendable {
    /// Binding to the currently selected channel.
    public let selectedChannel: Binding<ChannelSelectionInfo?>
    /// The search results to display.
    public let searchResults: [ChannelSelectionInfo]
    /// Whether search results are currently loading.
    public let loadingSearchResults: Bool
    /// Function to get the channel name.
    public let channelNaming: @MainActor (ChatChannel) -> String
    /// Callback when a search result is tapped.
    public let onSearchResultTap: @MainActor (ChannelSelectionInfo) -> Void
    /// Callback when an item appears in the list.
    public let onItemAppear: @MainActor (Int) -> Void
    
    public init(
        selectedChannel: Binding<ChannelSelectionInfo?>,
        searchResults: [ChannelSelectionInfo],
        loadingSearchResults: Bool,
        channelNaming: @escaping @MainActor (ChatChannel) -> String,
        onSearchResultTap: @escaping @MainActor (ChannelSelectionInfo) -> Void,
        onItemAppear: @escaping @MainActor (Int) -> Void
    ) {
        self.selectedChannel = selectedChannel
        self.searchResults = searchResults
        self.loadingSearchResults = loadingSearchResults
        self.channelNaming = channelNaming
        self.onSearchResultTap = onSearchResultTap
        self.onItemAppear = onItemAppear
    }
}

/// Options for creating the channel list search result item.
public final class ChannelListSearchResultItemOptions<ChannelDestination: View> {
    /// The search result to display.
    public let searchResult: ChannelSelectionInfo
    /// The name of the channel.
    public let channelName: String
    /// Callback when the search result is tapped.
    public let onSearchResultTap: @MainActor (ChannelSelectionInfo) -> Void
    /// The destination view for channel navigation.
    public let channelDestination: @MainActor (ChannelSelectionInfo) -> ChannelDestination
    
    public init(
        searchResult: ChannelSelectionInfo,
        channelName: String,
        onSearchResultTap: @escaping @MainActor (ChannelSelectionInfo) -> Void,
        channelDestination: @escaping @MainActor (ChannelSelectionInfo) -> ChannelDestination
    ) {
        self.searchResult = searchResult
        self.channelName = channelName
        self.onSearchResultTap = onSearchResultTap
        self.channelDestination = channelDestination
    }
}

// MARK: - Channel Header Options

/// Options for creating the channel header view modifier.
public final class ChannelHeaderViewModifierOptions: Sendable {
    /// The channel to display in the header.
    public let channel: ChatChannel
    /// Whether the typing indicator should be shown in the navigation bar.
    public let shouldShowTypingIndicator: Bool
    
    public init(channel: ChatChannel, shouldShowTypingIndicator: Bool) {
        self.channel = channel
        self.shouldShowTypingIndicator = shouldShowTypingIndicator
    }
}

/// Options for creating the channel bars visibility view modifier.
public final class ChannelBarsVisibilityViewModifierOptions: Sendable {
    /// Whether the bars should be shown.
    public let shouldShow: Bool
    
    public init(shouldShow: Bool) {
        self.shouldShow = shouldShow
    }
}

/// Options for creating the error view shown when a channel fails to load.
public final class ChannelLoadErrorViewOptions: Sendable {
    /// Retries loading the channel.
    public let onRetry: @MainActor () -> Void

    public init(onRetry: @escaping @MainActor () -> Void) {
        self.onRetry = onRetry
    }
}

/// Options for creating the empty view shown above the composer before a channel is created on the first message.
public final class UncreatedChannelEmptyViewOptions: Sendable {
    /// The other members of the channel that is not created yet.
    public let members: [ChatUser]

    public init(members: [ChatUser]) {
        self.members = members
    }
}

/// Options for creating the header view modifier shown before a channel is created on the first message.
public final class UncreatedChannelHeaderViewModifierOptions: Sendable {
    /// The other members of the channel that is not created yet.
    public let members: [ChatUser]
    /// The ids of the other members, used as a fallback when their `ChatUser` models are not available locally.
    public let memberIds: [UserId]

    public init(members: [ChatUser], memberIds: [UserId] = []) {
        self.members = members
        self.memberIds = memberIds
    }
}

// MARK: - Member Add Options

/// Options for creating the member add view.
public final class MemberAddViewOptions: Sendable {
    /// Additional options for the member add view.
    public let options: MemberAddOptions
    /// Callback invoked when the user confirms the selection of members to add.
    public let onConfirm: @MainActor ([ChatUser]) -> Void

    public init(options: MemberAddOptions, onConfirm: @escaping @MainActor ([ChatUser]) -> Void) {
        self.options = options
        self.onConfirm = onConfirm
    }
}

// MARK: - Channel Info Options

/// Options for creating the actions section of the channel info screen.
public final class ChannelInfoActionsViewOptions: Sendable {
    /// The view model of the channel info screen.
    public let viewModel: ChatChannelInfoViewModel
    /// Leaves the group, or deletes the conversation in one-on-one direct message channels, and
    /// dismisses the channel info screen.
    ///
    /// Call it from the leave button of a custom actions view. To change what happens when leaving
    /// the conversation, override `leaveConversationTapped` in ``ChatChannelInfoViewModel`` instead.
    public let leaveConversation: @MainActor () -> Void
    /// Deletes the channel and dismisses the channel info screen.
    ///
    /// Call it from the delete button of a custom actions view. To change what happens when deleting
    /// the channel, override `deleteChannelTapped` in ``ChatChannelInfoViewModel`` instead.
    public let deleteChannel: @MainActor () -> Void

    public init(
        viewModel: ChatChannelInfoViewModel,
        leaveConversation: @escaping @MainActor () -> Void,
        deleteChannel: @escaping @MainActor () -> Void = {}
    ) {
        self.viewModel = viewModel
        self.leaveConversation = leaveConversation
        self.deleteChannel = deleteChannel
    }
}

// MARK: - Subtitle Typing Indicator Options

/// Options for creating the subtitle typing indicator view shown in the channel header.
public final class SubtitleTypingIndicatorViewOptions: Sendable {
    /// The channel to show typing indicators for.
    public let channel: ChatChannel
    
    public init(channel: ChatChannel) {
        self.channel = channel
    }
}
