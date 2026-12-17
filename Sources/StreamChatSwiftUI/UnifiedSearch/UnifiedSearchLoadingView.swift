//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// The view shown by the unified search before anything is typed.
public struct UnifiedSearchEmptyQueryView: View {
    static let descriptionMaxWidth: CGFloat = 200

    public init() {}

    public var body: some View {
        EmptyContentView(
            image: InjectedValues[\.images].noContent,
            description: L10n.UnifiedSearch.Empty.message,
            descriptionMaxWidth: Self.descriptionMaxWidth
        )
        .accessibilityIdentifier("UnifiedSearchEmptyQueryView")
    }
}

/// The view shown when the unified search has no results.
public struct UnifiedSearchNoResultsView: View {
    private let query: String

    public init(query: String) {
        self.query = query
    }

    public var body: some View {
        EmptyContentView(
            image: InjectedValues[\.images].noContent,
            title: L10n.UnifiedSearch.NoResults.title(query),
            description: L10n.UnifiedSearch.NoResults.message,
            descriptionMaxWidth: UnifiedSearchEmptyQueryView.descriptionMaxWidth
        )
        .accessibilityIdentifier("UnifiedSearchNoResultsView")
    }
}

/// The view shown when the whole unified search request failed.
public struct UnifiedSearchErrorView: View {
    private let onRetry: @MainActor () -> Void

    public init(onRetry: @escaping @MainActor () -> Void) {
        self.onRetry = onRetry
    }

    public var body: some View {
        EmptyContentView(
            image: InjectedValues[\.images].noContent,
            title: L10n.UnifiedSearch.Error.title,
            description: L10n.UnifiedSearch.Error.message,
            action: .init(title: L10n.UnifiedSearch.Error.retry, action: onRetry),
            descriptionMaxWidth: UnifiedSearchEmptyQueryView.descriptionMaxWidth
        )
        .accessibilityIdentifier("UnifiedSearchErrorView")
    }
}

/// The view shown while the unified search loads the results.
public struct UnifiedSearchLoadingView: View {
    private let sections: [UnifiedSearchEntity]
    private let titles: [UnifiedSearchEntity: String]
    private let itemsCount: Int

    public init(sections: [UnifiedSearchEntity], titles: [UnifiedSearchEntity: String], itemsCount: Int) {
        self.sections = sections
        self.titles = titles
        self.itemsCount = itemsCount
    }

    public var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(sections, id: \.self) { section in
                    UnifiedSearchSectionHeader(entity: section, title: titles[section] ?? "", onShowAllResults: nil)
                    UnifiedSearchSkeletonRows(section: section, count: itemsCount)
                }
            }
        }
        .disabled(true)
        .accessibilityIdentifier("UnifiedSearchLoadingView")
    }
}

struct UnifiedSearchSkeletonRows: View {
    let section: UnifiedSearchEntity
    let count: Int

    var body: some View {
        ForEach(0..<max(count, 0), id: \.self) { _ in
            UnifiedSearchSkeletonRow(section: section)
                .accessibilityHidden(true)
        }
    }
}

/// One placeholder row of a section of the unified search.
public struct UnifiedSearchSkeletonRow: View {
    private let section: UnifiedSearchEntity

    public init(section: UnifiedSearchEntity) {
        self.section = section
    }

    public var body: some View {
        Group {
            if section == .users {
                UnifiedSearchUserSkeletonRow()
            } else {
                UnifiedSearchChannelSkeletonRow()
                    .overlay(UnifiedSearchDivider(), alignment: .bottom)
            }
        }
        .shimmering(duration: 0.8, delay: 0.1)
    }
}

struct UnifiedSearchDivider: View {
    @Injected(\.colors) private var colors

    var body: some View {
        Color(colors.borderCoreSubtle)
            .frame(height: 1)
    }
}

private struct UnifiedSearchUserSkeletonRow: View {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens
    @ScaledMetric(relativeTo: .body) private var titleBarHeight: CGFloat = 16
    @ScaledMetric(relativeTo: .footnote) private var subtitleBarHeight: CGFloat = 12

    var body: some View {
        HStack(spacing: tokens.spacingSm) {
            Circle()
                .fill(Color(colors.backgroundCoreSurfaceDefault))
                .frame(width: AvatarSize.medium, height: AvatarSize.medium)
            VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                UnifiedSearchSkeletonBar(maxWidth: 200, height: titleBarHeight)
                UnifiedSearchSkeletonBar(maxWidth: 80, height: subtitleBarHeight)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, tokens.spacingMd)
        .padding(.vertical, tokens.spacingXs)
        .frame(minHeight: tokens.buttonHitTargetMinHeight)
    }
}

private struct UnifiedSearchChannelSkeletonRow: View {
    @Injected(\.colors) private var colors
    @Injected(\.tokens) private var tokens
    @ScaledMetric(relativeTo: .headline) private var barHeight: CGFloat = 16

    var body: some View {
        HStack(spacing: tokens.spacingMd) {
            Circle()
                .fill(Color(colors.backgroundCoreSurfaceDefault))
                .frame(width: AvatarSize.extraLarge, height: AvatarSize.extraLarge)
            VStack(alignment: .leading, spacing: tokens.spacingXs) {
                HStack(spacing: tokens.spacingMd) {
                    UnifiedSearchSkeletonBar(maxWidth: .infinity, height: barHeight)
                    UnifiedSearchSkeletonBar(maxWidth: 48, height: barHeight)
                }
                UnifiedSearchSkeletonBar(maxWidth: 200, height: barHeight)
            }
        }
        .padding(.all, tokens.spacingMd)
    }
}

private struct UnifiedSearchSkeletonBar: View {
    @Injected(\.colors) private var colors

    let maxWidth: CGFloat
    let height: CGFloat

    var body: some View {
        Capsule()
            .fill(Color(colors.backgroundCoreSurfaceDefault))
            .frame(maxWidth: maxWidth)
            .frame(height: height)
    }
}
