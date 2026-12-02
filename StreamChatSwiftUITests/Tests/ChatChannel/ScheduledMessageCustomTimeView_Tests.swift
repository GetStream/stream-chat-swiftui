//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
import StreamChatCommonUI
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class ScheduledMessageCustomTimeView_Tests: StreamChatTestCase {
    private let size = CGSize(width: defaultScreenSize.width, height: 880)
    private let usage = ScheduledMessagesUsage(channelCount: 2, channelLimit: 10, userCount: 2, userLimit: 100)
    private let textPreview = ScheduledMessagePreview(
        title: "Message to Maya Ross",
        subtitle: "Heads up: the launch moved to Monday."
    )
    private lazy var channelController: ChannelControllerSpy = {
        let controller = ChannelControllerSpy(channelQuery: .init(cid: .unique), channelListQuery: nil, client: chatClient)
        controller.channel_mock = .mock(cid: .unique)
        return controller
    }()

    override func setUp() {
        super.setUp()
        streamChat?.utils.scheduledMessagesConfig.dateFormatter = DefaultScheduledMessageDateFormatter(locale: Locale(identifier: "en_US"))
    }

    func test_scheduledMessageCustomTimeView_snapshot() {
        let view = makeView(usage: usage, preview: textPreview)

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_scheduledMessageCustomTimeView_whenThereIsNoChannelLimit_snapshot() {
        let view = makeView(usage: nil, preview: textPreview)

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_scheduledMessageCustomTimeView_whenTheTimeIsTooSoon_snapshot() {
        let view = makeView(usage: usage, preview: textPreview, error: ClientError.ScheduledMessageIsTooSoon(minLeadTime: 60))

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_scheduledMessageCustomTimeView_whenTheMessageHasAnAttachment_snapshot() {
        let preview = ScheduledMessagePreview(
            title: "Message to Maya Ross",
            subtitle: "Venue options for the offsite",
            icon: .photo,
            thumbnail: .image(url: .localYodaImage)
        )

        let view = makeView(usage: usage, preview: preview)

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    // The date picker picks the earliest time when today is tapped after the time it shows has passed.
    func test_viewModel_whenTheEarliestTimeIsPicked_movesTheTimeToAMinuteAfterIt() {
        let viewModel = makeViewModel()
        let dateMoved = expectation(description: "date moved")
        let cancellable = viewModel.$date
            .first { $0 == viewModel.earliestDate.addingTimeInterval(60) }
            .sink { _ in dateMoved.fulfill() }

        viewModel.date = viewModel.earliestDate

        wait(for: [dateMoved], timeout: defaultTimeout)
        XCTAssertNil(viewModel.errorText)
        XCTAssertTrue(viewModel.canConfirm)
        cancellable.cancel()
    }

    func test_viewModel_whenTheDateChanges_checksTheNewTime() {
        let viewModel = makeViewModel()
        let date = Date().addingTimeInterval(7200).roundedToMinute(.down)
        let newTimeChecked = expectation(description: "new time checked")
        let cancellable = channelController.$validateForScheduling_dates
            .first { $0.last == date }
            .sink { _ in newTimeChecked.fulfill() }

        viewModel.date = date

        wait(for: [newTimeChecked], timeout: defaultTimeout)
        cancellable.cancel()
    }

    func test_viewModel_checksTheTextAndTheQuotedMessage() {
        _ = ScheduledMessageCustomTimeViewModel(
            channelController: channelController,
            usage: usage,
            text: "Later",
            quotedMessageId: "quoted",
            onSchedule: { _ in }
        )

        XCTAssertEqual(channelController.validateForScheduling_text, "Later")
        XCTAssertEqual(channelController.validateForScheduling_quotedMessageId, "quoted")
    }

    func test_viewModel_confirm_whenTheSDKAcceptsTheTime_schedulesAtThePickedMinute() {
        var scheduledDate: Date?
        let viewModel = makeViewModel(onSchedule: { scheduledDate = $0 })
        let date = viewModel.date

        viewModel.confirm()

        XCTAssertEqual(scheduledDate, date.roundedToMinute(.down))
    }

    func test_viewModel_confirm_whenTheSDKRefusesTheTime_showsTheErrorWithoutScheduling() {
        var scheduledDate: Date?
        let viewModel = makeViewModel(onSchedule: { scheduledDate = $0 })
        XCTAssertTrue(viewModel.canConfirm)

        channelController.validateForScheduling_error = ClientError.ScheduledMessageIsTooFarAhead(maxLeadTime: 3600)
        viewModel.confirm()

        XCTAssertNil(scheduledDate)
        XCTAssertFalse(viewModel.canConfirm)
        XCTAssertEqual(viewModel.errorText, "That's further ahead than your app allows")
    }

    func test_viewModel_errorText_usesTheValidationErrorFormatter() {
        streamChat?.utils.scheduledMessagesConfig.validationErrorFormatter = ValidationErrorFormatter_Mock()
        channelController.validateForScheduling_error = ClientError.ScheduledMessageIsTooFarAhead(maxLeadTime: 3600)

        let viewModel = makeViewModel()

        XCTAssertEqual(viewModel.errorText, "Formatted error")
    }

    // MARK: - Reschedule

    func test_scheduledMessageCustomTimeView_whenRescheduling_snapshot() {
        let preview = ScheduledMessagePreview(title: "Scheduled for Tue, Jan 15 at 09:00", subtitle: "Heads up: the launch moved to Monday.")

        let view = makeView(usage: nil, preview: preview, scheduledMessage: .mock(status: .scheduled))

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_viewModel_title_whenScheduling_isTheScheduleTitle() {
        let viewModel = makeViewModel()

        XCTAssertEqual(viewModel.title, L10n.Composer.ScheduleMessage.title)
    }

    func test_viewModel_title_whenRescheduling_isTheRescheduleTitle() {
        let viewModel = makeViewModel(scheduledMessage: .mock(status: .scheduled))

        XCTAssertEqual(viewModel.title, L10n.ScheduledMessages.Reschedule.title)
    }

    func test_viewModel_whenRescheduling_checksTheMessageAsAnEdit() {
        let scheduledMessage = ScheduledMessage.mock(id: "scheduled", status: .scheduled)

        _ = makeViewModel(scheduledMessage: scheduledMessage)

        XCTAssertEqual(channelController.validateForScheduling_scheduledMessageId, "scheduled")
    }

    func test_viewModel_whenReschedulingToATimeThatIsTooSoon_keepsItAndShowsTheEditError() {
        let soon = Date().addingTimeInterval(30)
        channelController.validateForScheduling_error = ClientError.ScheduledMessageIsTooSoon(minLeadTime: 60)

        let viewModel = makeViewModel(scheduledMessage: .mock(scheduledAt: soon))

        XCTAssertEqual(viewModel.date, soon)
        XCTAssertTrue(viewModel.dateRange.contains(soon))
        XCTAssertEqual(viewModel.errorText, "Pick a later time. Editing can't send a message right away.")
        XCTAssertFalse(viewModel.canConfirm)
    }

    func test_viewModel_whenReschedulingAMessageWhoseTimePassed_picksTheDefaultDate() {
        let viewModel = makeViewModel(scheduledMessage: .mock(scheduledAt: Date().addingTimeInterval(-3600)))

        XCTAssertGreaterThan(viewModel.date, Date())
        XCTAssertNil(viewModel.errorText)
    }

    func test_viewModel_whenRescheduling_picksTheDateOfTheMessage() {
        let scheduledAt = Date().addingTimeInterval(3 * 24 * 3600)

        let viewModel = makeViewModel(scheduledMessage: .mock(scheduledAt: scheduledAt))

        XCTAssertEqual(viewModel.date, scheduledAt)
        XCTAssertNil(viewModel.errorText)
        XCTAssertTrue(viewModel.canConfirm)
    }

    // MARK: - private

    private func makeViewModel(
        scheduledMessage: ScheduledMessage? = nil,
        onSchedule: @escaping @MainActor (Date) -> Void = { _ in }
    ) -> ScheduledMessageCustomTimeViewModel {
        ScheduledMessageCustomTimeViewModel(
            usage: usage,
            scheduledMessage: scheduledMessage,
            channelController: channelController,
            onSchedule: onSchedule
        )
    }

    private func makeView(
        usage: ScheduledMessagesUsage?,
        preview: ScheduledMessagePreview,
        scheduledMessage: ScheduledMessage? = nil,
        config: ChannelConfig = .mock(),
        error: Error? = nil
    ) -> some View {
        // The mocked config has no max lead time. A date in a far month keeps today out of the calendar.
        channelController.channel_mock = .mock(cid: .unique, config: config)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 2 * 3600)!
        channelController.validateForScheduling_error = error
        let options = ScheduledMessageCustomTimeViewOptions(
            usage: usage,
            preview: preview,
            scheduledMessage: scheduledMessage,
            channelController: channelController,
            onSchedule: { _ in },
            onDismiss: {}
        )
        let viewModel = ScheduledMessageCustomTimeViewModel(
            usage: usage,
            scheduledMessage: options.scheduledMessage,
            channelController: options.channelController,
            onSchedule: options.onSchedule
        )
        viewModel.date = calendar.date(from: DateComponents(year: 2030, month: 1, day: 15, hour: 9))!
        return NavigationContainerView {
            ScheduledMessageCustomTimeView(
                factory: DefaultViewFactory.shared,
                viewModel: viewModel,
                preview: preview,
                onDismiss: {}
            )
            .fittingSheetHeight()
        }
        .environment(\.calendar, calendar)
        .environment(\.locale, Locale(identifier: "en_US"))
        .environment(\.timeZone, calendar.timeZone)
        .frame(width: size.width, height: size.height)
    }
}

private final class ValidationErrorFormatter_Mock: ScheduledMessageValidationErrorFormatter {
    func format(_ error: Error, channel: ChatChannel, editing: Bool) -> String {
        "Formatted error"
    }
}

private final class ChannelControllerSpy: ChatChannelController_Mock {
    @Published var validateForScheduling_dates: [Date?] = []

    override func validateForScheduling(
        text: String? = nil,
        quotedMessageId: MessageId? = nil,
        scheduledAt: Date? = nil,
        editing scheduledMessageId: String? = nil,
        completion: @escaping @MainActor (Error?) -> Void
    ) {
        validateForScheduling_dates.append(scheduledAt)
        super.validateForScheduling(
            text: text,
            quotedMessageId: quotedMessageId,
            scheduledAt: scheduledAt,
            editing: scheduledMessageId,
            completion: completion
        )
    }
}
