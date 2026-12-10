//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

// The `Core / Mobile / Notification` component of the design system.
struct InlineNotificationView: View {
    enum Style {
        case warning
        case error
    }

    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    @ScaledMetric(relativeTo: .footnote) private var iconSize: CGFloat = 20
    @ScaledMetric(relativeTo: .footnote) private var minHeight: CGFloat = 46

    let style: Style
    let title: String
    var description: String?

    var body: some View {
        HStack(spacing: tokens.spacingXs) {
            Image(uiImage: icon)
                .customizable()
                .frame(width: iconSize, height: iconSize)
                .foregroundColor(Color(iconColor))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: tokens.spacingXxxs) {
                Text(title)
                    .font(fonts.footnoteBold)
                    .foregroundColor(Color(colors.textPrimary))
                if let description {
                    Text(description)
                        .font(fonts.footnote)
                        .foregroundColor(Color(colors.textSecondary))
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, tokens.spacingSm)
            .padding(.trailing, tokens.spacingXs)
            Spacer(minLength: 0)
        }
        .padding(.leading, tokens.spacingSm)
        .padding(.trailing, tokens.spacingXxs)
        .frame(minHeight: minHeight)
        .background(Color(backgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: tokens.radiusMd, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var icon: UIImage {
        switch style {
        case .warning: return images.notificationWarning
        case .error: return images.notificationError
        }
    }

    private var iconColor: UIColor {
        switch style {
        case .warning: return colors.accentWarning
        case .error: return colors.accentError
        }
    }

    private var backgroundColor: UIColor {
        switch style {
        case .warning: return colors.backgroundUtilityWarningSubtle
        case .error: return colors.backgroundUtilityErrorSubtle
        }
    }
}
