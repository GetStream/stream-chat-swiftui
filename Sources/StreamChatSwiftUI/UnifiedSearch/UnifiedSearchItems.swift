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
        "@\(user.id)"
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
                    size: AvatarSize.extraLarge,
                    showsIndicator: false
                )
            )
            VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                Text(channelName)
                    .font(fonts.headline)
                    .foregroundColor(Color(colors.textPrimary))
                Text(L10n.UnifiedSearch.Channel.members(channel.memberCount))
                    .font(fonts.subheadline)
                    .foregroundColor(Color(colors.textSecondary))
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.all, tokens.spacingMd)
        .accessibilityElement(children: .combine)
    }
}

/// The row of a message in the unified search.
public struct UnifiedSearchMessageItem<Factory: ViewFactory>: View {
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
            factory.makeUserAvatarView(
                options: UserAvatarViewOptions(
                    user: message.author,
                    size: AvatarSize.extraLarge,
                    showsIndicator: false
                )
            )
            VStack(alignment: .leading, spacing: tokens.spacingXxs) {
                HStack(spacing: tokens.spacingMd) {
                    Text(authorName)
                        .font(fonts.headline)
                        .foregroundColor(Color(colors.textPrimary))
                    Spacer(minLength: 0)
                    Text(utils.messageTimestampFormatter.format(message.createdAt))
                        .font(fonts.subheadline)
                        .foregroundColor(Color(colors.textTertiary))
                        .layoutPriority(1)
                }
                highlightedText
                    .font(fonts.subheadline)
                    .foregroundColor(Color(colors.textSecondary))
            }
            .lineLimit(1)
        }
        .padding(.all, tokens.spacingMd)
        .accessibilityElement(children: .combine)
    }

    private var message: ChatMessage {
        messageResult.message
    }

    private var authorName: String {
        utils.chatUserNamer.name(forUser: message.author) ?? message.author.id
    }

    private var highlightedText: Text {
        UnifiedSearchTextHighlighter.segments(of: message.text, matching: query)
            .reduce(Text("")) { text, segment in
                text + Text(segment.text).fontWeight(segment.isMatch ? .semibold : .regular)
            }
    }
}

enum UnifiedSearchTextHighlighter {
    struct Segment: Equatable {
        let text: String
        let isMatch: Bool
    }

    // Splits the text into the parts which match the query, or one of its words, and the parts which do not.
    // Messages are matched by their words, so a match in the middle of a word is not one.
    static func segments(of text: String, matching query: String) -> [Segment] {
        let text = text
            .components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = trimmedQuery.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        var matches = [Range<String.Index>]()
        for term in [trimmedQuery] + words where !term.isEmpty {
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
