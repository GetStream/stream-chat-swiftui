//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// The scheduled messages which the banner above the composer shows.
struct ScheduledMessagesBannerState: Equatable {
    // Of the channel, or of the thread when the composer is in a thread.
    let scheduledMessages: [ScheduledMessage]
    // The limit is for the whole channel, also in a thread.
    let channelCount: Int
    let channelLimit: Int?
    // The edited scheduled message quotes a message which was deleted, and the link removes the quote.
    let quoteDeleted: Bool

    var failedCount: Int {
        scheduledMessages.filter { $0.status == .failed }.count
    }

    // Failed messages come first, and the limit counts pending messages only.
    var showsLimit: Bool {
        failedCount == 0 && channelLimit.map { channelCount > 0 && channelCount >= $0 } == true
    }

    @MainActor var text: String {
        if quoteDeleted {
            return L10n.Composer.ScheduledMessagesBanner.quoteDeleted
        }
        if failedCount > 0 {
            return L10n.Composer.ScheduledMessagesBanner.failed(failedCount)
        }
        if let channelLimit, showsLimit {
            return L10n.Composer.ScheduledMessagesBanner.limit(channelCount, channelLimit)
        }
        if scheduledMessages.count == 1, let scheduledMessage = scheduledMessages.first {
            let formatter = InjectedValues[\.utils].scheduledMessagesConfig.dateFormatter
            return L10n.Composer.ScheduledMessagesBanner.scheduledFor(formatter.format(scheduledMessage.scheduledAt))
        }
        return L10n.Composer.ScheduledMessagesBanner.count(scheduledMessages.count)
    }

    var linkText: String {
        if quoteDeleted {
            return L10n.Composer.ScheduledMessagesBanner.removeQuote
        }
        return failedCount == 1 || (!showsLimit && scheduledMessages.count == 1)
            ? L10n.Composer.ScheduledMessagesBanner.view
            : L10n.Composer.ScheduledMessagesBanner.viewAll
    }

    var isFailed: Bool {
        failedCount > 0 || quoteDeleted
    }
}

/// A banner on the top edge of the composer with the scheduled messages of the channel or thread, which opens
/// the scheduled message list. While a scheduled message is edited, it shows that its quoted message was deleted.
///
/// Part of the design system, where it is the `Chat / Mobile / Scheduled Messages Banner` component.
///
/// ```swift
/// ScheduledMessagesBannerView(state: state, action: { showList() })
/// ```
struct ScheduledMessagesBannerView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    /// What the banner shows.
    let state: ScheduledMessagesBannerState
    /// Opens the scheduled message list, or removes the quote when `state.quoteDeleted` is set.
    let action: @MainActor () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: tokens.spacingSm) {
                Image(uiImage: state.isFailed ? images.scheduledMessagesBannerFailed : images.scheduledMessagesBanner)
                    .customizable()
                    .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                    .foregroundColor(Color(state.isFailed ? colors.accentError : colors.accentPrimary))
                    .accessibilityHidden(true)
                Text(state.text)
                    .font(fonts.footnote)
                    .fontWeight(.semibold)
                    .foregroundColor(Color(colors.textPrimary))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(state.linkText)
                    .font(fonts.footnote)
                    .foregroundColor(Color(colors.textLink))
            }
            .padding(.horizontal, tokens.spacingMd)
            .padding(.vertical, tokens.spacingSm)
            .background(Color(colors.backgroundCoreElevation2))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color(colors.borderCoreDefault), lineWidth: 1))
            .shadow(
                color: Color(tokens.lightElevation3.color),
                radius: tokens.lightElevation3.blur / 2,
                x: tokens.lightElevation3.x,
                y: tokens.lightElevation3.y
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("ScheduledMessagesBannerView")
    }
}
