//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatCommonUI
@testable import StreamChatSwiftUI
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class ScheduledMessagesBannerView_Tests: StreamChatTestCase {
    override func setUp() {
        super.setUp()
        streamChat?.utils.scheduledMessagesConfig.dateFormatter = FixedDateFormatter()
    }

    func test_scheduledMessagesBannerView_single() {
        AssertSnapshot(makeView(makeState(pending: 1)), size: size)
    }

    func test_scheduledMessagesBannerView_failed() {
        AssertSnapshot(makeView(makeState(failed: 1)), size: size)
    }

    func test_scheduledMessagesBannerState_text_showsFailedMessagesBeforeTheLimitAndTheCount() {
        XCTAssertEqual(makeState(pending: 2).text, L10n.Composer.ScheduledMessagesBanner.count(2))
        XCTAssertEqual(makeState(pending: 2, limit: 2).text, L10n.Composer.ScheduledMessagesBanner.limit(2, 2))
        XCTAssertEqual(makeState(pending: 2, failed: 1, limit: 2).text, L10n.Composer.ScheduledMessagesBanner.failed(1))
    }

    func test_scheduledMessagesBannerState_linksToAllMessagesWhenThereAreSeveral() {
        XCTAssertEqual(makeState(pending: 1).linkText, "View")
        XCTAssertEqual(makeState(pending: 2, failed: 1).linkText, "View")
        XCTAssertEqual(makeState(failed: 2).linkText, "View all")
        XCTAssertEqual(makeState(pending: 2).linkText, "View all")
        XCTAssertEqual(makeState(pending: 1, limit: 1).linkText, "View all")
    }

    func test_scheduledMessagesBannerState_whenTheQuoteIsDeleted_offersToRemoveIt() {
        XCTAssertEqual(makeState(quoteDeleted: true).text, "The quoted message was deleted")
        XCTAssertEqual(makeState(quoteDeleted: true).linkText, "Remove quote")
    }

    // MARK: - Helpers

    private let size = CGSize(width: 375, height: 100)

    private func makeState(
        pending: Int = 0,
        failed: Int = 0,
        limit: Int? = nil,
        quoteDeleted: Bool = false
    ) -> ScheduledMessagesBannerState {
        ScheduledMessagesBannerState(
            scheduledMessages: (0..<pending).map { _ in .mock(status: .scheduled) }
                + (0..<failed).map { _ in .mock(status: .failed) },
            channelCount: pending,
            channelLimit: limit,
            quoteDeleted: quoteDeleted
        )
    }

    private func makeView(_ state: ScheduledMessagesBannerState) -> some View {
        ScheduledMessagesBannerView(state: state, action: {})
            .padding()
            .frame(width: size.width)
    }
}

private struct FixedDateFormatter: ScheduledMessageDateFormatter {
    func format(_ date: Date) -> String {
        "Fri, Oct 23 at 09:00"
    }

    func formatAbsolute(_ date: Date) -> String {
        format(date)
    }

    func formatTimeZone(_ timeZone: TimeZone) -> String {
        "GMT"
    }
}
