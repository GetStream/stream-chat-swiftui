//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// A view for picking a custom date and time to send a scheduled message at.
///
/// It sets a title and toolbar items, so it is shown inside a navigation container.
public struct ScheduledMessageCustomTimeView<Factory: ViewFactory>: View {
    @Injected(\.colors) private var colors
    @Injected(\.images) private var images
    @Injected(\.tokens) private var tokens

    @Environment(\.timeZone) private var timeZone

    @StateObject private var viewModel: ScheduledMessageCustomTimeViewModel

    private let factory: Factory
    private let preview: ScheduleMessagePreview
    private let title: String
    private let onDismiss: @MainActor () -> Void

    /// Creates the view.
    /// - Parameters:
    ///   - factory: The view factory to create the icon and the thumbnail of the message preview.
    ///   - viewModel: The view model providing the data. It is created once, when the view first appears.
    ///   - preview: The preview of the message.
    ///   - onDismiss: Dismisses the view.
    public init(
        factory: Factory,
        viewModel: @autoclosure @escaping () -> ScheduledMessageCustomTimeViewModel,
        preview: ScheduledMessagePreview,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        self.factory = factory
        preview = options.preview
        title = options.scheduledMessage == nil ? L10n.Composer.ScheduleMessage.title : L10n.ScheduledMessages.Reschedule.title
        onDismiss = options.onDismiss
        _viewModel = StateObject(
            wrappedValue: viewModel ?? ScheduledMessageCustomTimeViewModel(
                usage: options.usage,
                initialDate: options.scheduledMessage?.scheduledAt,
                validate: options.validate,
                onSchedule: options.onSchedule
            )
        )
    }

    public var body: some View {
        VStack(spacing: tokens.spacingMd) {
            previewView
            if let errorText = viewModel.errorText {
                NotificationView(style: .error, title: errorText)
                    .accessibilityIdentifier("ScheduledMessageCustomTimeError")
            }
            DatePicker(
                title,
                selection: $viewModel.date,
                in: viewModel.dateRange,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(GraphicalDatePickerStyle())
            .labelsHidden()
            .accentColor(Color(colors.accentPrimary))
            NotificationView(
                style: .info,
                title: viewModel.noteTitle(timeZone: timeZone),
                description: viewModel.noteDescription(timeZone: timeZone)
            )
        }
        .padding(.horizontal, tokens.spacingMd)
        .padding(.top, tokens.spacingXs)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarThemed {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: onDismiss) {
                    Image(uiImage: images.close)
                        .renderingMode(.template)
                        .foregroundColor(Color(colors.buttonSecondaryText))
                }
                .accessibilityLabel(Text(L10n.Alert.Actions.cancel))
                .accessibilityIdentifier("SheetHeaderCloseButton")
            }

            ToolbarItem(placement: .principal) {
                Text(title)
                    .font(fonts.bodyBold)
                    .foregroundColor(Color(colors.navigationBarTitle))
                    .accessibilityAddTraits(.isHeader)
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button { viewModel.confirm() } label: {
                    Image(uiImage: images.whiteCheckmark)
                        .customizable()
                        .frame(width: tokens.iconSizeMd, height: tokens.iconSizeMd)
                        .foregroundColor(Color(colors.buttonPrimaryTextOnAccent))
                }
                .modifier(factory.styles.makeToolbarConfirmActionModifier(options: .init()))
                .disabled(!viewModel.canConfirm)
                .accessibilityLabel(Text(title))
                .accessibilityIdentifier("SheetHeaderConfirmButton")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ScheduledMessageCustomTimeView")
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
