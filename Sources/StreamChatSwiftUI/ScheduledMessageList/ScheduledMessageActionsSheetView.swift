//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// The sheet with the actions of a scheduled message.
public struct ScheduledMessageActionsSheetView: View {
    @Injected(\.tokens) private var tokens

    private let actions: [ScheduledMessageListAction]

    /// Creates the sheet.
    /// - Parameter actions: The actions of the scheduled message.
    public init(actions: [ScheduledMessageListAction]) {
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
        .fittingSheetHeight(estimated: tokens.spacingXl + CGFloat(actions.count) * tokens.buttonHitTargetMinHeight)
        .accessibilityIdentifier("ScheduledMessageActionsSheetView")
    }
}
