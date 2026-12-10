//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class ScheduledMessageCustomTimeView_Tests: StreamChatTestCase {
    private let size = CGSize(width: defaultScreenSize.width, height: 880)
    private let usage = ScheduledMessagesUsage(channelCount: 2, channelLimit: 10, userCount: 2, userLimit: 100)
    private let userLimitReachedUsage = ScheduledMessagesUsage(channelCount: 2, channelLimit: 10, userCount: 100, userLimit: 100)
    private let textPreview = ScheduledMessagePreview(
        title: "Message to Maya Ross",
        subtitle: "Heads up: the launch moved to Monday."
    )
    private lazy var channelController: ChatChannelController_Mock = {
        let controller = ChatChannelController_Mock(channelQuery: .init(cid: .unique), channelListQuery: nil, client: chatClient)
        controller.channel_mock = .mock(cid: .unique)
        return controller
    }()

    override func setUp() {
        super.setUp()
        streamChat?.utils.scheduledMessageDateFormatter = ScheduledMessageDateFormatter(locale: Locale(identifier: "en_US"))
    }

    func test_scheduledMessageCustomTimeView_snapshot() {
        let view = makeView(usage: usage, preview: textPreview)

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_scheduledMessageCustomTimeView_whenThereIsNoChannelLimit_snapshot() {
        let view = makeView(usage: nil, preview: textPreview)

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
        cancellable.cancel()
    }

    func test_viewModel_confirm_schedulesAtThePickedMinute() {
        var scheduledDate: Date?
        let viewModel = makeViewModel(onSchedule: { scheduledDate = $0 })
        let date = viewModel.date

        viewModel.confirm()

        XCTAssertEqual(scheduledDate, date.roundedToMinute(.down))
    }

    // MARK: - Limit

    func test_scheduledMessageCustomTimeView_whenTheUserLimitIsReached_snapshot() {
        let view = makeView(usage: userLimitReachedUsage, preview: textPreview)

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_viewModel_whenTheUserLimitIsNotReached_hasNoLimitNotice() {
        let usages: [ScheduledMessagesUsage?] = [
            usage,
            ScheduledMessagesUsage(channelCount: 2, channelLimit: 10, userCount: 100, userLimit: nil),
            nil
        ]

        for usage in usages {
            let viewModel = makeViewModel(usage: usage)

            XCTAssertNil(viewModel.limitNoticeTitle)
            XCTAssertTrue(viewModel.canConfirm)
        }
    }

    func test_viewModel_whenTheUserLimitIsReached_showsTheLimitNotice() {
        let viewModel = makeViewModel(usage: userLimitReachedUsage)

        XCTAssertEqual(viewModel.limitNoticeTitle, "You've reached your limit of 100 scheduled messages.")
        XCTAssertFalse(viewModel.canConfirm)
    }

    func test_viewModel_confirm_whenTheUserLimitIsReached_doesNotSchedule() {
        var scheduledDate: Date?
        let viewModel = makeViewModel(usage: userLimitReachedUsage, onSchedule: { scheduledDate = $0 })

        viewModel.confirm()

        XCTAssertNil(scheduledDate)
    }

    // MARK: - Reschedule

    func test_scheduledMessageCustomTimeView_whenRescheduling_snapshot() {
        let preview = ScheduledMessagePreview(title: "Scheduled for Tue, Jan 15 at 09:00", subtitle: "Heads up: the launch moved to Monday.")

        let view = makeView(usage: nil, preview: preview, scheduledMessage: .mock(status: .scheduled))

        assertSnapshotWithoutVisualEffects(view, size: size)
    }

    func test_viewModel_whenReschedulingAMessageWhoseTimePassed_picksTheDefaultDate() {
        let viewModel = makeViewModel(scheduledMessage: .mock(scheduledAt: Date().addingTimeInterval(-3600)))

        XCTAssertEqual(viewModel.date, Date.tomorrowMorning)
    }

    func test_viewModel_whenRescheduling_picksTheDateOfTheMessage() {
        let scheduledAt = Date().addingTimeInterval(3 * 24 * 3600)

        let viewModel = makeViewModel(scheduledMessage: .mock(scheduledAt: scheduledAt))

        XCTAssertEqual(viewModel.date, scheduledAt)
    }

    // MARK: - private

    private func makeViewModel(
        usage: ScheduledMessagesUsage? = nil,
        scheduledMessage: ScheduledMessage? = nil,
        onSchedule: @escaping @MainActor (Date) -> Void = { _ in }
    ) -> ScheduledMessageCustomTimeViewModel {
        ScheduledMessageCustomTimeViewModel(
            channelController: channelController,
            usage: usage,
            scheduledMessage: scheduledMessage,
            onSchedule: onSchedule
        )
    }

    private func makeView(
        usage: ScheduledMessagesUsage?,
        preview: ScheduledMessagePreview,
        scheduledMessage: ScheduledMessage? = nil
    ) -> some View {
        // The mocked config has no max lead time. A date in a far month keeps today out of the calendar.
        channelController.channel_mock = .mock(cid: .unique, config: .mock())
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 2 * 3600)!
        let viewModel = ScheduledMessageCustomTimeViewModel(
            channelController: channelController,
            usage: usage,
            scheduledMessage: scheduledMessage,
            onSchedule: { _ in }
        )
        viewModel.date = calendar.date(from: DateComponents(year: 2030, month: 1, day: 15, hour: 9))!
        return ScheduledMessageCustomTimeView(
            factory: DefaultViewFactory.shared,
            viewModel: viewModel,
            preview: preview,
            onDismiss: {}
        )
        .environment(\.calendar, calendar)
        .environment(\.locale, Locale(identifier: "en_US"))
        .environment(\.timeZone, calendar.timeZone)
        .frame(width: size.width, height: size.height)
    }
}
