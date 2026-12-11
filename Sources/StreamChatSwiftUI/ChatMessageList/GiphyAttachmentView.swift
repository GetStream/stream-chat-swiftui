//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import StreamChatCommonUI
import SwiftUI

/// View for the giphy attachments.
public struct GiphyAttachmentView<Factory: ViewFactory>: View {
    @Injected(\.chatClient) private var chatClient
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens
    @Injected(\.utils) private var utils

    let factory: Factory
    let message: ChatMessage
    let width: CGFloat
    let isFirst: Bool
    @Binding var scrolledId: String?

    public var body: some View {
        VStack(
            alignment: message.alignmentInBubble,
            spacing: 0
        ) {
            if let quotedMessage = message.quotedMessage {
                factory.makeChatQuotedMessageView(
                    options: ChatQuotedMessageViewOptions(
                        quotedMessage: quotedMessage,
                        parentMessage: message,
                        scrolledId: $scrolledId
                    )
                )
                .padding(tokens.spacingXs)
            }
            
            if visibleOnlyToCurrentUser {
                HStack {
                    Image(uiImage: images.onlyVisibleToCurrentUser)
                        .customizable()
                        .frame(width: tokens.iconSizeSm)
                    Text(L10n.Message.onlyVisibleToYou)
                        .font(fonts.subheadline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(colors.chatTextOutgoing.toColor)
                .padding(.all, tokens.spacingSm)
            }
            LazyGiphyView(
                source: message.giphyAttachments[0].previewURL,
                width: width
            )
            .overlay(
                factory.makeGiphyBadgeViewType(
                    options: GiphyBadgeViewTypeOptions(
                        message: message,
                        availableWidth: width
                    )
                )
            )
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel(giphyAccessibilityLabel)

            if visibleOnlyToCurrentUser {
                HStack {
                    ForEach(0..<giphyActions.count, id: \.self) { index in
                        let action = giphyActions[index]
                        Button {
                            execute(action: action)
                        } label: {
                            Text(action.value.firstUppercased)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .padding(.horizontal, 4)
                                .padding(.vertical)
                        }
                        .foregroundColor(
                            action.style == .primary ?
                                Color(colors.buttonPrimaryText) :
                                Color(colors.buttonSecondaryText)
                        )
                        .font(fonts.bodyBold)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .frame(maxWidth: width)
        .modifier(
            factory.styles.makeMessageViewModifier(
                for: MessageModifierInfo(
                    message: message,
                    isFirst: isFirst
                )
            )
        )
        .accessibilityIdentifier("GiphyAttachmentView")
    }
    
    private var visibleOnlyToCurrentUser: Bool {
        !giphyActions.isEmpty
    }

    private var giphyActions: [AttachmentAction] {
        message.giphyAttachments[0].actions
    }

    var giphyAccessibilityLabel: String {
        let title = message.giphyAttachments[0].title?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let title, !title.isEmpty {
            return L10n.Message.GiphyAttachment.accessibilityLabelWithTitle(title)
        }
        return L10n.Message.GiphyAttachment.accessibilityLabel
    }

    private func execute(action: AttachmentAction) {
        guard let cid = message.cid else {
            log.error("Failed to take the tap on attachment action \(action)")
            return
        }

        chatClient
            .messageController(
                cid: cid,
                messageId: message.id
            )
            .dispatchEphemeralMessageAction(action)
    }
}

struct LazyGiphyView: View {
    let source: URL
    let width: CGFloat

    var body: some View {
        // Without a resize: signed CDN URLs reject the extra query items, and animated data is
        // decoded at the view's size anyway.
        StreamAsyncImage(url: source) { phase in
            switch phase {
            case .success(let result):
                if let gifData = result.animatedImageData {
                    StreamAnimatedImage(data: gifData, contentMode: .scaleAspectFill)
                } else {
                    Image(uiImage: result.image)
                        .resizable()
                        .scaledToFill()
                }
            case .error:
                Color(.secondarySystemBackground)
            case .loading, .empty:
                ZStack {
                    Color(.secondarySystemBackground)
                    ProgressView()
                }
            }
        }
        // A new GIF starts from the placeholder instead of the previous GIF. A re-signed URL
        // keeps the loaded one.
        .id(sourceIdentity)
        .frame(width: width, height: width)
        .clipped()
    }

    private var sourceIdentity: String {
        var components = URLComponents(url: source, resolvingAgainstBaseURL: false)
        components?.query = nil
        return components?.url?.absoluteString ?? source.absoluteString
    }
}
