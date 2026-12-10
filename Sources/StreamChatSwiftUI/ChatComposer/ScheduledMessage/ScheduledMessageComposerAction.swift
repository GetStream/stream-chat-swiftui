//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import UIKit

/// An action for scheduling the message in the composer, for example tomorrow morning or a custom time.
public final class ScheduledMessageComposerAction: Identifiable, Sendable {
    /// The id of the action, which is its title.
    public var id: String {
        title
    }

    /// The title of the action.
    public let title: String
    /// The icon before the title.
    public let icon: UIImage
    /// A Boolean value indicating whether the row has a chevron, for an action that opens another view.
    public let showsChevron: Bool
    /// Runs the action.
    public let action: @MainActor () -> Void

    /// Creates an action.
    public init(
        title: String,
        icon: UIImage,
        showsChevron: Bool = false,
        action: @escaping @MainActor () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.showsChevron = showsChevron
        self.action = action
    }
}
