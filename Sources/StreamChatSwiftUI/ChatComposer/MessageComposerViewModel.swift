//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import AVFoundation
import Combine
import Photos
import StreamChat
import SwiftUI

/// View model for the `MessageComposerView`.
@MainActor open class MessageComposerViewModel: ObservableObject {
    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) var utils

    var attachmentsConverter = MessageAttachmentsConverter()

    /// The attachments added to the composer input view.
    @Published public var composerAssets = [ComposerAsset]() {
        didSet {
            if shouldDeleteDraftMessage(oldValue: oldValue) {
                deleteDraftMessage()
            }
        }
    }

    @Published public var pickerState: AttachmentPickerState = .photos
    
    @Published public private(set) var imageAssets: PHFetchResult<PHAsset>?

    @Published public var text = "" {
        didSet {
            validateEditedScheduledMessage()
            if text != "" {
                checkTypingSuggestions()
                if !isPopulatingDraft, !isEditingScheduledMessage {
                    channelController.sendKeystrokeEvent()
                }
            } else {
                // Mentions use `displayInfo == nil`, so clear any non-instant command
                // (not only commands with `isInstant == false`).
                // When a command is cleared here, `composerCommand` didSet clears suggestions;
                // otherwise clear them explicitly (instant command kept, or no command).
                let clearingCommand = composerCommand != nil
                    && composerCommand?.displayInfo?.isInstant != true
                if clearingCommand {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        composerCommand = nil
                    }
                } else {
                    clearComposerSuggestions()
                }
                selectedRangeLocation = 0
                clearMentions()

                if shouldDeleteDraftMessage(oldValue: oldValue) {
                    deleteDraftMessage()
                }
            }
        }
    }

    @Published public var selectedRangeLocation: Int = 0

    /// An helper property to store additional information of file/audio attachments.
    private var addedRemoteFileURLs: [URL: AnyAttachmentPayload] = [:]

    @Published public var addedVoiceRecordings = [AddedVoiceRecording]() {
        didSet {
            if shouldDeleteDraftMessage(oldValue: oldValue) {
                deleteDraftMessage()
            }
        }
    }

    @Published public var addedCustomAttachments = [CustomAttachment]() {
        didSet {
            if shouldDeleteDraftMessage(oldValue: oldValue) {
                deleteDraftMessage()
            }
        }
    }
    
    @Published public var pickerTypeState: PickerTypeState = .expanded(.none) {
        didSet {
            switch pickerTypeState {
            case let .expanded(attachmentPickerType):
                overlayShown = attachmentPickerType == .media || attachmentPickerType == .custom
                if attachmentPickerType == .instantCommands {
                    composerCommand = ComposerCommand(
                        id: "instantCommands",
                        typingSuggestion: TypingSuggestion.empty,
                        displayInfo: nil
                    )
                    showTypingSuggestions()
                } else {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        composerCommand = nil
                    }
                }
            }
        }
    }
    
    @Published public private(set) var overlayShown = false {
        didSet {
            if overlayShown == true {
                DispatchQueue.main.asyncAfter(deadline: .now()) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        resignFirstResponder()
                    }
                }
            }
        }
    }

    @Published public var composerCommand: ComposerCommand? {
        didSet {
            if oldValue?.id != composerCommand?.id &&
                composerCommand?.displayInfo?.isInstant == true {
                clearCommandText()
                composerAssets = []
                addedVoiceRecordings = []
                addedCustomAttachments = []
            }
            if oldValue != nil && composerCommand == nil {
                pickerTypeState = .expanded(.none)
                clearComposerSuggestions()
            }
        }
    }

    public var draftMessage: DraftMessage? {
        if let messageController {
            return messageController.message?.draftReply
        }
        return channelController.channel?.draftMessage
    }

    @Published public var filePickerShown = false
    @Published public var cameraPickerShown = false
    @Published public var errorShown = false
    @Published public var showReplyInChannel = false
    @Published public var suggestions = [String: Any]()
    @Published public var cooldownDuration: Int = 0
    @Published public var attachmentSizeExceeded: Bool = false
    @Published public var recordingState: VoiceRecordingState = .initial {
        didSet {
            if recordingState.isLockedOrStopped {
                pickerTypeState = .expanded(.none)
            }
        }
    }

    /// The current drag location during an active recording gesture.
    /// Kept separate from `recordingState` to avoid triggering full-view
    /// diffs on every pixel of finger movement.
    @Published public var recordingGestureLocation: CGPoint = .zero {
        didSet {
            guard recordingState.isRecording else { return }
            if recordingGestureLocation.y < VoiceRecordingConstants.lockMaxDistance {
                recordingState = .locked
                recordingGestureLocation = .zero
            } else if recordingGestureLocation.x < VoiceRecordingConstants.cancelMaxDistance {
                audioRecordingInfo = .initial
                recordingState = .initial
                recordingGestureLocation = .zero
                stopRecording()
            }
        }
    }
    
    @Published public var audioRecordingInfo = AudioRecordingInfo.initial
    @Published public var snackBarText: String?
    /// A Boolean value indicating whether the snack bar text is an error, which adds the error icon.
    public var snackBarShowsErrorIcon: Bool {
        snackBarText != nil && snackBarText == errorSnackBarText
    }

    // A snack bar shown later for something else replaces the text, so it has no icon.
    private var errorSnackBarText: String?
    @Published public private(set) var isSendingMessage = false

    public let channelController: ChatChannelController
    public var messageController: ChatMessageController?

    public let eventsController: EventsController
    public var quotedMessage: Binding<ChatMessage?>?
    public var editedMessage: Binding<ChatMessage?>?
    public var willSendMessage: (() -> Void)?

    /// When `true`, the next completed recording is automatically sent via `sendMessage()`.
    /// Set by `sendRecording()` and cleared once the send fires or an error occurs.
    var shouldSendOnRecordingFinish = false

    /// The asset URL the shared audio player is currently pointing at, if any.
    /// Updated through `AudioPlayingDelegate` so the composer can decide whether
    /// it owns the currently loaded asset (see `stopPreviewPlaybackIfNeeded`).
    var currentPlaybackURL: URL?

    public var waveformTargetSamples: Int = 100
    public internal(set) var pendingAudioRecording: AddedVoiceRecording?

    public var canSendPoll: Bool {
        channelController.channel?.config.pollsEnabled == true
            && channelController.channel?.canSendPoll == true
            && messageController == nil
            && !isEditingScheduledMessage
    }

    lazy var audioRecorder: AudioRecording = {
        let audioRecorder = utils.audioRecorder
        audioRecorder.subscribe(self)
        return audioRecorder
    }()
    
    lazy var audioAnalysisFactory: AudioAnalysisEngine? = try? .init(
        assetPropertiesLoader: StreamAssetPropertyLoader()
    )
    
    private var timer: Timer?

    private var isPopulatingDraft = false

    private var isSlowModeDisabled: Bool {
        channelController.channel?.ownCapabilities.contains("skip-slow-mode") == true || isEditingScheduledMessage
    }
    
    private var cancellables = Set<AnyCancellable>()
    /// Tracks the in-flight suggestions request so stale results can be discarded.
    private var suggestionsCancellable: AnyCancellable?
    // Its changes are published as changes of the view model, which forwards its scheduled message members to it.
    private(set) lazy var scheduledMessageHandler: ScheduledMessageComposerHandler = {
        let handler = ScheduledMessageComposerHandler(
            channelController: channelController,
            threadId: messageController?.messageId
        )
        handler.objectWillChange
            .sink { [weak self] in self?.objectWillChange.send() }
            .store(in: &cancellables)
        return handler
    }()

    public lazy var commandsHandler = utils
        .commandsConfig
        .makeCommandsHandler(
            with: channelController
        )

    public var instantCommands: [CommandHandler] {
        guard !isEditingScheduledMessage else { return [] }
        return commandsHandler.commands
            .compactMap { $0 as? InstantCommandsHandler }
            .first?
            .commands ?? []
    }
    
    public var mentionedUsers = Set<ChatUser>()

    /// The roles mentioned in the message (e.g. `@admin`).
    public var mentionedRoles = Set<String>()

    /// The user groups mentioned in the message (e.g. `@Dream Team`).
    public var mentionedGroups = [UserGroup]()

    /// Whether the message mentions the online members of the channel (`@here`).
    public var mentionsHere = false

    /// Whether the message mentions everyone in the channel (`@channel`).
    public var mentionsChannel = false
    
    var messageText: String {
        if let composerCommand,
           let displayInfo = composerCommand.displayInfo,
           displayInfo.isInstant == true {
            "\(composerCommand.id) \(text)"
        } else {
            adjustedText
        }
    }
    
    var adjustedText: String {
        utils.composerConfig.adjustMessageOnSend(text)
    }
    
    private var totalAttachmentsCount: Int {
        composerAssets.count + addedCustomAttachments.count
    }
    
    private var canAddAdditionalAttachments: Bool {
        totalAttachmentsCount < chatClient.config.maxAttachmentCountPerMessage
    }

    public init(
        channelController: ChatChannelController,
        messageController: ChatMessageController?,
        eventsController: EventsController? = nil,
        quotedMessage: Binding<ChatMessage?>? = nil,
        editedMessage: Binding<ChatMessage?>? = nil,
        willSendMessage: (() -> Void)? = nil
    ) {
        self.channelController = channelController
        self.messageController = messageController
        self.eventsController = eventsController ?? channelController.client.eventsController()
        self.quotedMessage = quotedMessage
        self.editedMessage = editedMessage
        self.willSendMessage = willSendMessage

        self.eventsController.delegate = self

        listenToCooldownUpdates()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onShowChannelSnackBar(_:)),
            name: .showChannelSnackBarNotification,
            object: nil
        )

        utils.audioPlayer.subscribe(self)
    }

    /// Appends the file to the attachments in the composer input view.
    ///
    /// Images and videos are added as media assets (with an inline thumbnail), the same
    /// way the camera and Photos pickers add them, so they render inline in the composer.
    /// Other files (and media that can't be read) are added as regular file attachments.
    public func addFileURLs(_ urls: [URL]) {
        for url in urls {
            guard canAddAttachment(with: url) else { continue }
            composerAssets.append(Self.composerAsset(fromPickedFileURL: url))
        }
    }

    /// Builds a media asset for an image or video picked from the Files/iCloud picker,
    /// mirroring `ImagePickerCoordinator`'s handling of camera-captured photos/videos.
    private static func composerAsset(fromPickedFileURL url: URL) -> ComposerAsset {
        _ = url.startAccessingSecurityScopedResource()

        switch AttachmentType(fileExtension: url.pathExtension) {
        case .image:
            if let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
                let scale = image.scale
                return .addedAsset(AddedAsset(
                    image: image,
                    id: UUID().uuidString,
                    url: url,
                    type: .image,
                    originalWidth: Double(image.size.width * scale),
                    originalHeight: Double(image.size.height * scale)
                ))
            }
        case .video:
            let asset = AVURLAsset(url: url, options: nil)
            let imageGenerator = AVAssetImageGenerator(asset: asset)
            imageGenerator.appliesPreferredTrackTransform = true
            if let cgImage = try? imageGenerator.copyCGImage(
                at: CMTimeMake(value: 0, timescale: 1),
                actualTime: nil
            ) {
                let duration = CMTimeGetSeconds(asset.duration)
                let naturalSize = asset.tracks(withMediaType: .video).first?.naturalSize ?? .zero
                return .addedAsset(AddedAsset(
                    image: UIImage(cgImage: cgImage),
                    id: UUID().uuidString,
                    url: url,
                    type: .video,
                    originalWidth: Double(naturalSize.width),
                    originalHeight: Double(naturalSize.height),
                    duration: duration.isFinite ? duration : nil
                ))
            }
        default:
            break
        }
        return .addedFile(url)
    }

    /// Populates the composer with the edited message.
    public func fillEditedMessage(_ editedMessage: ChatMessage?) {
        guard let message = editedMessage else {
            clearInputData()
            return
        }

        text = message.text
        mentionedUsers = message.mentionedUsers
        showReplyInChannel = message.showReplyInChannel
        selectedRangeLocation = message.text.count
        attachmentsConverter.attachmentsToAssets(message.allAttachments) { [weak self] assets in
            self?.updateComposerAssets(assets)
        }
    }

    /// Populates the draft message in the composer with the current controller's draft information.
    public func fillDraftMessage() {
        guard let draft = draftMessage else {
            return
        }

        isPopulatingDraft = true
        let message = ChatMessage(draft)
        text = message.text
        mentionedUsers = message.mentionedUsers
        quotedMessage?.wrappedValue = message.quotedMessage
        showReplyInChannel = message.showReplyInChannel
        selectedRangeLocation = message.text.count
        attachmentsConverter.attachmentsToAssets(message.allAttachments) { [weak self] assets in
            self?.updateComposerAssets(assets)
            self?.isPopulatingDraft = false
        }
    }

    /// Updates the draft message locally and on the server.
    public func updateDraftMessage(
        quotedMessage: ChatMessage?,
        isSilent: Bool = false,
        extraData: [String: RawJSON] = [:]
    ) {
        guard utils.messageListConfig.draftMessagesEnabled && hasContent && !scheduledMessageHandler.isFilledWithEditedMessage else {
            return
        }
        let mentionedUserIds = mentionedUsers.map(\.id)
        let availableCommands = channelController.channel?.config.commands ?? []
        let command = availableCommands.first { composerCommand?.id == "/\($0.name)" }

        guard isDraftUpdateNeeded(
            quotedMessageId: quotedMessage?.id,
            isSilent: isSilent,
            mentionedUserIds: mentionedUserIds,
            command: command?.name
        ) else {
            return
        }

        let attachments = try? convertAddedAssetsToPayloads()

        if let messageController {
            messageController.updateDraftReply(
                text: messageText,
                isSilent: isSilent,
                attachments: attachments ?? [],
                mentionedUserIds: mentionedUserIds,
                quotedMessageId: quotedMessage?.id,
                showReplyInChannel: showReplyInChannel,
                command: command,
                extraData: extraData
            )
            return
        }

        channelController.updateDraftMessage(
            text: messageText,
            isSilent: isSilent,
            attachments: attachments ?? [],
            mentionedUserIds: mentionedUserIds,
            quotedMessageId: quotedMessage?.id,
            command: command,
            extraData: extraData
        )
    }

    /// Compares the composer's current content against the existing draft
    /// (if any) to determine whether it actually needs to be saved again.
    private func isDraftUpdateNeeded(
        quotedMessageId: MessageId?,
        isSilent: Bool,
        mentionedUserIds: [UserId],
        command: String?
    ) -> Bool {
        guard let draftMessage else {
            return true
        }
        if messageText != draftMessage.text { return true }
        if isSilent != draftMessage.isSilent { return true }
        if showReplyInChannel != draftMessage.showReplyInChannel { return true }
        if quotedMessageId != draftMessage.quotedMessage?.id { return true }
        if command != draftMessage.command { return true }
        if Set(mentionedUserIds) != Set(draftMessage.mentionedUsers.map(\.id)) { return true }
        let currentAttachmentsCount = composerAssets.count + addedCustomAttachments.count + addedVoiceRecordings.count
        if currentAttachmentsCount != draftMessage.attachments.count { return true }
        return false
    }

    /// Deletes the draft message locally and on the server if it exists.
    public func deleteDraftMessage() {
        guard draftMessage != nil else {
            return
        }

        if let messageController {
            messageController.deleteDraftReply()
        } else {
            channelController.deleteDraftMessage()
        }
    }

    open func sendMessage(
        isSilent: Bool = false,
        skipPush: Bool = false,
        skipEnrichUrl: Bool = false,
        extraData: [String: RawJSON] = [:],
        completion: (@MainActor () -> Void)? = nil
    ) {
        if isEditingScheduledMessage {
            saveEditedScheduledMessage()
            return
        }
        guard !isSendingMessage else { return }
        isSendingMessage = true

        defer {
            checkChannelCooldown()
        }

        // Release the shared audio player's reference to any local voice recording
        // file we're about to upload. Otherwise the `AVPlayer` can keep playing
        // the local URL while `AttachmentQueueUploader` removes it after upload,
        // leaving a dangling asset that breaks playback of every voice message in
        // the message list.
        stopPreviewPlaybackIfNeeded()

        willSendMessage?()

        // Reset edited and quoted message on message finish send.
        // The reset is deferred to align with `clearText()`'s delayed `text = ""`
        // update. Otherwise, if the send/edit API completes before the deferred
        // text clear runs (common for optimistic local edits), we'd briefly
        // observe `editedMessage == nil` while `text` is still non-empty, which
        // makes the trailing composer button flash from ConfirmEdit → Send →
        // Mic instead of transitioning directly to the microphone.
        let completion: @MainActor () -> Void = { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.clearTextDelay) {
                self?.editedMessage?.wrappedValue = nil
                self?.quotedMessage?.wrappedValue = nil
            }
            completion?()
        }

        if let composerCommand, composerCommand.id != "instantCommands" {
            let commandId = composerCommand.id
            let commandText = text
            let commandDisplayName = composerCommand.displayInfo?.displayName ?? composerCommand.id
            commandsHandler.executeOnMessageSent(
                composerCommand: composerCommand
            ) { [weak self] error in
                if error == nil {
                    self?.showCommandSnackBar(commandId: commandId, text: commandText)
                }
                self?.clearInputData()
                completion()
            }
            ComposerAccessibilityAnnouncer.announce(
                L10n.Composer.Command.Sent.accessibilityAnnouncement(commandDisplayName)
            )

            if composerCommand.replacesMessageSent {
                return
            }
        }
        
        clearRemovedMentions()
        let mentionedUserIds = mentionedUsers.map(\.id)
        let mentionedRoles = Array(mentionedRoles)
        let mentionedGroupIds = mentionedGroups.map(\.id)
        let mentionsHere = mentionsHere
        let mentionsChannel = mentionsChannel
        
        if let editedMessage = self.editedMessage?.wrappedValue {
            edit(
                message: editedMessage,
                attachments: try? convertAddedAssetsToPayloads(),
                mentionedUserIds: mentionedUserIds,
                mentionedRoles: mentionedRoles,
                mentionedGroupIds: mentionedGroupIds,
                mentionsHere: mentionsHere,
                mentionsChannel: mentionsChannel,
                completion: completion
            )
            return
        }
        
        do {
            let attachments = try convertAddedAssetsToPayloads()
            if let messageController {
                messageController.createNewReply(
                    text: messageText,
                    attachments: attachments,
                    mentionedUserIds: mentionedUserIds,
                    mentionedHere: mentionsHere,
                    mentionedChannel: mentionsChannel,
                    mentionedGroupIds: mentionedGroupIds,
                    mentionedRoles: mentionedRoles,
                    showReplyInChannel: showReplyInChannel,
                    isSilent: isSilent,
                    quotedMessageId: quotedMessage?.wrappedValue?.id,
                    skipPush: skipPush,
                    skipEnrichUrl: skipEnrichUrl,
                    extraData: extraData
                ) { [weak self] in
                    switch $0 {
                    case .success:
                        completion()
                    case .failure:
                        self?.isSendingMessage = false
                        self?.errorShown = true
                    }
                }
            } else {
                channelController.createNewMessage(
                    text: messageText,
                    isSilent: isSilent,
                    attachments: attachments,
                    mentionedUserIds: mentionedUserIds,
                    mentionedHere: mentionsHere,
                    mentionedChannel: mentionsChannel,
                    mentionedGroupIds: mentionedGroupIds,
                    mentionedRoles: mentionedRoles,
                    quotedMessageId: quotedMessage?.wrappedValue?.id,
                    skipPush: skipPush,
                    skipEnrichUrl: skipEnrichUrl,
                    extraData: extraData
                ) { [weak self] in
                    switch $0 {
                    case .success:
                        completion()
                    case .failure:
                        self?.isSendingMessage = false
                        self?.errorShown = true
                    }
                }
            }

            clearInputData()
        } catch {
            isSendingMessage = false
            errorShown = true
        }
    }
    
    /// A Boolean value indicating whether the current user has capability to send messages.
    public var canSendMessage: Bool {
        channelController.channel?.canSendMessage ?? true
    }

    // MARK: - Scheduling

    /// A Boolean value indicating whether the view for picking when to send the message is shown.
    public var scheduledMessageComposerActionsShown: Bool {
        get { scheduledMessageHandler.actionsShown }
        set { scheduledMessageHandler.actionsShown = newValue }
    }

    /// A Boolean value indicating whether the view for picking a custom time is shown.
    public var scheduledMessageCustomTimeShown: Bool {
        get { scheduledMessageHandler.customTimeShown }
        set { scheduledMessageHandler.customTimeShown = newValue }
    }

    /// How many scheduled messages the current user has, and the limits of the app. It is read when
    /// `showScheduledMessageComposerActions()` is called.
    public var scheduledMessagesUsage: ScheduledMessagesUsage? {
        scheduledMessageHandler.usage
    }

    /// The preview of the message in the custom time view. It is kept while the view is shown, because the composer is
    /// cleared before the view is dismissed.
    public var scheduledMessagePreview: ScheduledMessagePreview {
        scheduledMessageHandler.preview
    }

    /// A Boolean value indicating whether the current user can schedule messages in the channel.
    public var canScheduleMessage: Bool {
        scheduledMessageHandler.canSchedule
    }

    /// The limit of scheduled messages that `scheduledMessagesUsage` has reached. `nil` when a message can be scheduled.
    public var reachedScheduledMessagesLimit: Int? {
        scheduledMessageHandler.reachedLimit
    }

    /// Shows the view for picking when the message in the composer is sent.
    ///
    /// When the message can't be scheduled, for example a slash command, the snack bar shows why and the view isn't
    /// shown. When the limit of scheduled messages is reached, the view is shown with its actions disabled.
    open func showScheduledMessageComposerActions() {
        channelController.validateForScheduling(
            text: messageText,
            quotedMessageId: quotedMessage?.wrappedValue?.id
        ) { [weak self] error in
            guard let self, let errorText = scheduledMessageHandler.showActions(validationError: error) else { return }
            showErrorSnackBar(errorText)
        }
    }

    /// Shows the view for picking a custom time.
    open func showScheduledMessageCustomTime() {
        scheduledMessageHandler.showCustomTime(
            text: messageText,
            assets: totalAddedAssets,
            repliedMessage: quotedMessage?.wrappedValue ?? messageController?.message
        )
    }

    /// Schedules the message in the composer to be sent at the given date.
    ///
    /// The message is first checked with the checks the SDK runs before it saves a scheduled message. When it can't be
    /// scheduled, the snack bar shows why. Otherwise it is saved on the device, and the composer is cleared without waiting for the server.
    /// A message the server fails to schedule stays with the scheduled messages of the channel as failed. Without a
    /// connection, the message is scheduled once connected, or sent right away when its time has passed.
    open func scheduleMessage(
        at date: Date,
        silent: Bool = false,
        skipPush: Bool = false,
        extraData: [String: RawJSON] = [:]
    ) {
        scheduleComposerMessage(at: date, silent: silent, skipPush: skipPush, extraData: extraData)
    }

    private func showErrorSnackBar(_ text: String) {
        errorSnackBarText = text
        snackBarText = text
    }

    /// A Boolean value indicating whether the composer has any type of content filled.
    public var hasContent: Bool {
        if let composerCommand,
           let handler = commandsHandler.commandHandler(for: composerCommand) {
            return handler
                .canBeExecuted(composerCommand: composerCommand)
        }
        
        return !composerAssets.isEmpty ||
            !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            !addedCustomAttachments.isEmpty ||
            !addedVoiceRecordings.isEmpty
    }
    
    /// The current state of the composer's input view.
    ///
    /// Determines which trailing control is rendered (send button, confirm-edit button,
    /// mic button, or slow-mode indicator) and is the single source of truth shared
    /// between `ComposerInputView`, `TrailingInputComposerView`, and
    /// `shouldShowRecordingGestureOverlay`.
    public var composerInputState: MessageComposerInputState {
        MessageComposerInputState(
            cooldownDuration: cooldownDuration,
            isEditingMessage: editedMessage?.wrappedValue != nil || isEditingScheduledMessage,
            isInstantCommandActive: composerCommand?.displayInfo?.isInstant == true,
            isVoiceRecordingEnabled: utils.composerConfig.isVoiceRecordingEnabled,
            hasContent: hasSubmittableContent,
            canSendMessage: canSendMessage
        )
    }

    // The check button of an edited scheduled message is enabled only when the message can be saved.
    var hasSubmittableContent: Bool {
        isEditingScheduledMessage ? canSaveEditedScheduledMessage : hasContent
    }

    /// Whether the voice recording gesture overlay should be active.
    ///
    /// Mirrors the visibility of the mic button: the overlay is only active while a
    /// recording is in progress, or while the composer state is `.allowAudioRecording`
    /// (voice recording enabled, no slow-mode cooldown, no edited message, no active
    /// instant command, no composer content, and the channel allows sending messages).
    /// Otherwise the invisible gesture would keep capturing taps and surface the
    /// "hold to record" tip without a visible mic.
    public var shouldShowRecordingGestureOverlay: Bool {
        if recordingState.isRecording { return true }
        guard recordingState == .initial else { return false }
        if case .allowAudioRecording = composerInputState, canSendMessage { return true }
        return false
    }

    public var sendInChannelShown: Bool {
        messageController != nil
    }

    // MARK: - Scheduled Message Edit

    /// The scheduled message edited in the composer. The composer clears it when the edit ends.
    ///
    /// Set it before the composer appears, which fills the composer with the message once, so each edit needs its own
    /// composer.
    public var editedScheduledMessage: Binding<ScheduledMessage?>? {
        get { scheduledMessageHandler.editedMessage }
        set { scheduledMessageHandler.editedMessage = newValue }
    }

    /// A Boolean value indicating whether the edited scheduled message was sent while it was edited, which disables
    /// saving it.
    public var editedScheduledMessageWasSent: Bool {
        scheduledMessageHandler.editedMessageWasSent
    }

    /// A Boolean value indicating whether the view for picking a new time for the edited scheduled message is shown.
    /// A failed message whose time has passed needs a new time.
    public var editedScheduledMessageTimeShown: Bool {
        get { scheduledMessageHandler.editedMessageTimeShown }
        set { scheduledMessageHandler.editedMessageTimeShown = newValue }
    }

    var editedScheduledMessageQuotedMessageId: MessageId? {
        scheduledMessageHandler.editedMessageQuotedMessageId
    }

    /// A Boolean value indicating whether the composer edits a scheduled message.
    public var isEditingScheduledMessage: Bool {
        scheduledMessageHandler.isEditing
    }

    /// The title above the edited message. `nil` uses the default title.
    public var editedMessageTitle: String? {
        scheduledMessageHandler.editedMessageTitle
    }

    var editedScheduledMessageAsMessage: Binding<ChatMessage?>? {
        scheduledMessageHandler.editedMessageAsMessage
    }

    /// A Boolean value indicating whether the edited scheduled message can be saved.
    ///
    /// It can't while it is sending, after it was sent, or when the SDK refuses it, for example while it quotes a
    /// deleted message or when its text is a command in a channel with commands.
    public var canSaveEditedScheduledMessage: Bool {
        scheduledMessageHandler.canSaveEditedMessage(hasContent: hasContent)
    }

    /// Fills the composer with the content of the edited scheduled message, once, so the changes are kept when the
    /// composer appears again.
    public func fillEditedScheduledMessage() {
        fillComposerWithEditedScheduledMessage()
    }

    /// Removes the quote from the edited scheduled message, for example when the quoted message was deleted.
    open func removeEditedScheduledMessageQuote() {
        scheduledMessageHandler.removeEditedMessageQuote()
        validateEditedScheduledMessage()
    }

    /// Saves the edited scheduled message and ends the edit, without waiting for the server. The SDK checks the edit on
    /// the device first, and an edit it refuses stays open with the reason in the snack bar.
    ///
    /// A message the server failed to send, or a failed one whose time has passed, needs a new time, so without
    /// `scheduledAt` the view for picking one opens instead. Its time is kept otherwise. Changes the server fails to save
    /// show the message as failed in the scheduled message list. A message that was already sent or deleted meanwhile is
    /// removed from it.
    open func saveEditedScheduledMessage(scheduledAt: Date? = nil) {
        saveComposerEditedScheduledMessage(scheduledAt: scheduledAt)
    }

    // MARK: - Scheduled Messages Banner

    // `nil` hides the banner.
    var scheduledMessagesBannerState: ScheduledMessagesBannerState? {
        // The voice recording lock floats where the banner is.
        showSuggestionsOverlay || !recordingState.showsComposer ? nil : scheduledMessageHandler.bannerState
    }

    /// A Boolean value indicating whether the scheduled message list opened from the banner is shown.
    public var scheduledMessageListShown: Bool {
        get { scheduledMessageHandler.listShown }
        set { scheduledMessageHandler.listShown = newValue }
    }

    func makeScheduledMessageListViewModel() -> ScheduledMessageListViewModel? {
        scheduledMessageHandler.makeListViewModel()
    }

    /// Shows the scheduled message list, which the banner opens.
    open func showScheduledMessageList() {
        scheduledMessageHandler.listShown = true
    }

    /// Called when the link of the banner is tapped. By default it removes the quote when the banner says the quoted
    /// message was deleted, and shows the scheduled message list otherwise.
    open func scheduledMessagesBannerLinkTapped() {
        // The view model's members are called, so that a subclass overriding them is asked.
        if scheduledMessagesBannerState == .quoteDeleted {
            removeEditedScheduledMessageQuote()
        } else {
            showScheduledMessageList()
        }
    }

    /// The title of the snack bar's action button, `nil` when the snack bar has no action.
    var snackBarActionTitle: String? {
        scheduledMessageHandler.snackBarActionTitle(for: snackBarText)
    }

    func snackBarActionTapped() {
        scheduledMessageHandler.jumpToSentMessage()
    }

    public var isDirectChannel: Bool {
        channelController.channel?.isDirectMessageChannel ?? false
    }
    
    public var showSuggestionsOverlay: Bool {
        guard !suggestions.isEmpty else { return false }

        if suggestions.keys.contains("mentions") {
            if let mentions = suggestions["mentions"] as? [MentionSuggestion], !mentions.isEmpty {
                return true
            }
            if let users = suggestions["mentions"] as? [ChatUser], !users.isEmpty {
                return true
            }
            return false
        }

        let commandAvailable = composerCommand != nil
        let configuredCommandsAvailable = channelController.channel?.config.commands.count ?? 0 > 0
        return commandAvailable && configuredCommandsAvailable
    }
    
    public func change(pickerState: AttachmentPickerState) {
        if pickerState != self.pickerState {
            self.pickerState = pickerState
        }
    }
    
    public func imageTapped(_ addedAsset: AddedAsset) {
        var found = false
        var newAssets = [ComposerAsset]()
        for composerAsset in composerAssets {
            switch composerAsset {
            case .addedAsset(let asset):
                if asset.id == addedAsset.id {
                    found = true
                } else {
                    newAssets.append(composerAsset)
                }
            case .addedFile:
                newAssets.append(composerAsset)
            }
        }
        if !found && canAddAttachment(with: addedAsset.url) {
            newAssets.append(.addedAsset(addedAsset))
        }
        composerAssets = newAssets
    }

    public func imagePasted(_ image: UIImage) {
        guard let imageURL = try? image.saveAsJpgToTemporaryUrl() else {
            log.error("Failed to write image to local temporary file")
            return
        }
        let scale = image.scale
        let addedImage = AddedAsset(
            image: image,
            id: UUID().uuidString,
            url: imageURL,
            type: .image,
            originalWidth: Double(image.size.width * scale),
            originalHeight: Double(image.size.height * scale)
        )
        composerAssets.append(.addedAsset(addedImage))
    }
    
    public func removeAttachment(with id: String) {
        if id.isURL, let url = URL(string: id) {
            let isFile = composerAssets.contains {
                if case .addedFile(let fileUrl) = $0 { return fileUrl == url }
                return false
            }
            if isFile {
                composerAssets.removeAll {
                    if case .addedFile(let fileUrl) = $0 { return fileUrl == url }
                    return false
                }
            } else {
                var addedRecordings = [AddedVoiceRecording]()
                for added in addedVoiceRecordings {
                    if added.url != url {
                        addedRecordings.append(added)
                    }
                }
                addedVoiceRecordings = addedRecordings
            }
        } else {
            composerAssets.removeAll {
                if case .addedAsset(let asset) = $0 { return asset.id == id }
                return false
            }
        }
    }
    
    public func cameraImageAdded(_ image: AddedAsset) {
        if canAddAttachment(with: image.url) {
            composerAssets.append(.addedAsset(image))
        }
        pickerState = .photos
    }

    public func isImageSelected(with id: String) -> Bool {
        composerAssets.contains {
            if case .addedAsset(let asset) = $0 { return asset.id == id }
            return false
        }
    }
    
    public func customAttachmentTapped(_ attachment: CustomAttachment) {
        var temp = [CustomAttachment]()
        var attachmentRemoved = false
        for existing in addedCustomAttachments {
            if existing.id != attachment.id {
                temp.append(existing)
            } else {
                attachmentRemoved = true
            }
        }
        
        if !attachmentRemoved && canAddAdditionalAttachments {
            temp.append(attachment)
        }
        
        addedCustomAttachments = temp
    }
    
    public func isCustomAttachmentSelected(_ attachment: CustomAttachment) -> Bool {
        for existing in addedCustomAttachments {
            if existing.id == attachment.id {
                return true
            }
        }
        
        return false
    }
    
    public func askForPhotosPermission() {
        PHPhotoLibrary.requestAuthorization { @Sendable [weak self] (status) in
            guard let self else { return }
            switch status {
            case .authorized, .limited:
                log.debug("Access to photos granted.")
                Task { @MainActor [weak self] in
                    self?.fetchAssets()
                }
            case .denied, .restricted, .notDetermined:
                Task { @MainActor [weak self] in
                    self?.imageAssets = PHFetchResult<PHAsset>()
                }
                log.debug("Access to photos is denied or not determined, showing the no permissions screen.")
            @unknown default:
                log.debug("Unknown authorization status.")
            }
        }
    }
    
    public func handleCommand(
        for text: Binding<String>,
        selectedRangeLocation: Binding<Int>,
        command: Binding<ComposerCommand?>,
        extraData: [String: Any]
    ) {
        let commandId = command.wrappedValue?.id
        commandsHandler.handleCommand(
            for: text,
            selectedRangeLocation: selectedRangeLocation,
            command: command,
            extraData: extraData
        )
        checkForMentionedUsers(
            commandId: commandId,
            extraData: extraData
        )
    }

    /// Converts all added assets to payloads.
    open func convertAddedAssetsToPayloads() throws -> [AnyAttachmentPayload] {
        try attachmentsConverter.assetsToPayloads(
            totalAddedAssets
        )
    }

    // MARK: - private

    private var totalAddedAssets: TotalAddedAssets {
        TotalAddedAssets(
            mediaAssets: composerAssets.compactMap {
                if case .addedAsset(let asset) = $0 { return asset }
                return nil
            },
            fileAssets: composerAssets.compactMap {
                if case .addedFile(let url) = $0 {
                    return FileAddedAsset(url: url, payload: addedRemoteFileURLs[url])
                }
                return nil
            },
            voiceAssets: addedVoiceRecordings,
            customAssets: addedCustomAttachments
        )
    }

    func updateComposerAssets(_ assets: TotalAddedAssets) {
        addedRemoteFileURLs = assets.fileAssets.reduce(into: [:]) { result, asset in
            result[asset.url] = asset.payload
        }
        addedVoiceRecordings = assets.voiceAssets
        addedCustomAttachments = assets.customAssets
        composerAssets = assets.mediaAssets.map { .addedAsset($0) }
            + assets.fileAssets.map { .addedFile($0.url) }
    }

    /// Checks if the previous value of the content in the composer was not empty and the current value is empty.
    private func shouldDeleteDraftMessage(oldValue: any Collection) -> Bool {
        !scheduledMessageHandler.isFilledWithEditedMessage && !oldValue.isEmpty && !hasContent
    }

    private func fetchAssets() {
        let fetchOptions = PHFetchOptions()
        let supportedTypes = utils.composerConfig.gallerySupportedTypes
        var predicate: NSPredicate?
        if supportedTypes == .images {
            predicate = NSPredicate(format: "mediaType = \(PHAssetMediaType.image.rawValue)")
        } else if supportedTypes == .videos {
            predicate = NSPredicate(format: "mediaType = \(PHAssetMediaType.video.rawValue)")
        }
        if let predicate {
            fetchOptions.predicate = predicate
        }
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        if let maxGalleryAssetsCount = utils.composerConfig.maxGalleryAssetsCount {
            fetchOptions.fetchLimit = maxGalleryAssetsCount
        }
        let assets = PHAsset.fetchAssets(with: fetchOptions)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self else { return }
            // Publishing a new fetch result invalidates every instantiated row in the
            // media picker grid, which is expensive for large libraries, so keep the
            // current one when the library content has not changed.
            if let current = imageAssets, Self.haveSameContent(current, assets) {
                return
            }
            imageAssets = assets
        }
    }

    static func haveSameContent(_ lhs: PHFetchResult<PHAsset>, _ rhs: PHFetchResult<PHAsset>) -> Bool {
        guard lhs.count == rhs.count else { return false }
        return lhs.firstObject?.localIdentifier == rhs.firstObject?.localIdentifier
            && lhs.lastObject?.localIdentifier == rhs.lastObject?.localIdentifier
    }

    public func checkForMentionedUsers(
        commandId: String?,
        extraData: [String: Any]
    ) {
        guard commandId == "mentions" else { return }

        if let suggestion = extraData["mentionSuggestion"] as? MentionSuggestion {
            switch suggestion.kind {
            case let userSuggestion as MentionSuggestion.User:
                mentionedUsers.insert(userSuggestion.user)
            case is MentionSuggestion.Here:
                mentionsHere = true
            case is MentionSuggestion.Channel:
                mentionsChannel = true
            case let roleSuggestion as MentionSuggestion.Role:
                mentionedRoles.insert(roleSuggestion.role.name)
            case let groupSuggestion as MentionSuggestion.Group:
                if !mentionedGroups.contains(where: { $0.id == groupSuggestion.group.id }) {
                    mentionedGroups.append(groupSuggestion.group)
                }
            default:
                break
            }
        } else if let user = extraData["chatUser"] as? ChatUser {
            mentionedUsers.insert(user)
        }
    }
    
    public func clearRemovedMentions() {
        for user in mentionedUsers where !text.contains("@\(user.mentionText)") {
            mentionedUsers.remove(user)
        }
        for role in mentionedRoles where !text.contains("@\(role)") {
            mentionedRoles.remove(role)
        }
        mentionedGroups.removeAll { !text.contains("@\($0.name)") }
        if mentionsHere, !text.contains("@\(L10n.Composer.Suggestions.Mentions.Here.text)") {
            mentionsHere = false
        }
        if mentionsChannel, !text.contains("@\(L10n.Composer.Suggestions.Mentions.Channel.text)") {
            mentionsChannel = false
        }
    }
    
    private func edit(
        message: ChatMessage,
        attachments: [AnyAttachmentPayload]?,
        mentionedUserIds: [UserId],
        mentionedRoles: [String],
        mentionedGroupIds: [String],
        mentionsHere: Bool,
        mentionsChannel: Bool,
        completion: @escaping @MainActor () -> Void
    ) {
        guard let channelId = channelController.channel?.cid else {
            return
        }
        let messageController = chatClient.messageController(
            cid: channelId,
            messageId: message.id
        )
        
        messageController.editMessage(
            text: adjustedText,
            attachments: attachments ?? [],
            mentionedUserIds: mentionedUserIds,
            mentionedHere: mentionsHere,
            mentionedChannel: mentionsChannel,
            mentionedGroupIds: mentionedGroupIds,
            mentionedRoles: mentionedRoles
        ) { [weak self] error in
            if error != nil {
                self?.isSendingMessage = false
                self?.errorShown = true
            } else {
                completion()
            }
        }

        clearInputData()
    }
    
    public func clearInputData() {
        composerAssets = []
        addedVoiceRecordings = []
        addedCustomAttachments = []
        withAnimation(.easeInOut(duration: 0.2)) {
            composerCommand = nil
        }
        clearMentions()
        clearText()
    }

    private func clearMentions() {
        mentionedUsers = Set<ChatUser>()
        mentionedRoles = Set<String>()
        mentionedGroups = [UserGroup]()
        mentionsHere = false
        mentionsChannel = false
    }

    private func showCommandSnackBar(commandId: String, text: String) {
        let username = text
            .replacingOccurrences(of: "@", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard !username.isEmpty else { return }

        switch commandId {
        case "/mute":
            snackBarText = L10n.Composer.Commands.Mute.confirmation(username)
        case "/unmute":
            snackBarText = L10n.Composer.Commands.Unmute.confirmation(username)
        default:
            break
        }
    }
    
    private func checkTypingSuggestions() {
        if composerCommand?.displayInfo?.isInstant == true {
            let typingSuggestion = TypingSuggestion(
                text: text,
                locationRange: NSRange(
                    location: 0,
                    length: selectedRangeLocation
                )
            )
            composerCommand?.typingSuggestion = typingSuggestion
            showTypingSuggestions()
            return
        }
        let command = commandsHandler.canHandleCommand(
            in: text,
            caretLocation: selectedRangeLocation
        )
        // A scheduled message can't have a command, so only mentions are suggested.
        let isCommand = text.hasPrefix(utils.commandsConfig.instantCommandsSymbol)
        composerCommand = isEditingScheduledMessage && isCommand ? nil : command
        
        showTypingSuggestions()
    }
    
    private func showTypingSuggestions() {
        suggestionsCancellable?.cancel()

        guard let composerCommand else {
            clearComposerSuggestions()
            return
        }

        // Capture the query that started this request so a slower, superseded
        // search cannot overwrite newer (or cleared) suggestions while deleting.
        let expectedCommandId = composerCommand.id
        let expectedTypingText = composerCommand.typingSuggestion.text

        suggestionsCancellable = commandsHandler.showSuggestions(for: composerCommand)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] suggestionInfo in
                    guard let self else { return }
                    guard self.composerCommand?.id == expectedCommandId,
                          self.composerCommand?.typingSuggestion.text == expectedTypingText else {
                        return
                    }
                    withAnimation {
                        self.suggestions[suggestionInfo.key] = suggestionInfo.value
                    }
                }
            )
    }

    private func clearComposerSuggestions() {
        suggestionsCancellable?.cancel()
        commandsHandler.clearSuggestions()
        withAnimation(.easeInOut(duration: 0.2)) {
            suggestions.removeAll()
        }
    }
    
    private func listenToCooldownUpdates() {
        channelController.channelChangePublisher.sink { [weak self] _ in
            self?.scheduledMessageHandler.updateBannerState()
            guard self?.isSlowModeDisabled == false else { return }
            self?.checkChannelCooldown()
        }
        .store(in: &cancellables)
    }

    public func checkChannelCooldown() {
        guard !isSlowModeDisabled else {
            cooldownDuration = 0
            timer?.invalidate()
            timer = nil
            return
        }

        let duration = channelController.currentCooldownTime()
        cooldownDuration = duration

        guard duration > 0 else {
            timer?.invalidate()
            timer = nil
            return
        }

        if timer == nil {
            timer = Timer.scheduledTimer(
                withTimeInterval: 1,
                repeats: true,
                block: { [weak self] _ in
                    Task { @MainActor in
                        guard let self else { return }
                        self.cooldownDuration = self.channelController.currentCooldownTime()
                        if self.cooldownDuration == 0 {
                            self.timer?.invalidate()
                            self.timer = nil
                        }
                    }
                }
            )
        }
    }
    
    /// Delay used when clearing `text` after sending/editing a message.
    ///
    /// Needed because autocompleting text from the keyboard updates `text` on
    /// the next runloop cycle and would otherwise override an immediate
    /// `text = ""` assignment. The send completion defers resetting
    /// `editedMessage`/`quotedMessage` by the same delay so the trailing
    /// composer button can transition directly to its post-send state
    /// (e.g. from ConfirmEdit to the microphone) without a visual flash.
    fileprivate static let clearTextDelay: TimeInterval = 0.1

    private func clearText() {
        // This is needed because of autocompleting text from the keyboard.
        // The update of the text is done in the next cycle, so it overrides
        // the setting of this value to empty string.
        // isSendingMessage is also reset here so the guard in sendMessage() stays
        // active for the full delay, preventing double-sends.
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.clearTextDelay) { [weak self] in
            self?.text = ""
            self?.isSendingMessage = false
        }
    }

    /// Same as clearText() but it just clears the command id.
    private func clearCommandText() {
        guard composerCommand != nil else { return }
        let currentText = text
        if let value = getValueOfCommand(currentText) {
            text = value
            return
        }
        text = ""
    }

    private func getValueOfCommand(_ currentText: String) -> String? {
        let pattern = "/\\S+\\s+(.*)"
        if let regex = try? NSRegularExpression(pattern: pattern) {
            let range = NSRange(currentText.startIndex..<currentText.endIndex, in: currentText)

            if let match = regex.firstMatch(in: currentText, range: range) {
                let valueRange = match.range(at: 1)

                if let range = Range(valueRange, in: currentText) {
                    return String(currentText[range])
                }
            }
        }
        return nil
    }

    private func canAddAttachment(with url: URL) -> Bool {
        if !canAddAdditionalAttachments {
            return false
        }
        
        return checkAttachmentSize(with: url)
    }
    
    public func updateAddedAssets(_ assets: [AddedAsset]) {
        composerAssets = assets.map { .addedAsset($0) }
    }
    
    private func checkAttachmentSize(with url: URL?) -> Bool {
        guard let url else { return true }
        
        _ = url.startAccessingSecurityScopedResource()
        
        do {
            let fileSize = try AttachmentFile(url: url).size
            let canAdd = fileSize <= chatClient.maxAttachmentSize(for: url, fallbackSize: utils.composerConfig.maxAttachmentSize)
            attachmentSizeExceeded = !canAdd
            return canAdd
        } catch {
            // If for some reason we can't access the file size, we delegate
            // the decision to the server.
            return true
        }
    }
    
    @objc
    private func applicationWillEnterForeground() {
        if (imageAssets?.count ?? 0) > 0 {
            fetchAssets()
        }
    }

    @objc
    private func onShowChannelSnackBar(_ notification: Notification) {
        if let text = notification.object as? String {
            snackBarText = text
        }
    }

    private func scheduleComposerMessage(at date: Date, silent: Bool, skipPush: Bool, extraData: [String: RawJSON]) {
        guard !isSendingMessage else { return }
        isSendingMessage = true
        channelController.validateForScheduling(
            text: messageText,
            quotedMessageId: quotedMessage?.wrappedValue?.id,
            scheduledAt: date
        ) { [weak self] error in
            guard let self else { return }
            if let error {
                failScheduling(error)
            } else {
                scheduleValidatedMessage(at: date, silent: silent, skipPush: skipPush, extraData: extraData)
            }
        }
    }

    private func scheduleValidatedMessage(at date: Date, silent: Bool, skipPush: Bool, extraData: [String: RawJSON]) {
        stopPreviewPlaybackIfNeeded()
        clearRemovedMentions()
        let attachments: [AnyAttachmentPayload]
        do {
            attachments = try convertAddedAssetsToPayloads()
        } catch {
            failScheduling(error)
            return
        }

        if let messageController {
            messageController.scheduleReply(
                text: messageText,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                showReplyInChannel: showReplyInChannel,
                silent: silent,
                quotedMessageId: quotedMessage?.wrappedValue?.id,
                skipPush: skipPush,
                scheduledAt: date,
                extraData: extraData
            )
        } else {
            channelController.scheduleMessage(
                text: messageText,
                silent: silent,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                quotedMessageId: quotedMessage?.wrappedValue?.id,
                skipPush: skipPush,
                scheduledAt: date,
                extraData: extraData
            )
        }

        scheduledMessageHandler.messageScheduled(at: date)
        clearInputData()
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.clearTextDelay) { [weak self] in
            self?.quotedMessage?.wrappedValue = nil
        }
    }

    private func failScheduling(_ error: Error) {
        isSendingMessage = false
        showErrorSnackBar(scheduledMessageHandler.schedulingFailed(error))
    }

    private func showScheduledMessageNotice(_ notice: ScheduledMessageComposerHandler.EventNotice) {
        switch notice {
        case .sent:
            // Messages that were due while offline are sent one after another.
            guard snackBarText != L10n.Composer.ScheduledMessagesBanner.sent else { return }
            snackBarText = L10n.Composer.ScheduledMessagesBanner.sent
            ComposerAccessibilityAnnouncer.announce(L10n.Composer.ScheduledMessagesBanner.sent)
        case .editedMessageSent:
            showErrorSnackBar(L10n.Composer.ScheduleMessage.Error.alreadySent)
        }
    }

    private func fillComposerWithEditedScheduledMessage() {
        guard let scheduledMessage = scheduledMessageHandler.beginFillingEditedMessage() else { return }
        let message = scheduledMessage.message
        text = message.text
        mentionedUsers = message.mentionedUsers
        mentionedRoles = Set(message.mentionedRoles)
        mentionedGroups = Array(message.mentionedGroups)
        mentionsHere = message.mentionedHere
        mentionsChannel = message.mentionedChannel
        showReplyInChannel = message.showReplyInChannel
        selectedRangeLocation = message.text.count
        attachmentsConverter.attachmentsToAssets(message.allAttachments) { [weak self] assets in
            self?.updateComposerAssets(assets)
            self?.scheduledMessageHandler.editedMessageAttachmentsLoaded()
        }
    }

    // The SDK checks the edit like saving it, so saving is disabled with the reason shown before any request.
    private func validateEditedScheduledMessage() {
        guard let id = editedScheduledMessage?.wrappedValue?.id else { return }
        channelController.validateForScheduling(
            text: messageText,
            quotedMessageId: editedScheduledMessageQuotedMessageId,
            editing: id
        ) { [weak self] error in
            guard let self, let errorText = scheduledMessageHandler.editedMessageValidated(error: error) else { return }
            showErrorSnackBar(errorText)
        }
    }

    private func saveComposerEditedScheduledMessage(scheduledAt: Date?) {
        guard let scheduledMessage = editedScheduledMessage?.wrappedValue,
              canSaveEditedScheduledMessage,
              !isSendingMessage else {
            // The message was sent or started sending while the time view was open. The composer shows why.
            editedScheduledMessageTimeShown = false
            return
        }
        if scheduledMessageHandler.needsNewTime(scheduledMessage, scheduledAt: scheduledAt) {
            scheduledMessageHandler.showEditedMessageTime(for: scheduledMessage, text: messageText, assets: totalAddedAssets)
            return
        }
        isSendingMessage = true
        channelController.validateForScheduling(
            text: messageText,
            quotedMessageId: editedScheduledMessageQuotedMessageId,
            scheduledAt: scheduledAt,
            editing: scheduledMessage.id
        ) { [weak self] error in
            guard let self else { return }
            if let error {
                isSendingMessage = false
                showErrorSnackBar(scheduledMessageHandler.editedMessageSaveFailed(error))
            } else {
                updateEditedScheduledMessage(scheduledMessage, scheduledAt: scheduledAt)
            }
        }
    }

    private func updateEditedScheduledMessage(_ scheduledMessage: ScheduledMessage, scheduledAt: Date?) {
        stopPreviewPlaybackIfNeeded()
        clearRemovedMentions()
        let attachments: [AnyAttachmentPayload]
        do {
            attachments = try convertAddedAssetsToPayloads()
        } catch {
            failScheduling(error)
            return
        }

        let message = scheduledMessage.message
        if let messageController {
            messageController.updateScheduledReply(
                id: scheduledMessage.id,
                text: messageText,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                showReplyInChannel: showReplyInChannel,
                silent: message.isSilent,
                quotedMessageId: editedScheduledMessageQuotedMessageId,
                scheduledAt: scheduledAt,
                extraData: message.extraData
            )
        } else {
            channelController.updateScheduledMessage(
                id: scheduledMessage.id,
                text: messageText,
                silent: message.isSilent,
                attachments: attachments,
                mentionedUserIds: mentionedUsers.map(\.id),
                mentionedHere: mentionsHere,
                mentionedChannel: mentionsChannel,
                mentionedGroupIds: mentionedGroups.map(\.id),
                mentionedRoles: Array(mentionedRoles),
                quotedMessageId: editedScheduledMessageQuotedMessageId,
                scheduledAt: scheduledAt,
                extraData: message.extraData
            )
        }
        clearInputData()
        scheduledMessageHandler.editedMessageSaved()
    }
}

extension MessageComposerViewModel: EventsControllerDelegate {
    public func eventsController(_ controller: EventsController, didReceiveEvent event: any Event) {
        if let notice = scheduledMessageHandler.eventReceived(event) {
            showScheduledMessageNotice(notice)
        }
        if let event = event as? DraftUpdatedEvent, !isEditingScheduledMessage {
            let isFromSameThread = messageController?.messageId == event.draftMessage.threadId
            let isFromSameChannel = channelController.cid == event.cid && messageController == nil
            if isFromSameThread || isFromSameChannel {
                fillDraftMessage()
            }
        }
    }
}

// The total assets added to the composer.
final class TotalAddedAssets {
    // Image and Video Assets.
    var mediaAssets: [AddedAsset] = []
    // File Assets.
    var fileAssets: [FileAddedAsset] = []
    // Voice Assets.
    var voiceAssets: [AddedVoiceRecording] = []
    // Custom Assets.
    var customAssets: [CustomAttachment] = []
    
    init(
        mediaAssets: [AddedAsset] = [],
        fileAssets: [FileAddedAsset] = [],
        voiceAssets: [AddedVoiceRecording] = [],
        customAssets: [CustomAttachment] = []
    ) {
        self.mediaAssets = mediaAssets
        self.fileAssets = fileAssets
        self.voiceAssets = voiceAssets
        self.customAssets = customAssets
    }
}

// A asset containing file or audio information.
// If it has a payload, it means that the attachment is already uploaded to the server.
final class FileAddedAsset {
    var url: URL
    var payload: AnyAttachmentPayload?

    init(url: URL, payload: AnyAttachmentPayload? = nil) {
        self.url = url
        self.payload = payload
    }
}

// The converter responsible to map attachments to assets and vice versa.
@MainActor class MessageAttachmentsConverter {
    @Injected(\.chatClient) private var chatClient
    @Injected(\.utils) var utils

    /// Converts the added assets to payloads.
    func assetsToPayloads(_ assets: TotalAddedAssets) throws -> [AnyAttachmentPayload] {
        let mediaAssets = assets.mediaAssets
        let fileAssets = assets.fileAssets
        let voiceAssets = assets.voiceAssets
        let customAssets = assets.customAssets

        var attachments = try mediaAssets.map { try $0.toAttachmentPayload() }
        attachments += try fileAssets.map { file in
            _ = file.url.startAccessingSecurityScopedResource()
            if let uploadedPayload = file.payload {
                return uploadedPayload
            }
            let attachmentType = AttachmentType(fileExtension: file.url.pathExtension)
            return try AnyAttachmentPayload(localFileURL: file.url, attachmentType: attachmentType)
        }
        attachments += try voiceAssets.map { recording in
            _ = recording.url.startAccessingSecurityScopedResource()
            var localMetadata = AnyAttachmentLocalMetadata()
            localMetadata.duration = recording.duration
            localMetadata.waveformData = recording.waveform
            return try AnyAttachmentPayload(
                localFileURL: recording.url,
                attachmentType: .voiceRecording,
                localMetadata: localMetadata
            )
        }

        attachments += customAssets.map { attachment in
            attachment.content
        }
        return attachments
    }

    /// Converts the attachments to assets asynchronously.
    func attachmentsToAssets(
        _ attachments: [AnyChatMessageAttachment],
        completion: @escaping @MainActor (TotalAddedAssets) -> Void
    ) {
        let group = DispatchGroup()
        attachmentsToAssets(attachments, with: group, completion: completion)
    }

    /// Converts the attachments to assets asynchronously or synchronously,
    /// depending if a DispatchGroup is provided or not.
    ///
    /// For the most part, a DispatchGroup should always be used.
    /// The synchronously version is mostly used for testing at the moment.
    func attachmentsToAssets(
        _ attachments: [AnyChatMessageAttachment],
        with group: DispatchGroup?,
        completion: @escaping @MainActor (TotalAddedAssets) -> Void
    ) {
        nonisolated(unsafe) let addedAssets = TotalAddedAssets()

        for attachment in attachments {
            group?.enter()

            switch attachment.type {
            case .image:
                imageAttachmentToAddedAsset(attachment) { asset in
                    guard let addedAsset = asset else {
                        group?.leave()
                        return
                    }
                    addedAssets.mediaAssets.append(addedAsset)
                    group?.leave()
                }
            case .video:
                guard let asset = videoAttachmentToAddedAsset(attachment) else { break }
                addedAssets.mediaAssets.append(asset)
                group?.leave()
            case .file:
                guard let fileAsset = fileAttachmentToAddedAsset(attachment) else { break }
                addedAssets.fileAssets.append(fileAsset)
                group?.leave()
            case .audio:
                guard let fileAsset = audioAttachmentToAddedAsset(attachment) else { break }
                addedAssets.fileAssets.append(fileAsset)
                group?.leave()
            case .voiceRecording:
                if let addedVoiceRecording = attachment.toAddedVoiceRecording() {
                    addedAssets.voiceAssets.append(addedVoiceRecording)
                }
                group?.leave()
            case .linkPreview, .giphy, .unknown:
                break
            default:
                guard let customAttachment = customAttachmentToAddedAsset(attachment) else { break }
                addedAssets.customAssets.append(customAttachment)
                group?.leave()
            }
        }

        if let group {
            group.notify(queue: .main) {
                StreamConcurrency.onMain {
                    completion(addedAssets)
                }
            }
        } else {
            StreamConcurrency.onMain {
                completion(addedAssets)
            }
        }
    }

    private func fileAttachmentToAddedAsset(
        _ attachment: AnyChatMessageAttachment
    ) -> FileAddedAsset? {
        guard let filePayload = attachment.attachment(payloadType: FileAttachmentPayload.self) else {
            return nil
        }
        if let localUrl = attachment.uploadingState?.localFileURL {
            return FileAddedAsset(url: localUrl)
        }
        return FileAddedAsset(
            url: filePayload.assetURL,
            payload: AnyAttachmentPayload(payload: filePayload.payload)
        )
    }

    private func audioAttachmentToAddedAsset(
        _ attachment: AnyChatMessageAttachment
    ) -> FileAddedAsset? {
        guard let audioPayload = attachment.attachment(payloadType: AudioAttachmentPayload.self) else {
            return nil
        }
        if let localUrl = attachment.uploadingState?.localFileURL {
            return FileAddedAsset(url: localUrl)
        }
        return FileAddedAsset(
            url: audioPayload.audioURL,
            payload: AnyAttachmentPayload(payload: audioPayload.payload)
        )
    }

    private func videoAttachmentToAddedAsset(
        _ attachment: AnyChatMessageAttachment
    ) -> AddedAsset? {
        guard let videoAttachment = attachment.attachment(payloadType: VideoAttachmentPayload.self) else {
            return nil
        }
        guard let thumbnail = attachment.imageThumbnail(for: videoAttachment.payload) else {
            return nil
        }

        if let localUrl = attachment.uploadingState?.localFileURL {
            return AddedAsset(
                image: thumbnail,
                id: videoAttachment.id.rawValue,
                url: localUrl,
                type: .video,
                extraData: videoAttachment.extraData ?? [:],
                originalWidth: videoAttachment.originalWidth,
                originalHeight: videoAttachment.originalHeight,
                duration: videoAttachment.duration,
                payload: nil
            )
        }

        return AddedAsset(
            image: thumbnail,
            id: videoAttachment.id.rawValue,
            url: videoAttachment.videoURL,
            type: .video,
            extraData: videoAttachment.extraData ?? [:],
            originalWidth: videoAttachment.originalWidth,
            originalHeight: videoAttachment.originalHeight,
            duration: videoAttachment.duration,
            payload: videoAttachment.payload
        )
    }

    private func imageAttachmentToAddedAsset(
        _ attachment: AnyChatMessageAttachment,
        completion: @escaping @Sendable (AddedAsset?) -> Void
    ) {
        guard let imageAttachment = attachment.attachment(payloadType: ImageAttachmentPayload.self) else {
            return completion(nil)
        }

        if let localFileUrl = attachment.uploadingState?.localFileURL,
           let imageData = try? Data(contentsOf: localFileUrl),
           let image = UIImage(data: imageData) {
            let imageAsset = AddedAsset(
                image: image,
                id: imageAttachment.id.rawValue,
                url: localFileUrl,
                type: .image,
                extraData: imageAttachment.extraData ?? [:],
                originalWidth: imageAttachment.originalWidth,
                originalHeight: imageAttachment.originalHeight,
                payload: nil
            )
            completion(imageAsset)
            return
        }

        utils.mediaLoader.loadImage(
            url: imageAttachment.imageURL
        ) { result in
            if let image = (try? result.get())?.image {
                let imageAsset = AddedAsset(
                    image: image,
                    id: imageAttachment.id.rawValue,
                    url: imageAttachment.imageURL,
                    type: .image,
                    extraData: imageAttachment.extraData ?? [:],
                    originalWidth: imageAttachment.originalWidth,
                    originalHeight: imageAttachment.originalHeight,
                    payload: imageAttachment.payload
                )
                completion(imageAsset)
                return
            }
            completion(nil)
        }
    }

    private func customAttachmentToAddedAsset(
        _ attachment: AnyChatMessageAttachment
    ) -> CustomAttachment? {
        guard let anyAttachmentPayload = [attachment].toAnyAttachmentPayload().first else {
            return nil
        }
        return CustomAttachment(
            id: attachment.id.rawValue,
            content: anyAttachmentPayload
        )
    }
}
