//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// View modifier for customizing the channel header.
public protocol ChatChannelHeaderViewModifier: ViewModifier {
    var channel: ChatChannel { get }
}

/// The default channel header.
public struct DefaultChatChannelHeader<Factory: ViewFactory>: ToolbarContent {
    @Injected(\.fonts) private var fonts
    @Injected(\.utils) private var utils
    @Injected(\.colors) private var colors
    @Injected(\.chatClient) private var chatClient

    private var onlineIndicatorShown: Bool {
        !channel.lastActiveMembers.filter { member in
            member.id != chatClient.currentUserId && member.isOnline
        }
        .isEmpty
    }

    private var factory: Factory
    public var channel: ChatChannel
    public var shouldShowTypingIndicator: Bool
    @Binding public var isActive: Bool
    private var embedsNavigationLink: Bool

    public init(
        factory: Factory = DefaultViewFactory.shared,
        channel: ChatChannel,
        shouldShowTypingIndicator: Bool,
        isActive: Binding<Bool>
    ) {
        self.init(
            factory: factory,
            channel: channel,
            shouldShowTypingIndicator: shouldShowTypingIndicator,
            isActive: isActive,
            embedsNavigationLink: true
        )
    }

    init(
        factory: Factory = DefaultViewFactory.shared,
        channel: ChatChannel,
        shouldShowTypingIndicator: Bool,
        isActive: Binding<Bool>,
        embedsNavigationLink: Bool
    ) {
        self.factory = factory
        self.channel = channel
        self.shouldShowTypingIndicator = shouldShowTypingIndicator
        _isActive = isActive
        self.embedsNavigationLink = embedsNavigationLink
    }

    public var body: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            ChannelTitleView(
                factory: factory,
                channel: channel,
                shouldShowTypingIndicator: shouldShowTypingIndicator
            )
            .accessibilityIdentifier("ChannelTitleView")
            .accessibilityElement(children: .contain)
        }

        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                resignFirstResponder()
                isActive = true
            } label: {
                factory.makeChannelAvatarView(
                    options: ChannelAvatarViewOptions(
                        channel: channel,
                        size: AvatarSize.large
                    )
                )
                .offset(x: 4)
            }
            .accessibilityLabel(Text(L10n.Channel.Header.Info.title))
            .background(
                Group {
                    if embedsNavigationLink {
                        NavigationLink(isActive: $isActive) {
                            LazyView(ChatChannelInfoView(factory: factory, channel: channel, shownFromMessageList: true))
                        } label: {
                            EmptyView()
                        }
                        .accessibilityHidden(true)
                    }
                }
            )
            .accessibilityIdentifier("ChannelAvatar")
        }
    }
}

/// The default header modifier.
public struct DefaultChannelHeaderModifier<Factory: ViewFactory>: ChatChannelHeaderViewModifier {
    @State private var isActive: Bool = false

    private var factory: Factory
    public var channel: ChatChannel
    public var shouldShowTypingIndicator: Bool
    
    public init(
        factory: Factory = DefaultViewFactory.shared,
        channel: ChatChannel,
        shouldShowTypingIndicator: Bool
    ) {
        self.factory = factory
        self.channel = channel
        self.shouldShowTypingIndicator = shouldShowTypingIndicator
    }

    public func body(content: Content) -> some View {
        headerContent(for: content)
            .background(
                // Keep the link in the channel view hierarchy rather than inside ToolbarItem so
                // programmatic dismissal from nested views does not tear down a detached toolbar graph.
                NavigationLink(isActive: $isActive) {
                    LazyView(ChatChannelInfoView(factory: factory, channel: channel, shownFromMessageList: true))
                } label: {
                    EmptyView()
                }
                .opacity(0)
                .accessibilityHidden(true)
            )
            .onReceive(
                NotificationCenter.default.publisher(
                    for: MessageRepliesConstants.channelMessageNavigationNotification
                )
            ) { notification in
                guard isActive,
                      let cid = notification.userInfo?[MessageRepliesConstants.channelMessageCid] as? ChannelId,
                      cid == channel.cid else {
                    return
                }
                // Dismiss on the next run-loop turn so nested links (e.g. PinnedMessagesView)
                // clear their selection first and avoid tearing down a live AttributeGraph node.
                DispatchQueue.main.async {
                    isActive = false
                }
            }
    }

    @ViewBuilder
    private func headerContent(for content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .toolbarThemed {
                    DefaultChatChannelHeader(
                        factory: factory,
                        channel: channel,
                        shouldShowTypingIndicator: shouldShowTypingIndicator,
                        isActive: $isActive,
                        embedsNavigationLink: false
                    )
                    #if compiler(>=6.2)
                    .sharedBackgroundVisibility(.hidden)
                    #endif
                }
        } else {
            content
                .toolbarThemed {
                    DefaultChatChannelHeader(
                        factory: factory,
                        channel: channel,
                        shouldShowTypingIndicator: shouldShowTypingIndicator,
                        isActive: $isActive,
                        embedsNavigationLink: false
                    )
                }
        }
    }
}

public struct ChannelTitleView<Factory: ViewFactory>: View {
    @Injected(\.fonts) private var fonts
    @Injected(\.utils) private var utils
    @Injected(\.colors) private var colors
    @Injected(\.chatClient) private var chatClient

    private var factory: Factory
    let channel: ChatChannel
    let shouldShowTypingIndicator: Bool

    public init(
        factory: Factory = DefaultViewFactory.shared,
        channel: ChatChannel,
        shouldShowTypingIndicator: Bool
    ) {
        self.factory = factory
        self.channel = channel
        self.shouldShowTypingIndicator = shouldShowTypingIndicator
    }
    
    private var currentUserId: String {
        chatClient.currentUserId ?? ""
    }

    public var body: some View {
        VStack(spacing: 2) {
            Text(name(for: channel))
                .font(fonts.bodyBold)
                .foregroundColor(Color(colors.navigationBarTitle))
                .accessibilityIdentifier("chatName")

            if shouldShowTypingIndicator {
                factory.makeSubtitleTypingIndicatorView(
                    options: SubtitleTypingIndicatorViewOptions(
                        channel: channel
                    )
                )
            } else {
                Text(channel.onlineInfoText(currentUserId: currentUserId))
                    .font(fonts.footnote)
                    .foregroundColor(Color(colors.navigationBarSubtitle))
                    .accessibilityIdentifier("chatOnlineInfo")
            }
        }
    }
    
    private func name(for channel: ChatChannel) -> String {
        utils.channelNameFormatter.format(
            channel: channel,
            forCurrentUserId: chatClient.currentUserId
        ) ?? ""
    }
}

/// Header view modifier used while displaying a deferred channel before its first message is sent.
public struct UncreatedChannelHeaderModifier: ViewModifier {
    @Injected(\.fonts) private var fonts
    @Injected(\.colors) private var colors

    public let title: String
    public let subtitle: String
    private let avatarURL: URL?
    private let stackedPlaceholders: [(url: URL?, initials: String)]
    private let memberCount: Int
    private let isDirectMessage: Bool
    private let indicator: AvatarIndicator

    public init(
        title: String,
        subtitle: String,
        avatarURL: URL? = nil,
        stackedPlaceholders: [(url: URL?, initials: String)] = [],
        memberCount: Int = 0,
        isDirectMessage: Bool = false,
        indicator: AvatarIndicator = .none
    ) {
        self.title = title
        self.subtitle = subtitle
        self.avatarURL = avatarURL
        self.stackedPlaceholders = stackedPlaceholders
        self.memberCount = memberCount
        self.isDirectMessage = isDirectMessage
        self.indicator = indicator
    }

    public func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .toolbarThemed {
                    toolbarItems
                    #if compiler(>=6.2)
                    .sharedBackgroundVisibility(.hidden)
                    #endif
                }
        } else {
            content
                .toolbarThemed {
                    toolbarItems
                }
        }
    }

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            VStack(spacing: 2) {
                Text(title)
                    .font(fonts.bodyBold)
                    .foregroundColor(Color(colors.navigationBarTitle))
                    .accessibilityIdentifier("chatName")

                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(fonts.footnote)
                        .foregroundColor(Color(colors.navigationBarSubtitle))
                        .accessibilityIdentifier("chatOnlineInfo")
                }
            }
            .accessibilityIdentifier("ChannelTitleView")
            .accessibilityElement(children: .contain)
        }

        ToolbarItem(placement: .navigationBarTrailing) {
            ChannelAvatar(
                url: avatarURL,
                size: AvatarSize.large,
                stackedPlaceholders: stackedPlaceholders,
                memberCount: memberCount,
                directMessageChannel: isDirectMessage,
                indicator: indicator
            )
            .offset(x: 4)
            .accessibilityIdentifier("ChannelAvatar")
        }
    }
}
