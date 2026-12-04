//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import XCTest

@MainActor final class PlayedReceiptMarker_Tests: StreamChatTestCase {
    private var marker: PlayedReceiptMarker!
    private var capabilities: Set<ChannelCapability> = [.sendMessageMark]
    private let cid = ChannelId(type: .messaging, id: "played-receipts")

    override func setUp() {
        super.setUp()
        setPlayedReceipts(enabled: true)
        marker = PlayedReceiptMarker { [unowned self] _ in capabilities }
    }

    override func tearDown() {
        marker = nil
        chatClient.mockAPIClient.cleanUp()
        super.tearDown()
    }

    func test_messageFromOtherUser_withCapability_marksPlayed() {
        let message = makeMessage()

        marker.messageDidStartPlaying(message)

        XCTAssertEqual(markRequestCount(for: message.id), 1)
        XCTAssertEqual(chatClient.mockAPIClient.request_endpoint?.method, .post)
    }

    func test_playingTwice_marksPlayedOnce() {
        let message = makeMessage()

        marker.messageDidStartPlaying(message)
        marker.messageDidStartPlaying(message)

        XCTAssertEqual(markRequestCount(for: message.id), 1)
    }

    func test_whenMarkFails_marksPlayedAgainOnNextPlay() {
        let message = makeMessage()
        marker.messageDidStartPlaying(message)

        chatClient.mockAPIClient.test_simulateResponse(Result<CreateMessageMarkResponse, Error>.failure(TestError()))
        let retried = expectation(description: "mark request sent again")
        DispatchQueue.main.async {
            self.marker.messageDidStartPlaying(message)
            retried.fulfill()
        }
        wait(for: [retried], timeout: defaultTimeout)

        XCTAssertEqual(markRequestCount(for: message.id), 2)
    }

    func test_withoutCapability_doesNotMarkPlayed() {
        capabilities = []

        marker.messageDidStartPlaying(makeMessage())

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_whenDisabled_doesNotMarkPlayed() {
        setPlayedReceipts(enabled: false)

        marker.messageDidStartPlaying(makeMessage())

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_ownMessage_doesNotMarkPlayed() {
        marker.messageDidStartPlaying(makeMessage(isSentByCurrentUser: true))

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_messageAlreadyPlayed_doesNotMarkPlayed() {
        marker.messageDidStartPlaying(makeMessage(currentUserMarks: [.played]))

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    func test_messageWithoutPlayableAttachment_doesNotMarkPlayed() {
        marker.messageDidStartPlaying(makeMessage(attachments: []))

        XCTAssertNil(chatClient.mockAPIClient.request_endpoint)
    }

    // MARK: - Helpers

    private func markRequestCount(for messageId: MessageId) -> Int {
        let path = EndpointPath.createMessageMark(id: messageId).value
        return chatClient.mockAPIClient.request_allRecordedCalls.filter { $0.endpoint.path.value == path }.count
    }

    private func setPlayedReceipts(enabled: Bool) {
        streamChat = StreamChat(
            chatClient: chatClient,
            utils: Utils(messageListConfig: MessageListConfig(playedReceiptsEnabled: enabled))
        )
    }

    private func makeMessage(
        isSentByCurrentUser: Bool = false,
        currentUserMarks: Set<MessageMarkType> = [],
        attachments: [AnyChatMessageAttachment] = ChatChannelTestHelpers.voiceRecordingAttachments
    ) -> ChatMessage {
        ChatMessage.mock(
            id: .unique,
            cid: cid,
            text: "",
            author: .mock(id: isSentByCurrentUser ? Self.currentUserId : "other-user"),
            attachments: attachments,
            isSentByCurrentUser: isSentByCurrentUser,
            currentUserMarks: currentUserMarks
        )
    }
}
