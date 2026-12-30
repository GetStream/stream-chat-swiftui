//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import SwiftUI

/// Main view for the message composer.
public struct MessageComposerView<Factory: ViewFactory>: View, KeyboardReadable {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.utils) private var utils
    @Injected(\.tokens) private var tokens

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    // Initial popup size, before the keyboard is shown.
    @State private var popupSize: CGFloat = 350
    @State private var composerHeight: CGFloat = 0
    @State private var keyboardShown = false
    @State private var editedMessageWillShow = false
    @State private var scheduledMessagesBannerOpacity = 0.0

    private var factory: Factory
    private var channelConfig: ChannelConfig?
    @Binding var quotedMessage: ChatMessage?
    @Binding var editedMessage: ChatMessage?
    @Binding private var editedScheduledMessage: ScheduledMessage?

    /// Height when recording is locked (shows full LockedView with controls).
    private let recordingViewHeight: CGFloat = 112

    // Short landscape screens (e.g. a folded iPhone Duo) can't fit the regular picker below the
    // navigation bar together with the composer.
    private var attachmentPickerHeight: CGFloat {
        verticalSizeClass == .compact ? min(popupSize, 220) : popupSize
    }

    public init(
        viewFactory: Factory,
        viewModel: MessageComposerViewModel? = nil,
        channelController: ChatChannelController,
        messageController: ChatMessageController? = nil,
        quotedMessage: Binding<ChatMessage?>,
        editedMessage: Binding<ChatMessage?>,
        editedScheduledMessage: Binding<ScheduledMessage?> = .constant(nil),
        didSaveScheduledMessage: (@MainActor () -> Void)? = nil,
        willSendMessage: @escaping () -> Void
    ) {
        factory = viewFactory
        channelConfig = channelController.channel?.config
        _viewModel = StateObject(
            wrappedValue: viewModel ?? ViewModelsFactory.makeMessageComposerViewModel(
                with: channelController,
                messageController: messageController,
                quotedMessage: quotedMessage,
                editedMessage: editedMessage,
                didSaveScheduledMessage: didSaveScheduledMessage,
                willSendMessage: willSendMessage
            )
        )
        _quotedMessage = quotedMessage
        _editedMessage = editedMessage
        _editedScheduledMessage = editedScheduledMessage
    }

    @StateObject var viewModel: MessageComposerViewModel

    private var showsLeadingComposer: Bool {
        viewModel.recordingState.showsComposer
            && viewModel.composerCommand?.displayInfo?.isInstant != true
    }

    private var isLockedOrStopped: Bool {
        viewModel.recordingState.isLockedOrStopped
    }

    private var showsRecordingOverlay: Bool {
        viewModel.recordingState.isRecording || isLockedOrStopped
    }

    public var body: some View {
        VStack(spacing: tokens.spacingSm) {
            HStack(alignment: .bottom, spacing: tokens.spacingXs) {
                factory.makeLeadingComposerView(
                    options: LeadingComposerViewOptions(
                        state: $viewModel.pickerTypeState,
                        channelConfig: channelConfig,
                        isCommandActive: viewModel.composerCommand?.displayInfo?.isInstant == true,
                        isAttachmentPickerAvailable: viewModel.isAttachmentPickerAvailable
                    )
                )
                .opacity(viewModel.recordingState.showsComposer ? 1 : 0)
                .frame(width: viewModel.recordingState.showsComposer ? nil : 0)
                .allowsHitTesting(viewModel.recordingState.showsComposer)
                .animation(.interactiveSpring(response: 0.32, dampingFraction: 0.88), value: showsLeadingComposer)

                factory.makeComposerInputView(
                    options: ComposerInputViewOptions(
                        channelController: viewModel.channelController,
                        text: $viewModel.text,
                        selectedRangeLocation: $viewModel.selectedRangeLocation,
                        command: $viewModel.composerCommand,
                        recordingState: $viewModel.recordingState,
                        recordingGestureLocation: $viewModel.recordingGestureLocation,
                        composerAssets: viewModel.composerAssets,
                        addedCustomAttachments: viewModel.addedCustomAttachments,
                        addedVoiceRecordings: viewModel.addedVoiceRecordings,
                        quotedMessage: $quotedMessage,
                        editedMessage: viewModel.editedScheduledMessageAsMessage ?? $editedMessage,
                        maxMessageLength: channelConfig?.maxMessageLength,
                        cooldownDuration: viewModel.cooldownDuration,
                        hasContent: viewModel.hasSubmittableContent,
                        canSendMessage: viewModel.canSendMessage,
                        canUploadFile: viewModel.canUploadFile,
                        audioRecordingInfo: viewModel.audioRecordingInfo,
                        pendingAudioRecordingURL: viewModel.pendingAudioRecording?.url,
                        onCustomAttachmentTap: viewModel.customAttachmentTapped(_:),
                        removeAttachmentWithId: viewModel.removeAttachment(with:),
                        sendMessage: { viewModel.sendMessage() },
                        onImagePasted: viewModel.imagePasted,
                        startRecording: viewModel.startRecording,
                        stopRecording: viewModel.stopRecording,
                        confirmRecording: viewModel.confirmRecording,
                        discardRecording: viewModel.discardRecording,
                        previewRecording: viewModel.previewRecording,
                        showRecordingTip: viewModel.showRecordingTip,
                        sendInChannelShown: viewModel.sendInChannelShown,
                        showReplyInChannel: $viewModel.showReplyInChannel,
                        onSendMessageLongPress: onSendMessageLongPress,
                        editingScheduledMessage: viewModel.isEditingScheduledMessage
                    )
                )
                .alert(isPresented: $viewModel.attachmentSizeExceeded) {
                    Alert(
                        title: Text(L10n.Attachment.MaxSize.title),
                        message: Text(L10n.Attachment.MaxSize.message),
                        dismissButton: .cancel(Text(L10n.Alert.Actions.ok))
                    )
                }

                factory.makeTrailingComposerView(
                    options: TrailingComposerViewOptions(
                        enabled: viewModel.hasSubmittableContent,
                        cooldownDuration: viewModel.cooldownDuration,
                        onTap: { viewModel.sendMessage() }
                    )
                )
                .alert(isPresented: $viewModel.errorShown) {
                    Alert.defaultErrorAlert
                }
                .opacity(viewModel.recordingState.showsComposer ? 1 : 0)
                .frame(width: viewModel.recordingState.showsComposer ? nil : 0)
                .animation(.easeInOut(duration: 0.25), value: viewModel.recordingState.showsComposer)
            }
            .animation(.composerVoiceRecordingSpring, value: viewModel.recordingState.showsComposer)
            .padding(.top, tokens.spacingMd)
            .padding(.horizontal, tokens.spacingMd)
            .overlay(
                ZStack {
                    if showsRecordingOverlay {
                        HStack {
                            Spacer()
                            VoiceRecordingLockView(
                                dragLocation: currentDragLocation,
                                isLocked: isLockedOrStopped
                            )
                            .offset(
                                y: isLockedOrStopped
                                    ? lockedLockOffset
                                    : lockViewOffset(for: currentDragLocation)
                            )
                            .animation(
                                .interactiveSpring(response: 0.35, dampingFraction: 0.8),
                                value: currentDragLocation
                            )
                        }
                        .padding(.trailing, tokens.spacingMd)
                        .animation(
                            .interactiveSpring(response: 0.4, dampingFraction: 0.85),
                            value: isLockedOrStopped
                        )
                        .transition(.opacity)
                    }

                    if viewModel.shouldShowRecordingGestureOverlay {
                        VoiceRecordingGestureOverlay(
                            recordingState: $viewModel.recordingState,
                            gestureLocation: $viewModel.recordingGestureLocation,
                            onRecordingStarted: viewModel.startRecording,
                            onGestureCompleted: viewModel.stopRecording,
                            onRecordingReleased: utils.composerConfig.isVoiceRecordingAutoSendEnabled
                                ? viewModel.sendRecording
                                : viewModel.saveRecording,
                            onRecordingCancelled: viewModel.discardRecording,
                            onShortTapDetected: viewModel.showRecordingTip
                        )
                    }
                }
                .animation(
                    .interactiveSpring(response: 0.4, dampingFraction: 0.85),
                    value: isLockedOrStopped
                )
            )

            factory.makeAttachmentPickerView(
                options: AttachmentPickerViewOptions(
                    attachmentPickerState: $viewModel.pickerState,
                    filePickerShown: $viewModel.filePickerShown,
                    cameraPickerShown: $viewModel.cameraPickerShown,
                    onFilesPicked: viewModel.addFileURLs,
                    onPickerStateChange: viewModel.change(pickerState:),
                    photoLibraryAssets: viewModel.imageAssets,
                    onAssetTap: viewModel.imageTapped(_:),
                    onCustomAttachmentTap: viewModel.customAttachmentTapped(_:),
                    isAssetSelected: viewModel.isImageSelected(with:),
                    addedCustomAttachments: viewModel.addedCustomAttachments,
                    cameraImageAdded: viewModel.cameraImageAdded(_:),
                    askForAssetsAccessPermissions: viewModel.askForPhotosPermission,
                    isDisplayed: viewModel.overlayShown,
                    height: viewModel.overlayShown ? attachmentPickerHeight : 0,
                    popupHeight: attachmentPickerHeight,
                    selectedAssetIds: viewModel.composerAssets.compactMap {
                        if case .addedAsset(let asset) = $0 { return asset.id }
                        return nil
                    },
                    channelController: viewModel.channelController,
                    messageController: viewModel.messageController,
                    canSendPoll: viewModel.canSendPoll,
                    canUploadFile: viewModel.canUploadFile,
                    instantCommands: viewModel.instantCommands,
                    onCommandSelected: { command in
                        viewModel.pickerTypeState = .expanded(.none)
                        viewModel.composerCommand = command
                        viewModel.handleCommand(
                            for: $viewModel.text,
                            selectedRangeLocation: $viewModel.selectedRangeLocation,
                            command: $viewModel.composerCommand,
                            extraData: ["instantCommand": command]
                        )
                        becomeFirstResponder()
                    }
                )
            )
            .offset(y: viewModel.overlayShown ? 0 : attachmentPickerHeight)
            .opacity(viewModel.overlayShown ? 1 : 0)
            .animation(.easeInOut(duration: 0.25))
        }
        .background(
            GeometryReader { proxy in
                let frame = proxy.frame(in: .local)
                let height = frame.height
                Color.clear.preference(key: HeightPreferenceKey.self, value: height)
            }
        )
        .onPreferenceChange(HeightPreferenceKey.self) { value in
            if let value, value != composerHeight {
                composerHeight = value
            }
        }
        .onReceive(keyboardWillChangePublisher) { visible in
            if visible && !keyboardShown {
                if viewModel.composerCommand == nil && !editedMessageWillShow {
                    DispatchQueue.main.async {
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            viewModel.pickerTypeState = .expanded(.none)
                        }
                    }
                } else if editedMessageWillShow {
                    // When editing a message, the keyboard will show.
                    // If the attachment picker is open, we should dismiss it.
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) {
                        viewModel.pickerTypeState = .expanded(.none)
                    }
                }
            }
            keyboardShown = visible
            editedMessageWillShow = false
        }
        .onReceive(keyboardHeight) { height in
            if height > 0 && height != popupSize {
                popupSize = height - bottomSafeArea
            }
        }
        
        .modifier(factory.styles.makeComposerViewModifier(options: ComposerViewModifierOptions()))
        .background(
            Group {
                if viewModel.showSuggestionsOverlay {
                    factory.makeSuggestionsContainerView(
                        options: SuggestionsContainerViewOptions(
                            suggestions: viewModel.suggestions,
                            handleCommand: { commandInfo in
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    viewModel.handleCommand(
                                        for: $viewModel.text,
                                        selectedRangeLocation: $viewModel.selectedRangeLocation,
                                        command: $viewModel.composerCommand,
                                        extraData: commandInfo
                                    )
                                }
                            }
                        )
                    )
                    .transition(.opacity.combined(with: .offset(y: 8)))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: viewModel.showSuggestionsOverlay)
            .offset(y: -composerHeight),
            alignment: .bottom
        )
        // The snack bar sits above the banner. Both hang from the top edge, because an offset by the measured
        // composer height lags behind the composer's animations.
        .overlay(
            VStack(spacing: 0) {
                Color.clear
                    .frame(height: 0)
                    .snackBar(
                        text: $viewModel.snackBarText,
                        icon: viewModel.snackBarIcon,
                        action: viewModel.snackBarAction,
                        bottomOffset: tokens.spacingMd
                    )
                scheduledMessagesBanner
            }
            .alignmentGuide(.top) { $0[.bottom] },
            alignment: .top
        )
        .background(scheduledMessageListNavigationLink)
        .sheet(item: $viewModel.scheduledMessageSheet) { sheet in
            scheduledMessageSheet(sheet)
        }
        .overlay(
            factory.styles.composerPlacement == .docked ? composerDivider : nil,
            alignment: .top
        )
        .onChange(of: editedMessage) { _ in
            viewModel.fillEditedMessage(editedMessage)
            if editedMessage != nil {
                becomeFirstResponder()
                editedMessageWillShow = true
            }
        }
        .onAppear(perform: {
            if editedScheduledMessage != nil, viewModel.editedScheduledMessage == nil {
                viewModel.editedScheduledMessage = $editedScheduledMessage
                viewModel.fillEditedScheduledMessage()
            }
            if viewModel.isEditingScheduledMessage {
                becomeFirstResponder()
            } else {
                viewModel.fillDraftMessage()
            }
        })
        .onDisappear(perform: {
            if editedMessage == nil {
                viewModel.updateDraftMessage(quotedMessage: quotedMessage)
            }
        })
        .onReceive(NotificationCenter.default.publisher(for: .commandsOverlayHiddenNotification)) { _ in
            guard utils.messageListConfig.hidesCommandsOverlayOnMessageListTap else {
                return
            }
            viewModel.composerCommand = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: .attachmentPickerHiddenNotification)) { _ in
            guard utils.messageListConfig.hidesAttachmentsPickersOnMessageListTap else {
                return
            }
            viewModel.pickerTypeState = .expanded(.none)
        }
        .preference(key: FloatingComposerHeightPreferenceKey.self, value: composerHeight)
        .accessibilityElement(children: .contain)
    }

    private static var initialLockOffset: CGFloat { -70 }

    private func lockViewOffset(for location: CGPoint) -> CGFloat {
        if location.y > 0 {
            return Self.initialLockOffset
        }

        // Interpolate to the final locked position so the drag endpoint and
        // locked resting position are identical (no vertical snap).
        let progress = min(1, -location.y / -VoiceRecordingConstants.lockMaxDistance)
        return Self.initialLockOffset + (lockedLockOffset - Self.initialLockOffset) * progress
    }

    private var currentDragLocation: CGPoint {
        viewModel.recordingGestureLocation
    }

    private var lockedLockOffset: CGFloat {
        let overlayCenterY = recordingViewHeight / 2
        let composerTopInset = tokens.spacingMd
        let desiredGapFromComposer = tokens.spacingMd * 2
        let lockRadius: CGFloat = 20
        let lockCenterY = composerTopInset - desiredGapFromComposer - lockRadius
        return lockCenterY - overlayCenterY
    }
    
    private var onSendMessageLongPress: (@MainActor () -> Void)? {
        guard viewModel.canScheduleMessage else { return nil }
        return { viewModel.showScheduledMessageComposerActions() }
    }

    @ViewBuilder private func scheduledMessageSheet(_ sheet: ScheduledMessageSheet) -> some View {
        switch sheet {
        case let .actions(usage, _):
            scheduledMessageComposerActionsSheet(usage: usage)
        case let .reschedule(message, time):
            scheduledMessageTimeSheet(
                time,
                scheduledMessage: message,
                onSchedule: { viewModel.saveEditedScheduledMessage(scheduledAt: $0) },
                onDismiss: { viewModel.scheduledMessageSheet = nil }
            )
        }
    }

    @ViewBuilder private func scheduledMessageComposerActionsSheet(usage: ScheduledMessagesUsage?) -> some View {
        if let channel = viewModel.channelController.channel {
            factory.makeScheduledMessageComposerActionsView(
                options: ScheduledMessageComposerActionsViewOptions(
                    channel: channel,
                    usage: usage,
                    actions: viewModel.scheduledMessageComposerActions(),
                    onDismiss: { viewModel.scheduledMessageSheet = nil }
                )
            )
            .sheet(item: $viewModel.scheduledMessageCustomTimeSheet) { time in
                scheduledMessageTimeSheet(
                    time,
                    onSchedule: { viewModel.scheduleMessage(at: $0) },
                    onDismiss: { viewModel.scheduledMessageCustomTimeSheet = nil }
                )
            }
        }
    }

    private func scheduledMessageTimeSheet(
        _ time: ScheduledMessageTimeSheet,
        scheduledMessage: ScheduledMessage? = nil,
        onSchedule: @escaping @MainActor (Date) -> Void,
        onDismiss: @escaping @MainActor () -> Void
    ) -> some View {
        factory.makeScheduledMessageCustomTimeView(
            options: ScheduledMessageCustomTimeViewOptions(
                channelController: viewModel.channelController,
                usage: time.usage,
                preview: time.preview,
                scheduledMessage: scheduledMessage,
                onSchedule: onSchedule,
                onDismiss: onDismiss
            )
        )
    }

    private var scheduledMessagesBanner: some View {
        let messages = viewModel.channelScheduledMessages
        let failedCount = messages.failedCount
        return VStack(spacing: 0) {
            if viewModel.canShowScheduledMessagesBanner {
                factory.makeScheduledMessagesBannerView(
                    options: ScheduledMessagesBannerViewOptions(
                        scheduledMessages: messages.scheduledMessages,
                        channelCount: messages.channelCount,
                        channelLimit: messages.channelLimit,
                        onTap: { viewModel.showScheduledMessageList() }
                    )
                )
                // VoiceOver reads overlays last, but the banner is above the input.
                .accessibilitySortPriority(1)
                .padding(.horizontal, tokens.spacingMd)
                .padding(.top, tokens.spacingXs)
                // The floating composer has the same padding above its input.
                .padding(.bottom, factory.styles.composerPlacement == .docked ? tokens.spacingMd : 0)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: ComposerBannerHeightPreferenceKey.self, value: proxy.size.height)
                    }
                )
                .opacity(scheduledMessagesBannerOpacity)
                .onAppear {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        scheduledMessagesBannerOpacity = 1
                    }
                }
                .onDisappear {
                    scheduledMessagesBannerOpacity = 0
                }
            }
        }
        .onChange(of: failedCount) { [failedCount] newCount in
            guard !viewModel.isEditingScheduledMessage, newCount > failedCount else { return }
            ComposerAccessibilityAnnouncer.announce(
                L10n.Composer.ScheduledMessagesBanner.failed(newCount)
            )
        }
    }

    private var scheduledMessageListNavigationLink: some View {
        NavigationLink(isActive: $viewModel.scheduledMessageListShown) {
            factory.makeScheduledMessageListView(
                options: ScheduledMessageListViewOptions(
                    channelController: viewModel.channelController,
                    parentMessageId: viewModel.scheduledMessageListParentMessageId
                )
            )
        } label: {
            EmptyView()
        }
        .opacity(0)
        .accessibilityHidden(true)
    }

    private var composerDivider: some View {
        Rectangle()
            .frame(width: nil, height: 1, alignment: .top)
            .foregroundColor(Color(colors.borderCoreDefault))
    }
}

/// View for the composer's input (text and media).
public struct ComposerInputView<Factory: ViewFactory>: View, KeyboardReadable {
    @Injected(\.colors) private var colors
    @Injected(\.fonts) private var fonts
    @Injected(\.images) private var images
    @Injected(\.utils) private var utils
    @Injected(\.tokens) private var tokens

    var factory: Factory
    var channelController: ChatChannelController
    @Binding var text: String
    @Binding var selectedRangeLocation: Int
    @Binding var command: ComposerCommand?
    @Binding var recordingState: VoiceRecordingState
    @Binding var recordingGestureLocation: CGPoint
    var composerAssets: [ComposerAsset]
    var addedCustomAttachments: [CustomAttachment]
    var addedVoiceRecordings: [AddedVoiceRecording]
    var quotedMessage: Binding<ChatMessage?>
    var editedMessage: Binding<ChatMessage?>
    var maxMessageLength: Int?
    var cooldownDuration: Int
    var hasContent: Bool
    var canSendMessage: Bool
    var canUploadFile: Bool
    var audioRecordingInfo: AudioRecordingInfo
    var pendingAudioRecordingURL: URL?
    var onCustomAttachmentTap: @MainActor (CustomAttachment) -> Void
    var removeAttachmentWithId: (String) -> Void
    var sendMessage: @MainActor () -> Void
    var onImagePasted: @MainActor (UIImage) -> Void
    var startRecording: @MainActor () -> Void
    var stopRecording: @MainActor () -> Void
    var confirmRecording: @MainActor () -> Void
    var discardRecording: @MainActor () -> Void
    var previewRecording: @MainActor () -> Void
    var showRecordingTip: @MainActor () -> Void
    var sendInChannelShown: Bool
    @Binding var showReplyInChannel: Bool
    var onSendMessageLongPress: (@MainActor () -> Void)?
    var editingScheduledMessage: Bool

    @State var textHeight: CGFloat = TextSizeConstants.defaultInputViewHeight
    /// Clearing the text updates `textHeight` with a delay, so an empty `text` alone does not mean that
    /// `textHeight` is the height of the placeholder.
    @State private var isPlaceholderHeight = true
    @State var keyboardShown = false

    public init(
        factory: Factory,
        channelController: ChatChannelController,
        text: Binding<String>,
        selectedRangeLocation: Binding<Int>,
        command: Binding<ComposerCommand?>,
        recordingState: Binding<VoiceRecordingState>,
        recordingGestureLocation: Binding<CGPoint>,
        composerAssets: [ComposerAsset],
        addedCustomAttachments: [CustomAttachment],
        addedVoiceRecordings: [AddedVoiceRecording],
        quotedMessage: Binding<ChatMessage?>,
        editedMessage: Binding<ChatMessage?>,
        maxMessageLength: Int? = nil,
        cooldownDuration: Int,
        hasContent: Bool,
        canSendMessage: Bool,
        canUploadFile: Bool = true,
        audioRecordingInfo: AudioRecordingInfo,
        pendingAudioRecordingURL: URL?,
        onCustomAttachmentTap: @escaping @MainActor (CustomAttachment) -> Void,
        removeAttachmentWithId: @escaping (String) -> Void,
        sendMessage: @escaping @MainActor () -> Void,
        onImagePasted: @escaping @MainActor (UIImage) -> Void,
        startRecording: @escaping @MainActor () -> Void,
        stopRecording: @escaping @MainActor () -> Void,
        confirmRecording: @escaping @MainActor () -> Void,
        discardRecording: @escaping @MainActor () -> Void,
        previewRecording: @escaping @MainActor () -> Void,
        showRecordingTip: @escaping @MainActor () -> Void,
        sendInChannelShown: Bool,
        showReplyInChannel: Binding<Bool>,
        onSendMessageLongPress: (@MainActor () -> Void)? = nil,
        editingScheduledMessage: Bool = false
    ) {
        self.factory = factory
        self.channelController = channelController
        self.addedVoiceRecordings = addedVoiceRecordings
        _text = text
        _selectedRangeLocation = selectedRangeLocation
        _command = command
        _recordingState = recordingState
        _recordingGestureLocation = recordingGestureLocation
        self.composerAssets = composerAssets
        self.addedCustomAttachments = addedCustomAttachments
        self.canSendMessage = canSendMessage
        self.canUploadFile = canUploadFile
        self.hasContent = hasContent
        self.audioRecordingInfo = audioRecordingInfo
        self.pendingAudioRecordingURL = pendingAudioRecordingURL
        self.quotedMessage = quotedMessage
        self.editedMessage = editedMessage
        self.maxMessageLength = maxMessageLength
        self.cooldownDuration = cooldownDuration
        self.onCustomAttachmentTap = onCustomAttachmentTap
        self.removeAttachmentWithId = removeAttachmentWithId
        self.sendMessage = sendMessage
        self.onImagePasted = onImagePasted
        self.startRecording = startRecording
        self.stopRecording = stopRecording
        self.confirmRecording = confirmRecording
        self.discardRecording = discardRecording
        self.previewRecording = previewRecording
        self.showRecordingTip = showRecordingTip
        self.sendInChannelShown = sendInChannelShown
        _showReplyInChannel = showReplyInChannel
        self.onSendMessageLongPress = onSendMessageLongPress
        self.editingScheduledMessage = editingScheduledMessage
    }

    var textFieldHeight: CGFloat {
        let minHeight: CGFloat = TextSizeConstants.minimumHeight
        let maxHeight: CGFloat = TextSizeConstants.maximumHeight

        if textHeight < minHeight {
            return minHeight
        }

        // The placeholder can exceed the maximum height, because it is not scrollable.
        let showsFullPlaceholder = text.isEmpty && isPlaceholderHeight
        if !showsFullPlaceholder, textHeight > maxHeight {
            return maxHeight
        }

        return textHeight
    }

    private var regularInputContent: some View {
        VStack(spacing: 0) {
            referenceMessageView

            attachmentsTray
                .padding(.top, tokens.spacingXs)
                .padding(.leading, tokens.spacingXs)

            inputView
                .padding(.leading, tokens.spacingXs)
        }
    }

    private var voiceRecordingContent: some View {
        factory.makeComposerVoiceRecordingInputView(
            options: ComposerVoiceRecordingInputViewOptions(
                recordingState: recordingState,
                audioRecordingInfo: audioRecordingInfo,
                pendingAudioRecordingURL: pendingAudioRecordingURL,
                gestureLocation: currentGestureLocation,
                stopRecording: stopRecording,
                confirmRecording: confirmRecording,
                discardRecording: discardRecording,
                previewRecording: previewRecording
            )
        )
    }

    private var currentGestureLocation: CGPoint {
        recordingGestureLocation
    }

    public var body: some View {
        ZStack(alignment: .bottomLeading) {
            if recordingState.showsComposer {
                regularInputContent
                    .transition(.opacity)
            } else {
                voiceRecordingContent
                    .transition(.opacity)
            }
        }
        .animation(.composerVoiceRecordingSpring, value: recordingState.showsComposer)
        .modifier(
            factory.styles.makeComposerInputViewModifier(
                options: .init(keyboardShown: keyboardShown)
            )
        )
        .onReceive(keyboardWillChangePublisher) { visible in
            keyboardShown = visible
        }
    }

    private var inputView: some View {
        HStack(alignment: .bottom) {
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: tokens.spacingXxs) {
                    if let command,
                       let displayInfo = command.displayInfo,
                       displayInfo.isInstant == true {
                        CommandChipView(
                            displayName: displayInfo.displayName,
                            onDismiss: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    self.command = nil
                                }
                            }
                        )
                        .padding(.leading, tokens.spacingXxs)
                        .padding(.bottom, tokens.spacingXs)
                    }

                    factory.makeComposerTextInputView(
                        options: ComposerTextInputViewOptions(
                            text: $text,
                            height: $textHeight,
                            selectedRangeLocation: $selectedRangeLocation,
                            placeholder: placeholderText,
                            editable: !isInputDisabled,
                            maxMessageLength: maxMessageLength,
                            currentHeight: textFieldHeight,
                            onImagePasted: onImagePasted
                        )
                    )
                    .accessibilityIdentifier("ComposerTextInputView")
                    .accessibilityElement(children: .contain)
                }
                .frame(height: textFieldHeight)
                .padding(.vertical, tokens.spacingXxs)
                .onChange(of: textHeight) { _ in
                    isPlaceholderHeight = text.isEmpty
                }

                if sendInChannelShown {
                    factory.makeSendInChannelView(
                        options: SendInChannelViewOptions(
                            showReplyInChannel: $showReplyInChannel
                        )
                    )
                }
            }

            factory.makeComposerInputTrailingView(
                options: .init(
                    text: $text,
                    recordingState: $recordingState,
                    composerCommand: $command,
                    composerInputState: composerInputState,
                    startRecording: startRecording,
                    stopRecording: stopRecording,
                    showRecordingTip: showRecordingTip,
                    sendMessage: sendMessage,
                    onSendMessageLongPress: onSendMessageLongPress
                )
            )
            .padding(.trailing, tokens.spacingXs)
            .padding(.bottom, tokens.spacingXs)
        }
    }

    private var referenceMessageView: some View {
        Group {
            if let editedMessage = editedMessage.wrappedValue {
                factory.makeComposerEditedMessageView(
                    options: .init(
                        editedMessage: editedMessage,
                        scheduled: editingScheduledMessage,
                        onDismiss: {
                            withAnimation {
                                self.editedMessage.wrappedValue = nil
                            }
                        }
                    )
                )
            } else if let quotedMessage = quotedMessage.wrappedValue {
                factory.makeComposerQuotedMessageView(
                    options: .init(
                        quotedMessage: quotedMessage,
                        onDismiss: {
                            withAnimation {
                                self.quotedMessage.wrappedValue = nil
                            }
                        }
                    )
                )
            }
        }
    }

    private var attachmentsTray: some View {
        Group {
            if !composerAssets.isEmpty {
                ComposerAttachmentsContainerView(
                    assets: composerAssets,
                    onDiscardAttachment: removeAttachmentWithId
                )
                .transition(.scale)
                .animation(.default, value: composerAssets.isEmpty)
            }

            if !addedVoiceRecordings.isEmpty {
                ComposerVoiceRecordingContainerView(
                    addedVoiceRecordings: addedVoiceRecordings,
                    onDiscardAttachment: removeAttachmentWithId
                )
                .padding(.top, tokens.spacingXxs)
                .padding(.leading, tokens.spacingXxs)
                .padding(.trailing, tokens.spacingSm)
            }

            if !addedCustomAttachments.isEmpty {
                factory.makeCustomAttachmentPreviewView(
                    options: CustomAttachmentPreviewViewOptions(
                        addedCustomAttachments: addedCustomAttachments,
                        onCustomAttachmentTap: onCustomAttachmentTap
                    )
                )
            }
        }
    }

    private var composerInputState: MessageComposerInputState {
        MessageComposerInputState(
            cooldownDuration: cooldownDuration,
            isEditingMessage: editedMessage.wrappedValue != nil,
            isInstantCommandActive: command?.displayInfo?.isInstant == true,
            isVoiceRecordingEnabled: utils.composerConfig.isVoiceRecordingEnabled && canUploadFile,
            hasContent: hasContent,
            canSendMessage: canSendMessage
        )
    }

    private var isInCooldown: Bool {
        cooldownDuration > 0
    }

    private var placeholderText: String {
        if isInCooldown {
            return L10n.Composer.Placeholder.slowMode(cooldownDuration)
        }

        if isChannelFrozen {
            return L10n.Composer.Placeholder.messageDisabled
        }

        if let command,
           let displayInfo = command.displayInfo,
           displayInfo.isInstant == true,
           let placeholder = displayInfo.placeholder {
            return placeholder
        }

        return L10n.Composer.Placeholder.message
    }

    private var isChannelFrozen: Bool {
        !canSendMessage
    }

    private var isInputDisabled: Bool {
        isInCooldown || isChannelFrozen || recordingState.isRecording || recordingState.isLockedOrStopped
    }
}

// MARK: - Notification Names

extension Notification.Name {
    /// Notification sent when the attachments picker should be hidden.
    static let attachmentPickerHiddenNotification = Notification.Name("attachmentPickerHiddenNotification")

    /// Notification sent when the commands overlay should be hidden.
    static let commandsOverlayHiddenNotification = Notification.Name("commandsOverlayHiddenNotification")
}
