//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor final class ScheduledMessageListViewModel_Tests: StreamChatTestCase {
    private var channelController: ChatChannelController_Mock!
    private var channelControllerFactory: ChannelControllerFactory_Mock!
    private var controller: ScheduledMessageListController_Mock!
    private var viewModel: ScheduledMessageListViewModel!

    override func setUp() {
        super.setUp()
        channelController = .mock(client: chatClient)
        channelControllerFactory = ChannelControllerFactory_Mock()
        channelControllerFactory.channelController = channelController
        streamChat?.utils.channelControllerFactory = channelControllerFactory
        controller = .mock(client: chatClient)
        // A loaded state and mocked scheduled messages keep the controller away from the database.
        controller.state_mock = .localDataFetched
        controller.scheduledMessages_mock = []
        viewModel = ScheduledMessageListViewModel(scheduledMessageListController: controller)
    }

    override func tearDown() {
        viewModel = nil
        controller = nil
        channelControllerFactory = nil
        channelController = nil
        super.tearDown()
    }

    func test_init_withoutAController_startsInTheLoadingState() {
        let viewModel = ViewModelsFactory.makeScheduledMessageListViewModel()

        XCTAssertEqual(viewModel.viewState, .loading)
        XCTAssertTrue(viewModel.scheduledMessages.isEmpty)
    }

    func test_viewDidAppear_showsTheFirstPage() {
        viewModel.viewDidAppear()
        controller.scheduledMessages_mock = [.mock(id: "pending"), .mock(id: "failed", status: .failed)]
        controller.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.viewState, .loaded)
        XCTAssertEqual(viewModel.scheduledMessages.map(\.id), ["pending", "failed"])
        XCTAssertEqual(controller.loadMoreScheduledMessages_callCount, 0)
    }

    func test_viewDidAppear_withAParentMessage_listsTheScheduledRepliesOfTheThread() {
        viewModel = ScheduledMessageListViewModel(scheduledMessageListController: controller, parentMessageId: "parent")
        controller.scheduledMessages_mock = [
            .mock(id: "channel"),
            .mock(id: "reply", message: .mock(parentMessageId: "parent")),
            .mock(id: "other-reply", message: .mock(parentMessageId: "other-parent"))
        ]
        controller.hasLoadedAllScheduledMessages_mock = true

        viewModel.viewDidAppear()
        controller.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.viewState, .loaded)
        XCTAssertEqual(viewModel.scheduledMessages.map(\.id), ["reply"])
    }

    func test_viewDidAppear_withAParentMessage_whenTheThreadHasNoScheduledReplies_isEmpty() {
        viewModel = ScheduledMessageListViewModel(scheduledMessageListController: controller, parentMessageId: "parent")
        controller.scheduledMessages_mock = [.mock(id: "channel")]
        controller.hasLoadedAllScheduledMessages_mock = true

        viewModel.viewDidAppear()
        controller.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.viewState, .empty)
        XCTAssertEqual(viewModel.scheduledMessages, [])
    }

    func test_viewDidAppear_whenCalledAgain_doesNotLoadAgain() {
        viewModel.viewDidAppear()
        viewModel.viewDidAppear()

        XCTAssertEqual(controller.synchronize_callCount, 1)
    }

    func test_loadScheduledMessages_afterAFailure_loadsAgain() {
        viewModel.viewDidAppear()
        controller.synchronize_completion?(ClientError())

        XCTAssertEqual(viewModel.viewState, .failed)

        viewModel.loadScheduledMessages()

        XCTAssertEqual(viewModel.viewState, .loading)
        XCTAssertEqual(controller.synchronize_callCount, 2)
    }

    // MARK: - Pagination

    func test_didAppearScheduledMessage_nearTheEnd_loadsTheNextPage() {
        loadFirstPage(count: 10)

        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[5])
        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[6])

        XCTAssertEqual(controller.loadMoreScheduledMessages_callCount, 1)
    }

    func test_didAppearScheduledMessage_nearTheEnd_isLoadingMoreUntilTheNextPageLoads() {
        loadFirstPage(count: 10)

        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[9])

        XCTAssertTrue(viewModel.isLoadingMoreScheduledMessages)

        controller.loadMoreScheduledMessages_completion?(.success([]))

        XCTAssertFalse(viewModel.isLoadingMoreScheduledMessages)
    }

    func test_didAppearScheduledMessage_whileTheFirstPageLoads_doesNotLoad() {
        controller.scheduledMessages_mock = [.mock(id: "stored")]
        viewModel.viewDidAppear()

        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[0])

        XCTAssertEqual(controller.loadMoreScheduledMessages_callCount, 0)
    }

    func test_didAppearScheduledMessage_awayFromTheEnd_doesNotLoad() {
        loadFirstPage(count: 10)

        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[4])

        XCTAssertEqual(controller.loadMoreScheduledMessages_callCount, 0)
    }

    func test_didAppearScheduledMessage_whenAllAreLoaded_doesNotLoad() {
        load((0..<10).map { ScheduledMessage.mock(id: "\($0)") })

        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[9])

        XCTAssertEqual(controller.loadMoreScheduledMessages_callCount, 0)
    }

    func test_didAppearScheduledMessage_whenTheNextPageFails_showsTheErrorAndLoadsItAgainLater() {
        loadFirstPage(count: 10)

        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[9])
        controller.loadMoreScheduledMessages_completion?(.failure(ClientError()))

        XCTAssertEqual(viewModel.viewState, .loaded)
        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Error.message)

        viewModel.didAppearScheduledMessage(viewModel.scheduledMessages[9])

        XCTAssertEqual(controller.loadMoreScheduledMessages_callCount, 2)
    }

    // MARK: - Tapping a scheduled message

    func test_scheduledMessageTapped_selectsTheMessage() {
        let scheduledMessage = ScheduledMessage.mock(id: "scheduled")

        viewModel.scheduledMessageTapped(scheduledMessage)

        XCTAssertEqual(viewModel.selectedScheduledMessage?.id, "scheduled")
        XCTAssertNil(viewModel.snackBarText)
    }

    func test_scheduledMessageTapped_whenSending_showsTheStillSendingSnackBar() {
        viewModel.scheduledMessageTapped(.mock(status: .sending))

        XCTAssertNil(viewModel.selectedScheduledMessage)
        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Snackbar.stillSending)
        XCTAssertTrue(viewModel.snackBarShowsSpinner)
    }

    func test_selectedScheduledMessage_whenTheMessageStartsSending_isCleared() {
        load([.mock(id: "scheduled")])
        viewModel.scheduledMessageTapped(viewModel.scheduledMessages[0])

        controller.scheduledMessages_mock = [.mock(id: "scheduled", status: .sending)]
        viewModel.controller(controller, didChangeScheduledMessages: [])

        XCTAssertNil(viewModel.selectedScheduledMessage)
    }

    func test_selectedScheduledMessage_whenTheMessageIsGone_isCleared() {
        load([.mock(id: "scheduled"), .mock(id: "other")])
        viewModel.scheduledMessageTapped(viewModel.scheduledMessages[0])

        controller.scheduledMessages_mock = [.mock(id: "other")]
        viewModel.controller(controller, didChangeScheduledMessages: [])

        XCTAssertNil(viewModel.selectedScheduledMessage)
    }

    func test_selectedScheduledMessage_whenTheMessageChanges_isReplaced() {
        load([.mock(id: "scheduled")])
        viewModel.scheduledMessageTapped(viewModel.scheduledMessages[0])

        controller.scheduledMessages_mock = [.mock(id: "scheduled", status: .failed)]
        viewModel.controller(controller, didChangeScheduledMessages: [])

        XCTAssertEqual(viewModel.selectedScheduledMessage?.status, .failed)
    }

    // MARK: - Actions

    func test_action_runsWhenTheSheetIsDismissed() {
        let scheduledMessage = ScheduledMessage.mock(id: "scheduled")
        viewModel.scheduledMessageTapped(scheduledMessage)

        viewModel.sendNow(scheduledMessage)

        XCTAssertNil(viewModel.selectedScheduledMessage)
        XCTAssertEqual(controller.sendScheduledMessageNow_callCount, 0)

        viewModel.actionsDismissed()

        XCTAssertEqual(controller.sendScheduledMessageNow_callCount, 1)
    }

    func test_actionsDismissed_withoutAnAction_doesNothing() {
        viewModel.scheduledMessageTapped(.mock())
        viewModel.selectedScheduledMessage = nil

        viewModel.actionsDismissed()

        XCTAssertEqual(controller.sendScheduledMessageNow_callCount, 0)
        XCTAssertEqual(controller.deleteScheduledMessage_callCount, 0)
        XCTAssertFalse(viewModel.deleteConfirmationShown)
    }

    func test_actions_forAScheduledMessage_areEditRescheduleSendNowAndDelete() {
        XCTAssertEqual(
            viewModel.actions(for: .mock(status: .scheduled)).map(\.id),
            [
                ScheduledMessageListActionId.edit,
                ScheduledMessageListActionId.reschedule,
                ScheduledMessageListActionId.sendNow,
                ScheduledMessageListActionId.delete
            ]
        )
    }

    func test_actions_forAFailedMessage_areEditRescheduleAndDelete() {
        XCTAssertEqual(
            viewModel.actions(for: failedMessage()).map(\.id),
            [ScheduledMessageListActionId.edit, ScheduledMessageListActionId.reschedule, ScheduledMessageListActionId.delete]
        )
    }

    func test_actions_whenTheChannelDoesNotAllowScheduling_leaveOutEditAndReschedule() {
        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.sendMessage])

        XCTAssertEqual(
            viewModel.actions(for: .mock(status: .scheduled)).map(\.id),
            [ScheduledMessageListActionId.sendNow, ScheduledMessageListActionId.delete]
        )
        XCTAssertEqual(viewModel.actions(for: failedMessage()).map(\.id), [ScheduledMessageListActionId.delete])
        XCTAssertEqual(viewModel.actions(for: quotesDeletedMessage()).map(\.id), [ScheduledMessageListActionId.delete])
    }

    func test_actions_whileAnotherMessageIsEdited_leaveOutEdit() {
        viewModel.editedScheduledMessage = .mock(id: "edited")

        XCTAssertEqual(
            viewModel.actions(for: failedMessage()).map(\.id),
            [ScheduledMessageListActionId.reschedule, ScheduledMessageListActionId.delete]
        )
    }

    func test_actions_forAMessageQuotingADeletedMessage_areEditAndDelete() {
        XCTAssertEqual(
            viewModel.actions(for: quotesDeletedMessage()).map(\.id),
            [ScheduledMessageListActionId.edit, ScheduledMessageListActionId.delete]
        )
    }

    func test_actions_forAMessageUploadingAttachments_isDelete() {
        let uploading = ScheduledMessage.mock(
            message: .mock(attachments: [
                ChatMessageImageAttachment.mock(id: .unique, localState: .uploading(progress: 0.4)).asAnyAttachment
            ]),
            status: .preparingToSchedule
        )

        XCTAssertEqual(viewModel.actions(for: uploading).map(\.id), [ScheduledMessageListActionId.delete])
    }

    func test_actions_forAMessageOfADeletedChannel_areCopyTextAndDelete() {
        let actions = viewModel.actions(for: channelDeletedMessage(text: "Booking confirmed"))

        XCTAssertEqual(actions.map(\.id), [ScheduledMessageListActionId.copyText, ScheduledMessageListActionId.delete])
    }

    func test_actions_forAMessageOfADeletedChannelWithoutText_isDelete() {
        let actions = viewModel.actions(for: channelDeletedMessage(text: ""))

        XCTAssertEqual(actions.map(\.id), [ScheduledMessageListActionId.delete])
    }

    func test_actions_callTheMethodsOfTheViewModel() {
        let viewModel = ScheduledMessageListViewModelSpy(scheduledMessageListController: controller)

        viewModel.actions(for: .mock(status: .scheduled)).forEach { $0.action() }
        viewModel.actions(for: channelDeletedMessage(text: "Booking confirmed")).first?.action()

        XCTAssertEqual(viewModel.calls, ["edit", "reschedule", "sendNow", "delete", "copyText"])
    }

    // MARK: - Failure text

    func test_failureText_ofALocalFailure_saysWhatFailed() {
        XCTAssertEqual(
            viewModel.failureText(for: .mock(status: .failed, failure: .localDeviceFailedScheduling(.init(reason: .attachmentUploadFailed)))),
            L10n.ScheduledMessages.Failure.attachmentUploadFailed
        )
        XCTAssertEqual(
            viewModel.failureText(for: .mock(status: .failed, failure: .localDeviceFailedScheduling(.init(reason: .requestFailed)))),
            L10n.ScheduledMessages.Failure.requestFailed
        )
    }

    func test_failureText_ofAPublishingFailure_saysWhyItWasNotSent() {
        let expected: [(ScheduledMessageFailureReason, String)] = [
            (.banned, L10n.ScheduledMessages.Failure.banned),
            (.channelDeleted, L10n.ScheduledMessages.Failure.channelDeleted),
            (.channelFrozen, L10n.ScheduledMessages.Failure.channelFrozen),
            (.expired, L10n.ScheduledMessages.Failure.expired),
            (.hookRejected, L10n.ScheduledMessages.Failure.hookRejected),
            (.internalError, L10n.ScheduledMessages.Failure.generic),
            (.invalidMessage, L10n.ScheduledMessages.Failure.invalidMessage),
            (.moderationBlocked, L10n.ScheduledMessages.Failure.moderationBlocked),
            (.noPermission, L10n.ScheduledMessages.Failure.noPermission),
            (.pendingNotSupported, L10n.ScheduledMessages.Failure.pendingNotSupported),
            (.userDeleted, L10n.ScheduledMessages.Failure.generic)
        ]

        for (reason, text) in expected {
            let scheduledMessage = ScheduledMessage.mock(status: .failed, failure: .serverFailedPublishing(.init(reason: reason)))
            XCTAssertEqual(viewModel.failureText(for: scheduledMessage), text, reason.rawValue)
        }
    }

    func test_failureText_ofARejection_saysWhyItWasRejected() {
        let expected: [(ScheduledMessageFailure.ServerRejection.Reason?, String)] = [
            (.scheduledAtTooFar, L10n.ScheduledMessages.Failure.tooFar),
            (.scheduledAtTooSoon, L10n.ScheduledMessages.Failure.tooSoon),
            (.scheduledLimitChannel, L10n.ScheduledMessages.Failure.channelLimit),
            (.scheduledLimitUser, L10n.ScheduledMessages.Failure.userLimit),
            (.rateLimited, L10n.ScheduledMessages.Failure.generic),
            (nil, L10n.ScheduledMessages.Failure.generic)
        ]

        for (reason, text) in expected {
            let failure = ScheduledMessageFailure.serverRejectedScheduling(.init(reason: reason, message: "Server message"))
            XCTAssertEqual(viewModel.failureText(for: .mock(status: .failed, failure: failure)), text, reason?.rawValue ?? "nil")
        }
    }

    func test_failureText_withoutAFailureOrAReason_isGeneric() {
        XCTAssertEqual(viewModel.failureText(for: .mock(status: .failed)), L10n.ScheduledMessages.Failure.generic)
        XCTAssertEqual(
            viewModel.failureText(for: .mock(status: .failed, failure: .serverFailedPublishing(.init(reason: nil)))),
            L10n.ScheduledMessages.Failure.generic
        )
    }

    // MARK: - Send now

    func test_sendNow_sendsTheMessageNowAndShowsTheSentSnackBarWhenTheServerSendsIt() {
        viewModel.sendNow(.mock(id: "scheduled"))

        XCTAssertEqual(controller.sendScheduledMessageNow_id, "scheduled")

        controller.sendScheduledMessageNow_completion?(nil)

        XCTAssertNil(viewModel.snackBarText)

        receive(makeSentEvent(id: "scheduled"))

        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Snackbar.sent)
        XCTAssertNil(viewModel.snackBarIcon)

        viewModel.snackBarText = nil
        receive(makeSentEvent(id: "scheduled"))

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_sentEvent_ofAMessageNotSentNowFromTheList_showsNothing() {
        receive(makeSentEvent(id: "scheduled"))

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_sendNow_whenTheQuotedMessageIsDeleted_showsASnackBar() {
        viewModel.sendNow(.mock())

        controller.sendScheduledMessageNow_completion?(ClientError.ScheduledMessageQuotesADeletedMessage())

        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Snackbar.quoteDeleted)
        XCTAssertNotNil(viewModel.snackBarIcon)
        XCTAssertFalse(viewModel.snackBarShowsSpinner)
    }

    func test_sendNow_whenTheMessageIsGone_showsNothing() {
        viewModel.sendNow(.mock(id: "scheduled"))

        controller.sendScheduledMessageNow_completion?(ClientError.ScheduledMessageDoesNotExist(id: "scheduled"))

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_sendNow_whenItFails_showsTheGenericError() {
        viewModel.sendNow(.mock())

        controller.sendScheduledMessageNow_completion?(ClientError())

        XCTAssertEqual(viewModel.snackBarText, L10n.Alert.Error.title)
    }

    // MARK: - Delete

    func test_delete_asksForConfirmationNamingTheRecipient() {
        viewModel.delete(.mock(channelName: "Maya Ross"))

        XCTAssertTrue(viewModel.deleteConfirmationShown)
        XCTAssertEqual(viewModel.deleteConfirmation.title, L10n.ScheduledMessages.DeleteConfirmation.title)
        XCTAssertEqual(viewModel.deleteConfirmation.message, L10n.ScheduledMessages.DeleteConfirmation.message("Maya Ross"))
        XCTAssertEqual(viewModel.deleteConfirmation.buttonTitle, L10n.Alert.Actions.delete)
        XCTAssertEqual(controller.deleteScheduledMessage_callCount, 0)
    }

    func test_deleteConfirmation_whenTheMessageIsGone_isClosed() {
        load([.mock(id: "scheduled"), .mock(id: "other")])
        viewModel.delete(viewModel.scheduledMessages[0])

        controller.scheduledMessages_mock = [.mock(id: "other")]
        viewModel.controller(controller, didChangeScheduledMessages: [])

        XCTAssertFalse(viewModel.deleteConfirmationShown)
    }

    func test_deleteConfirmed_deletesTheMessage() {
        viewModel.delete(.mock(id: "scheduled"))

        viewModel.deleteConfirmed()

        XCTAssertEqual(controller.deleteScheduledMessage_id, "scheduled")

        controller.deleteScheduledMessage_completion?(nil)

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_delete_whenTheServerIsSendingTheMessage_showsTheStillSendingSnackBar() {
        delete(.mock(id: "scheduled"), completingWith: ClientError.ScheduledMessageIsBeingSent(id: "scheduled"))

        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Snackbar.stillSending)
        XCTAssertTrue(viewModel.snackBarShowsSpinner)
        XCTAssertNil(viewModel.snackBarIcon)

        viewModel.snackBarText = nil

        XCTAssertFalse(viewModel.snackBarShowsSpinner)
    }

    func test_delete_whenTheMessageWasAlreadySent_showsTheAlreadySentSnackBar() {
        delete(.mock(id: "scheduled"), completingWith: ClientError.ScheduledMessageAlreadySent(id: "scheduled"))

        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Snackbar.alreadySent)
        XCTAssertFalse(viewModel.snackBarShowsSpinner)
        XCTAssertNil(viewModel.snackBarIcon)
    }

    func test_delete_whenTheMessageWasDeletedElsewhere_showsNothing() {
        delete(.mock(id: "scheduled"), completingWith: ClientError.ScheduledMessageDoesNotExist(id: "scheduled"))

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_delete_whenItFails_showsTheGenericError() {
        delete(.mock(), completingWith: ClientError())

        XCTAssertEqual(viewModel.snackBarText, L10n.Alert.Error.title)
        XCTAssertNotNil(viewModel.snackBarIcon)
        XCTAssertFalse(viewModel.snackBarShowsSpinner)

        viewModel.snackBarText = nil

        XCTAssertNil(viewModel.snackBarIcon)
    }

    // MARK: - Channel name

    func test_channelName_usesTheChannelNameFormatter() {
        streamChat?.utils.channelNameFormatter = ScheduledChannelNameFormatter(name: "Ann and Bob")

        XCTAssertEqual(ScheduledMessage.mock().channelName(currentUserId: "me"), "Ann and Bob")
    }

    func test_channelName_withoutAFormattedName_usesTheChannelId() {
        streamChat?.utils.channelNameFormatter = ScheduledChannelNameFormatter(name: nil)
        let scheduledMessage = ScheduledMessage.mock(cid: ChannelId(type: .messaging, id: "group"))

        XCTAssertEqual(scheduledMessage.channelName(currentUserId: "me"), "group")
    }

    // MARK: - Reschedule

    func test_canReschedule_whenTheChannelAllowsScheduling_isTrue() {
        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.scheduleMessage])

        XCTAssertTrue(viewModel.canReschedule(.mock(id: "scheduled")))
    }

    func test_reschedule_opensTheSheetWhenTheActionsSheetIsDismissed() {
        channelController.channel_mock = .mock(cid: .unique)
        load([.mock(id: "scheduled")])
        let scheduledMessage = viewModel.scheduledMessages[0]
        viewModel.scheduledMessageTapped(scheduledMessage)

        viewModel.reschedule(scheduledMessage)

        XCTAssertNil(viewModel.rescheduledScheduledMessage)

        viewModel.actionsDismissed()

        XCTAssertEqual(viewModel.rescheduledScheduledMessage?.id, "scheduled")
        XCTAssertNil(viewModel.rescheduleUsage)
        XCTAssertEqual(channelController.synchronize_callCount, 0)
    }

    func test_reschedule_whenTheChannelIsNotStored_loadsItBeforeOpeningTheSheet() {
        load([.mock(id: "scheduled")])

        viewModel.reschedule(viewModel.scheduledMessages[0])

        XCTAssertEqual(channelController.synchronize_callCount, 1)
        XCTAssertNil(viewModel.rescheduledScheduledMessage)

        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.scheduleMessage])
        channelController.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.rescheduledScheduledMessage?.id, "scheduled")
    }

    func test_reschedule_whenTheLoadedChannelDoesNotAllowScheduling_showsTheGenericError() {
        load([.mock(id: "scheduled")])

        viewModel.reschedule(viewModel.scheduledMessages[0])
        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.sendMessage])
        channelController.synchronize_completion?(nil)

        XCTAssertNil(viewModel.rescheduledScheduledMessage)
        XCTAssertEqual(viewModel.snackBarText, L10n.Alert.Error.title)
    }

    func test_reschedule_whenTheChannelFailsToLoad_showsTheGenericError() {
        load([.mock(id: "scheduled")])

        viewModel.reschedule(viewModel.scheduledMessages[0])
        channelController.synchronize_completion?(TestError())

        XCTAssertEqual(viewModel.snackBarText, L10n.Alert.Error.title)
        XCTAssertNil(viewModel.rescheduledScheduledMessage)
    }

    func test_reschedulePreview_showsTheScheduledTimeAndTheText() {
        let scheduledAt = Date(timeIntervalSince1970: 1_800_000_000)
        let scheduledMessage = ScheduledMessage.mock(message: .mock(text: "Booking confirmed"), scheduledAt: scheduledAt)

        let preview = viewModel.reschedulePreview(for: scheduledMessage)

        let date = streamChat?.utils.scheduledMessageDateFormatter.format(scheduledAt) ?? ""
        XCTAssertEqual(preview.title, L10n.Composer.ScheduledMessagesBanner.scheduledFor(date))
        XCTAssertEqual(preview.subtitle, "Booking confirmed")
    }

    func test_rescheduleConfirmed_withTheSameTime_closesTheSheetWithoutRescheduling() {
        let scheduledAt = Date(timeIntervalSince1970: 1_800_000_000)
        viewModel.rescheduledScheduledMessage = .mock(scheduledAt: scheduledAt)

        viewModel.rescheduleConfirmed(at: scheduledAt)

        XCTAssertNil(viewModel.rescheduledScheduledMessage)
        XCTAssertEqual(controller.rescheduleMessage_callCount, 0)
    }

    func test_rescheduleConfirmed_withANewTime_reschedulesAndClosesTheSheetWithoutWaitingForTheServer() {
        let newDate = Date(timeIntervalSince1970: 1_800_003_600)
        viewModel.rescheduledScheduledMessage = .mock(id: "scheduled", scheduledAt: Date(timeIntervalSince1970: 1_800_000_000))

        viewModel.rescheduleConfirmed(at: newDate)

        XCTAssertEqual(controller.rescheduleMessage_id, "scheduled")
        XCTAssertEqual(controller.rescheduleMessage_scheduledAt, newDate)
        XCTAssertNil(viewModel.rescheduledScheduledMessage)
    }

    func test_rescheduleConfirmed_ofAFailedMessageWithTheSameTime_reschedules() {
        let scheduledAt = Date(timeIntervalSince1970: 1_800_000_000)
        viewModel.rescheduledScheduledMessage = .mock(id: "failed", scheduledAt: scheduledAt, status: .failed)

        viewModel.rescheduleConfirmed(at: scheduledAt)

        XCTAssertEqual(controller.rescheduleMessage_id, "failed")
    }

    func test_rescheduleConfirmed_ofAMessageTheServerFailedToSend_schedulesANewMessageThenDeletesTheFailedOne() {
        let channelController = makeScheduledMessageSpyChannelController()
        let attachment = ChatMessageImageAttachment.mock(id: .unique)
        let date = Date(timeIntervalSince1970: 1_800_003_600)
        viewModel.rescheduledScheduledMessage = .mock(
            id: "failed",
            message: .mock(
                text: "Hello",
                extraData: ["key": .string("value")],
                isSilent: true,
                mentionedUsers: [.mock(id: "user")],
                attachments: [attachment.asAnyAttachment]
            ),
            quotedMessageId: "quoted",
            status: .failed,
            failure: .serverFailedPublishing(.init(reason: .channelFrozen))
        )

        viewModel.rescheduleConfirmed(at: date)

        XCTAssertNil(viewModel.rescheduledScheduledMessage)
        XCTAssertEqual(controller.rescheduleMessage_callCount, 0)
        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertEqual(channelController.scheduleMessage_text, "Hello")
        XCTAssertEqual(channelController.scheduleMessage_scheduledAt, date)
        XCTAssertEqual(channelController.scheduleMessage_attachments?.count, 1)
        XCTAssertEqual(channelController.scheduleMessage_mentionedUserIds, ["user"])
        XCTAssertEqual(channelController.scheduleMessage_quotedMessageId, "quoted")
        XCTAssertEqual(channelController.scheduleMessage_silent, true)
        XCTAssertEqual(channelController.scheduleMessage_extraData, ["key": .string("value")])
        XCTAssertEqual(controller.deleteScheduledMessage_callCount, 0)

        channelController.scheduleMessage_completion?(.success(.mock(id: "new")))

        XCTAssertEqual(controller.deleteScheduledMessage_id, "failed")
    }

    func test_rescheduleConfirmed_whenTheEditWasRejectedAsNotEditable_schedulesANewMessage() {
        let channelController = makeScheduledMessageSpyChannelController()
        viewModel.rescheduledScheduledMessage = .mock(
            id: "failed",
            status: .failed,
            failure: .serverRejectedScheduling(.init(reason: .scheduledMessageNotEditable, message: "Not editable"))
        )

        viewModel.rescheduleConfirmed(at: Date(timeIntervalSince1970: 1_800_003_600))
        channelController.scheduleMessage_completion?(.success(.mock(id: "new")))

        XCTAssertEqual(controller.rescheduleMessage_callCount, 0)
        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertEqual(controller.deleteScheduledMessage_id, "failed")
    }

    func test_rescheduleConfirmed_ofAFailedReply_schedulesANewReply() {
        let threadController = ChatMessageController_Mock(
            client: chatClient,
            cid: .unique,
            messageId: "parent",
            replyPaginationHandler: chatClient.makeMessagesPaginationStateHandler()
        )
        let viewModel = ThreadControllerScheduledMessageListViewModel(scheduledMessageListController: controller)
        viewModel.threadController = threadController
        let date = Date(timeIntervalSince1970: 1_800_003_600)
        viewModel.rescheduledScheduledMessage = .mock(
            id: "failed",
            message: .mock(text: "Hello", parentMessageId: "parent", showReplyInChannel: true),
            status: .failed,
            failure: .serverFailedPublishing(.init(reason: .channelFrozen))
        )

        viewModel.rescheduleConfirmed(at: date)

        XCTAssertEqual(threadController.scheduleReplyCallCount, 1)
        XCTAssertEqual(threadController.scheduleReply_text, "Hello")
        XCTAssertEqual(threadController.scheduleReply_showReplyInChannel, true)
        XCTAssertEqual(threadController.scheduleReply_scheduledAt, date)

        threadController.scheduleReply_completion?(.success(.mock(id: "new")))

        XCTAssertEqual(controller.deleteScheduledMessage_id, "failed")
    }

    func test_rescheduleConfirmed_whenSchedulingTheNewMessageFails_keepsTheFailedMessageAndShowsAnError() {
        let channelController = makeScheduledMessageSpyChannelController()
        viewModel.rescheduledScheduledMessage = .mock(
            id: "failed",
            status: .failed,
            failure: .serverFailedPublishing(.init(reason: .channelFrozen))
        )

        viewModel.rescheduleConfirmed(at: Date(timeIntervalSince1970: 1_800_003_600))
        channelController.scheduleMessage_completion?(.failure(ClientError.ScheduledMessagesChannelLimitReached(limit: 1)))

        XCTAssertEqual(controller.deleteScheduledMessage_callCount, 0)
        XCTAssertEqual(viewModel.snackBarText, L10n.Alert.Error.title)
        XCTAssertNotNil(viewModel.snackBarIcon)
    }

    func test_rescheduleConfirmed_whenDeletingTheFailedMessageFails_showsNoError() {
        let channelController = makeScheduledMessageSpyChannelController()
        viewModel.rescheduledScheduledMessage = .mock(
            id: "failed",
            status: .failed,
            failure: .serverFailedPublishing(.init(reason: .channelFrozen))
        )

        viewModel.rescheduleConfirmed(at: Date(timeIntervalSince1970: 1_800_003_600))
        channelController.scheduleMessage_completion?(.success(.mock(id: "new")))
        controller.deleteScheduledMessage_completion?(ClientError("Offline"))

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_rescheduledScheduledMessage_whenTheMessageStartsSending_isCleared() {
        load([.mock(id: "scheduled")])
        viewModel.rescheduledScheduledMessage = viewModel.scheduledMessages[0]

        controller.scheduledMessages_mock = [.mock(id: "scheduled", status: .sending)]
        viewModel.controller(controller, didChangeScheduledMessages: [])

        XCTAssertNil(viewModel.rescheduledScheduledMessage)
    }

    // MARK: - Edit

    func test_editedScheduledMessageSaved_showsTheSavedSnackBar() {
        viewModel.editedScheduledMessageSaved()

        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Snackbar.saved)
        XCTAssertFalse(viewModel.snackBarShowsSpinner)
        XCTAssertNil(viewModel.snackBarIcon)
    }

    func test_edit_opensTheComposerWhenTheActionsSheetIsDismissed() {
        channelController.channel_mock = .mock(cid: .unique)
        load([.mock(id: "scheduled")])
        let scheduledMessage = viewModel.scheduledMessages[0]
        viewModel.scheduledMessageTapped(scheduledMessage)

        viewModel.edit(scheduledMessage)

        XCTAssertNil(viewModel.editedScheduledMessage)

        viewModel.actionsDismissed()

        XCTAssertEqual(viewModel.editedScheduledMessage?.id, "scheduled")
        XCTAssertTrue(viewModel.editedScheduledMessageChannelController === channelController)
        XCTAssertNil(viewModel.editedScheduledMessageThreadController)
        XCTAssertEqual(channelController.synchronize_callCount, 0)
    }

    func test_edit_ofAReply_usesTheControllerOfTheThread() {
        let cid = ChannelId.unique
        channelController.channel_mock = .mock(cid: cid)
        load([.mock(cid: cid, message: .mock(parentMessageId: "parent"))])

        viewModel.edit(viewModel.scheduledMessages[0])

        XCTAssertTrue(viewModel.editedScheduledMessageChannelController === channelController)
        XCTAssertEqual(viewModel.editedScheduledMessageThreadController?.cid, cid)
        XCTAssertEqual(viewModel.editedScheduledMessageThreadController?.messageId, "parent")
    }

    func test_edit_whenAnotherEditOpensWhileTheChannelLoads_keepsThatEdit() {
        load([.mock(id: "scheduled")])

        viewModel.edit(viewModel.scheduledMessages[0])
        viewModel.editedScheduledMessage = .mock(id: "other")
        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.scheduleMessage])
        channelController.synchronize_completion?(nil)

        XCTAssertEqual(viewModel.editedScheduledMessage?.id, "other")
    }

    // MARK: - Copy text

    func test_copyText_copiesTheTextOfTheMessage() {
        // Reading the pasteboard waits for the paste permission in tests, so only the change is checked.
        let changeCount = UIPasteboard.general.changeCount

        viewModel.copyText(of: .mock(message: .mock(text: "Booking confirmed")))

        XCTAssertGreaterThan(UIPasteboard.general.changeCount, changeCount)
    }

    // MARK: - Helpers

    private func load(_ scheduledMessages: [ScheduledMessage]) {
        controller.scheduledMessages_mock = scheduledMessages
        controller.hasLoadedAllScheduledMessages_mock = true
        viewModel.viewDidAppear()
        controller.synchronize_completion?(nil)
    }

    private func loadFirstPage(count: Int) {
        controller.scheduledMessages_mock = (0..<count).map { ScheduledMessage.mock(id: "\($0)") }
        controller.hasLoadedAllScheduledMessages_mock = false
        viewModel.viewDidAppear()
        controller.synchronize_completion?(nil)
    }

    private func failedMessage() -> ScheduledMessage {
        .mock(status: .failed, failure: .localDeviceFailedScheduling(.init(reason: .requestFailed)))
    }

    private func quotesDeletedMessage() -> ScheduledMessage {
        .mock(message: .mock(quotedMessage: .mock(deletedAt: Date())))
    }

    private func channelDeletedMessage(text: String) -> ScheduledMessage {
        .mock(
            message: .mock(text: text),
            status: .failed,
            failure: .serverFailedPublishing(.init(reason: .channelDeleted))
        )
    }

    private func receive(_ event: any Event) {
        viewModel.eventsController(chatClient.eventsController(), didReceiveEvent: event)
    }

    private func makeSentEvent(id: String) -> ScheduledMessageSentEvent {
        ScheduledMessageSentEvent(scheduledMessage: .mock(id: id), messageId: id, sentNow: true, createdAt: Date())
    }

    private func makeScheduledMessageSpyChannelController() -> ScheduledMessageSpyChannelController {
        let channelController = ScheduledMessageSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient
        )
        channelControllerFactory.channelController = channelController
        return channelController
    }

    private func delete(_ scheduledMessage: ScheduledMessage, completingWith error: Error) {
        viewModel.delete(scheduledMessage)
        viewModel.deleteConfirmed()
        controller.deleteScheduledMessage_completion?(error)
    }
}

private final class ScheduledMessageListViewModelSpy: ScheduledMessageListViewModel {
    var calls = [String]()

    override func edit(_ scheduledMessage: ScheduledMessage) {
        calls.append("edit")
    }

    override func reschedule(_ scheduledMessage: ScheduledMessage) {
        calls.append("reschedule")
    }

    override func sendNow(_ scheduledMessage: ScheduledMessage) {
        calls.append("sendNow")
    }

    override func delete(_ scheduledMessage: ScheduledMessage) {
        calls.append("delete")
    }

    override func copyText(of scheduledMessage: ScheduledMessage) {
        calls.append("copyText")
    }
}

private final class ThreadControllerScheduledMessageListViewModel: ScheduledMessageListViewModel {
    var threadController: ChatMessageController?

    override func threadController(of scheduledMessage: ScheduledMessage) -> ChatMessageController? {
        threadController
    }
}

private final class ScheduledMessageSpyChannelController: ChatChannelController_Mock, @unchecked Sendable {
    var scheduleMessage_attachments: [AnyAttachmentPayload]?
    var scheduleMessage_silent: Bool?
    var scheduleMessage_mentionedUserIds: [UserId]?
    var scheduleMessage_quotedMessageId: MessageId?
    var scheduleMessage_extraData: [String: RawJSON]?

    override func scheduleMessage(
        messageId: MessageId? = nil,
        text: String,
        silent: Bool = false,
        attachments: [AnyAttachmentPayload] = [],
        mentionedUserIds: [UserId] = [],
        mentionedHere: Bool = false,
        mentionedChannel: Bool = false,
        mentionedGroupIds: [String] = [],
        mentionedRoles: [String] = [],
        quotedMessageId: MessageId? = nil,
        skipPush: Bool = false,
        scheduledAt: Date,
        extraData: [String: RawJSON] = [:],
        completion: (@MainActor (Result<ScheduledMessage, Error>) -> Void)? = nil
    ) {
        scheduleMessage_attachments = attachments
        scheduleMessage_silent = silent
        scheduleMessage_mentionedUserIds = mentionedUserIds
        scheduleMessage_quotedMessageId = quotedMessageId
        scheduleMessage_extraData = extraData
        super.scheduleMessage(text: text, scheduledAt: scheduledAt, completion: completion)
    }
}

private final class ChannelControllerFactory_Mock: ChannelControllerFactory {
    var channelController: ChatChannelController?

    override func makeChannelController(for channelId: ChannelId) -> ChatChannelController {
        channelController ?? super.makeChannelController(for: channelId)
    }
}

private struct ScheduledChannelNameFormatter: ChannelNameFormatter {
    let name: String?

    func format(channel: ChatChannel, forCurrentUserId currentUserId: UserId?) -> String? {
        nil
    }

    func format(channel: ScheduledMessageChannel, forCurrentUserId currentUserId: UserId?) -> String? {
        name
    }
}
