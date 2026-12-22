//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import SwiftUI

/// A configuration for channel lists.
@MainActor public final class ChannelListConfig {
    public init(
        channelItemMutedStyle: ChannelItemMutedLayoutStyle = .bottomRightCorner,
        navigationBarDisplayMode: NavigationBarItem.TitleDisplayMode = .inline,
        showChannelListDividerOnLastItem: Bool = true,
        supportedMoreChannelActions: @escaping @MainActor (SupportedMoreChannelActionsOptions) -> [ChannelAction] = ChannelAction.defaultActions(for:),
        isSoftUnreadEnabled: Bool = false
    ) {
        self.channelItemMutedStyle = channelItemMutedStyle
        self.navigationBarDisplayMode = navigationBarDisplayMode
        self.showChannelListDividerOnLastItem = showChannelListDividerOnLastItem
        self.supportedMoreChannelActions = supportedMoreChannelActions
        self.isSoftUnreadEnabled = isSoftUnreadEnabled
    }
    
    /// A style for displaying the title of a navigation bar.
    public var navigationBarDisplayMode: NavigationBarItem.TitleDisplayMode

    /// A boolean indicating whether the channel list should show a divider
    /// on the last item.
    ///
    /// By default, all items in the channel list have a divider, including the last item.
    public var showChannelListDividerOnLastItem: Bool

    /// The style for the channel item when it is muted.
    public var channelItemMutedStyle: ChannelItemMutedLayoutStyle = .bottomRightCorner
    
    /// Returns the supported channel actions.
    /// - Parameter options: the options for getting supported channel actions.
    /// - Returns: list of `ChannelAction` items.
    public var supportedMoreChannelActions: @MainActor (SupportedMoreChannelActionsOptions) -> [ChannelAction]

    /// A boolean indicating whether whole-channel soft unread actions
    /// ("Mark as unread" / "Mark as read") are shown in the default channel actions sheet.
    public var isSoftUnreadEnabled: Bool
}
