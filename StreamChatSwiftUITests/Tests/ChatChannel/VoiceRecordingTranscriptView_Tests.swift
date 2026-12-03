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

    func test_messageView_longTranscript_isCutWithViewFullTranscript_snapshot() {
        let message = makeVoiceMessage(
            transcript: VoiceTranscript(status: .completed, text: longText),
            isSentByCurrentUser: false
        )

        assertMessageSnapshot(message, height: 300)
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

    func test_messageView_withoutTranscript_whenCanTranscribe_showsTranscribeFromParticipant_snapshot() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: false)

        assertMessageSnapshot(message, height: 140, canTranscribe: true)
    }

    func test_messageView_withoutTranscript_whenCanTranscribe_showsTranscribeFromMe_snapshot() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: true)

        assertMessageSnapshot(message, height: 140, canTranscribe: true)
    }

    func test_messageView_withoutTranscript_whenCannotTranscribe_snapshot() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: false)

        assertMessageSnapshot(message, height: 110, canTranscribe: false)
    }

    // MARK: - Transcript Text

    func test_transcriptText_whenWithinLimit_isNotTruncated() {
        let text = VoiceTranscriptText("Hello there", characterLimit: 11)

        XCTAssertEqual(text.text, "Hello there")
        XCTAssertFalse(text.isTruncated)
    }

    func test_transcriptText_whenLimitFallsInsideAWord_cutsAtThePreviousWord() {
        let text = VoiceTranscriptText("Hello there friend", characterLimit: 14)

        XCTAssertEqual(text.text, "Hello there…")
        XCTAssertTrue(text.isTruncated)
    }

    func test_transcriptText_whenLimitFallsOnAWordEnd_keepsTheWholeWord() {
        let text = VoiceTranscriptText("Hello there friend", characterLimit: 11)

        XCTAssertEqual(text.text, "Hello there…")
        XCTAssertTrue(text.isTruncated)
    }

    func test_transcriptText_whenFirstWordIsLongerThanLimit_cutsTheWord() {
        let text = VoiceTranscriptText("Supercalifragilistic", characterLimit: 5)

        XCTAssertEqual(text.text, "Super…")
        XCTAssertTrue(text.isTruncated)
    }

    func test_transcriptText_defaultLimit_cutsLongTranscriptWithin400Characters() {
        let text = VoiceTranscriptText(longText, characterLimit: 400)

        XCTAssertTrue(text.isTruncated)
        XCTAssertLessThanOrEqual(text.text.count, 401)
        XCTAssertTrue(longText.hasPrefix(String(text.text.dropLast())))
        XCTAssertTrue(text.text.hasSuffix("…"))
    }

    // MARK: - Can Request Transcript

    func test_canRequestVoiceTranscript_whenVoiceRecordingHasNoTranscript_isTrue() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: false)

        XCTAssertTrue(message.canRequestVoiceTranscript)
    }

    func test_canRequestVoiceTranscript_whenVoiceRecordingHasTranscript_isFalse() {
        let transcripts: [VoiceTranscript] = [
            VoiceTranscript(status: .pending),
            VoiceTranscript(status: .completed, text: "Hello"),
            VoiceTranscript(status: .failed, failureReason: .unavailable)
        ]

        for transcript in transcripts {
            let message = makeVoiceMessage(transcript: transcript, isSentByCurrentUser: false)

            XCTAssertFalse(message.canRequestVoiceTranscript, "\(transcript.status.rawValue)")
        }
    }

    func test_canRequestVoiceTranscript_whenMessageIsNotSent_isFalse() {
        let message = makeVoiceMessage(transcript: nil, isSentByCurrentUser: true, localState: .pendingSend)

        XCTAssertFalse(message.canRequestVoiceTranscript)
    }

    func test_canRequestVoiceTranscript_whenMessageHasNoVoiceRecording_isFalse() {
        let message = ChatMessage.mock(id: .unique, cid: .unique, text: "Hello", author: .mock(id: .unique))

        XCTAssertFalse(message.canRequestVoiceTranscript)
    }

    // MARK: - Private

    private func makeVoiceMessage(
        text: String = "",
        transcript: VoiceTranscript?,
        isSentByCurrentUser: Bool,
        localState: LocalMessageState? = nil
    ) -> ChatMessage {
        ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: text,
            author: .mock(id: .unique),
            attachments: ChatChannelTestHelpers.voiceRecordingAttachments(count: 1, voiceTranscript: transcript),
            localState: localState,
            isSentByCurrentUser: isSentByCurrentUser
        )
    }

    private func assertMessageSnapshot(
        _ message: ChatMessage,
        height: CGFloat,
        canTranscribe: Bool = false,
        line: UInt = #line,
        file: StaticString = #filePath,
        function: String = #function
    ) {
        let messageViewModel = MessageViewModel(
            message: message,
            channel: .mockDMChannel(ownCapabilities: canTranscribe ? [.transcribeVoiceMessage] : [])
        )
        let view = MessageView(
            factory: DefaultViewFactory.shared,
            message: message,
            contentWidth: defaultScreenSize.width,
            isFirst: true,
            scrolledId: .constant(nil),
            messageViewModel: messageViewModel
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
