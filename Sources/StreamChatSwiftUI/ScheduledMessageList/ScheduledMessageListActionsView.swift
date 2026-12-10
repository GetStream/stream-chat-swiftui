//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

struct ScheduledMessageListActionsView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    private let factory: Factory
    private let actions: [ScheduledMessageListAction]

    init(factory: Factory, actions: [ScheduledMessageListAction]) {
        self.factory = factory
        self.actions = actions
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(actions) { action in
                Button(action: action.action) {
                    HStack(spacing: tokens.spacingSm) {
                        Image(uiImage: action.icon)
                            .customizable()
                            .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                            .foregroundColor(Color(action.isDestructive ? colors.accentError : colors.textSecondary))
                            .accessibilityHidden(true)
                        Text(action.title)
                            .font(fonts.body)
                            .foregroundColor(Color(action.isDestructive ? colors.accentError : colors.textPrimary))
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, tokens.spacingMd)
                    .padding(.vertical, tokens.spacingXs)
                    .frame(minHeight: tokens.buttonHitTargetMinHeight)
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("ScheduledMessageListAction-\(action.id)")
            }
        }
        .padding(.top, tokens.spacingXl)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ScheduledMessageListActionsView")
        .modifier(factory.styles.makeScheduledMessageListActionsContainerModifier(options: .init()))
    }
}
