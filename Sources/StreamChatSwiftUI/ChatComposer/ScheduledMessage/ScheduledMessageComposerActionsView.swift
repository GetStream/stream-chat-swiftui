//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// The content of the sheet for picking when to send a scheduled message.
///
/// It sets a title and a toolbar item, so it is shown inside a navigation container.
public struct ScheduledMessageComposerActionsView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    private let actions: [ScheduledMessageComposerAction]
    private let reachedLimit: Int?
    private let onDismiss: @MainActor () -> Void

    /// Creates the content of the sheet with the actions that ``ScheduledMessagesConfig`` returns for the options.
    public init(options: ScheduledMessageComposerActionsViewOptions) {
        self.init(
            actions: InjectedValues[\.utils].scheduledMessagesConfig.supportedScheduledMessageComposerActions(
                SupportedScheduledMessageComposerActionsOptions(
                    channel: options.channel,
                    onSchedule: options.onSchedule,
                    onCustomTime: options.onCustomTime
                )
            ),
            reachedLimit: options.reachedLimit,
            onDismiss: options.onDismiss
        )
    }

    /// Creates the content of the sheet.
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

    public var body: some View {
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
        .accessibilityElement(children: .contain)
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

extension ScheduledMessageComposerActionsView {
    /// Makes the sheet as tall as the actions.
    func fittingSheetHeight() -> some View {
        fittingSheetHeight(estimated: CGFloat(actions.count) * InjectedValues[\.tokens].buttonHitTargetMinHeight)
    }
}
