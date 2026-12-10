//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SwiftUI

/// The `Core / Mobile / Notification` component of the design system: an inline note with an icon, a title and an optional subtitle.
struct InlineNotificationView: View {
    enum Style {
        case info
        case warning
        case error
    }

    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    let style: Style
    let title: String
    var subtitle: String?
    /// Replaces the default icon of the style.
    var icon: UIImage?

    var body: some View {
        HStack(spacing: tokens.spacingXs) {
            Image(uiImage: icon ?? defaultIcon)
                .customizable()
                .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                .foregroundColor(Color(iconColor))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: tokens.spacingXxxs) {
                Text(title)
                    .font(fonts.footnoteBold)
                    .foregroundColor(Color(colors.textPrimary))
                if let subtitle {
                    Text(subtitle)
                        .font(fonts.footnote)
                        .foregroundColor(Color(colors.textSecondary))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, tokens.spacingSm)
        .padding(.leading, tokens.spacingSm)
        .padding(.trailing, tokens.spacingLg)
        .frame(minHeight: 46)
        .background(RoundedRectangle(cornerRadius: tokens.radiusMd).fill(Color(backgroundColor)))
        .accessibilityElement(children: .combine)
    }

    private var defaultIcon: UIImage {
        switch style {
        case .info: return images.notificationInfo
        case .warning: return images.notificationWarning
        case .error: return images.notificationError
        }
    }

    private var iconColor: UIColor {
        switch style {
        case .info: return colors.accentPrimary
        case .warning: return colors.accentWarning
        case .error: return colors.accentError
        }
    }

    private var backgroundColor: UIColor {
        switch style {
        case .info: return colors.accentPrimarySubtle
        case .warning: return colors.backgroundUtilityWarningSubtle
        case .error: return colors.backgroundUtilityErrorSubtle
        }
    }
}
