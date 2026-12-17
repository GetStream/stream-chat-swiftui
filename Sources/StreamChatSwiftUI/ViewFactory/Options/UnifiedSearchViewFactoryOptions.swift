//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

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

/// Options for creating the full results of one entity, opened with "See all".
public final class UnifiedSearchEntityResultsViewOptions: Sendable {
    /// The entity which is listed.
    public let entity: UnifiedSearchEntity
    /// The view model of the search, with the results of the entity and the actions loading more of them.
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
/// The default view is the direct message channel with the user. Return your own view, such as the profile of the
/// user, from `makeUnifiedSearchDestination`, to open it instead.
public final class UnifiedSearchUserDestinationOptions: Sendable {
    /// The selected user.
    public let user: ChatUser
    /// The controller of the direct message channel with the user, `nil` when it can't be opened.
    ///
    /// When the channel is already stored, this is its controller. Otherwise the channel is created when the
    /// controller is synchronized.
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
/// The SDK does not search the content of these sections. Search `query` and draw the rows here. Pass the sections to
/// `UnifiedSearchContentView`. The results list, which shows them, is on screen when `hasCustomSectionResults` is true
/// or a built-in section has rows.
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

/// Options for creating the unified search content: its states, its sections and the screens it opens.
public final class UnifiedSearchContentViewOptions {
    /// The view model of the search.
    public let viewModel: UnifiedSearchViewModel
    let navigation: UnifiedSearchNavigationHandlers

    init(viewModel: UnifiedSearchViewModel, navigation: UnifiedSearchNavigationHandlers = UnifiedSearchNavigationHandlers()) {
        self.viewModel = viewModel
        self.navigation = navigation
    }
}

/// Options for creating one section of the unified search, including its header, rows, error and placeholder rows.
public final class UnifiedSearchSectionOptions {
    /// The entity the section lists.
    public let entity: UnifiedSearchEntity
    /// The view model of the search.
    public let viewModel: UnifiedSearchViewModel
    /// The title of the section.
    public let title: String
    /// Opens the full list of the section. `nil` when there is no list to open, such as while loading.
    public let onSeeAll: (@MainActor () -> Void)?
    /// True when the section shows its header. **See all** sets this to false, since its title is in the navigation bar.
    public let showsHeader: Bool
    /// True when the section shows placeholder rows instead of results.
    public let showsLoadingRows: Bool
    /// The error of the section, when it failed and has no results to show.
    public let error: UnifiedSearchSectionError?
    /// The maximum number of rows to show. `nil` shows every loaded row.
    public let previewLimit: Int?

    let selection: Binding<UnifiedSearchSelection>
    let navigation: UnifiedSearchNavigationHandlers

    init(
        entity: UnifiedSearchEntity,
        viewModel: UnifiedSearchViewModel,
        title: String,
        onSeeAll: (@MainActor () -> Void)?,
        showsHeader: Bool,
        showsLoadingRows: Bool,
        error: UnifiedSearchSectionError?,
        previewLimit: Int?,
        selection: Binding<UnifiedSearchSelection>,
        navigation: UnifiedSearchNavigationHandlers
    ) {
        self.entity = entity
        self.viewModel = viewModel
        self.title = title
        self.onSeeAll = onSeeAll
        self.showsHeader = showsHeader
        self.showsLoadingRows = showsLoadingRows
        self.error = error
        self.previewLimit = previewLimit
        self.selection = selection
        self.navigation = navigation
    }
}

/// One row of a unified search section.
public struct UnifiedSearchRowContent {
    /// The entity the row belongs to.
    public let entity: UnifiedSearchEntity
    /// The user, when the row is a user.
    public let user: ChatUser?
    /// The handle shown below the name of a user, from `UnifiedSearchViewModel.handle(for:)`.
    public let userHandle: String?
    /// The channel, when the row is a channel.
    public let channel: ChatChannel?
    /// The name of a channel row.
    public let channelName: String?
    /// The message, with its channel when known, when the row is a message.
    public let messageResult: UnifiedSearchMessageResult?
    /// The searched text.
    public let query: String

    public init(
        entity: UnifiedSearchEntity,
        user: ChatUser?,
        userHandle: String?,
        channel: ChatChannel?,
        channelName: String?,
        messageResult: UnifiedSearchMessageResult?,
        query: String
    ) {
        self.entity = entity
        self.user = user
        self.userHandle = userHandle
        self.channel = channel
        self.channelName = channelName
        self.messageResult = messageResult
        self.query = query
    }
}

/// Options for the modifier applied to the unified search results and to **See all**.
///
/// The default modifier shows the view of a result that is opening. Use it to replace that view, or to add your own
/// views around the search, the way `makeThreadListContainerViewModifier` does for the thread list.
public final class UnifiedSearchContainerModifierOptions {
    /// The view model of the search.
    public let viewModel: UnifiedSearchViewModel
    /// The state of the result that is opening. `nil` when no result is opening.
    public let openingState: UnifiedSearchOpeningState?
    /// Loads the channel again, and opens the result once loaded. `nil` while it loads.
    public let onRetry: (@MainActor () -> Void)?
    /// Hides the opening view. The search hides it when the result opens, or when another result is selected.
    public let onDismiss: @MainActor () -> Void
    /// The distance of the opening view from the bottom of the search.
    public let bottomOffset: CGFloat

    public init(
        viewModel: UnifiedSearchViewModel,
        openingState: UnifiedSearchOpeningState?,
        onRetry: (@MainActor () -> Void)?,
        onDismiss: @escaping @MainActor () -> Void,
        bottomOffset: CGFloat
    ) {
        self.viewModel = viewModel
        self.openingState = openingState
        self.onRetry = onRetry
        self.onDismiss = onDismiss
        self.bottomOffset = bottomOffset
    }
}

/// Options for creating the screen opened when a result is selected in the unified search.
public final class UnifiedSearchDestinationOptions {
    /// The selected user. Set when a user result is selected.
    public let userDestination: UnifiedSearchUserDestinationOptions?
    /// The selected channel. Set when a channel result is selected.
    public let channelDestination: UnifiedSearchChannelDestinationOptions?
    /// The selected message. Set when a message result is selected.
    public let messageDestination: UnifiedSearchMessageDestinationOptions?

    public init(
        userDestination: UnifiedSearchUserDestinationOptions? = nil,
        channelDestination: UnifiedSearchChannelDestinationOptions? = nil,
        messageDestination: UnifiedSearchMessageDestinationOptions? = nil
    ) {
        self.userDestination = userDestination
        self.channelDestination = channelDestination
        self.messageDestination = messageDestination
    }
}
