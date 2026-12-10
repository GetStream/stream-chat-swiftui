//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import StreamChat

/// A configuration for the unified search.
@MainActor public final class UnifiedSearchConfig {
    /// Creates a configuration for the unified search.
    ///
    /// - Parameters:
    ///   - isUserSearchEnabled: True, if users are searched and listed in the "People" section.
    ///   - previewItemsCount: The number of results each section shows before its full list is opened.
    ///   - pageSize: The number of results requested when loading more results of a section.
    ///   - matchesChannelMemberNames: True, if channels are also matched by the names of their members.
    ///   - includesMessageChannelMembers: True, if the channel of a message result includes its members.
    public init(
        isUserSearchEnabled: Bool = false,
        previewItemsCount: Int = 3,
        pageSize: Int = UnifiedSearchQuery.maximumLimit,
        matchesChannelMemberNames: Bool = false,
        includesMessageChannelMembers: Bool = false
    ) {
        self.isUserSearchEnabled = isUserSearchEnabled
        self.previewItemsCount = previewItemsCount
        self.pageSize = pageSize
        self.matchesChannelMemberNames = matchesChannelMemberNames
        self.includesMessageChannelMembers = includesMessageChannelMembers
    }

    /// A boolean indicating whether users are searched and listed in the "People" section.
    ///
    /// Users are not requested when disabled, which is the default.
    public var isUserSearchEnabled: Bool

    /// The number of results each section shows before its full list is opened with "See all".
    public var previewItemsCount: Int

    /// The number of results requested when loading more results of a section. The maximum is
    /// `UnifiedSearchQuery.maximumLimit`.
    public var pageSize: Int

    /// A boolean indicating whether channels are also matched by the names of their members.
    public var matchesChannelMemberNames: Bool

    /// A boolean indicating whether the channel of a message result includes its members.
    public var includesMessageChannelMembers: Bool
}

enum UnifiedSearchMetrics {
    static let emptyStateDescriptionWidth: CGFloat = 200
    static let maximumMessagePreviewLength = 300
}
