//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import UIKit

/// An action of a scheduled message, shown when the message is tapped in the list.
public final class ScheduledMessageListAction: Identifiable, Sendable {
    /// The id of the action. The default actions use the ids of ``ScheduledMessageListActionId``.
    public let id: String
    /// The title of the action.
    public let title: String
    /// The icon before the title.
    public let icon: UIImage
    /// A Boolean value indicating whether the action removes something, which shows it in the error color.
    public let isDestructive: Bool
    /// Runs the action.
    public let action: @MainActor () -> Void

    /// Creates an action.
    /// - Parameters:
    ///   - id: The id of the action.
    ///   - title: The title of the action.
    ///   - icon: The icon before the title.
    ///   - destructive: Whether the action removes something, which shows it in the error color.
    ///   - action: Runs the action.
    public init(
        id: String,
        title: String,
        icon: UIImage,
        destructive: Bool = false,
        action: @escaping @MainActor () -> Void
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        isDestructive = destructive
        self.action = action
    }
}

/// The ids of the default actions of a scheduled message.
public enum ScheduledMessageListActionId {
    /// The id of the action that copies the text of the scheduled message.
    public static let copyText = "copy_text_scheduled_message_action"
    /// The id of the action that deletes the scheduled message.
    public static let delete = "delete_scheduled_message_action"
    /// The id of the action that edits the scheduled message.
    public static let edit = "edit_scheduled_message_action"
    /// The id of the action that reschedules the scheduled message.
    public static let reschedule = "reschedule_scheduled_message_action"
    /// The id of the action that sends the scheduled message right away.
    public static let sendNow = "send_now_scheduled_message_action"
}
