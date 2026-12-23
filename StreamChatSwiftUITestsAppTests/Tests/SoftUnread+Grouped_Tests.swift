//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import XCTest

/// The group loads one channel (Alpha). Beta counts in the group without being loaded in it.
final class SoftUnreadGrouped_Tests: StreamTestCase {
    private let alpha = "Alpha"
    private let beta = "Beta"
    private let message = "Test message"

    override func setUpWithError() throws {
        app.launchArguments.append("SHOW_GROUPED_CHANNELS")
        try super.setUpWithError()
        backendRobot.generateChannels(
            channelsCount: 2,
            channelNames: [alpha, beta],
            channelGroups: ["current", "current"],
            channelDaysAgo: [10, 20],
            messagesCount: 1
        )
    }

    func test_participantSendsMessageToNotLoadedSoftUnreadChannel_thenGroupCountStays() {
        GIVEN("a channel that isn't loaded in the group is soft unread") {
            loginWithBetaSoftUnread()
        }
        WHEN("participant sends a message to the channel") {
            participantRobot.sendMessage(message, inChannelNamed: beta)
        }
        THEN("the channel joins the group with a count and the group still counts it once") {
            userRobot
                .assertGroupChannelsCount(2)
                .assertGroupChannelUnreadState(.count(1), channelName: beta)
                .assertGroupUnreadCount(1)
        }
    }

    func test_userSendsMessageToNotLoadedSoftUnreadChannel_thenGroupCountDrops() {
        GIVEN("a channel that isn't loaded in the group is soft unread") {
            loginWithBetaSoftUnread()
        }
        WHEN("user sends a message to the channel on another device") {
            backendRobot.sendMessageOnOtherDevice(message, inChannelNamed: beta)
        }
        THEN("the channel joins the group as read and the group count drops") {
            userRobot
                .assertGroupChannelsCount(2)
                .assertGroupChannelUnreadState(.read, channelName: beta)
                .assertGroupUnreadCount(0)
        }
    }

    func test_userReactsInNotLoadedSoftUnreadChannel_thenGroupCountDrops() {
        GIVEN("a channel that isn't loaded in the group is soft unread") {
            loginWithBetaSoftUnread()
        }
        WHEN("user reacts to a message of the channel on another device") {
            backendRobot.addReactionOnOtherDevice(inChannelNamed: beta)
        }
        THEN("the group count drops and the channel stays out of the group") {
            userRobot
                .assertAllChannelsUnreadState(.read, channelName: beta)
                .assertGroupUnreadCount(0)
                .assertGroupChannelsCount(1)
        }
    }

    func test_notLoadedChannelIsMarkedAsUnread_thenGroupCountFollowsIt() {
        GIVEN("every channel of the group is read") {
            userRobot
                .login()
                .assertGroupChannelsCount(1)
                .assertAllChannelsUnreadState(.read, channelName: beta)
                .assertGroupUnreadCount(0)
        }
        WHEN("the channel that isn't loaded in the group is marked as unread") {
            backendRobot.markChannelUnreadOnOtherDevice(named: beta)
        }
        THEN("the group counts it") {
            userRobot
                .assertAllChannelsUnreadState(.softUnread, channelName: beta)
                .assertGroupUnreadCount(1)
                .assertGroupChannelsCount(1)
        }
        WHEN("participant sends a message to the channel") {
            participantRobot.sendMessage(message, inChannelNamed: beta)
        }
        THEN("the channel joins the group and is still counted once") {
            userRobot
                .assertGroupChannelsCount(2)
                .assertGroupChannelUnreadState(.count(1), channelName: beta)
                .assertGroupUnreadCount(1)
        }
        WHEN("the channel is marked as read") {
            backendRobot.markChannelReadOnOtherDevice(named: beta)
        }
        THEN("the group count drops") {
            userRobot
                .assertGroupChannelUnreadState(.read, channelName: beta)
                .assertGroupUnreadCount(0)
        }
    }

    private func loginWithBetaSoftUnread() {
        backendRobot.markChannelUnreadOnOtherDevice(named: beta)
        userRobot
            .login()
            .assertGroupChannelsCount(1)
            .assertGroupChannelUnreadState(.read, channelName: alpha)
            .assertAllChannelsUnreadState(.softUnread, channelName: beta)
            .assertGroupUnreadCount(1)
    }
}
