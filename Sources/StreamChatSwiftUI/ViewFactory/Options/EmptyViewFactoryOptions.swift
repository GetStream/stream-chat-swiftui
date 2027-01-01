//
// Copyright © 2027 Stream.io Inc. All rights reserved.
//

import Foundation
import SwiftUI

// MARK: - Empty Options

/// Options for creating the empty channels view.
public final class EmptyChannelsViewOptions: Sendable {
    public init() {}
}

/// Options for creating the loading view.
public final class LoadingViewOptions: Sendable {
    public init() {}
}

/// Options for creating the channel list divider item.
public final class ChannelListDividerItemOptions: Sendable {
    public init() {}
}

/// Options for creating the channel list footer view.
public final class ChannelListFooterViewOptions: Sendable {
    public init() {}
}

/// Options for creating the channel list sticky footer view.
public final class ChannelListStickyFooterViewOptions: Sendable {
    public init() {}
}

/// Options for creating the channel list content modifier.
public final class ChannelListContentModifierOptions: Sendable {
    public init() {}
}

/// Options for creating the channel list modifier.
public final class ChannelListModifierOptions: Sendable {
    public init() {}
}

/// Options for creating the channel destination.
public final class ChannelDestinationOptions: Sendable {
    /// Whether the channel is shown in the detail column of a split view.
    public let isInSplitView: Bool

    public init(isInSplitView: Bool = false) {
        self.isInSplitView = isInSplitView
    }
}

/// Options for creating the message thread destination.
public final class MessageThreadDestinationOptions: Sendable {
    let opensSentInChannel: Bool

    public init() {
        opensSentInChannel = false
    }

    init(opensSentInChannel: Bool) {
        self.opensSentInChannel = opensSentInChannel
    }
}

/// Options for creating the message list modifier.
public final class MessageListModifierOptions: Sendable {
    public init() {}
}

/// Options for creating the message list container modifier.
public final class MessageListContainerModifierOptions: Sendable {
    public init() {}
}

/// Options for creating the channel loading view.
public final class ChannelLoadingViewOptions: Sendable {
    public init() {}
}

/// Options for creating the composer view modifier.
public final class ComposerViewModifierOptions: Sendable {
    public init() {}
}

/// Options for creating the thread destination.
public final class ThreadDestinationOptions: Sendable {
    public init() {}
}

/// Options for creating the empty threads view.
public final class EmptyThreadsViewOptions: Sendable {
    public init() {}
}

/// Options for creating the thread list loading view.
public final class ThreadListLoadingViewOptions: Sendable {
    public init() {}
}

/// Options for creating the thread list divider item.
public final class ThreadListDividerItemOptions: Sendable {
    public init() {}
}
