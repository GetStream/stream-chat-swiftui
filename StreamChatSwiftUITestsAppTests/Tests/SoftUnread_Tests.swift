//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import XCTest

final class SoftUnread_Tests: StreamTestCase {
    private let alpha = "Alpha"
    private let beta = "Beta"
    private let message = "Test message"

    override func setUpWithError() throws {
        try super.setUpWithError()
        backendRobot.generateChannels(channelsCount: 2, channelNames: [alpha, beta], channelDaysAgo: [10, 20], messagesCount: 1)
    }

    // MARK: - Channel actions

    func test_userMarksChannelAsUnread_thenOnlyTheDotIsShown() {
        GIVEN("user opens the actions of a read channel") {
            userRobot
                .login()
                .waitForChannelListToLoad()
                .assertChannelUnreadState(.read, channelName: beta)
                .openChannelActions(forChannelNamed: beta)
                .assertMarkUnreadOption(isShown: true)
        }
        WHEN("user marks the channel as unread") {
            userRobot.tapOnMarkAsUnread()
        }
        THEN("the channel shows a dot without a count") {
            userRobot
                .assertChannelUnreadState(.softUnread, channelName: beta)
                .assertChannelUnreadState(.read, channelName: alpha)
        }
    }

    func test_userMarksSoftUnreadChannelAsRead_thenTheDotIsGone() {
        GIVEN("user has a channel marked as unread") {
            markBetaAsUnread()
        }
        AND("the channel actions offer to mark it as read") {
            userRobot
                .openChannelActions(forChannelNamed: beta)
                .assertMarkUnreadOption(isShown: false)
        }
        WHEN("user marks the channel as read") {
            userRobot.tapOnMarkAsRead()
        }
        THEN("the channel shows no unread mark") {
            userRobot.assertChannelUnreadState(.read, channelName: beta)
        }
    }

    // MARK: - Persistence

    func test_softUnreadIsKept_whenAppIsRelaunched() {
        GIVEN("user has a channel marked as unread") {
            markBetaAsUnread()
        }
        WHEN("user relaunches the app") {
            app.terminate()
            app.launchArguments.append("KEEP_LOCAL_STORAGE")
            app.launch()
            userRobot.login().waitForChannelListToLoad()
        }
        THEN("the channel still shows the dot") {
            userRobot.assertChannelUnreadState(.softUnread, channelName: beta)
        }
    }

    // MARK: - Clearing

    func test_userOpensSoftUnreadChannel_thenItIsMarkedAsRead() {
        GIVEN("user has a channel marked as unread") {
            markBetaAsUnread()
        }
        WHEN("user opens the channel and goes back") {
            userRobot
                .openChannel(named: beta)
                .assertMessageIsShown("1")
                .moveToChannelListFromMessageList()
        }
        THEN("the channel shows no unread mark") {
            userRobot.assertChannelUnreadState(.read, channelName: beta)
        }
    }

    func test_participantSendsMessage_thenTheDotBecomesACount() {
        GIVEN("user has a channel marked as unread") {
            markBetaAsUnread()
        }
        WHEN("participant sends a message to the channel") {
            participantRobot.sendMessage(message, inChannelNamed: beta)
        }
        THEN("the channel shows the count instead of the dot") {
            userRobot.assertChannelUnreadState(.count(1), channelName: beta)
        }
    }

    func test_userSendsMessageOnOtherDevice_thenTheDotIsGone() {
        GIVEN("user has a channel marked as unread") {
            markBetaAsUnread()
        }
        WHEN("user sends a message to the channel on another device") {
            backendRobot.sendMessageOnOtherDevice(message, inChannelNamed: beta)
        }
        THEN("the channel moves up and shows no unread mark") {
            userRobot
                .assertChannelName(beta, at: 0)
                .assertChannelUnreadState(.read, channelName: beta)
        }
    }

    func test_userReactsOnOtherDevice_thenTheDotIsGone() {
        GIVEN("user has a channel marked as unread") {
            markBetaAsUnread()
        }
        WHEN("user reacts to a message of the channel on another device") {
            backendRobot.addReactionOnOtherDevice(inChannelNamed: beta)
        }
        THEN("the channel shows no unread mark") {
            userRobot.assertChannelUnreadState(.read, channelName: beta)
        }
    }

    // MARK: - Sync

    func test_softUnreadIsSyncedFromOtherDevice() {
        GIVEN("user is in the channel list") {
            userRobot
                .login()
                .waitForChannelListToLoad()
                .assertChannelUnreadState(.read, channelName: beta)
        }
        WHEN("user marks the channel as unread on another device") {
            backendRobot.markChannelUnreadOnOtherDevice(named: beta)
        }
        THEN("the channel shows the dot") {
            userRobot.assertChannelUnreadState(.softUnread, channelName: beta)
        }
        WHEN("user marks the channel as read on another device") {
            backendRobot.markChannelReadOnOtherDevice(named: beta)
        }
        THEN("the channel shows no unread mark") {
            userRobot.assertChannelUnreadState(.read, channelName: beta)
        }
    }

    private func markBetaAsUnread() {
        userRobot
            .login()
            .waitForChannelListToLoad()
            .openChannelActions(forChannelNamed: beta)
            .tapOnMarkAsUnread()
            .assertChannelUnreadState(.softUnread, channelName: beta)
    }
}
