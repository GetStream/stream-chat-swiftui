//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// The sheet for picking when to send a scheduled message.
struct ScheduledMessageComposerActionsView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    private let actions: [ScheduledMessageComposerAction]
    private let reachedLimit: Int?
    private let onDismiss: @MainActor () -> Void

    /// Creates the sheet.
    /// - Parameters:
    ///   - actions: The actions to pick from.
    ///   - reachedLimit: The limit of scheduled messages that was reached. The actions are disabled when it is set.
    ///   - onDismiss: Called when the close button is tapped.
    init(
        actions: [ScheduledMessageComposerAction],
        reachedLimit: Int?,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.actions = actions
        self.reachedLimit = reachedLimit
        self.onDismiss = onDismiss
    }

    var body: some View {
        NavigationContainerView {
            VStack(spacing: 0) {
                ForEach(actions) { action in
                    Button(action: action.action) {
                        ListItemView(
                            icon: action.icon,
                            title: action.title,
                            showsChevron: action.showsChevron
                        )
                    }
                    .buttonStyle(ListItemButtonStyle())
                    .accessibilityIdentifier("ScheduledMessageComposerAction-\(action.id)")
                }
                .disabled(reachedLimit != nil)
            }
            .fittingSheetHeight(estimated: CGFloat(actions.count) * tokens.buttonHitTargetMinHeight)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarThemed {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: onDismiss) {
                        Image(uiImage: images.close)
                            .renderingMode(.template)
                            .foregroundColor(Color(colors.buttonSecondaryText))
                    }
                    .accessibilityLabel(Text(L10n.Alert.Actions.cancel))
                    .accessibilityIdentifier("SheetHeaderCloseButton")
                }

                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(fonts.bodyBold)
                        .foregroundColor(Color(colors.navigationBarTitle))
                        .accessibilityAddTraits(.isHeader)
                }
            }
        }
        .accessibilityIdentifier("ScheduledMessageComposerActionsView")
    }

    private var title: String {
        if let reachedLimit {
            L10n.Composer.ScheduleMessage.limitReached(reachedLimit)
        } else {
            L10n.Composer.ScheduleMessage.title
        }
    }
}
