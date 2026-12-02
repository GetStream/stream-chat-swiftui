//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// The content of the sheet with the actions of a scheduled message.
public struct ScheduledMessageListActionsView: View {
    @Injected(\.tokens) private var tokens

    private let actions: [ScheduledMessageListAction]

    /// Creates the content of the sheet with the actions that ``ScheduledMessagesConfig`` returns for the options.
    public init(options: ScheduledMessageListActionsViewOptions) {
        self.init(
            actions: InjectedValues[\.utils].scheduledMessagesConfig.supportedScheduledMessageListActions(
                SupportedScheduledMessageListActionsOptions(
                    scheduledMessage: options.scheduledMessage,
                    onCopyText: options.onCopyText,
                    onDelete: options.onDelete,
                    onReschedule: options.onReschedule,
                    onSendNow: options.onSendNow
                )
            )
        )
    }

    /// Creates the content of the sheet.
    /// - Parameter actions: The actions of the scheduled message.
    init(actions: [ScheduledMessageListAction]) {
        self.actions = actions
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(actions) { action in
                Button(action: action.action) {
                    ListItemView(icon: action.icon, title: action.title, destructive: action.isDestructive)
                }
                .buttonStyle(ListItemButtonStyle())
                .accessibilityIdentifier("ScheduledMessageListAction-\(action.id)")
            }
        }
        .padding(.top, tokens.spacingXl)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ScheduledMessageListActionsView")
    }
}

extension ScheduledMessageListActionsView {
    /// Makes the sheet as tall as the actions.
    func fittingSheetHeight() -> some View {
        let tokens = InjectedValues[\.tokens]
        return fittingSheetHeight(
            estimated: tokens.spacingXl + CGFloat(actions.count) * tokens.buttonHitTargetMinHeight
        )
    }
}
