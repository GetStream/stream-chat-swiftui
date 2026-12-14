//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// The row of a user in the unified search.
public struct UnifiedSearchUserItem<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens
    @Injected(\.utils) private var utils

    private let factory: Factory
    private let user: ChatUser

    /// Creates the row of a user.
    ///
    /// - Parameters:
    ///   - factory: The view factory used for creating the avatar.
    ///   - user: The user to display.
    public init(factory: Factory = DefaultViewFactory.shared, user: ChatUser) {
        self.factory = factory
        self.user = user
    }

    public var body: some View {
        HStack(spacing: tokens.spacingSm) {
            factory.makeUserAvatarView(
                options: UserAvatarViewOptions(user: user, size: AvatarSize.medium, showsIndicator: false)
            )
            VStack(alignment: .leading, spacing: 0) {
                Text(name)
                    .font(fonts.body)
                    .foregroundColor(Color(colors.textPrimary))
                Text(handle)
                    .font(fonts.footnote)
                    .foregroundColor(Color(colors.textTertiary))
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, tokens.spacingMd)
        .padding(.vertical, tokens.spacingXs)
        .frame(minHeight: tokens.buttonHitTargetMinHeight)
        .accessibilityElement(children: .combine)
    }

    private var name: String {
        utils.chatUserNamer.name(forUser: user) ?? user.id
    }

    private var handle: String {
        let username = user.extraData["username"]?.stringValue?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let rawHandle = (username?.isEmpty == false ? username : nil) ?? user.id
        return rawHandle.hasPrefix("@") ? rawHandle : "@\(rawHandle)"
    }
}

/// The row of a channel in the unified search.
public struct UnifiedSearchChannelItem<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    private let factory: Factory
    private let channel: ChatChannel
    private let channelName: String

    /// Creates the row of a channel.
    ///
    /// - Parameters:
    ///   - factory: The view factory used for creating the avatar.
    ///   - channel: The channel to display.
    ///   - channelName: The name of the channel.
    public init(factory: Factory = DefaultViewFactory.shared, channel: ChatChannel, channelName: String) {
        self.factory = factory
        self.channel = channel
        self.channelName = channelName
    }

    public var body: some View {
        HStack(spacing: tokens.spacingMd) {
            factory.makeChannelAvatarView(
                options: ChannelAvatarViewOptions(
                    channel: channel,
                    size: AvatarSize.extraLarge
                )
            )
            VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                Text(channelName)
                    .font(fonts.headline)
                    .foregroundColor(Color(colors.textPrimary))
                Text(subtitle)
                    .font(fonts.subheadline)
                    .foregroundColor(Color(colors.textSecondary))
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.all, tokens.spacingMd)
        .overlay(UnifiedSearchDivider(), alignment: .bottom)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        channel.isOneToOneChat ? L10n.UnifiedSearch.Channel.directMessage : L10n.UnifiedSearch.Channel.members(channel.memberCount)
    }
}

/// The row of a message in the unified search.
public struct UnifiedSearchMessageItem<Factory: ViewFactory>: View {
    @Environment(\.sizeCategory) private var sizeCategory
    @Injected(\.chatClient) private var chatClient
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens
    @Injected(\.utils) private var utils

    private let factory: Factory
    private let messageResult: UnifiedSearchMessageResult
    private let query: String

    /// Creates the row of a message.
    ///
    /// - Parameters:
    ///   - factory: The view factory used for creating the avatar.
    ///   - messageResult: The message to display.
    ///   - query: The searched text, which is emphasized in the text of the message.
    public init(
        factory: Factory = DefaultViewFactory.shared,
        messageResult: UnifiedSearchMessageResult,
        query: String
    ) {
        self.factory = factory
        self.messageResult = messageResult
        self.query = query
    }

    public var body: some View {
        HStack(spacing: tokens.spacingMd) {
            avatar
            VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                if sizeCategory.isAccessibilityCategory {
                    nameText
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(spacing: tokens.spacingMd) {
                        (usesLargeTextLayout ? nameText : titleText)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        timestampText
                            .layoutPriority(1)
                    }
                }
                if usesLargeTextLayout, let channelName {
                    channelText(channelName)
                        .lineLimit(1)
                }
                highlightedText
                    .font(fonts.subheadline)
                    .foregroundColor(Color(colors.textSecondary))
                    .lineLimit(usesLargeTextLayout ? 2 : 1)
                    .fixedSize(horizontal: false, vertical: usesLargeTextLayout)
                if sizeCategory.isAccessibilityCategory {
                    timestampText
                }
            }
        }
        .padding(.all, tokens.spacingMd)
        .overlay(UnifiedSearchDivider(), alignment: .bottom)
        .accessibilityElement(children: .combine)
    }

    private var message: ChatMessage {
        messageResult.message
    }

    // A system message has no sender to show, so like in the channel list, its row shows its channel instead.
    private var systemMessageChannel: ChatChannel? {
        guard message.type == .system else { return nil }
        return messageResult.channel
    }

    @ViewBuilder private var avatar: some View {
        if let systemMessageChannel {
            factory.makeChannelAvatarView(
                options: ChannelAvatarViewOptions(
                    channel: systemMessageChannel,
                    size: AvatarSize.extraLarge,
                    showsIndicator: false
                )
            )
        } else {
            factory.makeUserAvatarView(
                options: UserAvatarViewOptions(
                    user: message.author,
                    size: AvatarSize.extraLarge,
                    showsIndicator: false
                )
            )
        }
    }

    private var name: String {
        if let systemMessageChannel, let channelName = formattedName(of: systemMessageChannel) {
            return channelName
        }
        return utils.chatUserNamer.name(forUser: message.author) ?? message.author.id
    }

    // At large text sizes the channel moves below the sender and the message wraps, so less is truncated.
    // At accessibility sizes the date also moves to the last line, so the sender keeps the full width.
    private var usesLargeTextLayout: Bool {
        sizeCategory >= .extraExtraExtraLarge
    }

    private var timestampText: some View {
        Text(utils.messageTimestampFormatter.format(message.createdAt))
            .font(fonts.subheadline)
            .foregroundColor(Color(colors.textTertiary))
            .lineLimit(1)
    }

    private var nameText: Text {
        Text(name)
            .font(fonts.headline)
            .foregroundColor(Color(colors.textPrimary))
    }

    private var titleText: Text {
        guard let channelName else { return nameText }
        return nameText + channelText(" · \(channelName)")
    }

    private func channelText(_ text: String) -> Text {
        Text(text)
            .font(fonts.body)
            .foregroundColor(Color(colors.textSecondary))
    }

    // A message from a one to one chat shows only its sender.
    private var channelName: String? {
        guard systemMessageChannel == nil, let channel = messageResult.channel, !channel.isOneToOneChat else { return nil }
        return formattedName(of: channel)
    }

    private func formattedName(of channel: ChatChannel) -> String? {
        let name = utils.channelNameFormatter.format(channel: channel, forCurrentUserId: chatClient.currentUserId)
        guard let name, !name.isEmpty else { return nil }
        return name
    }

    private var highlightedText: Text {
        // The row renders a single line, so cap long messages before highlighting to avoid large `Text` trees.
        let previewText = String(message.text.prefix(UnifiedSearchMetrics.maximumMessagePreviewLength))
        return UnifiedSearchTextHighlighter.highlightedText(of: previewText, matching: query)
    }
}

extension ChatChannel {
    // A DM, or an unnamed channel of two people.
    var isOneToOneChat: Bool {
        memberCount <= 2 && (isDirectMessageChannel || (name ?? "").isEmpty)
    }
}

/// Splits and highlights message text matching a unified search query.
public enum UnifiedSearchTextHighlighter {
    /// A contiguous portion of text, indicating whether it matched the query.
    public struct Segment: Equatable, Sendable {
        /// The text of the segment.
        public let text: String
        /// Whether this segment matched the query.
        public let isMatch: Bool

        /// Creates a segment.
        public init(text: String, isMatch: Bool) {
            self.text = text
            self.isMatch = isMatch
        }
    }

    /// Returns a `Text` view with query matches emphasized using `matchWeight`.
    public static func highlightedText(
        of text: String,
        matching query: String,
        matchWeight: Font.Weight = .semibold,
        defaultWeight: Font.Weight = .regular
    ) -> Text {
        segments(of: text, matching: query).reduce(Text("")) { result, segment in
            result + Text(segment.text).fontWeight(segment.isMatch ? matchWeight : defaultWeight)
        }
    }

    /// Splits `text` into segments that match `query` (or any of its words at a word boundary) and segments that do not.
    public static func segments(of text: String, matching query: String) -> [Segment] {
        let text = text
            .components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard !text.isEmpty else { return [] }
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            return [Segment(text: text, isMatch: false)]
        }
        let words = trimmedQuery.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        let candidateTerms = words.count > 1 ? [trimmedQuery] + words : words
        var seenTerms = Set<String>()
        let terms = candidateTerms.filter { term in
            let normalized = term.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            return seenTerms.insert(normalized).inserted
        }
        var matches = [Range<String.Index>]()
        for term in terms where !term.isEmpty {
            var searchRange = text.startIndex..<text.endIndex
            while let match = text.range(
                of: term,
                options: [.caseInsensitive, .diacriticInsensitive],
                range: searchRange
            ), !match.isEmpty {
                if isWordStart(match.lowerBound, in: text) {
                    matches.append(match)
                    searchRange = match.upperBound..<text.endIndex
                } else {
                    searchRange = text.index(after: match.lowerBound)..<text.endIndex
                }
            }
        }
        matches.sort { $0.lowerBound < $1.lowerBound }
        var segments = [Segment]()
        var index = text.startIndex
        for match in matches {
            if match.lowerBound > index {
                segments.append(Segment(text: String(text[index..<match.lowerBound]), isMatch: false))
            }
            let start = max(match.lowerBound, index)
            if match.upperBound > start {
                if let last = segments.last, last.isMatch {
                    segments[segments.count - 1] = Segment(
                        text: last.text + String(text[start..<match.upperBound]),
                        isMatch: true
                    )
                } else {
                    segments.append(Segment(text: String(text[start..<match.upperBound]), isMatch: true))
                }
                index = match.upperBound
            }
        }
        if index < text.endIndex {
            segments.append(Segment(text: String(text[index..<text.endIndex]), isMatch: false))
        }
        return segments
    }

    private static func isWordStart(_ index: String.Index, in text: String) -> Bool {
        guard index > text.startIndex else { return true }
        let previous = text[text.index(before: index)]
        return !previous.isLetter && !previous.isNumber
    }
}
