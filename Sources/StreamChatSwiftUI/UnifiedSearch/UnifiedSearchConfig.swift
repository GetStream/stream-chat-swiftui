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
    ///   - sections: The sections which are searched, in the order they are shown. Add `.users` to search people.
    ///   - previewItemsCount: The number of results each section shows before "See all".
    ///   - pageSize: The number of results requested when loading more results of a section.
    ///   - matchesChannelMemberNames: True, if channels are also matched by the names of their members.
    ///   - includesMessageChannelMembers: True, if the channel of a message result includes its members.
    ///   - opensThreadRepliesDirectly: True, if selecting a thread reply opens the thread directly instead of opening
    ///     the channel first.
    public init(
        sections: [UnifiedSearchEntity] = UnifiedSearchConfig.defaultSections,
        previewItemsCount: Int = 3,
        pageSize: Int = UnifiedSearchQuery.maximumLimit,
        matchesChannelMemberNames: Bool = false,
        includesMessageChannelMembers: Bool = false,
        opensThreadRepliesDirectly: Bool = true
    ) {
        self.sections = sections
        self.previewItemsCount = previewItemsCount
        self.pageSize = pageSize
        self.matchesChannelMemberNames = matchesChannelMemberNames
        self.includesMessageChannelMembers = includesMessageChannelMembers
        self.opensThreadRepliesDirectly = opensThreadRepliesDirectly
    }

    /// The sections which are searched, in the order they are shown. Channels, then Messages, by default.
    ///
    /// The supported sections are `.users` (People), `.channels` and `.messages`. People are only searched when
    /// `.users` is included, for example `[.users, .channels, .messages]`. A section can be left out, and other
    /// entities and repeated sections are ignored. The default sections are searched when none is supported.
    public var sections: [UnifiedSearchEntity]

    /// The sections searched by default: Channels, then Messages.
    public nonisolated static let defaultSections: [UnifiedSearchEntity] = [.channels, .messages]

    /// The sections the unified search can show.
    nonisolated static let supportedSections: Set<UnifiedSearchEntity> = [.users, .channels, .messages]

    /// The number of results each section shows before "See all". The default is 3.
    public var previewItemsCount: Int

    /// The number of results requested when loading more results of a section. The maximum is
    /// `UnifiedSearchQuery.maximumLimit`.
    public var pageSize: Int

    /// A boolean indicating whether channels are also matched by the names of their members.
    public var matchesChannelMemberNames: Bool

    /// A boolean indicating whether the channel of a message result includes its members.
    public var includesMessageChannelMembers: Bool

    /// A boolean indicating whether selecting a thread reply opens the thread directly instead of opening the channel
    /// first. The default is true.
    public var opensThreadRepliesDirectly: Bool
}
