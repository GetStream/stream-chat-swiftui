//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
@testable import StreamChatCommonUI
@testable import StreamChatSwiftUI
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class VoiceRecordingTranscriptView_Tests: StreamChatTestCase {
    private let shortText = "Running five minutes late, start without me."
    private let longText = """
    Hey, quick update on the launch. The build is green and QA signed off this morning, \
    so we are good to go from the engineering side. Marketing still needs the final copy \
    for the release notes, and I asked Sam to send it over before lunch. If anything slips \
    we can push the announcement to Thursday, but I would rather keep the date. Let me know \
    what you think and whether you need anything else from me before the call later today. \
    I will also share the dashboard link so everyone can follow the rollout as it happens, \
    and I will ping the support team so they know what to expect from customers.
    """

    override func setUp() {
        super.setUp()

        streamChat = StreamChat(
            chatClient: chatClient,
            utils: Utils(
                mediaLoader: MediaLoader_Mock(),
                composerConfig: .init(isVoiceRecordingEnabled: true)
            )
        )
    }

    // MARK: - Message

    func test_messageView_completedTranscriptFromParticipant_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 160)
    }

    func test_messageView_completedTranscriptFromMe_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: true
        )

        assertMessageSnapshot(message, height: 160)
    }

    func test_messageView_longTranscriptCollapsed_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: longText),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 190)
    }

    func test_messageView_completedTranscriptWithText_snapshot() {
        let message = makeVoiceMessage(
            text: "Listen to this",
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: true
        )

        assertMessageSnapshot(message, height: 190)
    }

    func test_messageView_pendingTranscript_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .pending),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 140)
    }

    func test_messageView_failedTranscript_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .failed, failureReason: .tooLarge),
            isSentByCurrentUser: true
        )

        assertMessageSnapshot(message, height: 140)
    }

    func test_messageView_transcriptWithoutSpeech_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: ""),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 140)
    }

    // MARK: - Transcript

    func test_transcriptView_longTranscriptExpanded_snapshot() {
        let view = VoiceRecordingTranscriptView(
            transcript: VoiceTranscript(status: .completed, text: longText),
            isSentByCurrentUser: false,
            isExpanded: true
        )
        .frame(width: 280)
        .padding()

        AssertSnapshot(view, variants: [.defaultLight], size: CGSize(width: 312, height: 300))
    }

    func test_transcriptView_shortTranscriptExpanded_doesNotShowViewFullTranscript_snapshot() {
        let view = VoiceRecordingTranscriptView(
            transcript: VoiceTranscript(status: .completed, text: shortText),
            isSentByCurrentUser: false,
            isExpanded: true
        )
        .frame(width: 280)
        .padding()

        AssertSnapshot(view, variants: [.defaultLight], size: CGSize(width: 312, height: 100))
    }

    // MARK: - Text Heights

    func test_textHeights_whenFullHeightFitsLimits_doesNotExceedThem() {
        let heights = TranscriptTextHeights(collapsed: 54, expanded: 54, full: 54)

        XCTAssertFalse(heights.exceedsCollapsed)
        XCTAssertFalse(heights.exceedsExpanded)
    }

    func test_textHeights_whenFullHeightIsTallerThanLimits_exceedsThem() {
        let heights = TranscriptTextHeights(collapsed: 54, expanded: 216, full: 300)

        XCTAssertTrue(heights.exceedsCollapsed)
        XCTAssertTrue(heights.exceedsExpanded)
    }

    func test_textHeightsKey_keepsTheTallestOfEachMeasurement() {
        var value = TranscriptTextHeights(collapsed: 54)
        TranscriptTextHeightsKey.reduce(value: &value) { TranscriptTextHeights(expanded: 216) }
        TranscriptTextHeightsKey.reduce(value: &value) { TranscriptTextHeights(full: 300) }

        XCTAssertEqual(value, TranscriptTextHeights(collapsed: 54, expanded: 216, full: 300))
    }

    // MARK: - Private

    private func makeVoiceMessage(
        text: String = "",
        transcript: VoiceTranscript,
        isSentByCurrentUser: Bool
    ) -> ChatMessage {
        ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: text,
            author: .mock(id: .unique),
            attachments: ChatChannelTestHelpers.voiceRecordingAttachments(count: 1, voiceTranscript: transcript),
            isSentByCurrentUser: isSentByCurrentUser
        )
    }

    private func assertMessageSnapshot(
        _ message: ChatMessage,
        height: CGFloat,
        line: UInt = #line,
        file: StaticString = #filePath,
        function: String = #function
    ) {
        let view = MessageView(
            factory: DefaultViewFactory.shared,
            message: message,
            contentWidth: defaultScreenSize.width,
            isFirst: true,
            scrolledId: .constant(nil)
        )
        .frame(width: defaultScreenSize.width, height: height)
        .padding()

        AssertSnapshot(
            view,
            size: CGSize(width: defaultScreenSize.width, height: height),
            line: line,
            file: file,
            function: function
        )
    }
}
