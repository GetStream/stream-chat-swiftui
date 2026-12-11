//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Options for creating the row of a user in the unified search.
public final class UnifiedSearchUserItemOptions: Sendable {
    /// The user to display.
    public let user: ChatUser

    public init(user: ChatUser) {
        self.user = user
    }
}

/// Options for creating the row of a channel in the unified search.
public final class UnifiedSearchChannelItemOptions: Sendable {
    /// The channel to display.
    public let channel: ChatChannel
    /// The name of the channel.
    public let channelName: String

    public init(channel: ChatChannel, channelName: String) {
        self.channel = channel
        self.channelName = channelName
    }
}

/// Options for creating the row of a message in the unified search.
public final class UnifiedSearchMessageItemOptions: Sendable {
    /// The message to display, with its channel when known.
    public let messageResult: UnifiedSearchMessageResult
    /// The searched text, which is emphasized in the text of the message.
    public let query: String

    public init(messageResult: UnifiedSearchMessageResult, query: String) {
        self.messageResult = messageResult
        self.query = query
    }
}

/// Options for creating the header of a section in the unified search.
public final class UnifiedSearchSectionHeaderOptions: Sendable {
    /// The section the header belongs to.
    public let section: UnifiedSearchEntity
    /// The title of the section.
    public let title: String
    /// Opens the full list of the section. `nil` when there is no list to open, such as while loading.
    public let onSeeAll: (@MainActor () -> Void)?

    public init(section: UnifiedSearchEntity, title: String, onSeeAll: (@MainActor () -> Void)?) {
        self.section = section
        self.title = title
        self.onSeeAll = onSeeAll
    }
}

/// Options for creating the view shown by the unified search before anything is typed.
public final class UnifiedSearchEmptyQueryViewOptions: Sendable {
    /// The sections which are searched, in the order they are shown.
    public let sections: [UnifiedSearchEntity]

    public init(sections: [UnifiedSearchEntity]) {
        self.sections = sections
    }
}

/// Options for creating the loading view of the unified search.
public final class UnifiedSearchLoadingViewOptions: Sendable {
    /// The sections which are being loaded, in the order they are shown.
    public let sections: [UnifiedSearchEntity]
    /// The titles of the sections.
    public let titles: [UnifiedSearchEntity: String]
    /// The number of placeholder rows of each section.
    public let itemsCount: Int

    public init(sections: [UnifiedSearchEntity], titles: [UnifiedSearchEntity: String], itemsCount: Int) {
        self.sections = sections
        self.titles = titles
        self.itemsCount = itemsCount
    }
}

/// Options for creating the view shown when the unified search has no results.
public final class UnifiedSearchNoResultsViewOptions: Sendable {
    /// The searched text.
    public let query: String

    public init(query: String) {
        self.query = query
    }
}

/// Options for creating the view shown when the whole unified search request failed.
public final class UnifiedSearchErrorViewOptions: Sendable {
    /// Called when the retry button is tapped.
    public let onRetry: @MainActor () -> Void

    public init(onRetry: @escaping @MainActor () -> Void) {
        self.onRetry = onRetry
    }
}

/// Options for creating the view shown in place of the results of a section which failed.
public final class UnifiedSearchSectionErrorViewOptions: Sendable {
    /// The section which failed.
    public let section: UnifiedSearchEntity
    /// The title of the error.
    public let title: String
    /// The description of the error, `nil` when there is no subtitle (for example when loading more failed).
    public let message: String?
    /// True, when the failure occurred while loading the next page of the section.
    public let isLoadMore: Bool
    /// Called when the retry button is tapped. It requests only this section again.
    public let onRetry: @MainActor () -> Void

    public init(
        section: UnifiedSearchEntity,
        title: String,
        message: String?,
        isLoadMore: Bool = false,
        onRetry: @escaping @MainActor () -> Void
    ) {
        self.section = section
        self.title = title
        self.message = message
        self.isLoadMore = isLoadMore
        self.onRetry = onRetry
    }
}

/// Options for creating the view opened when a user is selected in the unified search.
public final class UnifiedSearchUserDestinationOptions: Sendable {
    /// The selected user.
    public let user: ChatUser
    /// The controller of the direct message channel with the user, `nil` when it can't be created.
    public let channelController: ChatChannelController?

    public init(user: ChatUser, channelController: ChatChannelController?) {
        self.user = user
        self.channelController = channelController
    }
}

/// Options for creating the unified search shown by the channel list for its own search field.
public final class ChannelListUnifiedSearchViewOptions: Sendable {
    /// The text typed in the search field of the channel list.
    public let searchText: String
    /// Opens a channel outside of the search, for example in the detail column of a split view.
    /// When `nil`, the search pushes the channel on the navigation stack.
    public let onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)?
    /// Called before the search pushes a channel on the navigation stack.
    public let onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)?
    /// Called when the search starts or stops showing a pushed view, with `true` when one is shown.
    public let onPushedViewChange: (@MainActor (Bool) -> Void)?

    public init(
        searchText: String,
        onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onPushedViewChange: (@MainActor (Bool) -> Void)? = nil
    ) {
        self.searchText = searchText
        self.onChannelSelected = onChannelSelected
        self.onChannelWillBePushed = onChannelWillBePushed
        self.onPushedViewChange = onPushedViewChange
    }
}
