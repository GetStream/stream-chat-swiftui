//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import XCTest

/// The unread state a channel row can show.
enum ChannelUnreadState: Equatable {
    case read
    case softUnread
    case count(Int)
}

// MARK: Actions

extension UserRobot {
    @discardableResult
    func openChannel(named name: String) -> Self {
        ChannelListPage.cell(withName: name).wait().waitForHitPoint().safeTap()
        return self
    }

    @discardableResult
    func openChannelActions(forChannelNamed name: String) -> Self {
        ChannelListPage.cell(withName: name).wait().waitForHitPoint().swipeLeft()
        return tapOnMoreSwipeAction()
    }

    @discardableResult
    func tapOnMarkAsUnread() -> Self {
        ChannelActionsPage.Sheet.markAsUnread.wait().safeTap()
        return self
    }

    @discardableResult
    func tapOnMarkAsRead() -> Self {
        ChannelActionsPage.Sheet.markAsRead.wait().safeTap()
        return self
    }
}

// MARK: Asserts

extension UserRobot {
    @discardableResult
    func assertChannelUnreadState(
        _ state: ChannelUnreadState,
        channelName: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> Self {
        assertUnreadState(state, in: ChannelListPage.cell(withName: channelName), file: file, line: line)
    }

    /// Only one of the two actions is offered, depending on the unread state.
    @discardableResult
    func assertMarkUnreadOption(isShown: Bool, file: StaticString = #filePath, line: UInt = #line) -> Self {
        let sheet = ChannelActionsPage.Sheet.self
        let shown = isShown ? sheet.markAsUnread : sheet.markAsRead
        let hidden = isShown ? sheet.markAsRead : sheet.markAsUnread
        XCTAssertTrue(shown.wait().exists, "The expected action is not shown", file: file, line: line)
        XCTAssertFalse(hidden.exists, "The opposite action is shown", file: file, line: line)
        return self
    }

    @discardableResult
    func assertGroupUnreadCount(_ count: Int, file: StaticString = #filePath, line: UInt = #line) -> Self {
        let label = GroupedChannelsPage.unreadCount.wait(timeout: XCUIElement.longWaitTimeout).waitForText("\(count)").label
        XCTAssertEqual("\(count)", label, "Unexpected group unread count", file: file, line: line)
        return self
    }

    @discardableResult
    func assertGroupChannelsCount(_ count: Int, file: StaticString = #filePath, line: UInt = #line) -> Self {
        XCTAssertEqual(count, GroupedChannelsPage.groupCells.waitCount(count).count, "Unexpected loaded channels", file: file, line: line)
        return self
    }

    @discardableResult
    func assertGroupChannelUnreadState(
        _ state: ChannelUnreadState,
        channelName: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> Self {
        assertUnreadState(state, in: GroupedChannelsPage.groupCell(withName: channelName), file: file, line: line)
    }

    @discardableResult
    func assertAllChannelsUnreadState(
        _ state: ChannelUnreadState,
        channelName: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> Self {
        assertUnreadState(state, in: GroupedChannelsPage.allChannelsCell(withName: channelName), file: file, line: line)
    }

    /// Checks the badge, that the other kind of badge is not shown, and what VoiceOver reads for the row.
    private func assertUnreadState(_ state: ChannelUnreadState, in cell: XCUIElement, file: StaticString, line: UInt) -> Self {
        XCTAssertTrue(cell.wait(timeout: XCUIElement.longWaitTimeout).exists, "Channel is not shown", file: file, line: line)
        let dot = UnreadMessagesPage.channelSoftUnreadDot(in: cell)
        let count = UnreadMessagesPage.channelUnreadCount(in: cell)
        switch state {
        case .read:
            XCTAssertFalse(dot.waitForDisappearance().exists, "Soft unread dot is shown", file: file, line: line)
            XCTAssertFalse(count.waitForDisappearance().exists, "Unread count is shown", file: file, line: line)
            assertLabel(of: cell, contains: "unread", false, file: file, line: line)
        case .softUnread:
            XCTAssertTrue(dot.wait().exists, "Soft unread dot is not shown", file: file, line: line)
            XCTAssertFalse(count.exists, "Unread count is shown with the dot", file: file, line: line)
            assertLabel(of: cell, contains: "Marked as unread", true, file: file, line: line)
        case let .count(value):
            XCTAssertEqual("\(value)", count.wait().waitForText("\(value)").label, file: file, line: line)
            XCTAssertFalse(dot.exists, "Soft unread dot is shown with the count", file: file, line: line)
            assertLabel(of: cell, contains: "\(value) unread", true, file: file, line: line)
        }
        return self
    }

    /// Waits, because the row of an open channel shows no count to wait for.
    private func assertLabel(of cell: XCUIElement, contains text: String, _ isExpected: Bool, file: StaticString, line: UInt) {
        let predicate = NSPredicate(format: isExpected ? "label CONTAINS %@" : "NOT (label CONTAINS %@)", text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: cell)
        let result = XCTWaiter.wait(for: [expectation], timeout: XCUIElement.waitTimeout)
        XCTAssertEqual(.completed, result, "Unexpected row label '\(cell.label)'", file: file, line: line)
    }
}
