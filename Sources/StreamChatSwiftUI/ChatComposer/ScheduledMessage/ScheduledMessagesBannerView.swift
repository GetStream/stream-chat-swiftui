//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// A banner on the top edge of the composer with the scheduled messages of the channel or thread, which opens
/// the scheduled message list.
///
/// Part of the design system, where it is the `Chat / Mobile / Scheduled Messages Banner` component.
///
/// ```swift
/// ScheduledMessagesBannerView(viewModel: viewModel, onTap: { showList() })
/// ```
struct ScheduledMessagesBannerView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    let viewModel: ScheduledMessagesBannerViewModel
    let onTap: @MainActor () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: tokens.spacingSm) {
                Image(uiImage: viewModel.isFailed ? images.scheduledMessagesBannerFailed : images.scheduledMessagesBanner)
                    .customizable()
                    .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                    .foregroundColor(Color(viewModel.isFailed ? colors.accentError : colors.accentPrimary))
                    .accessibilityHidden(true)
                Text(viewModel.text)
                    .font(fonts.footnote)
                    .fontWeight(.semibold)
                    .foregroundColor(Color(colors.textPrimary))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(viewModel.buttonTitle)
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
