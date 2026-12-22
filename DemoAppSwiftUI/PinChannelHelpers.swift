//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import StreamChatSwiftUI
import SwiftUI

struct DemoAppChatChannelListItem: View {
    @Injected(\.fonts) private var fonts
    @Injected(\.colors) private var colors
    @Injected(\.utils) private var utils
    @Injected(\.images) private var images
    @Injected(\.chatClient) private var chatClient

    var channel: ChatChannel
    var channelName: String
    var isSelected: Bool = false
    var disabled = false
    var onItemTap: (ChatChannel) -> Void

    public var body: some View {
        Button {
            onItemTap(channel)
        } label: {
            HStack {
                ChannelAvatar(
                    channel: channel,
                    size: AvatarSize.medium
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        ChatTitleView(name: channelName)

                        Spacer()

                        if !isSelected && channel.isUnread {
                            if channel.unreadCount.messages > 0 {
                                BadgeNotificationView(
                                    count: channel.unreadCount.messages
                                )
                            } else if channel.softUnread {
                                BadgeNotificationView()
                                    .accessibilityLabel(Text("Marked as unread"))
                            }
                        }
                    }

                    HStack {
                        subtitleView

                        Spacer()

                        HStack(spacing: 4) {
                            if shouldShowReadEvents {
                                MessageReadIndicatorView(
                                    readUsers: channel.readUsers(
                                        currentUserId: chatClient.currentUserId,
                                        message: previewMessage
                                    ),
                                    localState: previewMessage?.localState
                                )
                            }
                            SubtitleText(text: timestampText)
                                .accessibilityIdentifier("timestampView")
                        }
                    }
                }
            }
            .padding(.all, 8)
        }
        .foregroundColor(.black)
        .disabled(disabled)
        .background(channel.isPinned ? Color(colors.backgroundCoreHighlight) : .clear)
    }

    private var previewMessage: ChatMessage? {
        channel.latestMessages.first(where: { $0.type != .ephemeral })
    }

    private var shouldShowTypingIndicator: Bool {
        !channel.currentlyTypingUsersFiltered(
            currentUserId: chatClient.currentUserId
        ).isEmpty && channel.config.typingEventsEnabled
    }

    private var draftMessageText: String? {
        guard let draftMessage = channel.draftMessage else { return nil }
        return utils.messagePreviewFormatter.formatContent(for: ChatMessage(draftMessage), in: channel)
    }

    private var timestampText: String {
        if let lastMessageAt = channel.lastMessageAt {
            return utils.messageTimestampFormatter.format(lastMessageAt)
        }
        return ""
    }

    private var subtitleText: String {
        if shouldShowTypingIndicator {
            return channel.typingIndicatorString(currentUserId: chatClient.currentUserId)
        }
        if let previewMessage {
            return utils.messagePreviewFormatter.format(previewMessage, in: channel)
        }
        return "No messages yet"
    }

    private var subtitleView: some View {
        HStack(spacing: 4) {
            if let image {
                Image(uiImage: image)
                    .customizable()
                    .frame(maxHeight: 12)
                    .foregroundColor(Color(colors.textSecondary))
            } else {
                if shouldShowTypingIndicator {
                    TypingIndicatorDotsView()
                }
            }
            if let draftText = draftMessageText {
                HStack(spacing: 2) {
                    Text("Draft:")
                        .font(fonts.caption1).bold()
                        .foregroundColor(Color(colors.accentPrimary))
                    SubtitleText(text: draftText)
                }
            } else {
                SubtitleText(text: subtitleText)
            }
            Spacer()
        }
        .accessibilityIdentifier("previewView")
    }

    private var shouldShowReadEvents: Bool {
        if let message = previewMessage,
           message.isSentByCurrentUser,
           !message.isDeleted {
            return channel.config.readEventsEnabled
        }

        return false
    }

    private var image: UIImage? {
        if channel.isMuted {
            return images.muted
        }
        return nil
    }
}

struct DemoAppChatChannelNavigatableListItem<ChannelDestination: View>: View {
    private var channel: ChatChannel
    private var channelName: String
    private var disabled: Bool
    @Binding private var selectedChannel: ChannelSelectionInfo?
    private var channelDestination: ((ChannelSelectionInfo) -> ChannelDestination)?
    private var onItemTap: (ChatChannel) -> Void

    init(
        channel: ChatChannel,
        channelName: String,
        disabled: Bool = false,
        selectedChannel: Binding<ChannelSelectionInfo?>,
        channelDestination: ((ChannelSelectionInfo) -> ChannelDestination)? = nil,
        onItemTap: @escaping (ChatChannel) -> Void
    ) {
        self.channel = channel
        self.channelName = channelName
        self.channelDestination = channelDestination
        self.onItemTap = onItemTap
        self.disabled = disabled
        _selectedChannel = selectedChannel
    }

    public var body: some View {
        ZStack {
            if AppConfiguration.default.isChannelPinningFeatureEnabled {
                DemoAppChatChannelListItem(
                    channel: channel,
                    channelName: channelName,
                    isSelected: isSelected,
                    disabled: disabled,
                    onItemTap: onItemTap
                )
            } else {
                ChatChannelListItem(
                    channel: channel,
                    channelName: channelName,
                    isSelected: isSelected,
                    disabled: disabled,
                    onItemTap: onItemTap
                )
            }

            if let channelDestination {
                NavigationLink(
                    tag: channel.channelSelectionInfo,
                    selection: $selectedChannel
                ) {
                    LazyView(
                        channelDestination(channel.channelSelectionInfo)
                            .modifier(TabBarVisibilityModifier())
                    )
                } label: {
                    EmptyView()
                }
                .opacity(0) // Fixes showing accessibility button shape
            }
        }
    }

    private var isSelected: Bool {
        selectedChannel?.channel.cid == channel.cid
    }
}
