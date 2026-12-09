//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

struct ScheduledMessageCustomTimeView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    @Environment(\.timeZone) private var timeZone

    @StateObject private var viewModel: ScheduledMessageCustomTimeViewModel

    private let factory: Factory
    private let preview: ScheduledMessagePreview
    private let onDismiss: @MainActor () -> Void

    init(
        factory: Factory,
        viewModel: @autoclosure @escaping () -> ScheduledMessageCustomTimeViewModel,
        preview: ScheduledMessagePreview,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.factory = factory
        _viewModel = StateObject(wrappedValue: viewModel())
        self.preview = preview
        self.onDismiss = onDismiss
    }

    var body: some View {
        VStack(spacing: tokens.spacingMd) {
            previewView
            if let limitNoticeTitle = viewModel.limitNoticeTitle {
                ScheduledMessageCustomTimeNoteView(style: .error, title: limitNoticeTitle, subtitle: nil)
            }
            DatePicker(
                viewModel.title,
                selection: $viewModel.date,
                in: viewModel.dateRange,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(GraphicalDatePickerStyle())
            .labelsHidden()
            .accentColor(Color(colors.accentPrimary))
            ScheduledMessageCustomTimeNoteView(
                style: .info,
                title: viewModel.noteTitle(timeZone: timeZone),
                subtitle: viewModel.noteDescription(timeZone: timeZone)
            )
        }
        .padding(.horizontal, tokens.spacingMd)
        .padding(.top, tokens.spacingXs)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarThemed {
            ScheduledMessageToolbarContent(title: viewModel.title, onDismiss: onDismiss)
            ToolbarItem(placement: .topBarTrailing) {
                Button { viewModel.confirm() } label: {
                    Image(uiImage: images.whiteCheckmark)
                        .customizable()
                        .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                        .foregroundColor(Color(colors.buttonPrimaryTextOnAccent))
                }
                .modifier(factory.styles.makeToolbarConfirmActionModifier(options: .init()))
                .disabled(!viewModel.canConfirm)
                .accessibilityLabel(Text(viewModel.title))
                .accessibilityIdentifier("SheetHeaderConfirmButton")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ScheduledMessageCustomTimeView")
        .modifier(factory.styles.makeScheduledMessageComposerContainerModifier(options: .init()))
    }

    private var previewView: some View {
        ReferenceMessageView(
            title: preview.title,
            subtitle: preview.subtitle,
            outgoing: true,
            iconPreview: {
                if let icon = preview.icon {
                    factory.makeMessageAttachmentPreviewIconView(
                        options: MessageAttachmentPreviewIconViewOptions(icon: icon)
                    )
                }
            },
            attachmentPreview: {
                factory.makeMessageAttachmentPreviewThumbnailView(
                    options: MessageAttachmentPreviewViewOptions(thumbnail: preview.thumbnail)
                )
            }
        )
        .padding(tokens.spacingXs)
        .modifier(ReferenceMessageViewBackgroundModifier(backgroundColor: colors.chatBackgroundOutgoing.toColor))
        .fixedSize(horizontal: false, vertical: true)
        .frame(minHeight: 56)
    }
}

private struct ScheduledMessageCustomTimeNoteView: View {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    enum Style {
        case error
        case info
    }

    let style: Style
    let title: String
    let subtitle: String?

    var body: some View {
        HStack(spacing: tokens.spacingXs) {
            Image(uiImage: style == .info ? images.notificationInfo : images.scheduledMessagesFailed)
                .customizable()
                .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                .foregroundColor(Color(style == .info ? colors.accentPrimary : colors.accentError))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: tokens.spacingXxxs) {
                Text(title)
                    .font(fonts.footnoteBold)
                if let subtitle {
                    Text(subtitle)
                        .font(fonts.footnote)
                }
            }
            .foregroundColor(Color(colors.textPrimary))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, tokens.spacingSm)
        .padding(.leading, tokens.spacingSm)
        .padding(.trailing, tokens.spacingLg)
        .frame(minHeight: 46)
        .background(RoundedRectangle(cornerRadius: tokens.radiusMd).fill(Color(style == .info ? colors.accentPrimarySubtle : colors.backgroundUtilityErrorSubtle)))
        .accessibilityElement(children: .combine)
    }
}
