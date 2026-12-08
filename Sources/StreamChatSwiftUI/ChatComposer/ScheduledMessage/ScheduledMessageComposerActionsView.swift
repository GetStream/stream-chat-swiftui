//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

struct ScheduledMessageComposerActionsView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    private let factory: Factory
    private let actions: [ScheduledMessageComposerAction]
    private let usage: ScheduledMessagesUsage?
    private let onDismiss: @MainActor () -> Void

    init(
        factory: Factory,
        actions: [ScheduledMessageComposerAction],
        usage: ScheduledMessagesUsage?,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.factory = factory
        self.actions = actions
        self.usage = usage
        self.onDismiss = onDismiss
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(actions) { action in
                Button(action: action.action) {
                    HStack(spacing: tokens.spacingSm) {
                        Image(uiImage: action.icon)
                            .customizable()
                            .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                            .foregroundColor(Color(isEnabled ? colors.textSecondary : colors.textDisabled))
                            .accessibilityHidden(true)
                        Text(action.title)
                            .font(fonts.body)
                            .foregroundColor(Color(isEnabled ? colors.textPrimary : colors.textDisabled))
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if action.showsChevron {
                            Image(uiImage: images.chevronRight)
                                .renderingMode(.template)
                                .flipsForRightToLeftLayoutDirection(true)
                                .foregroundColor(Color(isEnabled ? colors.textSecondary : colors.textDisabled))
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.horizontal, tokens.spacingMd)
                    .padding(.vertical, tokens.spacingXs)
                    .frame(minHeight: tokens.buttonHitTargetMinHeight)
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("ScheduledMessageComposerAction-\(action.id)")
            }
            .disabled(!isEnabled)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarThemed {
            ScheduledMessageToolbarContent(title: title, onDismiss: onDismiss)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ScheduledMessageComposerActionsView")
        .modifier(factory.styles.makeScheduledMessageComposerContainerModifier(options: .init()))
    }

    private var title: String {
        reachedChannelLimit.map(L10n.Composer.ScheduleMessage.limitReached) ?? L10n.Composer.ScheduleMessage.title
    }
    
    private var isEnabled: Bool {
        reachedChannelLimit == nil
    }

    private var reachedChannelLimit: Int? {
        guard let usage, let limit = usage.channelLimit else { return nil }
        return usage.channelCount < limit ? nil : limit
    }
}

// The close button and the title in the navigation bar of the views for scheduling a message.
struct ScheduledMessageToolbarContent: ToolbarContent {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images

    let title: String
    let onDismiss: @MainActor () -> Void

    var body: some ToolbarContent {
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
