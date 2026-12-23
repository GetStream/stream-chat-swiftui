//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat

/// Tells the channel list that the user marked the open channel as unread, when both are visible in split view.
@MainActor final class OpenChannelUnreadState: ObservableObject {
    /// Set by the channel list.
    var isSplitViewActive = false

    /// The open channel, from when the user marks it as unread until it is read or a channel is opened.
    @Published var markedUnreadCid: ChannelId?
}
