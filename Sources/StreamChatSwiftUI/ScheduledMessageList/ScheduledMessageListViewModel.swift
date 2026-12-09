//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import UIKit

/// The view model of the `ScheduledMessageListView`.
@MainActor open class ScheduledMessageListViewModel: ObservableObject, ScheduledMessageListControllerDelegate, EventsControllerDelegate {
    enum ViewState: Equatable, Sendable {
        case loading
        // The list stays loaded when a search has no matches.
        case loaded
        case empty
        case failed
    }

    @Injected(\.chatClient) private var chatClient
    @Injected(\.images) private var images
    @Injected(\.utils) private var utils

    private let scheduledMessageListController: ScheduledMessageListController
    private lazy var eventsController = scheduledMessageListController.client.eventsController()
    private let parentMessageId: MessageId?
    private var hasStartedLoading = false
    private var isLoadingFirstPage = false
    private var actionPendingActionsDismissal: (@MainActor () -> Void)?
    private var scheduledMessageToDelete: ScheduledMessage?
    // The messages sent now from this list, whose result is reported by an event.
    private var sentNowIds = Set<String>()

    /// The scheduled messages matching `searchText`, in the order of the controller: pending ones first, then failed ones,
    /// each by the time they are sent. Search covers the loaded pages.
    @Published public var scheduledMessages = [ScheduledMessage]()

    /// The text to search the scheduled messages for. It is matched against the message text, the channel name and the
    /// names of the attachments.
    @Published public var searchText = "" {
        didSet { updateScheduledMessages() }
    }

    @Published var viewState = ViewState.loading

    @Published private(set) var isLoadingMoreScheduledMessages = false

    // The sheets close when their message leaves the list or starts sending.
    @Published var selectedScheduledMessage: ScheduledMessage?
    @Published var rescheduledScheduledMessage: ScheduledMessage?

    // The composer clears this when the edit ends.
    @Published var editedScheduledMessage: ScheduledMessage?
    private(set) var editedScheduledMessageChannelController: ChatChannelController?
    private(set) var editedScheduledMessageThreadController: ChatMessageController?

    // Rescheduling a failed message adds a pending message, so its picker needs usage.
    @Published private(set) var rescheduleUsage: ScheduledMessagesUsage?

    @Published var deleteConfirmationShown = false

    /// The current snack bar text. Set it to `nil` to dismiss the snack bar and clear its icon and spinner.
    @Published public var snackBarText: String? {
        didSet {
            guard snackBarText == nil else { return }
            snackBarIcon = nil
            snackBarShowsSpinner = false
        }
    }

    /// The icon shown in the current snack bar.
    @Published public var snackBarIcon: UIImage?

    @Published private(set) var snackBarShowsSpinner = false

    /// Creates a view model for the `ScheduledMessageListView`.
    ///
    /// - Parameters:
    ///   - scheduledMessageListController: A controller providing the scheduled messages. Its query decides
    ///   which ones are listed, for example the ones of a single channel. A controller listing all the scheduled
    ///   messages of the current user is created when `nil`.
    ///   - parentMessageId: The thread whose scheduled replies are listed. All the scheduled messages of the
    ///   controller are listed when `nil`.
    public init(scheduledMessageListController: ScheduledMessageListController? = nil, parentMessageId: MessageId? = nil) {
        self.scheduledMessageListController = scheduledMessageListController
            ?? InjectedValues[\.chatClient].scheduledMessageListController()
        self.parentMessageId = parentMessageId
    }

    func viewDidAppear() {
        guard !hasStartedLoading else { return }
        hasStartedLoading = true
        scheduledMessageListController.delegate = self
        eventsController.delegate = self
        loadScheduledMessages()
    }

    /// Loads the first page of the scheduled messages. Call it again to retry after a failure.
    public func loadScheduledMessages() {
        viewState = .loading
        isLoadingFirstPage = true
        updateScheduledMessages()
        scheduledMessageListController.synchronize { [weak self] error in
            self?.didLoadFirstPage(error: error)
        }
    }

    func didAppearScheduledMessage(_ scheduledMessage: ScheduledMessage) {
        guard let index = scheduledMessages.firstIndex(where: { $0.id == scheduledMessage.id }),
              index >= scheduledMessages.count - 5,
              // Stored messages are shown while the first page loads, and loading more would request it again.
              !isLoadingFirstPage,
              !isLoadingMoreScheduledMessages,
              !scheduledMessageListController.hasLoadedAllScheduledMessages else { return }
        isLoadingMoreScheduledMessages = true
        scheduledMessageListController.loadMoreScheduledMessages { [weak self] result in
            guard let self else { return }
            isLoadingMoreScheduledMessages = false
            if case .failure = result {
                showSnackBar(L10n.ScheduledMessages.Error.message, icon: images.snackBarError)
            }
        }
    }

    // MARK: - Actions

    /// Returns the actions of a scheduled message, shown when the message is tapped: editing it, rescheduling it,
    /// sending it now and deleting it.
    ///
    /// A failed message can be edited, rescheduled and deleted. A message whose attachments are uploading can only be
    /// deleted. A message which quotes a deleted message can be edited, where Remove quote takes the quote out, and
    /// deleted. The text of a message whose channel was deleted can be copied as well, unless it has no text. Editing and
    /// rescheduling are left out when the current user can't schedule messages in the channel, and editing while
    /// another scheduled message is edited. Override this method to return your own actions.
    open func actions(for scheduledMessage: ScheduledMessage) -> [ScheduledMessageListAction] {
        let delete = ScheduledMessageListAction(
            id: ScheduledMessageListActionId.delete,
            title: L10n.Alert.Actions.delete,
            icon: images.messageActionDelete,
            destructive: true
        ) { [weak self] in
            self?.delete(scheduledMessage)
        }
        if scheduledMessage.isUploadingAttachments {
            return [delete]
        }
        if scheduledMessage.isChannelDeleted {
            let copyText = ScheduledMessageListAction(
                id: ScheduledMessageListActionId.copyText,
                title: L10n.ScheduledMessages.Actions.copyText,
                icon: images.messageActionCopy
            ) { [weak self] in
                self?.copyText(of: scheduledMessage)
            }
            return scheduledMessage.message.text.isEmpty ? [delete] : [copyText, delete]
        }
        let edit = canEdit(scheduledMessage) ? ScheduledMessageListAction(
            id: ScheduledMessageListActionId.edit,
            title: L10n.ScheduledMessages.Actions.edit,
            icon: images.messageActionEdit
        ) { [weak self] in
            self?.edit(scheduledMessage)
        } : nil
        if scheduledMessage.quotesDeletedMessage {
            return [edit, delete].compactMap { $0 }
        }
        let reschedule = canReschedule(scheduledMessage) ? ScheduledMessageListAction(
            id: ScheduledMessageListActionId.reschedule,
            title: L10n.ScheduledMessages.Actions.reschedule,
            icon: images.messageActionReschedule
        ) { [weak self] in
            self?.reschedule(scheduledMessage)
        } : nil
        if scheduledMessage.status == .failed {
            return [edit, reschedule, delete].compactMap { $0 }
        }
        let sendNow = ScheduledMessageListAction(
            id: ScheduledMessageListActionId.sendNow,
            title: L10n.ScheduledMessages.Actions.sendNow,
            icon: images.composerSend
        ) { [weak self] in
            self?.sendNow(scheduledMessage)
        }
        return [edit, reschedule, sendNow, delete].compactMap { $0 }
    }

    /// Returns why a failed scheduled message wasn't sent, shown on its row, for example "This channel is frozen.".
    ///
    /// Override this method to return your own text.
    open func failureText(for scheduledMessage: ScheduledMessage) -> String {
        switch scheduledMessage.failure {
        case let .localDeviceFailedScheduling(failure):
            failure.reason == .attachmentUploadFailed
                ? L10n.ScheduledMessages.Failure.attachmentUploadFailed
                : L10n.ScheduledMessages.Failure.requestFailed
        case let .serverFailedPublishing(failure):
            failureText(for: failure.reason)
        case let .serverRejectedScheduling(rejection):
            failureText(for: rejection.reason)
        case nil:
            L10n.ScheduledMessages.Failure.generic
        }
    }

    /// Called when a scheduled message is tapped.
    ///
    /// By default it shows the actions of the message, which come from ``actions(for:)``. A message that is being sent
    /// can't be changed, and a snack bar says so.
    open func scheduledMessageTapped(_ scheduledMessage: ScheduledMessage) {
        if scheduledMessage.status == .sending {
            showSnackBar(L10n.ScheduledMessages.Snackbar.stillSending, showsSpinner: true)
        } else {
            selectedScheduledMessage = scheduledMessage
        }
    }

    func editedScheduledMessageSaved() {
        showSnackBar(L10n.ScheduledMessages.Snackbar.saved)
    }

    func actionsDismissed() {
        let action = actionPendingActionsDismissal
        actionPendingActionsDismissal = nil
        action?()
    }

    /// Sends a scheduled message right away. The view with the actions is dismissed first, and a snack bar tells when
    /// the message was sent. A message the server fails to send shows its failure in the list.
    open func sendNow(_ scheduledMessage: ScheduledMessage) {
        performAfterActionsDismissal { [weak self] in
            self?.scheduledMessageListController.sendScheduledMessageNow(id: scheduledMessage.id) { [weak self] error in
                guard let self else { return }
                switch error {
                case nil:
                    sentNowIds.insert(scheduledMessage.id)
                case is ClientError.ScheduledMessageDoesNotExist:
                    // The message already left the list.
                    break
                case let error?:
                    showActionError(error)
                }
            }
        }
    }

    /// Asks for confirmation to delete a scheduled message. The view with the actions is dismissed first.
    ///
    /// The message is deleted by `deleteConfirmed()`.
    open func delete(_ scheduledMessage: ScheduledMessage) {
        performAfterActionsDismissal { [weak self] in
            self?.scheduledMessageToDelete = scheduledMessage
            self?.deleteConfirmationShown = true
        }
    }

    /// The confirmation shown before a scheduled message is deleted.
    open var deleteConfirmation: ConfirmationPopup {
        let recipient = scheduledMessageToDelete?.channelName(currentUserId: chatClient.currentUserId)
        return ConfirmationPopup(
            title: L10n.ScheduledMessages.DeleteConfirmation.title,
            message: L10n.ScheduledMessages.DeleteConfirmation.message(recipient ?? ""),
            buttonTitle: L10n.Alert.Actions.delete
        )
    }

    /// Called when deleting a scheduled message is confirmed. Deletes the message, so it is never sent.
    open func deleteConfirmed() {
        guard let scheduledMessage = scheduledMessageToDelete else { return }
        scheduledMessageListController.deleteScheduledMessage(id: scheduledMessage.id) { [weak self] error in
            guard let self, let error else { return }
            if error is ClientError.ScheduledMessageIsBeingSent {
                showSnackBar(L10n.ScheduledMessages.Snackbar.stillSending, showsSpinner: true)
            } else if error is ClientError.ScheduledMessageAlreadySent {
                showSnackBar(L10n.ScheduledMessages.Snackbar.alreadySent)
            } else if !(error is ClientError.ScheduledMessageDoesNotExist) {
                // A message deleted on another device only leaves the list.
                showSnackBar(L10n.Alert.Error.title, icon: images.snackBarError)
            }
        }
    }

    /// Opens the composer for editing a scheduled message. The view with the actions is dismissed first.
    ///
    /// A channel which is not stored locally is loaded first. When loading it fails, a snack bar shows the error.
    open func edit(_ scheduledMessage: ScheduledMessage) {
        performWithLoadedChannel(of: scheduledMessage) { [weak self] controller, scheduledMessage in
            // An edit opened while the channel was loading stays.
            guard let self, editedScheduledMessage == nil else { return }
            editedScheduledMessageChannelController = controller
            editedScheduledMessageThreadController = threadController(of: scheduledMessage)
            editedScheduledMessage = scheduledMessage
        }
    }

    // The list can have messages of many channels. A controller is made only for the channel of the message the user
    // acts on. The factory keeps it, so the actions, the view for picking a new time and its checks share it.
    func channelController(of scheduledMessage: ScheduledMessage) -> ChatChannelController {
        utils.channelControllerFactory.makeChannelController(for: scheduledMessage.cid)
    }

    // The controller of the thread a scheduled reply is in, `nil` for a message in the channel.
    func threadController(of scheduledMessage: ScheduledMessage) -> ChatMessageController? {
        scheduledMessage.message.parentMessageId.map { chatClient.messageController(cid: scheduledMessage.cid, messageId: $0) }
    }

    // A channel which is not stored locally allows it. Rescheduling loads the channel and shows an error when it doesn't
    // allow scheduling messages.
    func canReschedule(_ scheduledMessage: ScheduledMessage) -> Bool {
        channelController(of: scheduledMessage).channel.map(\.canScheduleMessage) ?? true
    }

    // Editing needs the capability that rescheduling needs. Another edit would replace the open one and lose its changes.
    func canEdit(_ scheduledMessage: ScheduledMessage) -> Bool {
        canReschedule(scheduledMessage) && editedScheduledMessage == nil
    }

    /// Opens the view for picking a new time for a scheduled message. The view with the actions is dismissed first.
    ///
    /// A channel which is not stored locally is loaded first. When loading it fails, a snack bar shows the error.
    open func reschedule(_ scheduledMessage: ScheduledMessage) {
        performWithLoadedChannel(of: scheduledMessage) { [weak self] controller, scheduledMessage in
            guard scheduledMessage.status == .failed else {
                self?.rescheduleUsage = nil
                self?.rescheduledScheduledMessage = scheduledMessage
                return
            }
            controller.scheduledMessagesUsage { [weak self] result in
                self?.rescheduleUsage = try? result.get()
                self?.rescheduledScheduledMessage = scheduledMessage
            }
        }
    }

    /// The preview of the message shown while it is rescheduled: when it is scheduled for, and its text or attachments.
    open func reschedulePreview(for scheduledMessage: ScheduledMessage) -> ScheduledMessagePreview {
        let resolver = MessageAttachmentPreviewResolver(message: scheduledMessage.message)
        let date = utils.scheduledMessageDateFormatter.format(scheduledMessage.scheduledAt)
        return ScheduledMessagePreview(
            title: L10n.Composer.ScheduledMessagesBanner.scheduledFor(date),
            subtitle: scheduledMessage.contentText,
            icon: resolver.previewIcon,
            thumbnail: resolver.previewThumbnail
        )
    }

    /// Reschedules `rescheduledScheduledMessage` at the given date and dismisses the view for picking the time, without
    /// waiting for the server.
    ///
    /// Picking the time the message already has changes nothing. The server can't change a message it failed to send,
    /// so it is scheduled again as a new message, and the failed one is deleted. A message the server fails to reschedule
    /// is shown as failed in the list.
    open func rescheduleConfirmed(at date: Date) {
        guard let scheduledMessage = rescheduledScheduledMessage else { return }
        rescheduledScheduledMessage = nil
        if scheduledMessage.needsNewScheduledMessage {
            scheduleNewMessage(replacing: scheduledMessage, at: date)
            return
        }
        let isSameTime = date.roundedToMinute(.down) == scheduledMessage.scheduledAt.roundedToMinute(.down)
        if scheduledMessage.status != .failed, isSameTime {
            return
        }
        scheduledMessageListController.rescheduleMessage(id: scheduledMessage.id, scheduledAt: date)
    }

    /// Copies the text of a scheduled message to the pasteboard. The view with the actions is dismissed first.
    open func copyText(of scheduledMessage: ScheduledMessage) {
        performAfterActionsDismissal {
            UIPasteboard.general.string = scheduledMessage.message.text
        }
    }

    // MARK: - ScheduledMessageListControllerDelegate

    public func controller(
        _ controller: ScheduledMessageListController,
        didChangeScheduledMessages scheduledMessages: [ScheduledMessage]
    ) {
        updateScheduledMessages()
    }

    // MARK: - EventsControllerDelegate

    public func eventsController(_ controller: EventsController, didReceiveEvent event: any Event) {
        guard let event = event as? ScheduledMessageSentEvent, sentNowIds.remove(event.scheduledMessage.id) != nil else { return }
        showSnackBar(L10n.ScheduledMessages.Snackbar.sent)
    }

    // MARK: - Private

    private func scheduleNewMessage(replacing scheduledMessage: ScheduledMessage, at date: Date) {
        let message = scheduledMessage.message
        let attachments = message.allAttachments.toAnyAttachmentPayload()
        let completion: @MainActor (Result<ScheduledMessage, Error>) -> Void = { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                // A failed delete leaves the failed message in the list, where it can be deleted again.
                scheduledMessageListController.deleteScheduledMessage(id: scheduledMessage.id)
            case let .failure(error):
                showActionError(error)
            }
        }
        if let threadController = threadController(of: scheduledMessage) {
            threadController.scheduleReply(
                text: message.text,
                attachments: attachments,
                mentionedUserIds: message.mentionedUsers.map(\.id),
                mentionedHere: message.mentionedHere,
                mentionedChannel: message.mentionedChannel,
                mentionedGroupIds: message.mentionedGroups.map(\.id),
                mentionedRoles: message.mentionedRoles,
                showReplyInChannel: message.showReplyInChannel,
                silent: message.isSilent,
                quotedMessageId: scheduledMessage.quotedMessageId,
                scheduledAt: date,
                extraData: message.extraData,
                completion: completion
            )
        } else {
            channelController(of: scheduledMessage).scheduleMessage(
                text: message.text,
                silent: message.isSilent,
                attachments: attachments,
                mentionedUserIds: message.mentionedUsers.map(\.id),
                mentionedHere: message.mentionedHere,
                mentionedChannel: message.mentionedChannel,
                mentionedGroupIds: message.mentionedGroups.map(\.id),
                mentionedRoles: message.mentionedRoles,
                quotedMessageId: scheduledMessage.quotedMessageId,
                scheduledAt: date,
                extraData: message.extraData,
                completion: completion
            )
        }
    }

    private func showActionError(_ error: Error) {
        if error is ClientError.ScheduledMessageQuotesADeletedMessage {
            showSnackBar(L10n.ScheduledMessages.Snackbar.quoteDeleted, icon: images.snackBarError)
        } else {
            showSnackBar(L10n.Alert.Error.title, icon: images.snackBarError)
        }
    }

    private func loadChannelIfNeeded(
        of scheduledMessage: ScheduledMessage,
        then action: @escaping @MainActor (ChatChannelController) -> Void
    ) {
        let controller = channelController(of: scheduledMessage)
        guard controller.channel == nil else {
            action(controller)
            return
        }
        controller.synchronize { [weak self] error in
            guard let self else { return }
            // The actions sheet only knows whether a channel which is stored locally allows scheduling messages.
            guard error == nil, controller.channel?.canScheduleMessage == true else {
                showSnackBar(L10n.Alert.Error.title, icon: images.snackBarError)
                return
            }
            action(controller)
        }
    }

    private func didLoadFirstPage(error: Error?) {
        isLoadingFirstPage = false
        viewState = error == nil ? .empty : .failed
        updateScheduledMessages()
        if error != nil, viewState == .loaded {
            showSnackBar(L10n.ScheduledMessages.Error.message, icon: images.snackBarError)
        }
    }

    // Alerts and sheets opened by an action would be dropped while the sheet is still being dismissed.
    // Runs the action with the loaded channel once the view with the actions is dismissed. The message may have been
    // sent or deleted meanwhile, so the action gets its current value and is skipped without one.
    private func performWithLoadedChannel(
        of scheduledMessage: ScheduledMessage,
        _ action: @escaping @MainActor (ChatChannelController, ScheduledMessage) -> Void
    ) {
        performAfterActionsDismissal { [weak self] in
            self?.loadChannelIfNeeded(of: scheduledMessage) { [weak self] controller in
                guard let self,
                      let scheduledMessage = current(scheduledMessage, in: scheduledMessageListController.scheduledMessages) else {
                    return
                }
                action(controller, scheduledMessage)
            }
        }
    }

    private func performAfterActionsDismissal(_ action: @escaping @MainActor () -> Void) {
        guard selectedScheduledMessage != nil else {
            action()
            return
        }
        actionPendingActionsDismissal = action
        selectedScheduledMessage = nil
    }

    private func showSnackBar(_ text: String, icon: UIImage? = nil, showsSpinner: Bool = false) {
        snackBarText = text
        snackBarIcon = icon
        snackBarShowsSpinner = showsSpinner
    }

    private func updateOpenScheduledMessages(from all: [ScheduledMessage]) {
        let selected = current(selectedScheduledMessage, in: all)
        if selected !== selectedScheduledMessage {
            selectedScheduledMessage = selected
        }
        let rescheduled = current(rescheduledScheduledMessage, in: all)
        if rescheduled !== rescheduledScheduledMessage {
            rescheduledScheduledMessage = rescheduled
        }
        if deleteConfirmationShown, let scheduledMessageToDelete, !all.contains(where: { $0.id == scheduledMessageToDelete.id }) {
            deleteConfirmationShown = false
        }
    }

    // A message that left the list or is being sent closes the sheet it is open in.
    private func current(_ scheduledMessage: ScheduledMessage?, in all: [ScheduledMessage]) -> ScheduledMessage? {
        guard let scheduledMessage else { return nil }
        let current = all.first { $0.id == scheduledMessage.id }
        return current?.status == .sending ? nil : current
    }

    // The scheduled replies of the thread, or all the scheduled messages without a thread.
    private var listedScheduledMessages: [ScheduledMessage] {
        scheduledMessageListController.scheduledMessages.filter {
            parentMessageId == nil || $0.message.parentMessageId == parentMessageId
        }
    }

    private func updateScheduledMessages() {
        let all = listedScheduledMessages
        if !all.isEmpty {
            viewState = .loaded
        } else if viewState == .loaded {
            viewState = .empty
        }
        updateOpenScheduledMessages(from: all)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        scheduledMessages = query.isEmpty ? all : all.filter { scheduledMessage in
            let channelName = scheduledMessage.channelName(currentUserId: chatClient.currentUserId)
            return ([scheduledMessage.message.text, channelName] + scheduledMessage.attachmentNames)
                .contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    private func failureText(for reason: ScheduledMessageFailureReason?) -> String {
        switch reason {
        case .banned: L10n.ScheduledMessages.Failure.banned
        case .channelDeleted: L10n.ScheduledMessages.Failure.channelDeleted
        case .channelFrozen: L10n.ScheduledMessages.Failure.channelFrozen
        case .expired: L10n.ScheduledMessages.Failure.expired
        case .hookRejected: L10n.ScheduledMessages.Failure.hookRejected
        case .invalidMessage: L10n.ScheduledMessages.Failure.invalidMessage
        case .moderationBlocked: L10n.ScheduledMessages.Failure.moderationBlocked
        case .noPermission: L10n.ScheduledMessages.Failure.noPermission
        case .pendingNotSupported: L10n.ScheduledMessages.Failure.pendingNotSupported
        default: L10n.ScheduledMessages.Failure.generic
        }
    }

    private func failureText(for reason: ScheduledMessageFailure.ServerRejection.Reason?) -> String {
        switch reason {
        case .scheduledAtTooFar: L10n.ScheduledMessages.Failure.tooFar
        case .scheduledAtTooSoon: L10n.ScheduledMessages.Failure.tooSoon
        case .scheduledLimitChannel: L10n.ScheduledMessages.Failure.channelLimit
        case .scheduledLimitUser: L10n.ScheduledMessages.Failure.userLimit
        default: L10n.ScheduledMessages.Failure.generic
        }
    }
}
