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
    private let handle: String
    private let query: String

    /// Creates the row of a user.
    ///
    /// - Parameters:
    ///   - factory: The view factory used for creating the avatar.
    ///   - user: The user to display.
    ///   - handle: The handle shown below the name, such as "@leia".
    ///   - query: The searched text, which is highlighted in the name and handle.
    public init(
        factory: Factory = DefaultViewFactory.shared,
        user: ChatUser,
        handle: String,
        query: String = ""
    ) {
        self.factory = factory
        self.user = user
        self.handle = handle
        self.query = query
    }

    public var body: some View {
        HStack(spacing: tokens.spacingSm) {
            factory.makeUserAvatarView(
                options: UserAvatarViewOptions(user: user, size: AvatarSize.medium, showsIndicator: false)
            )
            VStack(alignment: .leading, spacing: 0) {
                UnifiedSearchHighlightedText(
                    text: name,
                    query: query,
                    font: fonts.body,
                    foreground: Color(colors.textPrimary)
                )
                UnifiedSearchHighlightedText(
                    text: handle,
                    query: query,
                    font: fonts.footnote,
                    foreground: Color(colors.textTertiary)
                )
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
}

/// The row of a channel in the unified search.
public struct UnifiedSearchChannelItem<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens

    private let factory: Factory
    private let channel: ChatChannel
    private let channelName: String
    private let query: String

    /// Creates the row of a channel.
    ///
    /// - Parameters:
    ///   - factory: The view factory used for creating the avatar.
    ///   - channel: The channel to display.
    ///   - channelName: The name of the channel.
    ///   - query: The searched text, which is highlighted in the channel name.
    public init(
        factory: Factory = DefaultViewFactory.shared,
        channel: ChatChannel,
        channelName: String,
        query: String = ""
    ) {
        self.factory = factory
        self.channel = channel
        self.channelName = channelName
        self.query = query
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
                UnifiedSearchHighlightedText(
                    text: channelName,
                    query: query,
                    font: fonts.headline,
                    foreground: Color(colors.textPrimary)
                )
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
        channel.isOneToOneDirectMessage ? L10n.UnifiedSearch.Channel.directMessage : L10n.UnifiedSearch.Channel.members(channel.memberCount)
    }
}

/// The row of a message in the unified search.
public struct UnifiedSearchMessageItem<Factory: ViewFactory>: View {
    @Environment(\.sizeCategory) private var sizeCategory
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.tokens) private var tokens
    @Injected(\.utils) private var utils

    private let factory: Factory
    private let messageResult: UnifiedSearchMessageResult
    private let query: String
    private let formattedChannelName: String?

    /// Creates the row of a message.
    ///
    /// - Parameters:
    ///   - factory: The view factory used for creating the avatar.
    ///   - messageResult: The message to display.
    ///   - query: The searched text, which is highlighted in the sender name, channel name and message text.
    ///   - channelName: The name of the channel of the message, `nil` when the channel is not known.
    public init(
        factory: Factory = DefaultViewFactory.shared,
        messageResult: UnifiedSearchMessageResult,
        query: String,
        channelName: String?
    ) {
        self.factory = factory
        self.messageResult = messageResult
        self.query = query
        formattedChannelName = channelName?.isEmpty == false ? channelName : nil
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
                        titleText(includesChannelName: !usesLargeTextLayout)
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
                messagePreview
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
        if systemMessageChannel != nil, let formattedChannelName {
            return formattedChannelName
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

    private var nameText: some View {
        UnifiedSearchHighlightedText(
            text: name,
            query: query,
            font: fonts.headline,
            foreground: Color(colors.textPrimary)
        )
    }

    private func titleText(includesChannelName: Bool) -> some View {
        UnifiedSearchMessageTitleText(
            name: name,
            channelName: includesChannelName ? channelName : nil,
            query: query,
            nameFont: fonts.headline,
            channelFont: fonts.body,
            primaryForeground: Color(colors.textPrimary),
            secondaryForeground: Color(colors.textSecondary),
            highlightBackground: Color(colors.backgroundCoreHighlight)
        )
    }

    private func channelText(_ text: String) -> some View {
        UnifiedSearchHighlightedText(
            text: text,
            query: query,
            font: fonts.body,
            foreground: Color(colors.textSecondary)
        )
    }

    // A message from a one to one direct message, or a channel named after the sender, shows only its sender.
    private var channelName: String? {
        guard systemMessageChannel == nil,
              let channel = messageResult.channel,
              !channel.isOneToOneDirectMessage,
              let formattedChannelName,
              formattedChannelName != name else { return nil }
        return formattedChannelName
    }

    private let maximumMessagePreviewLength = 300

    private var previewText: String {
        // The row renders a single line, so cap long messages before highlighting to avoid large `Text` trees.
        String(message.text.prefix(maximumMessagePreviewLength))
    }

    private var messagePreview: some View {
        UnifiedSearchHighlightedText(
            text: previewText,
            query: query,
            matchedTerms: messageResult.matchedTerms,
            font: fonts.subheadline,
            foreground: Color(colors.textSecondary),
            matchWeight: .semibold
        )
    }
}

@available(iOS 15, *)
public extension View {
    /// Styles each segment of highlighted text in unified search rows.
    ///
    /// Without this modifier, matches use the primary text color on `colors.backgroundCoreHighlight`, and message-text
    /// matches also use a heavier font weight. A segment with no foreground color keeps the default text color of its
    /// field.
    func searchHighlightText(
        _ highlight: @escaping @MainActor (UnifiedSearchTextHighlighter.Segment) -> AttributedString
    ) -> some View {
        environment(\.unifiedSearchHighlightText, highlight)
    }
}

@available(iOS 15, *)
private struct UnifiedSearchHighlightTextKey: EnvironmentKey {
    static let defaultValue: UnifiedSearchHighlightText? = nil
}

@available(iOS 15, *)
private typealias UnifiedSearchHighlightText = @MainActor (UnifiedSearchTextHighlighter.Segment) -> AttributedString

@available(iOS 15, *)
private extension EnvironmentValues {
    var unifiedSearchHighlightText: UnifiedSearchHighlightText? {
        get { self[UnifiedSearchHighlightTextKey.self] }
        set { self[UnifiedSearchHighlightTextKey.self] = newValue }
    }
}

/// Displays text with unified search matches highlighted.
///
/// On iOS 15 and later, matches use `colors.textPrimary` on `colors.backgroundCoreHighlight` and respect
/// `.searchHighlightText(_:)`. On iOS 14, matches fall back to `matchWeight` or `colors.textPrimary`.
public struct UnifiedSearchHighlightedText: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts

    private let text: String
    private let query: String
    private let matchedTerms: [String]
    private let font: Font?
    private let foreground: Color?
    private let matchWeight: Font.Weight?

    /// Creates highlighted text for unified search results.
    ///
    /// - Parameters:
    ///   - text: The full text to display.
    ///   - query: The searched text, matched as word prefixes when `matchedTerms` is empty.
    ///   - matchedTerms: Server-matched terms highlighted as whole words when non-empty.
    ///   - font: The base font applied to the text, defaulting to `fonts.body`.
    ///   - foreground: The foreground color for unmatched text, defaulting to `colors.textPrimary`.
    ///   - matchWeight: An optional font weight applied to matched segments.
    public init(
        text: String,
        query: String = "",
        matchedTerms: [String] = [],
        font: Font? = nil,
        foreground: Color? = nil,
        matchWeight: Font.Weight? = nil
    ) {
        self.text = text
        self.query = query
        self.matchedTerms = matchedTerms
        self.font = font
        self.foreground = foreground
        self.matchWeight = matchWeight
    }

    public var body: some View {
        let resolvedFont = font ?? fonts.body
        let resolvedForeground = foreground ?? Color(colors.textPrimary)
        if #available(iOS 15, *) {
            UnifiedSearchAttributedHighlightedText(
                text: text,
                query: query,
                matchedTerms: matchedTerms,
                font: resolvedFont,
                style: .init(
                    defaultForeground: resolvedForeground,
                    matchForeground: Color(colors.textPrimary),
                    matchBackground: Color(colors.backgroundCoreHighlight),
                    matchFont: matchWeight.map { resolvedFont.weight($0) }
                )
            )
        } else {
            legacyText(font: resolvedFont, foreground: resolvedForeground)
        }
    }

    private func legacyText(font: Font, foreground: Color) -> Text {
        let segments = matchedTerms.isEmpty
            ? UnifiedSearchTextHighlighter.segments(of: text, matching: query)
            : UnifiedSearchTextHighlighter.segments(of: text, matchingTerms: matchedTerms)
        if let matchWeight {
            return segments.reduce(Text("")) { result, segment in
                result + Text(segment.text).fontWeight(segment.isMatch ? matchWeight : .regular)
            }
            .font(font)
            .foregroundColor(foreground)
        }
        return segments.reduce(Text("")) { result, segment in
            result + Text(segment.text)
                .foregroundColor(segment.isMatch ? Color(colors.textPrimary) : foreground)
        }
        .font(font)
    }
}

@available(iOS 15, *)
private struct UnifiedSearchAttributedHighlightedText: View {
    @Environment(\.unifiedSearchHighlightText) private var highlightText

    let text: String
    let query: String
    var matchedTerms: [String] = []
    let font: Font
    let style: UnifiedSearchTextHighlighter.Style

    var body: some View {
        let attributed = matchedTerms.isEmpty
            ? UnifiedSearchTextHighlighter.attributedText(
                of: text,
                matching: query,
                style: style,
                highlight: highlightText
            )
            : UnifiedSearchTextHighlighter.attributedText(
                of: text,
                matchingTerms: matchedTerms,
                style: style,
                highlight: highlightText
            )
        return Text(attributed)
            .font(font)
    }
}

private struct UnifiedSearchMessageTitleText: View {
    let name: String
    let channelName: String?
    let query: String
    let nameFont: Font
    let channelFont: Font
    let primaryForeground: Color
    let secondaryForeground: Color
    let highlightBackground: Color

    var body: some View {
        if #available(iOS 15, *) {
            UnifiedSearchAttributedMessageTitleText(
                name: name,
                channelName: channelName,
                query: query,
                nameFont: nameFont,
                channelFont: channelFont,
                primaryForeground: primaryForeground,
                secondaryForeground: secondaryForeground,
                highlightBackground: highlightBackground
            )
        } else {
            legacyTitleText
        }
    }

    private var legacyTitleText: Text {
        let nameText = Text(name)
            .font(nameFont)
            .foregroundColor(primaryForeground)
        guard let channelName else { return nameText }
        let separator = Text(" · ")
            .font(channelFont)
            .foregroundColor(secondaryForeground)
        let channel = UnifiedSearchTextHighlighter.segments(of: channelName, matching: query).reduce(Text("")) { result, segment in
            result + Text(segment.text)
                .foregroundColor(segment.isMatch ? primaryForeground : secondaryForeground)
        }
        .font(channelFont)
        return nameText + separator + channel
    }
}

@available(iOS 15, *)
private struct UnifiedSearchAttributedMessageTitleText: View {
    @Environment(\.unifiedSearchHighlightText) private var highlightText

    let name: String
    let channelName: String?
    let query: String
    let nameFont: Font
    let channelFont: Font
    let primaryForeground: Color
    let secondaryForeground: Color
    let highlightBackground: Color

    var body: some View {
        let nameText = Text(
            UnifiedSearchTextHighlighter.attributedText(
                of: name,
                matching: query,
                style: .init(
                    defaultForeground: primaryForeground,
                    matchForeground: primaryForeground,
                    matchBackground: highlightBackground
                ),
                highlight: highlightText
            )
        )
        .font(nameFont)
        if let channelName {
            let separator = Text(" · ")
                .font(channelFont)
                .foregroundColor(secondaryForeground)
            let channelText = Text(
                UnifiedSearchTextHighlighter.attributedText(
                    of: channelName,
                    matching: query,
                    style: .init(
                        defaultForeground: secondaryForeground,
                        matchForeground: primaryForeground,
                        matchBackground: highlightBackground
                    ),
                    highlight: highlightText
                )
            )
            .font(channelFont)
            nameText + separator + channelText
        } else {
            nameText
        }
    }
}

/// Splits and highlights text matching a unified search query.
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

    struct Style {
        let defaultForeground: Color
        let matchForeground: Color
        let matchBackground: Color
        var matchFont: Font?
    }

    @available(iOS 15, *)
    @MainActor static func attributedText(
        of text: String,
        matching query: String,
        style: Style,
        highlight: (@MainActor (Segment) -> AttributedString)? = nil
    ) -> AttributedString {
        attributedText(
            from: segments(of: text, matching: query),
            style: style,
            highlight: highlight
        )
    }

    @available(iOS 15, *)
    @MainActor static func attributedText(
        of text: String,
        matchingTerms terms: [String],
        style: Style,
        highlight: (@MainActor (Segment) -> AttributedString)? = nil
    ) -> AttributedString {
        attributedText(
            from: segments(of: text, matchingTerms: terms),
            style: style,
            highlight: highlight
        )
    }

    /// Splits `text` into segments that match `query` (or any of its words at a word boundary) and segments that do not.
    public static func segments(of text: String, matching query: String) -> [Segment] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = trimmedQuery.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        let candidateTerms = words.count > 1 ? [trimmedQuery] + words : words
        return segments(of: text, candidateTerms: candidateTerms, matchWholeWord: false)
    }

    /// Splits `text` into segments that match any of the server-matched `terms` as whole words and segments that do not.
    public static func segments(of text: String, matchingTerms terms: [String]) -> [Segment] {
        let candidateTerms = terms
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return segments(of: text, candidateTerms: candidateTerms, matchWholeWord: true)
    }

    @available(iOS 15, *)
    @MainActor private static func attributedText(
        from segments: [Segment],
        style: Style,
        highlight: (@MainActor (Segment) -> AttributedString)?
    ) -> AttributedString {
        segments.reduce(into: AttributedString()) { result, segment in
            if let highlight {
                var piece = highlight(segment)
                if piece.foregroundColor == nil {
                    piece.foregroundColor = style.defaultForeground
                }
                result.append(piece)
            } else {
                var piece = AttributedString(segment.text)
                if segment.isMatch {
                    piece.foregroundColor = style.matchForeground
                    piece.backgroundColor = style.matchBackground
                    if let matchFont = style.matchFont {
                        piece.font = matchFont
                    }
                } else {
                    piece.foregroundColor = style.defaultForeground
                }
                result.append(piece)
            }
        }
    }

    private static func segments(
        of text: String,
        candidateTerms: [String],
        matchWholeWord: Bool
    ) -> [Segment] {
        let text = text
            .components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard !text.isEmpty else { return [] }
        guard !candidateTerms.isEmpty else {
            return [Segment(text: text, isMatch: false)]
        }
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
                if matchesBoundary(match, in: text, matchWholeWord: matchWholeWord) {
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

    private static func matchesBoundary(
        _ match: Range<String.Index>,
        in text: String,
        matchWholeWord: Bool
    ) -> Bool {
        guard matchWholeWord else {
            return isWordStart(match.lowerBound, in: text)
        }
        let first = text[match.lowerBound]
        if requiresWordBoundary(first), !isWordStart(match.lowerBound, in: text) {
            return false
        }
        let last = text[text.index(before: match.upperBound)]
        if requiresWordBoundary(last), !isWordEnd(match.upperBound, in: text) {
            return false
        }
        return true
    }

    private static func isWordStart(_ index: String.Index, in text: String) -> Bool {
        guard index > text.startIndex else { return true }
        let previous = text[text.index(before: index)]
        return !requiresWordBoundary(previous)
    }

    private static func isWordEnd(_ index: String.Index, in text: String) -> Bool {
        guard index < text.endIndex else { return true }
        let next = text[index]
        return !requiresWordBoundary(next)
    }

    private static func requiresWordBoundary(_ character: Character) -> Bool {
        (character.isLetter || character.isNumber) && !isScriptWithoutWordSpaces(character)
    }

    private static func isScriptWithoutWordSpaces(_ character: Character) -> Bool {
        character.unicodeScalars.contains { scalar in
            switch scalar.value {
            case 0x0e00...0x0e7f,
                 0x3040...0x30ff,
                 0x3400...0x4dbf,
                 0x4e00...0x9fff,
                 0xf900...0xfaff,
                 0x20000...0x2fa1f:
                true
            default:
                false
            }
        }
    }
}
