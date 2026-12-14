//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

struct UnifiedSearchLoadingView<Factory: ViewFactory>: View {
    let factory: Factory
    let sections: [UnifiedSearchEntity]
    let titles: [UnifiedSearchEntity: String]
    let itemsCount: Int

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(sections, id: \.self) { section in
                    factory.makeUnifiedSearchSectionHeader(
                        options: UnifiedSearchSectionHeaderOptions(
                            section: section,
                            title: titles[section] ?? "",
                            onSeeAll: nil
                        )
                    )
                    UnifiedSearchSkeletonRows(factory: factory, section: section, count: itemsCount)
                }
            }
        }
        .disabled(true)
        .accessibilityIdentifier("UnifiedSearchLoadingView")
    }
}

struct UnifiedSearchSkeletonRows<Factory: ViewFactory>: View {
    let factory: Factory
    let section: UnifiedSearchEntity
    let count: Int

    var body: some View {
        ForEach(0..<max(count, 0), id: \.self) { _ in
            factory.makeUnifiedSearchLoadingItem(options: UnifiedSearchLoadingItemOptions(section: section))
                .accessibilityHidden(true)
        }
    }
}

struct UnifiedSearchSkeletonRow: View {
    let section: UnifiedSearchEntity

    var body: some View {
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
