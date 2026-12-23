//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import XCTest

/// The channel list and the open channel are side by side, so the open channel can be marked from the list.
/// The row of the open channel shows the dot or the count only when the user marked it as unread.
final class SoftUnread_iPad_Tests: StreamTestCase {
    private let alpha = "Alpha"
    private let beta = "Beta"
    private let message = "Test message"

    override func setUpWithError() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "The split view is only used on iPad")
        try super.setUpWithError()
        XCUIDevice.shared.orientation = .landscapeLeft
        backendRobot.generateChannels(channelsCount: 2, channelNames: [alpha, beta], channelDaysAgo: [10, 20], messagesCount: 1)
    }

    func test_openChannelIsMarkedAsUnread_thenItStaysUnreadUntilReopened() {
        GIVEN("user has a channel open next to the channel list") {
            openBeta()
        }
        WHEN("user marks the open channel as unread") {
            userRobot
                .openChannelActions(forChannelNamed: beta)
                .assertMarkUnreadOption(isShown: true)
                .tapOnMarkAsUnread()
        }
        THEN("its row shows the dot while the channel is still open") {
            userRobot.assertChannelUnreadState(.softUnread, channelName: beta)
        }
        WHEN("user opens another channel") {
            userRobot.openChannel(named: alpha)
        }
        THEN("the first channel still shows the dot") {
            userRobot.assertChannelUnreadState(.softUnread, channelName: beta)
        }
        WHEN("user opens the first channel again and leaves it") {
            userRobot
                .openChannel(named: beta)
                .assertMessageIsShown("1")
                .openChannel(named: alpha)
        }
        THEN("the first channel shows no unread mark") {
            userRobot.assertChannelUnreadState(.read, channelName: beta)
        }
    }

    func test_openChannelIsMarkedAsRead_thenNewMessagesAreReadAutomatically() {
        GIVEN("user has a channel open next to the channel list") {
            openBeta()
        }
        AND("user marks its last message as unread") {
            participantRobot.sendMessage(message, inChannelNamed: beta)
            userRobot
                .assertMessageIsShown(message)
                .markMessageAsUnread(message)
                .assertUnreadSeparator()
                .assertChannelUnreadState(.count(1), channelName: beta)
        }
        WHEN("user marks the open channel as read from its actions") {
            userRobot
                .openChannelActions(forChannelNamed: beta)
                .assertMarkUnreadOption(isShown: false)
                .tapOnMarkAsRead()
                .assertChannelUnreadState(.read, channelName: beta)
        }
        AND("participant sends another message") {
            participantRobot.sendMessage("Another message", inChannelNamed: beta)
            userRobot.assertMessageIsShown("Another message")
        }
        THEN("the channel has no unread badge after user opens another one") {
            userRobot
                .openChannel(named: alpha)
                .assertChannelUnreadState(.read, channelName: beta)
        }
    }

    private func openBeta() {
        userRobot
            .login()
            .waitForChannelListToLoad()
            .openChannel(named: beta)
            .assertMessageIsShown("1")
        XCTAssertTrue(ChannelListPage.cell(withName: alpha).isHittable, "The channel list is not next to the open channel")
    }
}
