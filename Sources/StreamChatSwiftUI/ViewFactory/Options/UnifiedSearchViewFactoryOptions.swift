//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Options for creating the row of a user in the unified search.
public final class UnifiedSearchUserItemOptions: Sendable {
    /// The user to display.
    public let user: ChatUser
    /// The handle shown below the name of the user, from `UnifiedSearchViewModel.handle(for:)`.
    public let handle: String

    public init(user: ChatUser, handle: String) {
        self.user = user
        self.handle = handle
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
    /// The name of the channel of the message, from `UnifiedSearchViewModel.name(for:)`. `nil` when the channel is not known.
    public let channelName: String?

    public init(messageResult: UnifiedSearchMessageResult, query: String, channelName: String?) {
        self.messageResult = messageResult
        self.query = query
        self.channelName = channelName
    }
}

/// Options for creating the header of a section in the unified search.
public final class UnifiedSearchSectionHeaderOptions: Sendable {
    /// The entity the header belongs to.
    public let entity: UnifiedSearchEntity
    /// The title of the section.
    public let title: String
    /// Opens the full list of the section. `nil` when there is no list to open, such as while loading.
    public let onSeeAll: (@MainActor () -> Void)?

    public init(entity: UnifiedSearchEntity, title: String, onSeeAll: (@MainActor () -> Void)?) {
        self.entity = entity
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

/// Options for creating one placeholder row of a section while its results load.
///
/// Used by the default loading view, while a failed section is requested again, and while "See all" loads the next page.
public final class UnifiedSearchLoadingItemOptions: Sendable {
    /// The entity whose row is loading.
    public let entity: UnifiedSearchEntity

    public init(entity: UnifiedSearchEntity) {
        self.entity = entity
    }
}

/// Options for creating the title of the "See all" list of a section, shown in its navigation bar.
public final class UnifiedSearchSeeAllTitleViewOptions: Sendable {
    /// The entity which is listed.
    public let entity: UnifiedSearchEntity
    /// The title of the section.
    public let title: String
    /// The searched text.
    public let query: String

    public init(entity: UnifiedSearchEntity, title: String, query: String) {
        self.entity = entity
        self.title = title
        self.query = query
    }
}

/// Options for creating the view shown at the end of the "See all" list when its next page failed to load.
public final class UnifiedSearchLoadMoreErrorViewOptions: Sendable {
    /// The entity whose next page failed to load.
    public let entity: UnifiedSearchEntity
    /// Requests the next page again.
    public let onRetry: @MainActor () -> Void

    public init(entity: UnifiedSearchEntity, onRetry: @escaping @MainActor () -> Void) {
        self.entity = entity
        self.onRetry = onRetry
    }
}

/// The state of opening the channel of a selected message, when the result doesn't have the channel loaded.
///
/// More states may be added in later versions, so compare with the constants, such as `state == .loading`, instead
/// of assuming these are all of them.
public struct UnifiedSearchOpeningState: Hashable, Sendable, CustomStringConvertible {
    /// The name of the state.
    public let rawValue: String

    init(rawValue: String) {
        self.rawValue = rawValue
    }

    public var description: String {
        rawValue
    }
}

public extension UnifiedSearchOpeningState {
    /// The channel of the selected message is loading.
    static let loading = Self(rawValue: "loading")
    /// The channel of the selected message failed to load.
    static let failed = Self(rawValue: "failed")
}

/// Options for creating the view shown while the channel of a selected message loads, and when it fails to load.
public final class UnifiedSearchOpeningViewOptions: Sendable {
    /// Whether the channel is loading or failed to load.
    public let state: UnifiedSearchOpeningState
    /// Loads the channel again, and opens it once loaded. `nil` while it loads.
    public let onRetry: (@MainActor () -> Void)?
    /// Hides the view. The search hides it on its own when the channel loads, or when another result is selected.
    public let onDismiss: @MainActor () -> Void

    public init(
        state: UnifiedSearchOpeningState,
        onRetry: (@MainActor () -> Void)? = nil,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.state = state
        self.onRetry = onRetry
        self.onDismiss = onDismiss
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
    /// The errors of the sections, when every requested section failed. Empty when the request itself failed.
    public let sectionErrors: [UnifiedSearchEntity: UnifiedSearchSectionError]
    /// Called when the retry button is tapped.
    public let onRetry: @MainActor () -> Void

    public init(
        sectionErrors: [UnifiedSearchEntity: UnifiedSearchSectionError] = [:],
        onRetry: @escaping @MainActor () -> Void
    ) {
        self.sectionErrors = sectionErrors
        self.onRetry = onRetry
    }
}

/// Options for creating the view shown in place of the results of a section which failed.
public final class UnifiedSearchSectionErrorViewOptions: Sendable {
    /// The entity whose search failed.
    public let entity: UnifiedSearchEntity
    /// The error of the section.
    public let error: UnifiedSearchSectionError
    /// The title of the error, from `UnifiedSearchViewModel.errorTitle(for:error:)`.
    public let title: String
    /// The description of the error, from `UnifiedSearchViewModel.errorMessage(for:error:)`. `nil` when there is no subtitle.
    public let message: String?
    /// Requests only this section again. `nil` when the error can't be fixed by requesting it again.
    public let onRetry: (@MainActor () -> Void)?

    public init(
        entity: UnifiedSearchEntity,
        error: UnifiedSearchSectionError,
        title: String,
        message: String?,
        onRetry: (@MainActor () -> Void)?
    ) {
        self.entity = entity
        self.error = error
        self.title = title
        self.message = message
        self.onRetry = onRetry
    }
}

/// Options for creating the notice shown when the search text reached its maximum length.
public final class UnifiedSearchLimitNoticeViewOptions: Sendable {
    /// The maximum number of Unicode scalars of the search text.
    public let maximumTextLength: Int

    public init(maximumTextLength: Int) {
        self.maximumTextLength = maximumTextLength
    }
}

/// Options for creating the full list of a section, opened with "See all".
public final class UnifiedSearchSectionListViewOptions: Sendable {
    /// The entity which is listed.
    public let entity: UnifiedSearchEntity
    /// The view model of the search, with the results of the section and the actions loading more of them.
    public let viewModel: UnifiedSearchViewModel
    /// Opens a channel or a message outside of the search, for example in the detail column of a split view.
    /// When `nil`, the list pushes the destination on the navigation stack.
    public let onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)?
    /// Opens a user outside of the search, for example in the detail column of a split view.
    /// When `nil`, the list pushes the destination of the user on the navigation stack.
    public let onUserSelected: (@MainActor (UnifiedSearchUserDestinationOptions) -> Void)?
    /// Called before the list pushes a channel or a message on the navigation stack.
    public let onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)?

    public init(
        entity: UnifiedSearchEntity,
        viewModel: UnifiedSearchViewModel,
        onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onUserSelected: (@MainActor (UnifiedSearchUserDestinationOptions) -> Void)? = nil,
        onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)? = nil
    ) {
        self.entity = entity
        self.viewModel = viewModel
        self.onChannelSelected = onChannelSelected
        self.onUserSelected = onUserSelected
        self.onChannelWillBePushed = onChannelWillBePushed
    }
}

/// Options for creating the view opened when a user is selected in the unified search.
///
/// The default view is the direct message channel with the user. It opens an existing direct message channel when
/// there is one, or creates it when the first message is sent, and shows an error with a retry button when it fails
/// to load. Return your own view, such as the profile of the user, to open it instead.
public final class UnifiedSearchUserDestinationOptions: Sendable {
    /// The selected user.
    public let user: ChatUser
    /// The controller of the direct message channel with the user, `nil` when it can't be created.
    ///
    /// When the channel is not stored on the device yet, opening the default destination checks for an existing
    /// channel and creates one only when the first message is sent.
    public let channelController: ChatChannelController?
    /// True, if the view is shown in the detail column of a split view.
    public let isInSplitView: Bool

    public init(user: ChatUser, channelController: ChatChannelController?, isInSplitView: Bool = false) {
        self.user = user
        self.channelController = channelController
        self.isInSplitView = isInSplitView
    }
}

/// Options for creating the view opened when a channel is selected in the unified search.
///
/// The default view is the channel.
public final class UnifiedSearchChannelDestinationOptions: Sendable {
    /// The selected channel.
    public let channel: ChatChannel
    /// True, if the view is shown in the detail column of a split view.
    public let isInSplitView: Bool

    public init(channel: ChatChannel, isInSplitView: Bool = false) {
        self.channel = channel
        self.isInSplitView = isInSplitView
    }
}

/// Options for creating the view opened when a message is selected in the unified search.
///
/// The default view is the channel of the message, scrolled to it.
public final class UnifiedSearchMessageDestinationOptions: Sendable {
    /// The selected message.
    public let message: ChatMessage
    /// The channel of the message.
    public let channel: ChatChannel
    /// True, if the view is shown in the detail column of a split view.
    public let isInSplitView: Bool

    public init(message: ChatMessage, channel: ChatChannel, isInSplitView: Bool = false) {
        self.message = message
        self.channel = channel
        self.isInSplitView = isInSplitView
    }
}

/// Options for creating the unified search shown by the channel list for its own search field.
public final class ChannelListUnifiedSearchViewOptions: Sendable {
    /// The text typed in the search field of the channel list.
    public let searchText: String
    /// Opens a channel outside of the search, for example in the detail column of a split view.
    /// When `nil`, the search pushes the channel on the navigation stack.
    public let onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)?
    /// Opens a user outside of the search, for example in the detail column of a split view.
    /// When `nil`, the search pushes the destination of the user on the navigation stack.
    public let onUserSelected: (@MainActor (UnifiedSearchUserDestinationOptions) -> Void)?
    /// Called before the search pushes a channel on the navigation stack.
    public let onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)?
    /// Called when the search starts or stops showing a pushed view, with `true` when one is shown.
    public let onPushedViewChange: (@MainActor (Bool) -> Void)?

    public init(
        searchText: String,
        onChannelSelected: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onUserSelected: (@MainActor (UnifiedSearchUserDestinationOptions) -> Void)? = nil,
        onChannelWillBePushed: (@MainActor (ChannelSelectionInfo) -> Void)? = nil,
        onPushedViewChange: (@MainActor (Bool) -> Void)? = nil
    ) {
        self.searchText = searchText
        self.onChannelSelected = onChannelSelected
        self.onUserSelected = onUserSelected
        self.onChannelWillBePushed = onChannelWillBePushed
        self.onPushedViewChange = onPushedViewChange
    }
}

/// Options for the sections shown above or below the built-in sections of the unified search.
///
/// The SDK does not search the content of these sections. Search `query` and draw the rows here. The slots are inside
/// the results list, which is shown when `hasCustomSectionResults` is true or a built-in section has rows.
public final class UnifiedSearchCustomSectionsViewOptions: Sendable {
    /// The searched text, without leading and trailing whitespace.
    ///
    /// This is the text whose built-in results are loading or shown.
    public let query: String
    /// The view model of the search.
    public let viewModel: UnifiedSearchViewModel
    /// Opens a channel, or a message in its channel, the way the built-in rows do: in the detail column of a split view,
    /// or pushed on the navigation stack.
    public let onChannelSelected: @MainActor (ChannelSelectionInfo) -> Void
    /// Opens the destination of a user the way the built-in rows do: in the detail column of a split view, or pushed on
    /// the navigation stack. Create its channel controller with `UnifiedSearchViewModel.directMessageChannelController(for:)`.
    public let onUserSelected: @MainActor (UnifiedSearchUserDestinationOptions) -> Void

    public init(
        query: String,
        viewModel: UnifiedSearchViewModel,
        onChannelSelected: @escaping @MainActor (ChannelSelectionInfo) -> Void = { _ in },
        onUserSelected: @escaping @MainActor (UnifiedSearchUserDestinationOptions) -> Void = { _ in }
    ) {
        self.query = query
        self.viewModel = viewModel
        self.onChannelSelected = onChannelSelected
        self.onUserSelected = onUserSelected
    }
}
