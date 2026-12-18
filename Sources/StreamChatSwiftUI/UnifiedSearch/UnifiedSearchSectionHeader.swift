//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// The header of a section in the unified search, with the title of the section and a button opening its full list.
///
/// Part of the design system, where it is the `Core / Mobile / List Section Header` component.
public struct UnifiedSearchSectionHeader: View {
    @Environment(\.sizeCategory) private var sizeCategory
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    @ScaledMetric(relativeTo: .subheadline) private var minHeight: CGFloat = 36

    private let entity: UnifiedSearchEntity
    private let title: String
    private let onShowAllResults: (@MainActor () -> Void)?

    /// Creates the header of a section.
    ///
    /// - Parameters:
    ///   - entity: The entity the header belongs to.
    ///   - title: The title of the section.
    ///   - onShowAllResults: Opens the full list of the section. The button is hidden when `nil`.
    public init(entity: UnifiedSearchEntity, title: String, onShowAllResults: (@MainActor () -> Void)?) {
        self.entity = entity
        self.title = title
        self.onShowAllResults = onShowAllResults
    }

    public var body: some View {
        Group {
            if stacksSeeAll {
                VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                    titleText
                    seeAllButton
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: tokens.spacingXs) {
                    titleText
                    Spacer(minLength: 0)
                    seeAllButton
                }
            }
        }
        .padding(.horizontal, tokens.spacingMd)
        .padding(.vertical, tokens.spacingXs)
        .frame(maxWidth: .infinity, minHeight: minHeight)
        .background(Color(colors.backgroundCoreSurfaceSubtle))
    }

    // At accessibility sizes the title and See all may not fit on one line, so See all moves below the title.
    private var stacksSeeAll: Bool {
        onShowAllResults != nil && sizeCategory.isAccessibilityCategory
    }

    private var titleText: some View {
        Text(title)
            .font(fonts.subheadlineBold)
            .foregroundColor(Color(colors.chatTextSystem))
            .lineLimit(1)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("UnifiedSearchSectionHeader-\(entity.rawValue)")
    }

    @ViewBuilder private var seeAllButton: some View {
        if let onShowAllResults {
            Button(action: onShowAllResults) {
                Text(L10n.UnifiedSearch.Section.seeAll)
                    .font(fonts.subheadlineBold)
                    .foregroundColor(Color(colors.textLink))
                    .lineLimit(1)
                    .padding(.leading, stacksSeeAll ? 0 : tokens.spacingMd)
                    .frame(
                        minWidth: tokens.buttonHitTargetMinWidth,
                        minHeight: minHeight,
                        alignment: stacksSeeAll ? .leading : .trailing
                    )
                    .contentShape(Rectangle())
            }
            .padding(.vertical, -tokens.spacingXs)
            .accessibilityLabel(Text(L10n.UnifiedSearch.Section.SeeAll.accessibilityLabel(title)))
            .accessibilityIdentifier("UnifiedSearchSeeAllButton-\(entity.rawValue)")
        }
    }
}
