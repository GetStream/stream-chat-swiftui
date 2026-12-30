//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
import XCTest

class ChannelControllerFactory_Tests: StreamChatTestCase {
    func test_channelControllerFactory_creation() {
        // Given
        let factory = ChannelControllerFactory()
        let channelId = ChannelId.unique

        // When
        let controller1 = factory.makeChannelController(for: channelId)
        let controller2 = factory.makeChannelController(for: channelId)

        // Then
        XCTAssert(controller1 === controller2)
    }

    func test_channelControllerFactory_includesScheduledMessages() {
        let factory = ChannelControllerFactory()

        let controller = factory.makeChannelController(for: .unique)

        XCTAssertTrue(controller.channelQuery.includeScheduledMessages)
    }

    func test_channelControllerFactory_removal() {
        // Given
        let factory = ChannelControllerFactory()
        let channelId = ChannelId.unique

        // When
        let controller1 = factory.makeChannelController(for: channelId)
        factory.clearCurrentController()
        let controller2 = factory.makeChannelController(for: channelId)

        // Then
        XCTAssert(controller1 !== controller2)
    }

    func test_channelControllerFactory_standaloneDoesNotShareOrReplaceCurrentController() {
        let factory = ChannelControllerFactory()
        let channelId = ChannelId.unique

        let shared = factory.makeChannelController(for: channelId)
        let standalone = factory.makeStandaloneChannelController(for: channelId)

        XCTAssert(standalone !== shared)
        XCTAssert(factory.currentChannelController === shared)
        XCTAssertTrue(standalone.channelQuery.includeScheduledMessages)
    }
}
