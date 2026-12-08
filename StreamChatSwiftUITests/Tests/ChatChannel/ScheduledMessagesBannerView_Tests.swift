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
        streamChat?.utils.scheduledMessageDateFormatter = FixedDateFormatter()
    }

    func test_scheduledMessagesBannerView_single() {
        AssertSnapshot(makeView(makeViewModel(pending: 1)), size: size)
    }

    func test_scheduledMessagesBannerView_failed() {
        AssertSnapshot(makeView(makeViewModel(failed: 1)), size: size)
    }

    func test_scheduledMessagesBannerViewModel_text_showsFailedMessagesBeforeTheLimitAndTheCount() {
        XCTAssertEqual(makeViewModel(pending: 2).text, L10n.Composer.ScheduledMessagesBanner.count(2))
        XCTAssertEqual(makeViewModel(pending: 2, limit: 2).text, L10n.Composer.ScheduledMessagesBanner.limit(2, 2))
        XCTAssertEqual(makeViewModel(pending: 2, failed: 1, limit: 2).text, L10n.Composer.ScheduledMessagesBanner.failed(1))
    }

    func test_scheduledMessagesBannerViewModel_linksToAllMessagesWhenThereAreSeveral() {
        XCTAssertEqual(makeViewModel(pending: 1).buttonTitle, "View")
        XCTAssertEqual(makeViewModel(pending: 2, failed: 1).buttonTitle, "View")
        XCTAssertEqual(makeViewModel(failed: 2).buttonTitle, "View all")
        XCTAssertEqual(makeViewModel(pending: 2).buttonTitle, "View all")
        XCTAssertEqual(makeViewModel(pending: 1, limit: 1).buttonTitle, "View all")
    }

    // MARK: - Helpers

    private let size = CGSize(width: 375, height: 100)

    private func makeViewModel(
        pending: Int = 0,
        failed: Int = 0,
        limit: Int? = nil
    ) -> ScheduledMessagesBannerViewModel {
        ScheduledMessagesBannerViewModel(
            channelScheduledMessages: .init(
                scheduledMessages: (0..<pending).map { _ in .mock(status: .scheduled) }
                    + (0..<failed).map { _ in .mock(status: .failed) },
                channelCount: pending,
                channelLimit: limit
            )
        )
    }

    private func makeView(_ viewModel: ScheduledMessagesBannerViewModel) -> some View {
        ScheduledMessagesBannerView(viewModel: viewModel, onTap: {})
            .padding()
            .frame(width: size.width)
    }
}

private final class FixedDateFormatter: ScheduledMessageDateFormatter {
    override func format(_ date: Date) -> String {
        "Fri, Oct 23 at 09:00"
    }

    override func formatAbsolute(_ date: Date) -> String {
        format(date)
    }

    override func formatTimeZone(_ timeZone: TimeZone) -> String {
        "GMT"
    }
}
