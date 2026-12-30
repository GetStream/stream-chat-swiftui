//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import AVFoundation
import Combine
@testable import StreamChat
@testable import StreamChatSwiftUI
@testable import StreamChatTestTools
import SwiftUI
import XCTest

@MainActor class MessageComposerViewModel_Tests: StreamChatTestCase {
    private let testImage = UIImage(systemName: "checkmark")!
    private var mockURL: URL!
    
    private var defaultAsset: AddedAsset {
        AddedAsset(
            image: testImage,
            id: .unique,
            url: mockURL,
            type: .image
        )
    }
    
    override func setUp() {
        super.setUp()
        mockURL = generateURL()
        writeMockData(for: mockURL)
    }
    
    override func tearDown() {
        super.tearDown()
        if let mockURL {
            try? FileManager.default.removeItem(at: mockURL)
        }
    }
    
    func test_messageComposerVM_recordingGestureOverlay_shownWhenQuotedOnlyAndEmpty() {
        let quoted = ChatMessage.mock(id: .unique, cid: .unique, text: "Quoted", author: .mock(id: .unique))
        var quotedRef: ChatMessage? = quoted
        let binding = Binding<ChatMessage?>(
            get: { quotedRef },
            set: { quotedRef = $0 }
        )
        let viewModel = MessageComposerViewModel(
            channelController: makeChannelController(),
            messageController: nil,
            quotedMessage: binding
        )

        XCTAssertFalse(viewModel.hasContent)
        XCTAssertTrue(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_messageComposerVM_sendButtonDisabled() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        let buttonEnabled = viewModel.hasContent
        
        // Then
        XCTAssert(buttonEnabled == false)
    }
    
    func test_messageComposerVM_emptySpaceButtonDisabled() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.text = "      "
        
        // Then
        XCTAssert(viewModel.hasContent == false)
    }

    func test_messageComposerVM_sendButtonEnabled_addedAsset() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.imageTapped(defaultAsset)
        let buttonEnabled = viewModel.hasContent
        
        // Then
        XCTAssert(buttonEnabled == true)
        XCTAssertEqual(viewModel.composerAssets.count, 1)
    }
    
    func test_messageComposerVM_sendButtonEnabled_addedFile() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.addFileURLs([mockURL])
        let buttonEnabled = viewModel.hasContent

        // Then
        XCTAssert(buttonEnabled == true)
        XCTAssertEqual(viewModel.composerAssets.count, 1)
    }

    func test_messageComposerVM_onCommandSelected_setsInstantCommand() {
        // Given
        let viewModel = makeComposerViewModel()
        let textBinding = Binding(
            get: { viewModel.text },
            set: { viewModel.text = $0 }
        )
        let rangeBinding = Binding(
            get: { viewModel.selectedRangeLocation },
            set: { viewModel.selectedRangeLocation = $0 }
        )
        let commandBinding = Binding(
            get: { viewModel.composerCommand },
            set: { viewModel.composerCommand = $0 }
        )
        let displayInfo = CommandDisplayInfo(
            displayName: "Giphy",
            icon: UIImage(systemName: "photo") ?? UIImage(),
            format: "/giphy [text]",
            isInstant: true
        )
        let command = ComposerCommand(
            id: "/giphy",
            typingSuggestion: TypingSuggestion.empty,
            displayInfo: displayInfo
        )

        // When
        viewModel.pickerTypeState = .expanded(.none)
        viewModel.composerCommand = ComposerCommand(
            id: "instantCommands",
            typingSuggestion: TypingSuggestion.empty,
            displayInfo: nil
        )
        viewModel.handleCommand(
            for: textBinding,
            selectedRangeLocation: rangeBinding,
            command: commandBinding,
            extraData: ["instantCommand": command]
        )

        // Then
        XCTAssertEqual(viewModel.composerCommand?.id, "/giphy")
    }

    func test_messageComposerVM_instantCommand_clearsMediaAttachments() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.imageTapped(defaultAsset)
        XCTAssertEqual(viewModel.composerAssets.count, 1)

        // When
        viewModel.composerCommand = makeGiphyCommand()

        // Then
        XCTAssertTrue(viewModel.composerAssets.isEmpty)
    }

    func test_messageComposerVM_instantCommand_clearsFileAttachments() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.addFileURLs([mockURL])
        XCTAssertEqual(viewModel.composerAssets.count, 1)

        // When
        viewModel.composerCommand = makeGiphyCommand()

        // Then
        XCTAssertTrue(viewModel.composerAssets.isEmpty)
    }

    func test_messageComposerVM_instantCommand_clearsCustomAttachments() {
        // Given
        let viewModel = makeComposerViewModel()
        let attachment = CustomAttachment(id: .unique, content: .mockFile)
        viewModel.customAttachmentTapped(attachment)
        XCTAssertEqual(viewModel.addedCustomAttachments.count, 1)

        // When
        viewModel.composerCommand = makeGiphyCommand()

        // Then
        XCTAssertTrue(viewModel.addedCustomAttachments.isEmpty)
    }

    func test_messageComposerVM_instantCommand_clearsVoiceRecordings() {
        // Given
        let viewModel = makeComposerViewModel()
        let recording = AddedVoiceRecording(url: mockURL, duration: 1.0, waveform: [])
        viewModel.addedVoiceRecordings = [recording]

        // When
        viewModel.composerCommand = makeGiphyCommand()

        // Then
        XCTAssertTrue(viewModel.addedVoiceRecordings.isEmpty)
    }

    func test_messageComposerVM_sendButtonEnabled_addedCustomAttachment() {
        // Given
        let viewModel = makeComposerViewModel()
        let attachment = CustomAttachment(id: .unique, content: .mockFile)
        
        // When
        viewModel.customAttachmentTapped(attachment)
        let buttonEnabled = viewModel.hasContent
        
        // Then
        XCTAssert(buttonEnabled == true)
        XCTAssertEqual(viewModel.addedCustomAttachments.count, 1)
    }
    
    func test_messageComposerVM_changePickerState() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.change(pickerState: .custom)
        
        // Then
        XCTAssert(viewModel.pickerState == .custom)
    }
    
    func test_messageComposerVM_imageRemovalByTappingTwice() {
        // Given
        let viewModel = makeComposerViewModel()
        let asset = defaultAsset
        
        // When
        viewModel.imageTapped(asset) // added to the attachments list
        viewModel.imageTapped(asset) // removed from the attachments list
        
        // Then
        XCTAssert(viewModel.composerAssets.isEmpty)
    }
    
    func test_messageComposerVM_removeFileAttachment() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.composerAssets = [.addedFile(mockURL)]
        viewModel.removeAttachment(with: mockURL.absoluteString)
        
        // Then
        XCTAssert(viewModel.composerAssets.isEmpty)
    }
    
    func test_messageComposerVM_removeImageAttachment() {
        // Given
        let viewModel = makeComposerViewModel()
        let asset = defaultAsset
        
        // When
        viewModel.imageTapped(asset)
        viewModel.removeAttachment(with: asset.id)
        
        // Then
        XCTAssert(viewModel.composerAssets.isEmpty)
    }
    
    func test_messageComposerVM_cameraImageAdded() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.cameraImageAdded(defaultAsset)
        
        // Then
        XCTAssertEqual(viewModel.composerAssets.count, 1)
        XCTAssert(viewModel.pickerState == .photos)
    }
    
    func test_messageComposerVM_imageIsSelected() {
        // Given
        let viewModel = makeComposerViewModel()
        let asset = defaultAsset
        
        // When
        viewModel.imageTapped(asset)
        let imageIsSelected = viewModel.isImageSelected(with: asset.id)
        
        // Then
        XCTAssert(imageIsSelected == true)
    }
    
    func test_messageComposerVM_imageIsNotSelected() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.imageTapped(defaultAsset)
        let imageSelected = viewModel.isImageSelected(with: .unique)
        
        // Then
        XCTAssert(imageSelected == false)
    }
    
    func test_messageComposerVM_customAttachmentSelected() {
        // Given
        let viewModel = makeComposerViewModel()
        let attachment = CustomAttachment(id: .unique, content: .mockFile)
        
        // When
        viewModel.customAttachmentTapped(attachment)
        let isSelected = viewModel.isCustomAttachmentSelected(attachment)
        
        // Then
        XCTAssert(isSelected == true)
    }
    
    func test_messageComposerVM_customAttachmentRemovalByTappingTwice() {
        // Given
        let viewModel = makeComposerViewModel()
        let attachment = CustomAttachment(id: .unique, content: .mockFile)
        
        // When
        viewModel.customAttachmentTapped(attachment)
        viewModel.customAttachmentTapped(attachment)
        let isSelected = viewModel.isCustomAttachmentSelected(attachment)
        
        // Then
        XCTAssert(isSelected == false)
        XCTAssert(viewModel.addedCustomAttachments.isEmpty)
    }
    
    func test_messageComposerVM_overlayNotShown() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.pickerTypeState = .expanded(.none)
        let overlayShown = viewModel.overlayShown
        
        // Then
        XCTAssert(overlayShown == false)
    }
    
    func test_messageComposerVM_overlayShown() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.pickerTypeState = .expanded(.media)
        let overlayShown = viewModel.overlayShown
        
        // Then
        XCTAssert(overlayShown == true)
    }
    
    func test_messageComposerVM_sendNewMessage() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.text = "test"
        viewModel.imageTapped(defaultAsset)
        viewModel.composerAssets.append(.addedFile(mockURL))
        viewModel.sendMessage {
            // Then
            XCTAssert(viewModel.errorShown == false)
            XCTAssert(viewModel.text == "")
            XCTAssert(viewModel.composerAssets.isEmpty)
        }
    }
    
    // MARK: - isSendingMessage guard (PR #1373)

    func test_messageComposerVM_isSendingMessage_initiallyFalse() {
        // Given / When
        let viewModel = makeComposerViewModel()

        // Then
        XCTAssertFalse(viewModel.isSendingMessage)
    }

    func test_messageComposerVM_isSendingMessage_trueWhileSending() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.text = "test"

        // When
        viewModel.sendMessage()

        // Then – flag is set synchronously before clearInputData()'s delayed reset fires
        XCTAssertTrue(viewModel.isSendingMessage)
    }

    func test_messageComposerVM_isSendingMessage_preventsDoubleSend() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.text = "test"

        // When – call sendMessage twice in rapid succession
        viewModel.sendMessage()
        viewModel.sendMessage()

        // Then – createNewMessage must only have been called once
        XCTAssertEqual(channelController.createNewMessageCallCount, 1)
    }

    func test_messageComposerVM_isSendingMessage_resetAfterClearInputDataDelay() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.text = "test"
        let expectation = expectation(description: "isSendingMessage reset after 0.1 s delay")

        // When
        viewModel.sendMessage()
        XCTAssertTrue(viewModel.isSendingMessage)

        // Then – clearInputData() schedules the reset 0.1 s later; wait for it
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertFalse(viewModel.isSendingMessage)
            expectation.fulfill()
        }

        waitForExpectations(timeout: 1)
    }

    func test_messageComposerVM_isSendingMessage_secondCallIgnoredWhenAlreadySending() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.text = "first message"

        // When – first send sets the guard; immediate second send must be a no-op
        viewModel.sendMessage()
        viewModel.text = "second message"
        viewModel.sendMessage()

        // Then – still only one network call
        XCTAssertEqual(channelController.createNewMessageCallCount, 1)
        // Flag still true (clearInputData delay hasn't fired)
        XCTAssertTrue(viewModel.isSendingMessage)
    }

    func test_messageComposerVM_notInThread() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        let sendInChannel = viewModel.sendInChannelShown
        let isDMChannel = viewModel.isDirectChannel
        
        // Then
        XCTAssert(sendInChannel == false)
        XCTAssert(isDMChannel == true)
    }
    
    func test_messageComposerVM_inThread() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )
        
        // When
        let sendInChannel = viewModel.sendInChannelShown
        let isDMChannel = viewModel.isDirectChannel
        
        // Then
        XCTAssert(sendInChannel == true)
        XCTAssert(isDMChannel == true)
    }
    
    func test_messageComposerVM_settingComposerCommand() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.text = "/giphy"
        
        // Then
        XCTAssert(viewModel.composerCommand != nil)
        XCTAssert(viewModel.composerCommand?.id == "/giphy")
    }
    
    func test_messageComposerVM_instantCommandsShown() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.pickerTypeState = .expanded(.instantCommands)
        
        // Then
        XCTAssert(viewModel.composerCommand != nil)
        XCTAssert(viewModel.composerCommand?.id == "instantCommands")
    }
    
    func test_messageComposerVM_giphySendButtonEnabled() {
        // Given
        let viewModel = makeComposerViewModel()
        let command = ComposerCommand(
            id: "/giphy",
            typingSuggestion: TypingSuggestion(
                text: "/giphy",
                locationRange: NSRange(location: 1, length: 5)
            ),
            displayInfo: CommandDisplayInfo(
                displayName: "Giphy",
                icon: UIImage(systemName: "xmark")!,
                format: "/giphy [text]",
                isInstant: true
            )
        )
        
        // When
        viewModel.composerCommand = command
        let initialSendButtonState = viewModel.hasContent
        viewModel.text = "hey"
        let finalSendButtonState = viewModel.hasContent
        
        // Then
        XCTAssert(initialSendButtonState == false)
        XCTAssert(finalSendButtonState == true)
    }
    
    func test_messageComposerVM_suggestionsShown() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.pickerTypeState = .expanded(.instantCommands)
        
        // Then
        XCTAssert(!viewModel.suggestions.isEmpty)
    }
    
    func test_messageComposerVM_maxAttachmentsAssets() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        for _ in 0..<10 {
            let newAsset = defaultAsset
            viewModel.imageTapped(newAsset)
        }
        let newAsset = defaultAsset
        viewModel.imageTapped(newAsset) // This one will not be added, default limit is 10.

        // Then
        XCTAssertEqual(viewModel.composerAssets.count, 10)
    }
    
    func test_messageComposerVM_maxAttachmentsCombined() {
        // Given
        let viewModel = makeComposerViewModel()
        var urls = [URL]()
        
        // When
        for _ in 0..<5 {
            let newAsset = defaultAsset
            viewModel.imageTapped(newAsset)
        }
        for _ in 0..<5 {
            let newURL = generateURL()
            writeMockData(for: newURL)
            urls.append(newURL)
            viewModel.addFileURLs([newURL])
        }
        let newAsset = defaultAsset
        viewModel.imageTapped(newAsset) // This one will not be added, default limit is 10.
        let newURL = generateURL()
        viewModel.addFileURLs([newURL])

        // Then
        let total = viewModel.composerAssets.count
        XCTAssertEqual(total, 10)
        for url in urls {
            try? FileManager.default.removeItem(at: url)
        }
    }
    
    func test_messageComposerVM_maxSizeExceeded() {
        // Given
        let viewModel = makeComposerViewModel()
        let client = ChatClient.mock(isLocalStorageEnabled: false)
        streamChat = StreamChat(
            chatClient: client,
            utils: Utils(composerConfig: ComposerConfig(maxAttachmentSize: 5))
        )
        
        // When
        let newAsset = defaultAsset
        viewModel.imageTapped(newAsset) // will not be added because of small max attachment size.
        let alertShown = viewModel.attachmentSizeExceeded
        
        // Then
        XCTAssert(viewModel.composerAssets.isEmpty)
        XCTAssert(alertShown == true)
    }
    
    func test_messageComposerVM_maxSizeExceededWithAppSettingsConfiguration() {
        // Given
        let expectedValue: Int64 = 5
        chatClient.mockedAppSettings = .mock(imageUploadConfig: .mock(
            sizeLimitInBytes: expectedValue
        ))
        let viewModel = makeComposerViewModel()
        
        // When
        let newAsset = defaultAsset
        viewModel.imageTapped(newAsset) // will not be added because of small max attachment size.
        let alertShown = viewModel.attachmentSizeExceeded
        
        // Then
        XCTAssert(viewModel.composerAssets.isEmpty)
        XCTAssert(alertShown == true)
    }
    
    func test_messageComposerVM_mentionUsers() {
        // Given
        let viewModel = makeComposerViewModel()
        let command = ComposerCommand(
            id: "mentions",
            typingSuggestion: TypingSuggestion(text: "Hey @Martin", locationRange: NSRange(location: 0, length: 11)),
            displayInfo: nil
        )
        let user = ChatUser.mock(id: .unique, name: "Martin")
        
        // When
        viewModel.handleCommand(
            for: .constant("Hey @Martin"),
            selectedRangeLocation: .constant(11),
            command: .constant(command),
            extraData: ["chatUser": user]
        )
        
        // Then
        XCTAssertEqual(viewModel.mentionedUsers.count, 1)
        XCTAssert(viewModel.mentionedUsers.first?.name == "Martin")
    }
    
    func test_messageComposerVM_noMentionedUsers() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // When
        viewModel.handleCommand(
            for: .constant("Hey Martin"),
            selectedRangeLocation: .constant(10),
            command: .constant(nil),
            extraData: [:]
        )
        
        // Then
        XCTAssert(viewModel.mentionedUsers.isEmpty)
    }
    
    func test_messageComposerVM_mentionedUsersClearText() {
        // Given
        let viewModel = makeComposerViewModel()
        let command = ComposerCommand(
            id: "mentions",
            typingSuggestion: TypingSuggestion(text: "Hey @Martin", locationRange: NSRange(location: 0, length: 11)),
            displayInfo: nil
        )
        let user = ChatUser.mock(id: .unique, name: "Martin")
        
        // When
        viewModel.handleCommand(
            for: .constant("Hey @Martin"),
            selectedRangeLocation: .constant(11),
            command: .constant(command),
            extraData: ["chatUser": user]
        )
        viewModel.text = ""
        
        // Then
        XCTAssert(viewModel.mentionedUsers.isEmpty)
    }

    func test_messageComposerVM_clearingTextClearsMentionSuggestionsAndCommand() {
        let viewModel = makeComposerViewModel()
        viewModel.suggestions = ["mentions": [ChatUser.mock(id: "ios", name: "iOS")]]
        viewModel.composerCommand = ComposerCommand(
            id: "mentions",
            typingSuggestion: TypingSuggestion(text: "i", locationRange: NSRange(location: 1, length: 1)),
            displayInfo: nil
        )

        viewModel.text = ""

        XCTAssertNil(viewModel.composerCommand)
        XCTAssertTrue(viewModel.suggestions.isEmpty)
    }

    func test_messageComposerVM_endingMentionClearsSuggestions() {
        let viewModel = makeComposerViewModel()
        viewModel.selectedRangeLocation = 8
        viewModel.text = "hello @i"
        XCTAssertEqual(viewModel.composerCommand?.id, "mentions")

        viewModel.selectedRangeLocation = 6
        viewModel.text = "hello "

        XCTAssertNil(viewModel.composerCommand)
        XCTAssertTrue(viewModel.suggestions.isEmpty)
    }

    func test_messageComposerVM_deletingMentionQuery_doesNotShowStaleSuggestionsWhenEmpty() async {
        let requestStarted = expectation(description: "delayed mention request started")
        let requestFinished = expectation(description: "delayed mention request finished")
        let provider = DelayedMentionSuggestionsProvider(
            suggestions: [.user(.mock(id: "ios", name: "iOS"))],
            delayNanoseconds: 100_000_000,
            onStarted: { requestStarted.fulfill() },
            onFinished: { requestFinished.fulfill() }
        )
        let viewModel = MessageComposerViewModel(
            channelController: makeChannelController(),
            messageController: nil
        )
        viewModel.utils = Utils(
            commandsConfig: MentionsProviderCommandsConfig(provider: provider)
        )

        viewModel.selectedRangeLocation = 4
        viewModel.text = "@iOS"
        await fulfillment(of: [requestStarted], timeout: defaultTimeout)

        viewModel.selectedRangeLocation = 0
        viewModel.text = ""
        await fulfillment(of: [requestFinished], timeout: defaultTimeout)

        XCTAssertNil(viewModel.composerCommand)
        XCTAssertTrue(viewModel.suggestions.isEmpty)
    }

    func test_checkForMentionedUsers_withUserSuggestion() {
        // Given
        let viewModel = makeComposerViewModel()
        let user = ChatUser.mock(id: .unique, name: "Martin")

        // When
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.user(user)]
        )

        // Then
        XCTAssertEqual(viewModel.mentionedUsers, [user])
    }

    func test_checkForMentionedUsers_withHereSuggestion() {
        // Given
        let viewModel = makeComposerViewModel()

        // When
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.here]
        )

        // Then
        XCTAssertTrue(viewModel.mentionsHere)
        XCTAssertFalse(viewModel.mentionsChannel)
    }

    func test_checkForMentionedUsers_withChannelSuggestion() {
        // Given
        let viewModel = makeComposerViewModel()

        // When
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.channel]
        )

        // Then
        XCTAssertTrue(viewModel.mentionsChannel)
        XCTAssertFalse(viewModel.mentionsHere)
    }

    func test_checkForMentionedUsers_withRoleSuggestion() {
        // Given
        let viewModel = makeComposerViewModel()

        // When
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.role(Role.mock(name: "admin"))]
        )

        // Then
        XCTAssertEqual(viewModel.mentionedRoles, ["admin"])
    }

    func test_checkForMentionedUsers_withGroupSuggestion() {
        // Given
        let viewModel = makeComposerViewModel()
        let group = makeUserGroup(name: "Dream Team")

        // When
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.group(group)]
        )

        // Then
        XCTAssertEqual(viewModel.mentionedGroups.map(\.id), [group.id])
    }

    func test_checkForMentionedUsers_withGroupSuggestion_doesNotDuplicate() {
        // Given
        let viewModel = makeComposerViewModel()
        let group = makeUserGroup(name: "Dream Team")

        // When
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.group(group)]
        )
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.group(group)]
        )

        // Then
        XCTAssertEqual(viewModel.mentionedGroups.count, 1)
    }

    func test_checkForMentionedUsers_whenNotMentionsCommand_ignored() {
        // Given
        let viewModel = makeComposerViewModel()

        // When
        viewModel.checkForMentionedUsers(
            commandId: "giphy",
            extraData: ["mentionSuggestion": MentionSuggestion.here]
        )

        // Then
        XCTAssertFalse(viewModel.mentionsHere)
        XCTAssertTrue(viewModel.mentionedUsers.isEmpty)
    }

    func test_clearRemovedMentions_removesMentionsNoLongerInText() {
        // Given
        let viewModel = makeComposerViewModel()
        populateAllMentionTypes(in: viewModel)

        // When
        viewModel.text = "Hello there"
        viewModel.clearRemovedMentions()

        // Then
        XCTAssertTrue(viewModel.mentionedUsers.isEmpty)
        XCTAssertTrue(viewModel.mentionedRoles.isEmpty)
        XCTAssertTrue(viewModel.mentionedGroups.isEmpty)
        XCTAssertFalse(viewModel.mentionsHere)
        XCTAssertFalse(viewModel.mentionsChannel)
    }

    func test_clearRemovedMentions_keepsMentionsStillInText() {
        // Given
        let viewModel = makeComposerViewModel()
        populateAllMentionTypes(in: viewModel)

        // When
        viewModel.text = "Hi @Martin @admin @Dream Team @here @channel"
        viewModel.clearRemovedMentions()

        // Then
        XCTAssertEqual(viewModel.mentionedUsers.first?.name, "Martin")
        XCTAssertEqual(viewModel.mentionedRoles, ["admin"])
        XCTAssertEqual(viewModel.mentionedGroups.map(\.name), ["Dream Team"])
        XCTAssertTrue(viewModel.mentionsHere)
        XCTAssertTrue(viewModel.mentionsChannel)
    }

    func test_showSuggestionsOverlay_whenMentionsWithMentionSuggestions_returnsTrue() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        channelController.channel_mock = .mock(cid: .unique, config: ChannelConfig(commands: []))
        viewModel.composerCommand = .init(id: "mentions", typingSuggestion: .empty, displayInfo: nil)
        viewModel.suggestions = ["mentions": [MentionSuggestion.here]]

        // Then
        XCTAssertTrue(viewModel.showSuggestionsOverlay)
    }

    func test_showSuggestionsOverlay_whenMentionsWithEmptyMentionSuggestions_returnsFalse() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        channelController.channel_mock = .mock(cid: .unique, config: ChannelConfig(commands: []))
        viewModel.composerCommand = .init(id: "mentions", typingSuggestion: .empty, displayInfo: nil)
        viewModel.suggestions = ["mentions": [MentionSuggestion]()]

        // Then
        XCTAssertFalse(viewModel.showSuggestionsOverlay)
    }

    func test_messageComposerVM_canSendPoll() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        let channelConfig = ChannelConfig(pollsEnabled: true)
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig,
            ownCapabilities: [.sendPoll]
        )

        // Then
        XCTAssertTrue(viewModel.canSendPoll)
    }

    func test_messageComposerVM_canSendPoll_whenDoesNotHaveCapability() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        let channelConfig = ChannelConfig(pollsEnabled: true)
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig,
            ownCapabilities: [.banChannelMembers]
        )

        // Then
        XCTAssertFalse(viewModel.canSendPoll)
    }

    func test_messageComposerVM_canSendPoll_whenNotEnabled() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        let channelConfig = ChannelConfig(pollsEnabled: false)
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig,
            ownCapabilities: [.sendPoll]
        )

        // Then
        XCTAssertFalse(viewModel.canSendPoll)
    }

    func test_messageComposerVM_canSendPoll_whenInsideThread() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )

        // When
        let channelConfig = ChannelConfig(pollsEnabled: true)
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig,
            ownCapabilities: [.sendPoll]
        )

        // Then
        XCTAssertFalse(viewModel.canSendPoll)
    }

    func test_showSuggestionsOverlay_returnsTrue() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )

        // When
        let channelConfig = ChannelConfig(commands: [.init()])
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig
        )
        viewModel.composerCommand = .init(id: "test", typingSuggestion: .empty, displayInfo: nil)
        viewModel.suggestions = ["commands": []]

        // Then
        XCTAssertTrue(viewModel.showSuggestionsOverlay)
    }

    func test_showSuggestionsOverlay_whenComposerCommandIsNil_returnsFalse() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )

        // When
        let channelConfig = ChannelConfig(commands: [.init()])
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig
        )
        viewModel.composerCommand = nil

        // Then
        XCTAssertFalse(viewModel.showSuggestionsOverlay)
    }

    func test_showSuggestionsOverlay_whenCommandsAreDisabled_returnsFalse() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )

        // When
        let channelConfig = ChannelConfig(commands: [])
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig
        )
        viewModel.composerCommand = .init(id: "test", typingSuggestion: .empty, displayInfo: nil)

        // Then
        XCTAssertFalse(viewModel.showSuggestionsOverlay)
    }

    func test_showSuggestionsOverlay_whenMentionsWithUsers_returnsTrue() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )

        // When
        let channelConfig = ChannelConfig(commands: [])
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig
        )
        viewModel.composerCommand = .init(id: "mentions", typingSuggestion: .empty, displayInfo: nil)
        viewModel.suggestions = ["mentions": [ChatUser.mock(id: "test-user")]]

        // Then
        XCTAssertTrue(viewModel.showSuggestionsOverlay)
    }

    func test_showSuggestionsOverlay_whenMentionsWithNoUsers_returnsFalse() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )

        // When
        let channelConfig = ChannelConfig(commands: [])
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig
        )
        viewModel.composerCommand = .init(id: "mentions", typingSuggestion: .empty, displayInfo: nil)
        viewModel.suggestions = ["mentions": [ChatUser]()]

        // Then
        XCTAssertFalse(viewModel.showSuggestionsOverlay)
    }

    func test_showSuggestionsOverlay_whenCommandWithMentionUsers_returnsTrue() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        let channelConfig = ChannelConfig(commands: [.init()])
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig
        )
        viewModel.composerCommand = .init(id: "/giphy", typingSuggestion: .empty, displayInfo: nil)
        viewModel.suggestions = ["mentions": [ChatUser.mock(id: "test-user")]]

        // Then
        XCTAssertTrue(viewModel.showSuggestionsOverlay)
    }

    func test_showSuggestionsOverlay_whenCommandWithNoMentionUsers_returnsFalse() {
        // Given
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        let channelConfig = ChannelConfig(commands: [.init()])
        channelController.channel_mock = .mock(
            cid: .unique,
            config: channelConfig
        )
        viewModel.composerCommand = .init(id: "/giphy", typingSuggestion: .empty, displayInfo: nil)
        viewModel.suggestions = ["mentions": [ChatUser]()]

        // Then
        XCTAssertFalse(viewModel.showSuggestionsOverlay)
    }

    func test_messageComposerVM_checkChannelCooldown_whenNoLastMessageFromCurrentUser_keepsCooldownDisabled() {
        // Given
        let channelController = makeChannelController()
        channelController.channel_mock = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: nil
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        viewModel.checkChannelCooldown()

        // Then
        XCTAssertEqual(viewModel.cooldownDuration, 0)
    }

    func test_messageComposerVM_checkChannelCooldown_usesCurrentRemainingCooldown() {
        // Given
        let channelController = makeChannelController()
        let lastMessage = ChatMessage.mock(
            cid: channelController.cid ?? .unique,
            createdAt: Date().addingTimeInterval(-2),
            isSentByCurrentUser: true
        )
        channelController.channel_mock = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: lastMessage
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        viewModel.checkChannelCooldown()

        // Then
        XCTAssertLessThanOrEqual(viewModel.cooldownDuration, 13)
        XCTAssertGreaterThan(viewModel.cooldownDuration, 0)
    }

    func test_messageComposerVM_checkChannelCooldown_whenUserCanSkipSlowMode_keepsCooldownDisabled() {
        // Given
        let channelController = makeChannelController()
        let lastMessage = ChatMessage.mock(
            cid: channelController.cid ?? .unique,
            createdAt: Date().addingTimeInterval(-1),
            isSentByCurrentUser: true
        )
        channelController.channel_mock = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: lastMessage,
            ownCapabilities: [.sendMessage, .skipSlowMode]
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        viewModel.checkChannelCooldown()

        // Then
        XCTAssertEqual(viewModel.cooldownDuration, 0)
    }

    func test_messageComposerVM_sendMessage_whenOwnMessageIsStored_startsCooldown() {
        // Given
        let channelController = makeChannelController()
        channelController.channel_mock = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: nil
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.text = "Hello"

        // When
        viewModel.sendMessage()
        let sentMessage = ChatMessage.mock(
            cid: channelController.cid ?? .unique,
            createdAt: Date(),
            isSentByCurrentUser: true
        )
        let updatedChannel = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: sentMessage
        )
        channelController.simulate(channel: updatedChannel, change: .update(updatedChannel), typingUsers: nil)

        // Then
        XCTAssertEqual(channelController.createNewMessageCallCount, 1)
        let expectation = XCTestExpectation(description: "Cooldown started")
        let cancellable = viewModel.$cooldownDuration
            .first { $0 > 0 }
            .sink { _ in expectation.fulfill() }
        wait(for: [expectation], timeout: defaultTimeout)
        cancellable.cancel()
        XCTAssertLessThanOrEqual(viewModel.cooldownDuration, 15)
        guard case .slowMode = viewModel.composerInputState else {
            return XCTFail("Expected the slow mode input state, got \(viewModel.composerInputState)")
        }
    }

    func test_messageComposerVM_sendMessage_whenEditingMessage_doesNotStartCooldown() {
        // Given
        let channelController = makeChannelController()
        let editedMessage = ChatMessage.mock(
            cid: channelController.cid ?? .unique,
            text: "Original",
            createdAt: Date().addingTimeInterval(-60),
            isSentByCurrentUser: true
        )
        channelController.channel_mock = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: editedMessage
        )
        var editedRef: ChatMessage? = editedMessage
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil,
            editedMessage: Binding(get: { editedRef }, set: { editedRef = $0 })
        )
        viewModel.text = "Edited"

        // When
        viewModel.sendMessage()

        // Then
        XCTAssertEqual(channelController.createNewMessageCallCount, 0)
        XCTAssertEqual(viewModel.cooldownDuration, 0)
    }

    func test_messageComposerVM_threadComposer_whenChannelHasActiveCooldown_resumesCooldown() {
        // Given
        let channelController = makeChannelController()
        channelController.channel_mock = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: nil
        )
        let parentMessage = ChatMessage.mock(cid: channelController.cid ?? .unique)
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: channelController.cid,
            messageId: parentMessage.id
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )
        XCTAssertEqual(viewModel.cooldownDuration, 0)

        // When
        let lastMessage = ChatMessage.mock(
            cid: channelController.cid ?? .unique,
            createdAt: Date().addingTimeInterval(-2),
            isSentByCurrentUser: true
        )
        let updatedChannel = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: lastMessage
        )
        channelController.simulate(channel: updatedChannel, change: .update(updatedChannel), typingUsers: nil)

        // Then
        let expectation = XCTestExpectation(description: "Cooldown resumed")
        let cancellable = viewModel.$cooldownDuration
            .first { $0 > 0 }
            .sink { _ in expectation.fulfill() }
        wait(for: [expectation], timeout: defaultTimeout)
        cancellable.cancel()
        XCTAssertLessThanOrEqual(viewModel.cooldownDuration, 13)
    }

    func test_messageComposerVM_composerInputState_whenQuotingMessageDuringCooldown_staysInSlowMode() {
        // Given
        let channelController = makeChannelController()
        let lastMessage = ChatMessage.mock(
            cid: channelController.cid ?? .unique,
            createdAt: Date().addingTimeInterval(-1),
            isSentByCurrentUser: true
        )
        channelController.channel_mock = makeChannelForCooldown(
            cooldownDuration: 15,
            lastMessageFromCurrentUser: lastMessage
        )
        var quotedRef: ChatMessage?
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil,
            quotedMessage: Binding(get: { quotedRef }, set: { quotedRef = $0 })
        )
        viewModel.checkChannelCooldown()

        // When
        quotedRef = lastMessage

        // Then
        guard case .slowMode = viewModel.composerInputState else {
            return XCTFail("Expected the slow mode input state, got \(viewModel.composerInputState)")
        }
    }

    func test_addedAsset_extraData() {
        // Given
        let image = UIImage(systemName: "person")!
        let url = URL.newTemporaryFileURL()
        let addedAsset = AddedAsset(
            image: image,
            id: "imageId",
            url: url,
            type: .image,
            extraData: ["test": "test"]
        )
        
        // When
        try! image.pngData()?.write(to: url)
        let attachment = try! addedAsset.toAttachmentPayload()
        let payload = attachment.payload as! ImageAttachmentPayload
        let extraData = payload.extraData
        
        // Then
        XCTAssert(extraData?["test"] == "test")
        try! FileManager.default.removeItem(at: url)
    }

    func test_addedAsset_toAttachmentPayload_includesOriginalWidthHeightForImage() throws {
        let image = UIImage(systemName: "person")!
        let url = URL.newTemporaryFileURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try image.pngData()?.write(to: url)

        let addedAsset = AddedAsset(
            image: image,
            id: "imageId",
            url: url,
            type: .image,
            originalWidth: 800,
            originalHeight: 600
        )

        let attachment = try addedAsset.toAttachmentPayload()
        let payload = try XCTUnwrap(attachment.payload as? ImageAttachmentPayload)
        XCTAssertEqual(payload.originalWidth, 800)
        XCTAssertEqual(payload.originalHeight, 600)
    }

    func test_addedAsset_toAttachmentPayload_includesWidthHeightDurationForVideo() throws {
        let thumbnail = UIImage(systemName: "video")!
        let url = URL.newTemporaryFileURL().appendingPathExtension("mp4")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(count: 100).write(to: url)

        let addedAsset = AddedAsset(
            image: thumbnail,
            id: "videoId",
            url: url,
            type: .video,
            originalWidth: 1920,
            originalHeight: 1080,
            duration: 120.5
        )

        let attachment = try addedAsset.toAttachmentPayload()
        let payload = try XCTUnwrap(attachment.payload as? VideoAttachmentPayload)
        XCTAssertEqual(payload.originalWidth, 1920)
        XCTAssertEqual(payload.originalHeight, 1080)
        XCTAssertEqual(payload.duration, 120.5)
    }

    func test_addedAsset_toAttachmentPayload_whenPayloadExists_returnsExistingPayload() throws {
        let image = UIImage(systemName: "person")!
        let url = URL.newTemporaryFileURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try image.pngData()?.write(to: url)
        let existingPayload = ImageAttachmentPayload(
            title: "existing",
            imageRemoteURL: URL(string: "https://example.com/image.png")!,
            file: try AttachmentFile(url: url),
            originalWidth: 100,
            originalHeight: 200
        )

        let addedAsset = AddedAsset(
            image: image,
            id: "id",
            url: url,
            type: .image,
            payload: existingPayload
        )

        let attachment = try addedAsset.toAttachmentPayload()
        XCTAssertNil(attachment.localFileURL)
        let payload = try XCTUnwrap(attachment.payload as? ImageAttachmentPayload)
        XCTAssertEqual(payload.originalWidth, 100)
        XCTAssertEqual(payload.originalHeight, 200)
    }

    func test_addedAsset_toAttachmentPayload_videoWithOnlyDuration_setsDurationOnPayload() throws {
        let thumbnail = UIImage(systemName: "video")!
        let url = URL.newTemporaryFileURL().appendingPathExtension("mp4")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(count: 100).write(to: url)

        let addedAsset = AddedAsset(
            image: thumbnail,
            id: "videoId",
            url: url,
            type: .video,
            originalWidth: nil,
            originalHeight: nil,
            duration: 45.0
        )

        let attachment = try addedAsset.toAttachmentPayload()
        let payload = try XCTUnwrap(attachment.payload as? VideoAttachmentPayload)
        XCTAssertNil(payload.originalWidth)
        XCTAssertNil(payload.originalHeight)
        XCTAssertEqual(payload.duration, 45.0)
    }

    func test_addedAsset_toAttachmentPayload_withNoMetadata_passesNilLocalMetadata() throws {
        let image = UIImage(systemName: "person")!
        let url = URL.newTemporaryFileURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try image.pngData()?.write(to: url)

        let addedAsset = AddedAsset(
            image: image,
            id: "id",
            url: url,
            type: .image,
            originalWidth: nil,
            originalHeight: nil,
            duration: nil
        )

        let attachment = try addedAsset.toAttachmentPayload()
        let payload = try XCTUnwrap(attachment.payload as? ImageAttachmentPayload)
        XCTAssertNotNil(payload.imageURL)
        XCTAssertNil(payload.originalWidth)
        XCTAssertNil(payload.originalHeight)
    }

    func test_imagePasted_setsOriginalWidthAndHeightOnAddedAsset() {
        let viewModel = makeComposerViewModel()
        let image = UIImage(systemName: "person.fill")!

        viewModel.imagePasted(image)

        let added: AddedAsset? = viewModel.composerAssets.compactMap {
            if case .addedAsset(let asset) = $0 { return asset }
            return nil
        }.last
        XCTAssertNotNil(added)
        XCTAssertEqual(added?.type, .image)
        XCTAssertNotNil(added?.originalWidth)
        XCTAssertNotNil(added?.originalHeight)
        XCTAssertEqual(added?.originalWidth, Double(image.size.width * image.scale))
        XCTAssertEqual(added?.originalHeight, Double(image.size.height * image.scale))
    }

    func test_cameraImageAdded_preservesAssetMetadata() {
        let viewModel = makeComposerViewModel()
        let image = UIImage(systemName: "video")!
        let url = URL.newTemporaryFileURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try? Data(count: 10).write(to: url)
        let assetWithMetadata = AddedAsset(
            image: image,
            id: "cam",
            url: url,
            type: .video,
            originalWidth: 640,
            originalHeight: 480,
            duration: 12.5
        )

        viewModel.cameraImageAdded(assetWithMetadata)

        let addedAssets = viewModel.composerAssets.compactMap {
            if case .addedAsset(let asset) = $0 { return asset }
            return nil
        }
        XCTAssertEqual(addedAssets.count, 1)
        XCTAssertEqual(addedAssets.first?.originalWidth, 640)
        XCTAssertEqual(addedAssets.first?.originalHeight, 480)
        XCTAssertEqual(addedAssets.first?.duration, 12.5)
    }

    func test_convertAddedAssetsToPayloads_includesMetadataInPayloads() throws {
        let viewModel = makeComposerViewModel()
        let image = UIImage(systemName: "person")!
        let url = URL.newTemporaryFileURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try image.pngData()?.write(to: url)
        viewModel.updateAddedAssets([
            AddedAsset(
                image: image,
                id: "1",
                url: url,
                type: .image,
                originalWidth: 300,
                originalHeight: 200
            )
        ])

        let payloads = try viewModel.convertAddedAssetsToPayloads()
        let imagePayload = try XCTUnwrap(payloads.first?.payload as? ImageAttachmentPayload)
        XCTAssertEqual(imagePayload.originalWidth, 300)
        XCTAssertEqual(imagePayload.originalHeight, 200)
    }

    func test_addFileURLs_imageURL_addsInlineMediaAssetSentAsImage() throws {
        let viewModel = makeComposerViewModel()
        let url = URL.newTemporaryFileURL().appendingPathExtension("png")
        defer { try? FileManager.default.removeItem(at: url) }
        try makeImageData().write(to: url)

        viewModel.addFileURLs([url])

        // Rendered inline in the composer as a media asset (not a file chip).
        XCTAssertEqual(viewModel.composerAssets.count, 1)
        guard case let .addedAsset(asset) = try XCTUnwrap(viewModel.composerAssets.first) else {
            return XCTFail("Expected an inline media asset")
        }
        XCTAssertEqual(asset.type, .image)

        // Sent as an image attachment.
        let payloads = try viewModel.convertAddedAssetsToPayloads()
        XCTAssertEqual(payloads.count, 1)
        XCTAssertEqual(payloads.first?.type, .image)
        XCTAssertNotNil(payloads.first?.payload as? ImageAttachmentPayload)
    }

    func test_addFileURLs_videoURL_addsInlineMediaAssetSentAsVideo() throws {
        let viewModel = makeComposerViewModel()
        let url = try makeVideoFileURL()
        defer { try? FileManager.default.removeItem(at: url) }

        viewModel.addFileURLs([url])

        XCTAssertEqual(viewModel.composerAssets.count, 1)
        guard case let .addedAsset(asset) = try XCTUnwrap(viewModel.composerAssets.first) else {
            return XCTFail("Expected an inline media asset")
        }
        XCTAssertEqual(asset.type, .video)

        let payloads = try viewModel.convertAddedAssetsToPayloads()
        XCTAssertEqual(payloads.count, 1)
        XCTAssertEqual(payloads.first?.type, .video)
        XCTAssertNotNil(payloads.first?.payload as? VideoAttachmentPayload)
    }

    func test_addFileURLs_unreadableVideoURL_isStillSentAsVideoAttachment() throws {
        let viewModel = makeComposerViewModel()
        let url = URL.newTemporaryFileURL().appendingPathExtension("mp4")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("not a real video".utf8).write(to: url)

        viewModel.addFileURLs([url])

        // No thumbnail could be generated, so it falls back to a file chip in the composer...
        XCTAssertEqual(viewModel.composerAssets.count, 1)
        guard case .addedFile = try XCTUnwrap(viewModel.composerAssets.first) else {
            return XCTFail("Expected a file attachment")
        }

        // ...but it's still sent as a video attachment, resolved from the file extension.
        let payloads = try viewModel.convertAddedAssetsToPayloads()
        XCTAssertEqual(payloads.count, 1)
        XCTAssertEqual(payloads.first?.type, .video)
        XCTAssertNotNil(payloads.first?.payload as? VideoAttachmentPayload)
    }

    func test_addFileURLs_audioURL_isSentAsAudioAttachment() throws {
        let viewModel = makeComposerViewModel()
        let url = URL.newTemporaryFileURL().appendingPathExtension("mp3")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("mock audio".utf8).write(to: url)

        viewModel.addFileURLs([url])
        XCTAssertEqual(viewModel.composerAssets.count, 1)

        let payloads = try viewModel.convertAddedAssetsToPayloads()
        XCTAssertEqual(payloads.count, 1)
        XCTAssertEqual(payloads.first?.type, .audio)
        XCTAssertNotNil(payloads.first?.payload as? AudioAttachmentPayload)
    }

    func test_addFileURLs_documentURL_isSentAsFileAttachment() throws {
        let viewModel = makeComposerViewModel()
        let url = URL.newTemporaryFileURL().appendingPathExtension("pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("mock pdf".utf8).write(to: url)

        viewModel.addFileURLs([url])
        XCTAssertEqual(viewModel.composerAssets.count, 1)

        let payloads = try viewModel.convertAddedAssetsToPayloads()
        XCTAssertEqual(payloads.count, 1)
        XCTAssertEqual(payloads.first?.type, .file)
        XCTAssertNotNil(payloads.first?.payload as? FileAttachmentPayload)
    }

    func test_imagePickerCoordinator_imageSelection_setsOriginalWidthAndHeightOnAsset() throws {
        var captured: AddedAsset?
        let view = AttachmentImagePickerView(sourceType: .photoLibrary, onAssetPicked: { captured = $0 })
        let coordinator = view.makeCoordinator()
        let image = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 80)).image { _ in }

        coordinator.imagePickerController(
            UIImagePickerController(),
            didFinishPickingMediaWithInfo: [.originalImage: image]
        )

        let asset = try XCTUnwrap(captured)
        XCTAssertEqual(asset.type, .image)
        XCTAssertEqual(asset.originalWidth, Double(image.size.width * image.scale))
        XCTAssertEqual(asset.originalHeight, Double(image.size.height * image.scale))
    }

    // MARK: - Recording
    
    func test_messageComposer_discardRecording() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        
        // When
        viewModel.discardRecording()
        
        // Then
        XCTAssert(viewModel.recordingState == .initial)
        XCTAssert(viewModel.audioRecordingInfo == .initial)
    }
    
    func test_messageComposer_confirmStoppedRecording() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .stopped
        viewModel.pendingAudioRecording = AddedVoiceRecording(
            url: .localYodaImage,
            duration: 1,
            waveform: [0, 1]
        )
        
        // When
        viewModel.confirmRecording()
        
        // Then
        XCTAssert(viewModel.recordingState == .initial)
        XCTAssert(viewModel.audioRecordingInfo == .initial)
        XCTAssertEqual(viewModel.addedVoiceRecordings.count, 1)
        XCTAssert(viewModel.pendingAudioRecording == nil)
    }
    
    func test_messageComposer_previewRecording() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        
        // When
        viewModel.previewRecording()
        
        // Then
        XCTAssert(viewModel.recordingState == .stopped)
    }
    
    func test_messageComposer_lockRecording() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        
        // When
        viewModel.recordingGestureLocation = .init(x: 0, y: VoiceRecordingConstants.lockMaxDistance - 1)
        
        // Then
        XCTAssert(viewModel.recordingState == .locked)
    }
    
    func test_messageComposer_cancelRecording() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        
        // When
        viewModel.recordingGestureLocation = .init(x: VoiceRecordingConstants.cancelMaxDistance - 1, y: 0)
        
        // Then
        XCTAssert(viewModel.recordingState == .initial)
        XCTAssert(viewModel.recordingState.showsComposer == true)
    }
    
    func test_messageComposer_updateRecordingInfo() {
        // Given
        let viewModel = makeComposerViewModel()
        
        // Then
        let context = AudioRecordingContext(state: .recording, duration: 2.0, averagePower: 1.0)
        viewModel.audioRecorder(viewModel.audioRecorder, didUpdateContext: context)
        
        // Then
        XCTAssertEqual(viewModel.audioRecordingInfo.duration, 2.0)
        XCTAssert(viewModel.audioRecordingInfo.waveform == [1.0])
    }
    
    func test_messageComposer_recordingError() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        
        // When
        viewModel.audioRecorder(viewModel.audioRecorder, didFailWithError: ClientError.Unexpected())
        
        // Then
        XCTAssert(viewModel.recordingState == .initial)
        XCTAssert(viewModel.audioRecordingInfo == .initial)
    }
    
    // MARK: - Recording Gesture Overlay Visibility

    func test_shouldShowRecordingGestureOverlay_whenInitialAndNoContent_returnsTrue() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial

        // Then
        XCTAssertTrue(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenInitialAndHasText_returnsFalse() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial
        viewModel.text = "Hello"

        // Then
        XCTAssertFalse(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenInitialAndHasAttachment_returnsFalse() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial
        viewModel.imageTapped(defaultAsset)

        // Then
        XCTAssertFalse(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenRecording_returnsTrue() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording

        // Then
        XCTAssertTrue(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenRecordingAndHasText_returnsTrue() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        viewModel.text = "Hello"

        // Then
        XCTAssertTrue(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenLocked_returnsFalse() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .locked

        // Then
        XCTAssertFalse(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenStopped_returnsFalse() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .stopped

        // Then
        XCTAssertFalse(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenVoiceRecordingDisabled_returnsFalse() {
        // Given
        let utils = Utils(composerConfig: ComposerConfig(isVoiceRecordingEnabled: false))
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial

        // Then
        XCTAssertFalse(viewModel.shouldShowRecordingGestureOverlay)
    }

    func test_shouldShowRecordingGestureOverlay_whenInstantCommandActive_returnsFalse() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial

        // When
        viewModel.composerCommand = makeGiphyCommand()

        // Then
        XCTAssertFalse(
            viewModel.shouldShowRecordingGestureOverlay,
            "The overlay must stay hidden while an instant command is active, since the mic button is replaced by the send button."
        )
    }

    func test_shouldShowRecordingGestureOverlay_whenInCooldown_returnsFalse() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial

        // When
        viewModel.cooldownDuration = 15

        // Then
        XCTAssertFalse(
            viewModel.shouldShowRecordingGestureOverlay,
            "The overlay must stay hidden during slow-mode cooldown, since the mic button is replaced by the cooldown indicator."
        )
    }

    func test_shouldShowRecordingGestureOverlay_whenEditingMessage_returnsFalse() {
        // Given
        var editedMessage: ChatMessage? = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Edited",
            author: .mock(id: .unique)
        )
        let editedBinding = Binding<ChatMessage?>(
            get: { editedMessage },
            set: { editedMessage = $0 }
        )
        let viewModel = MessageComposerViewModel(
            channelController: makeChannelController(),
            messageController: nil,
            editedMessage: editedBinding
        )
        viewModel.recordingState = .initial

        // Then
        XCTAssertFalse(
            viewModel.shouldShowRecordingGestureOverlay,
            "The overlay must stay hidden while editing a message, since the mic button is replaced by the confirm-edit button."
        )
    }

    func test_shouldShowRecordingGestureOverlay_whenCannotSendMessage_returnsFalse() {
        // Given
        let channelController = makeChannelController()
        channelController.channel_mock = .mockDMChannel(
            ownCapabilities: [.uploadFile, .readEvents]
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.recordingState = .initial

        // Then
        XCTAssertFalse(
            viewModel.canSendMessage,
            "Precondition: the mock channel should not grant the send-message capability."
        )
        XCTAssertFalse(
            viewModel.shouldShowRecordingGestureOverlay,
            "The overlay must stay hidden in frozen/no-send channels, even when voice recording is enabled and the composer is empty."
        )
    }

    func test_composerInputState_whenCannotSendMessage_returnsCreatingInsteadOfAllowAudioRecording() {
        // Given
        let channelController = makeChannelController()
        channelController.channel_mock = .mockDMChannel(
            ownCapabilities: [.uploadFile, .readEvents]
        )
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )

        // Then
        if case .allowAudioRecording = viewModel.composerInputState {
            XCTFail("composerInputState must not surface .allowAudioRecording when the channel does not allow sending messages.")
        }
    }

    func test_shouldShowRecordingGestureOverlay_whenInstantCommandActiveButRecording_returnsTrue() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.composerCommand = makeGiphyCommand()

        // When
        viewModel.recordingState = .recording

        // Then
        XCTAssertTrue(
            viewModel.shouldShowRecordingGestureOverlay,
            "A recording already in progress must keep driving the overlay regardless of other composer state."
        )
    }

    // MARK: - Snackbar
    
    func test_messageComposer_showRecordingTip_setsSnackBarText() {
        // Given
        let viewModel = makeComposerViewModel()
        XCTAssertNil(viewModel.snackBarText)
        
        // When
        viewModel.showRecordingTip()
        
        // Then
        XCTAssertEqual(viewModel.snackBarText, L10n.Composer.Recording.tipSave)
    }

    func test_messageComposer_showRecordingTip_whenAutoSendEnabled_showsSendTip() {
        // Given
        let utils = Utils(composerConfig: ComposerConfig(isVoiceRecordingAutoSendEnabled: true))
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let viewModel = makeComposerViewModel()
        XCTAssertNil(viewModel.snackBarText)

        // When
        viewModel.showRecordingTip()

        // Then
        XCTAssertEqual(viewModel.snackBarText, L10n.Composer.Recording.tip)
    }
    
    func test_messageComposer_discardRecording_setsSnackBarText() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .locked
        XCTAssertNil(viewModel.snackBarText)
        
        // When
        viewModel.discardRecording()
        
        // Then
        XCTAssertEqual(viewModel.snackBarText, L10n.Composer.Recording.voiceMessageDeleted)
        XCTAssertEqual(viewModel.recordingState, .initial)
    }
    
    func test_messageComposer_recordingError_setsSnackBarText() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        XCTAssertNil(viewModel.snackBarText)
        
        // When
        viewModel.audioRecorder(viewModel.audioRecorder, didFailWithError: ClientError.Unexpected())
        
        // Then
        XCTAssertEqual(viewModel.snackBarText, L10n.Composer.Recording.recordingStopped)
    }
    
    func test_messageComposer_recordingError_whenNotRecording_doesNotSetSnackBarText() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial
        XCTAssertNil(viewModel.snackBarText)
        
        // When
        viewModel.audioRecorder(viewModel.audioRecorder, didFailWithError: ClientError.Unexpected())
        
        // Then
        XCTAssertNil(viewModel.snackBarText)
    }
    
    // MARK: - Draft Message Tests

    func test_messageComposerVM_command() {
        // Given
        let draftMessage = DraftMessage.mock(text: "/giphy text")
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(
            cid: channelController.cid!,
            config: ChannelConfig(commands: [Command(name: "giphy", description: "", set: "", args: "")]),
            draftMessage: draftMessage
        )
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.fillDraftMessage()

        // When
        XCTAssertEqual(viewModel.composerCommand?.id, "/giphy")
        XCTAssertEqual(viewModel.text, "text")
    }

    func test_messageComposerVM_fillDraftMessage_doesNotSendKeystrokeEvent() {
        // Given
        let draftMessage = DraftMessage.mock(text: "Draft text")
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: draftMessage)
        let viewModel = ViewModelsFactory.makeMessageComposerViewModel(
            with: channelController,
            messageController: nil,
            quotedMessage: nil,
            editedMessage: nil,
            willSendMessage: nil
        )

        // When
        viewModel.fillDraftMessage()

        // Then
        XCTAssertNil(viewModel.editedScheduledMessage)
        XCTAssertEqual(viewModel.text, "Draft text")
        XCTAssertEqual(channelController.sendKeystrokeEvent_callCount, 0)
    }

    func test_messageComposerVM_whenUserTypes_sendsKeystrokeEvent() {
        // Given
        let channelController = makeChannelController()
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        viewModel.text = "Hello"

        // Then
        XCTAssertEqual(channelController.sendKeystrokeEvent_callCount, 1)
    }

    func test_messageComposerVM_updateDraftMessage() {
        // Given
        let channelController = makeChannelController()
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        let quotedMessage = ChatMessage.mock(id: .unique, cid: .unique, text: "Quoted message", author: .mock(id: .unique))
        
        // When
        viewModel.text = "Draft text"
        viewModel.updateDraftMessage(quotedMessage: quotedMessage)
        
        // Then
        XCTAssertEqual(channelController.updateDraftMessage_text, "Draft text")
        XCTAssertEqual(channelController.updateDraftMessage_callCount, 1)
    }
    
    func test_messageComposerVM_updateDraftReply() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: messageController
        )
        let quotedMessage = ChatMessage.mock(id: .unique, cid: .unique, text: "Quoted message", author: .mock(id: .unique))
        
        // When
        viewModel.text = "Draft reply"
        viewModel.updateDraftMessage(quotedMessage: quotedMessage)
        
        // Then
        XCTAssertEqual(messageController.updateDraftReply_text, "Draft reply")
        XCTAssertEqual(messageController.updateDraftReply_callCount, 1)
    }

    func test_messageComposerVM_updateDraftMessage_whenUnchanged_doesNotResave() {
        // Given
        let draftMessage = DraftMessage.mock(text: "Draft text")
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.fillDraftMessage()

        // When
        viewModel.updateDraftMessage(quotedMessage: nil)

        // Then
        XCTAssertEqual(channelController.updateDraftMessage_callCount, 0)
    }

    func test_messageComposerVM_updateDraftMessage_whenTextChanged_resaves() {
        // Given
        let draftMessage = DraftMessage.mock(text: "Draft text")
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.fillDraftMessage()
        viewModel.text = "Edited draft text"

        // When
        viewModel.updateDraftMessage(quotedMessage: nil)

        // Then
        XCTAssertEqual(channelController.updateDraftMessage_callCount, 1)
        XCTAssertEqual(channelController.updateDraftMessage_text, "Edited draft text")
    }

    func test_messageComposerVM_updateDraftMessage_whenOnlyAttachmentsChanged_resaves() {
        // Given
        let draftMessage = DraftMessage.mock(text: "Draft text")
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.fillDraftMessage()
        viewModel.composerAssets = [.addedFile(mockURL)]

        // When
        viewModel.updateDraftMessage(quotedMessage: nil)

        // Then
        XCTAssertEqual(channelController.updateDraftMessage_callCount, 1)
    }

    func test_messageComposerVM_updateDraftMessage_whenQuotedMessageChanged_resaves() {
        // Given
        let draftMessage = DraftMessage.mock(text: "Draft text")
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.fillDraftMessage()
        let quotedMessage = ChatMessage.mock(id: .unique, cid: .unique, text: "Quoted message", author: .mock(id: .unique))

        // When
        viewModel.updateDraftMessage(quotedMessage: quotedMessage)

        // Then
        XCTAssertEqual(channelController.updateDraftMessage_callCount, 1)
    }
    
    func test_messageComposerVM_whenTextErased_shouldDeleteDraftMessage() {
        // Given
        let draftMessage = DraftMessage.mock(text: "text")
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.text = "text"

        // When
        viewModel.text = ""
        
        // Then
        XCTAssertEqual(channelController.deleteDraftMessage_callCount, 1)
    }
    
    func test_messageComposerVM_whenTextErased_deleteDraftReply() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let draftMessage = DraftMessage.mock(text: "reply")
        messageController.message_mock = .mock(draftReply: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: messageController
        )
        viewModel.text = "reply"

        // When
        viewModel.text = ""
        
        // Then
        XCTAssertEqual(messageController.deleteDraftReply_callCount, 1)
    }

    func test_messageComposerVM_whenMessagePublished_deleteDraftMessage() {
        // Given
        let channelController = makeChannelController()
        let draftMessage = DraftMessage.mock(text: "text")
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.text = "text"

        // When
        viewModel.sendMessage()
        
        // Then
        let expectation = XCTestExpectation(description: "Text cleared")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertEqual(channelController.deleteDraftMessage_callCount, 1)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }

    func test_messageComposerVM_whenMessagePublished_deleteDraftReply() {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: .unique,
            messageId: .unique
        )
        let draftMessage = DraftMessage.mock(text: "reply")
        messageController.message_mock = .mock(draftReply: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: messageController
        )
        viewModel.text = "reply"

        // When
        viewModel.sendMessage()
        
        // Then
        let expectation = XCTestExpectation(description: "Text cleared")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertEqual(messageController.deleteDraftReply_callCount, 1)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }

    func test_messageComposerVM_draftMessageUpdatedEvent() throws {
        // Given
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: .unique, draftMessage: .mock(text: "Draft"))
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )

        // When
        let draftMessage = DraftMessage.mock(text: "Draft from event")
        channelController.channel_mock = .mock(cid: .unique, draftMessage: draftMessage)
        let cid = try XCTUnwrap(channelController.cid)
        let event = DraftUpdatedEvent(cid: cid, channel: .mock(cid: cid), draftMessage: draftMessage, createdAt: .unique)
        viewModel.eventsController(viewModel.eventsController, didReceiveEvent: event)
        
        // Then
        XCTAssertEqual(viewModel.text, "Draft from event")
    }
    
    func test_messageComposerVM_draftReplyUpdatedEvent() throws {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: channelController.cid!,
            messageId: .unique
        )
        messageController.message_mock = .mock(draftReply: .mock(text: "Draft"))
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: messageController
        )
        
        // When
        let draftMessage = DraftMessage.mock(
            threadId: messageController.messageId,
            text: "Draft reply from event"
        )
        messageController.message_mock = .mock(draftReply: draftMessage)
        let cid = try XCTUnwrap(channelController.cid)
        let event = DraftUpdatedEvent(cid: cid, channel: .mock(cid: cid), draftMessage: draftMessage, createdAt: .unique)
        viewModel.eventsController(viewModel.eventsController, didReceiveEvent: event)
        
        // Then
        XCTAssertEqual(viewModel.text, "Draft reply from event")
    }

    func test_messageComposerVM_draftReplyUpdatedEventFromOtherThread_shouldNotUpdate() throws {
        // Given
        let channelController = makeChannelController()
        let messageController = ChatMessageControllerSUI_Mock.mock(
            chatClient: chatClient,
            cid: channelController.cid!,
            messageId: .unique
        )
        messageController.message_mock = .mock(draftReply: .mock(text: "Draft"))
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: messageController
        )
        viewModel.fillDraftMessage()

        // When
        let draftMessage = DraftMessage.mock(
            threadId: .unique,
            text: "Draft reply from event"
        )
        messageController.message_mock = .mock(draftReply: draftMessage)
        let cid = try XCTUnwrap(channelController.cid)
        let event = DraftUpdatedEvent(cid: cid, channel: .mock(cid: cid), draftMessage: draftMessage, createdAt: .unique)
        viewModel.eventsController(viewModel.eventsController, didReceiveEvent: event)

        // Then
        XCTAssertEqual(viewModel.text, "Draft")
    }

    func test_messageComposerVM_whenLastAssetRemoved_shouldDeleteDraft() {
        // Given
        let channelController = makeChannelController()
        let draftMessage = DraftMessage.mock(text: "")
        channelController.channel_mock = .mock(
            cid: .unique,
            ownCapabilities: [.sendMessage, .uploadFile],
            draftMessage: draftMessage
        )
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        let asset = defaultAsset
        viewModel.imageTapped(asset)

        // When
        viewModel.imageTapped(asset) // Remove the asset by tapping again

        // Then
        XCTAssertEqual(channelController.deleteDraftMessage_callCount, 1)
    }

    func test_messageComposerVM_whenLastFileRemoved_shouldDeleteDraft() {
        // Given
        let channelController = makeChannelController()
        let draftMessage = DraftMessage.mock(text: "")
        channelController.channel_mock = .mock(cid: .unique, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.composerAssets = [.addedFile(mockURL)]

        // When
        viewModel.removeAttachment(with: mockURL.absoluteString)

        // Then
        XCTAssertEqual(channelController.deleteDraftMessage_callCount, 1)
    }

    func test_messageComposerVM_whenLastVoiceRecordingRemoved_shouldDeleteDraft() {
        // Given
        let channelController = makeChannelController()
        let draftMessage = DraftMessage.mock(text: "")
        channelController.channel_mock = .mock(cid: .unique, draftMessage: draftMessage)
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        let recording = AddedVoiceRecording(url: mockURL, duration: 1.0, waveform: [0.5])
        viewModel.addedVoiceRecordings = [recording]

        // When
        viewModel.removeAttachment(with: mockURL.absoluteString)

        // Then
        XCTAssertEqual(channelController.deleteDraftMessage_callCount, 1)
    }

    func test_messageComposerVM_whenLastCustomAttachmentRemoved_shouldDeleteDraft() {
        // Given
        let channelController = makeChannelController()
        let draftMessage = DraftMessage.mock(text: "")
        channelController.channel_mock = .mock(
            cid: .unique,
            ownCapabilities: [.sendMessage, .uploadFile],
            draftMessage: draftMessage
        )
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        let attachment = CustomAttachment(id: .unique, content: .mockFile)
        viewModel.customAttachmentTapped(attachment)

        // When
        viewModel.customAttachmentTapped(attachment) // Remove by tapping again

        // Then
        XCTAssertEqual(channelController.deleteDraftMessage_callCount, 1)
    }

    func test_messageComposerVM_whenRemovingAttachment_withTextPresent_shouldNotDeleteDraft() {
        // Given
        let channelController = makeChannelController()
        let draftMessage = DraftMessage.mock(text: "Hello")
        channelController.channel_mock = .mock(
            cid: .unique,
            ownCapabilities: [.sendMessage, .uploadFile],
            draftMessage: draftMessage
        )
        let viewModel = makeComposerDraftsViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.text = "Hello"
        let asset = defaultAsset
        viewModel.imageTapped(asset)

        // When
        viewModel.imageTapped(asset) // Remove the asset by tapping again

        // Then
        XCTAssertEqual(channelController.deleteDraftMessage_callCount, 0)
    }

    // MARK: - stopPreviewPlaybackIfNeeded

    func test_stopPreviewPlaybackIfNeeded_stopsAudioPlayer_whenPlayerLoadedWithPendingRecording() {
        // Given
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.pendingAudioRecording = AddedVoiceRecording(url: mockURL, duration: 1, waveform: [])
        simulatePlayerLoaded(viewModel: viewModel, player: mockPlayer, assetLocation: mockURL)

        // When
        viewModel.stopPreviewPlaybackIfNeeded()

        // Then
        XCTAssertTrue(mockPlayer.stopWasCalled)
    }

    func test_stopPreviewPlaybackIfNeeded_stopsAudioPlayer_whenPlayerLoadedWithAddedRecording() {
        // Given
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.addedVoiceRecordings = [AddedVoiceRecording(url: mockURL, duration: 1, waveform: [])]
        simulatePlayerLoaded(viewModel: viewModel, player: mockPlayer, assetLocation: mockURL)

        // When
        viewModel.stopPreviewPlaybackIfNeeded()

        // Then
        XCTAssertTrue(mockPlayer.stopWasCalled)
    }

    func test_stopPreviewPlaybackIfNeeded_doesNotStopAudioPlayer_whenNoRecordings() {
        // Given
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.pendingAudioRecording = nil
        viewModel.addedVoiceRecordings = []

        // When
        viewModel.stopPreviewPlaybackIfNeeded()

        // Then
        XCTAssertFalse(mockPlayer.stopWasCalled)
    }

    func test_stopPreviewPlaybackIfNeeded_doesNotStopAudioPlayer_whenPlayerLoadedWithUnrelatedURL() {
        // Given — the composer has local recordings, but the shared player is
        // playing a message-list voice message (unrelated URL). The composer
        // must not stop the player and break that unrelated playback.
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.addedVoiceRecordings = [AddedVoiceRecording(url: mockURL, duration: 1, waveform: [])]
        let unrelatedURL = URL(fileURLWithPath: "/tmp/unrelated-message-list-voice.aac")
        simulatePlayerLoaded(viewModel: viewModel, player: mockPlayer, assetLocation: unrelatedURL)

        // When
        viewModel.stopPreviewPlaybackIfNeeded()

        // Then
        XCTAssertFalse(mockPlayer.stopWasCalled)
    }

    func test_stopPreviewPlaybackIfNeeded_doesNotStopAudioPlayer_whenPlayerHasNoLoadedAsset() {
        // Given — local recordings exist but the player has not loaded any
        // asset yet (currentPlaybackURL is nil).
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.pendingAudioRecording = AddedVoiceRecording(url: mockURL, duration: 1, waveform: [])

        // When
        viewModel.stopPreviewPlaybackIfNeeded()

        // Then
        XCTAssertFalse(mockPlayer.stopWasCalled)
    }

    func test_discardRecording_stopsAudioPlayer_whenPlayerLoadedWithPendingRecording() {
        // Given
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .locked
        viewModel.pendingAudioRecording = AddedVoiceRecording(url: mockURL, duration: 1, waveform: [])
        simulatePlayerLoaded(viewModel: viewModel, player: mockPlayer, assetLocation: mockURL)

        // When
        viewModel.discardRecording()

        // Then
        XCTAssertTrue(mockPlayer.stopWasCalled)
    }

    func test_confirmRecording_stopsAudioPlayer_whenPlayerLoadedWithPendingRecording() {
        // Given
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .stopped
        viewModel.pendingAudioRecording = AddedVoiceRecording(url: mockURL, duration: 1, waveform: [])
        simulatePlayerLoaded(viewModel: viewModel, player: mockPlayer, assetLocation: mockURL)

        // When
        viewModel.confirmRecording()

        // Then
        XCTAssertTrue(mockPlayer.stopWasCalled)
    }

    func test_sendMessage_stopsAudioPlayer_whenPlayerLoadedWithAddedRecording() {
        // Given
        let mockPlayer = MockAudioPlayer()
        streamChat?.utils._audioPlayer = mockPlayer
        let viewModel = makeComposerViewModel()
        viewModel.addedVoiceRecordings = [AddedVoiceRecording(url: mockURL, duration: 1, waveform: [])]
        viewModel.text = "test"
        simulatePlayerLoaded(viewModel: viewModel, player: mockPlayer, assetLocation: mockURL)

        // When
        viewModel.sendMessage()

        // Then
        XCTAssertTrue(mockPlayer.stopWasCalled)
    }

    /// Drives the view model's `AudioPlayingDelegate` callback so `currentPlaybackURL`
    /// reflects what the shared player has loaded — required by the gating in
    /// `stopPreviewPlaybackIfNeeded`.
    private func simulatePlayerLoaded(
        viewModel: MessageComposerViewModel,
        player: AudioPlaying,
        assetLocation: URL?
    ) {
        let context = AudioPlaybackContext(
            assetLocation: assetLocation,
            duration: 0,
            currentTime: 0,
            state: .paused,
            rate: .zero,
            isSeeking: false
        )
        viewModel.audioPlayer(player, didUpdateContext: context)
    }

    // MARK: - Deferred editedMessage/quotedMessage reset

    func test_sendMessage_doesNotImmediatelyClearEditedMessage() {
        // Given
        var editedMessage: ChatMessage? = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Edited",
            author: .mock(id: .unique)
        )
        let editedBinding = Binding<ChatMessage?>(
            get: { editedMessage },
            set: { editedMessage = $0 }
        )
        let viewModel = MessageComposerViewModel(
            channelController: makeChannelController(),
            messageController: nil,
            editedMessage: editedBinding
        )
        viewModel.text = "updated text"

        // When
        viewModel.sendMessage()

        // Then — editedMessage must NOT be cleared synchronously, preventing a
        // brief ConfirmEdit → Send → Mic flash in the trailing composer button.
        XCTAssertNotNil(
            editedMessage,
            "editedMessage should not be cleared immediately after sendMessage()"
        )
    }

    func test_sendMessage_doesNotImmediatelyClearQuotedMessage() {
        // Given
        var quotedMessage: ChatMessage? = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "Quoted",
            author: .mock(id: .unique)
        )
        let quotedBinding = Binding<ChatMessage?>(
            get: { quotedMessage },
            set: { quotedMessage = $0 }
        )
        let viewModel = MessageComposerViewModel(
            channelController: makeChannelController(),
            messageController: nil,
            quotedMessage: quotedBinding
        )
        viewModel.text = "reply text"

        // When
        viewModel.sendMessage()

        // Then — quotedMessage must NOT be cleared synchronously.
        XCTAssertNotNil(
            quotedMessage,
            "quotedMessage should not be cleared immediately after sendMessage()"
        )
    }

    // MARK: - sendRecording

    func test_sendRecording_whenRecording_setsShouldSendOnRecordingFinish() {
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording

        viewModel.sendRecording()

        XCTAssertTrue(viewModel.shouldSendOnRecordingFinish)
    }

    func test_sendRecording_whenNotRecording_doesNotSetShouldSendOnRecordingFinish() {
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial

        viewModel.sendRecording()

        XCTAssertFalse(viewModel.shouldSendOnRecordingFinish)
    }

    func test_discardRecording_resetsShouldSendOnRecordingFinish() {
        let viewModel = makeComposerViewModel()
        viewModel.shouldSendOnRecordingFinish = true

        viewModel.discardRecording()

        XCTAssertFalse(viewModel.shouldSendOnRecordingFinish)
    }

    // MARK: - saveRecording

    func test_saveRecording_whenRecording_setsShouldSendOnRecordingFinishToFalse() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .recording
        viewModel.shouldSendOnRecordingFinish = true

        // When
        viewModel.saveRecording()

        // Then
        XCTAssertFalse(viewModel.shouldSendOnRecordingFinish)
    }

    func test_saveRecording_whenNotRecording_doesNothing() {
        // Given
        let viewModel = makeComposerViewModel()
        viewModel.recordingState = .initial
        viewModel.shouldSendOnRecordingFinish = true

        // When
        viewModel.saveRecording()

        // Then
        XCTAssertTrue(viewModel.shouldSendOnRecordingFinish)
    }

    // MARK: - haveSameContent

    func test_haveSameContent_whenCountAndBoundaryAssetsAreEqual_returnsTrue() {
        // Given
        let current = PHFetchResult_Mock(assets: [
            PHAsset_Mock(id: "asset-0"),
            PHAsset_Mock(id: "asset-1"),
            PHAsset_Mock(id: "asset-2")
        ])
        let refetched = PHFetchResult_Mock(assets: [
            PHAsset_Mock(id: "asset-0"),
            PHAsset_Mock(id: "asset-1"),
            PHAsset_Mock(id: "asset-2")
        ])

        // Then
        XCTAssertTrue(MessageComposerViewModel.haveSameContent(current, refetched))
    }

    func test_haveSameContent_whenCountsAreDifferent_returnsFalse() {
        // Given
        let current = PHFetchResult_Mock(assets: [PHAsset_Mock(id: "asset-0")])
        let refetched = PHFetchResult_Mock(assets: [
            PHAsset_Mock(id: "asset-0"),
            PHAsset_Mock(id: "asset-1")
        ])

        // Then
        XCTAssertFalse(MessageComposerViewModel.haveSameContent(current, refetched))
    }

    func test_haveSameContent_whenFirstAssetIsDifferent_returnsFalse() {
        // Given
        let current = PHFetchResult_Mock(assets: [
            PHAsset_Mock(id: "asset-0"),
            PHAsset_Mock(id: "asset-1")
        ])
        let refetched = PHFetchResult_Mock(assets: [
            PHAsset_Mock(id: "asset-new"),
            PHAsset_Mock(id: "asset-1")
        ])

        // Then
        XCTAssertFalse(MessageComposerViewModel.haveSameContent(current, refetched))
    }

    func test_haveSameContent_whenLastAssetIsDifferent_returnsFalse() {
        // Given
        let current = PHFetchResult_Mock(assets: [
            PHAsset_Mock(id: "asset-0"),
            PHAsset_Mock(id: "asset-1")
        ])
        let refetched = PHFetchResult_Mock(assets: [
            PHAsset_Mock(id: "asset-0"),
            PHAsset_Mock(id: "asset-new")
        ])

        // Then
        XCTAssertFalse(MessageComposerViewModel.haveSameContent(current, refetched))
    }

    // MARK: - Scheduled Messages

    func test_canScheduleMessage_followsTheChannelCapability() {
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)

        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.sendMessage])
        XCTAssertFalse(viewModel.canScheduleMessage)

        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.sendMessage, .scheduleMessage])
        XCTAssertTrue(viewModel.canScheduleMessage)
    }

    func test_showSnackBar_whenTheSameTextReplacesAnError_clearsTheIcon() {
        let viewModel = MessageComposerViewModel(channelController: makeChannelController(), messageController: nil)
        viewModel.showSnackBar("Failed", icon: testImage, action: SnackBarAction(title: "Retry") {})

        viewModel.showSnackBar("Failed")

        XCTAssertNil(viewModel.snackBarIcon)
        XCTAssertNil(viewModel.snackBarAction)
    }

    func test_snackBarText_keepsTheIconAndActionUntilDismissal() {
        let viewModel = MessageComposerViewModel(channelController: makeChannelController(), messageController: nil)
        viewModel.showSnackBar("Sent", icon: testImage, action: SnackBarAction(title: "View") {})

        viewModel.snackBarText = "Updated"

        XCTAssertNotNil(viewModel.snackBarIcon)
        XCTAssertNotNil(viewModel.snackBarAction)

        viewModel.snackBarText = nil

        XCTAssertNil(viewModel.snackBarIcon)
        XCTAssertNil(viewModel.snackBarAction)
    }

    func test_showScheduledMessageComposerActions_whenTheChannelLimitIsReached_showsTheSheet() {
        let channelController = makeChannelController()
        let usage = ScheduledMessagesUsage(channelCount: 10, channelLimit: 10, userCount: 10, userLimit: 100)
        channelController.scheduledMessagesUsage_result = .success(usage)
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)

        viewModel.showScheduledMessageComposerActions()

        guard case let .actions(presentedUsage, nil) = viewModel.scheduledMessageSheet else {
            return XCTFail("Expected the send options sheet")
        }
        XCTAssertEqual(presentedUsage, usage)
    }

    func test_scheduleMessage_schedulesTheMessageWithoutSendingIt() {
        let channelController = makeChannelController()
        var didSaveScheduledMessageCallCount = 0
        var willSendMessageCallCount = 0
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil,
            didSaveScheduledMessage: { didSaveScheduledMessageCallCount += 1 },
            willSendMessage: { willSendMessageCallCount += 1 }
        )
        viewModel.text = "Later"
        let date = Date().addingTimeInterval(3600)

        viewModel.scheduleMessage(at: date)
        viewModel.scheduleMessage(at: date)

        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertEqual(channelController.scheduleMessage_text, "Later")
        XCTAssertEqual(channelController.scheduleMessage_scheduledAt, date)
        XCTAssertEqual(channelController.createNewMessageCallCount, 0)
        XCTAssertEqual(willSendMessageCallCount, 0)
        XCTAssertEqual(didSaveScheduledMessageCallCount, 0)

        channelController.scheduleMessage_completion?(.success(.mock()))

        XCTAssertEqual(didSaveScheduledMessageCallCount, 1)
    }

    func test_scheduleMessage_inAThread_schedulesAReply() {
        let channelController = makeChannelController()
        let messageController = makeScheduleReplyController()
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: messageController)
        viewModel.text = "Later"
        viewModel.showReplyInChannel = true
        let date = Date().addingTimeInterval(3600)

        viewModel.scheduleMessage(at: date)

        XCTAssertEqual(channelController.scheduleMessageCallCount, 0)
        XCTAssertEqual(messageController.scheduleReplyCallCount, 1)
        XCTAssertEqual(messageController.scheduleReply_text, "Later")
        XCTAssertEqual(messageController.scheduleReply_showReplyInChannel, true)
        XCTAssertEqual(messageController.scheduleReply_scheduledAt, date)
        XCTAssertNotNil(messageController.scheduleReply_completion)
    }

    func test_showScheduledMessageCustomTime_withAQuotedMessage_previewsTheReply() throws {
        let channelController = makeChannelController()
        let quoted = ChatMessage.mock(id: .unique, cid: .unique, text: "Quoted", author: .mock(id: .unique, name: "Alex Ross"))
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil,
            quotedMessage: .constant(quoted)
        )
        viewModel.text = "@Maya Ross, can you check the final plan?"
        viewModel.showScheduledMessageComposerActions()
        let actionsID = try XCTUnwrap(viewModel.scheduledMessageSheet?.id)
        let usage = ScheduledMessagesUsage(channelCount: 2, channelLimit: 10, userCount: 5, userLimit: 100)
        channelController.scheduledMessagesUsage_result = .success(usage)

        viewModel.showScheduledMessageCustomTime()

        let time = try XCTUnwrap(viewModel.scheduledMessageCustomTimeSheet)
        XCTAssertEqual(time.preview.title, L10n.Composer.Quoted.replyTo("Alex Ross"))
        XCTAssertEqual(time.preview.subtitle, "@Maya Ross, can you check the final plan?")
        XCTAssertEqual(time.usage, usage)
        XCTAssertEqual(viewModel.scheduledMessageSheet?.id, actionsID)

        viewModel.scheduledMessageCustomTimeSheet = nil

        XCTAssertNil(viewModel.scheduledMessageCustomTimeSheet)
        XCTAssertEqual(viewModel.scheduledMessageSheet?.id, actionsID)
    }

    func test_showScheduledMessageCustomTime_whenSendOptionsAreDismissed_ignoresTheUsageRead() throws {
        let channelController = DeferredScheduledUsageChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient
        )
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)
        viewModel.scheduledMessageSheet = .actions(usage: nil)

        viewModel.showScheduledMessageCustomTime()
        let completeUsage = try XCTUnwrap(channelController.usageCompletion)
        viewModel.scheduledMessageSheet = nil
        completeUsage(channelController.scheduledMessagesUsage_result)

        XCTAssertNil(viewModel.scheduledMessageSheet)
    }

    func test_scheduleMessage_whenSaved_clearsTheInputAndClosesBothSheetsWithoutWaitingForTheServer() {
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)
        viewModel.text = "Later"
        viewModel.composerAssets.append(.addedFile(mockURL))
        viewModel.showScheduledMessageComposerActions()
        viewModel.showScheduledMessageCustomTime()
        XCTAssertNotNil(viewModel.scheduledMessageCustomTimeSheet)

        viewModel.scheduleMessage(at: Date().addingTimeInterval(3600))

        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertFalse(viewModel.composerAssets.isEmpty)

        channelController.scheduleMessage_completion?(.success(.mock()))

        XCTAssertTrue(viewModel.composerAssets.isEmpty)
        XCTAssertNil(viewModel.scheduledMessageSheet)
        XCTAssertFalse(viewModel.errorShown)
    }

    func test_scheduleMessage_whenTheSDKCantSaveIt_keepsTheMessageAndShowsWhy() {
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)
        viewModel.text = "Later"
        var didSaveScheduledMessageCallCount = 0
        viewModel.didSaveScheduledMessage = { didSaveScheduledMessageCallCount += 1 }
        viewModel.scheduledMessageSheet = .actions(usage: nil)

        viewModel.scheduleMessage(at: Date().addingTimeInterval(3600))
        channelController.scheduleMessage_completion?(.failure(ClientError.ScheduledMessageHasACommand()))

        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertEqual(didSaveScheduledMessageCallCount, 0)
        XCTAssertEqual(viewModel.text, "Later")
        XCTAssertFalse(viewModel.isSendingMessage)
        XCTAssertNil(viewModel.scheduledMessageSheet)
        XCTAssertFalse(viewModel.errorShown)
        XCTAssertEqual(viewModel.snackBarText, "Commands can't be scheduled")
        XCTAssertNotNil(viewModel.snackBarIcon)
    }

    func test_scheduleMessage_afterItIsScheduled_schedulesANewMessage() {
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)
        viewModel.text = "Later"
        viewModel.scheduleMessage(at: Date().addingTimeInterval(3600))
        channelController.scheduleMessage_completion?(.success(.mock()))
        let sendingFinished = expectation(description: "sending finished")
        let cancellable = viewModel.$isSendingMessage.first { !$0 }.sink { _ in sendingFinished.fulfill() }
        wait(for: [sendingFinished], timeout: defaultTimeout)
        cancellable.cancel()
        viewModel.text = "Even later"

        viewModel.scheduleMessage(at: Date().addingTimeInterval(7200))

        XCTAssertEqual(channelController.scheduleMessageCallCount, 2)
    }

    func test_scheduledMessageComposerActions_areTheDefaultTimesAndACustomTime() {
        let viewModel = MessageComposerViewModel(channelController: makeChannelController(), messageController: nil)
        let formatter = InjectedValues[\.utils].scheduledMessageDateFormatter
        let mondayMorning = Date.nextMondayMorning == Date.tomorrowMorning ? nil : Date.nextMondayMorning
        let dates = [Date.tomorrowMorning, Date.tomorrowAfternoon, mondayMorning].compactMap { $0 }

        let actions = viewModel.scheduledMessageComposerActions()

        XCTAssertEqual(actions.map(\.title), dates.map { formatter.format($0) } + [L10n.Composer.ScheduleMessage.customTime])
        XCTAssertEqual(actions.map(\.showsChevron), dates.map { _ in false } + [true])
    }

    func test_scheduledMessageComposerActions_aTime_schedulesTheMessageAtIt() {
        let channelController = makeChannelController()
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)
        viewModel.text = "Later"

        viewModel.scheduledMessageComposerActions().first?.action()

        XCTAssertEqual(channelController.scheduleMessage_scheduledAt, Date.tomorrowMorning)
    }

    func test_scheduledMessageComposerActions_customTime_showsTheCustomTimeView() {
        let viewModel = MessageComposerViewModel(channelController: makeChannelController(), messageController: nil)
        viewModel.scheduledMessageSheet = .actions(usage: nil)

        viewModel.scheduledMessageComposerActions().last?.action()

        XCTAssertNotNil(viewModel.scheduledMessageCustomTimeSheet)
    }

    func test_scheduledMessageComposerActions_whenOverridden_returnsTheCustomActions() {
        let viewModel: MessageComposerViewModel = CustomScheduledMessageComposerActionsViewModel(
            channelController: makeChannelController(),
            messageController: nil
        )

        XCTAssertEqual(viewModel.scheduledMessageComposerActions().map(\.title), ["In an hour"])
    }

    func test_scheduledMessageErrorText_returnsTheTextOfEachError() {
        let viewModel = MessageComposerViewModel(channelController: makeChannelController(), messageController: nil)
        let expected: [(Error, String)] = [
            (ClientError.ScheduledMessageHasACommand(), L10n.ScheduledMessages.Failure.command),
            (ClientError.ScheduledMessageQuotesADeletedMessage(), L10n.ScheduledMessages.Failure.quoteDeleted),
            (ClientError.ScheduledMessagesChannelLimitReached(limit: 10), L10n.ScheduledMessages.Failure.channelLimit),
            (ClientError.ScheduledMessagesUserLimitReached(limit: 20), L10n.ScheduledMessages.Failure.userLimit),
            (ClientError.ScheduledMessageDoesNotExist(id: "scheduled"), L10n.ScheduledMessages.Failure.generic)
        ]

        for (error, text) in expected {
            XCTAssertEqual(viewModel.scheduledMessageErrorText(for: error), text, "\(type(of: error))")
        }
    }

    func test_scheduledMessageErrorText_whenOverridden_showsTheCustomTextInTheSnackBar() {
        let channelController = makeChannelController()
        let viewModel: MessageComposerViewModel = CustomScheduledMessageErrorTextViewModel(
            channelController: channelController,
            messageController: nil
        )
        viewModel.text = "/giphy hello"

        viewModel.scheduleMessage(at: Date().addingTimeInterval(3600))
        channelController.scheduleMessage_completion?(.failure(ClientError.ScheduledMessageHasACommand()))

        XCTAssertEqual(viewModel.snackBarText, "Custom error")
    }

    // MARK: - Scheduled Messages Banner

    func test_scheduledMessagesBannerState_withoutScheduledMessages_isNil() {
        let viewModel = makeBannerViewModel(scheduledMessages: [])

        XCTAssertFalse(viewModel.canShowScheduledMessagesBanner)
    }

    func test_scheduledMessagesBannerState_withOnePendingMessage_showsItsDate() {
        let date = Date().addingTimeInterval(3600)
        let viewModel = makeBannerViewModel(scheduledMessages: [.mock(scheduledAt: date, status: .preparingToSchedule)])

        XCTAssertEqual(viewModel.channelScheduledMessages.scheduledMessages.map(\.scheduledAt), [date])
    }

    func test_scheduledMessagesBannerState_withSeveralPendingMessages_countsThemWithTheThreadReplies() {
        let viewModel = makeBannerViewModel(scheduledMessages: [
            .mock(status: .scheduled),
            .mock(status: .sending),
            .mock(message: .mock(parentMessageId: .unique), status: .scheduled)
        ])

        XCTAssertEqual(viewModel.channelScheduledMessages.scheduledMessages.count, 3)
    }

    func test_scheduledMessagesBannerState_withFailedMessages_showsTheFailedCount() {
        let viewModel = makeBannerViewModel(limit: 2, scheduledMessages: [
            .mock(status: .scheduled),
            .mock(status: .scheduled),
            .mock(status: .failed)
        ])

        XCTAssertEqual(viewModel.channelScheduledMessages.failedCount, 1)
        XCTAssertEqual(viewModel.channelScheduledMessages.channelCount, 2)
        XCTAssertFalse(viewModel.channelScheduledMessages.showsChannelLimit)
    }

    func test_scheduledMessagesBannerState_whenTheChannelLimitIsReached_showsTheLimit() {
        let viewModel = makeBannerViewModel(limit: 2, scheduledMessages: [.mock(status: .scheduled), .mock(status: .scheduled)])

        XCTAssertTrue(viewModel.channelScheduledMessages.showsChannelLimit)
        XCTAssertEqual(viewModel.channelScheduledMessages.channelCount, 2)
        XCTAssertEqual(viewModel.channelScheduledMessages.channelLimit, 2)
        XCTAssertTrue(viewModel.canShowScheduledMessagesBanner)
    }

    func test_scheduledMessagesBannerState_whenTheUserCannotSchedule_showsTheFailedMessages() {
        let viewModel = makeBannerViewModel(ownCapabilities: [], scheduledMessages: [.mock(status: .failed)])

        XCTAssertTrue(viewModel.canShowScheduledMessagesBanner)
        XCTAssertEqual(viewModel.channelScheduledMessages.failedCount, 1)
    }

    func test_scheduledMessagesBannerState_inAThread_countsTheRepliesOfTheThread() {
        let messageController = makeScheduleReplyController()
        let date = Date().addingTimeInterval(3600)
        let viewModel = makeBannerViewModel(
            messageController: messageController,
            scheduledMessages: [
                .mock(status: .scheduled),
                .mock(message: .mock(parentMessageId: .unique), status: .failed),
                .mock(message: .mock(parentMessageId: messageController.messageId), scheduledAt: date, status: .scheduled)
            ]
        )

        XCTAssertEqual(viewModel.channelScheduledMessages.scheduledMessages.map(\.scheduledAt), [date])
        XCTAssertEqual(viewModel.scheduledMessageListParentMessageId, messageController.messageId)
    }

    func test_scheduledMessagesBannerState_inAThread_whenTheChannelLimitIsReached_showsTheChannel() {
        let messageController = makeScheduleReplyController()
        let viewModel = makeBannerViewModel(
            limit: 2,
            messageController: messageController,
            scheduledMessages: [
                .mock(status: .scheduled),
                .mock(message: .mock(parentMessageId: messageController.messageId), status: .scheduled)
            ]
        )

        XCTAssertTrue(viewModel.channelScheduledMessages.showsChannelLimit)
        XCTAssertEqual(viewModel.channelScheduledMessages.channelCount, 2)
        XCTAssertNil(viewModel.scheduledMessageListParentMessageId)
    }

    func test_scheduledMessagesBannerState_whileSuggestionsAreShown_isNil() {
        let viewModel = makeBannerViewModel(scheduledMessages: [.mock(status: .scheduled)])

        viewModel.suggestions = ["mentions": [MentionSuggestion.here]]

        XCTAssertFalse(viewModel.canShowScheduledMessagesBanner)
    }

    func test_scheduledMessagesBannerState_whileRecordingOrLocked_isNil() {
        let viewModel = makeBannerViewModel(scheduledMessages: [.mock(status: .scheduled)])

        for state in [VoiceRecordingState.recording, .locked] {
            viewModel.recordingState = state

            XCTAssertFalse(viewModel.canShowScheduledMessagesBanner)
        }
    }

    func test_channelScheduledMessages_publishesDistinctUpdatesWithoutSlowMode() {
        let channelController = makeChannelController()
        let capabilities: Set<ChannelCapability> = [.sendMessage, .scheduleMessage, .skipSlowMode]
        let viewModel = makeBannerViewModel(
            channelController: channelController,
            ownCapabilities: capabilities,
            scheduledMessages: []
        )
        let channel = makeBannerChannel(
            ownCapabilities: capabilities,
            scheduledMessages: [.mock(status: .scheduled), .mock(status: .scheduled)]
        )
        var updates: [ChannelScheduledMessages] = []
        let cancellable = viewModel.$channelScheduledMessages.dropFirst().sink { updates.append($0) }
        defer { cancellable.cancel() }

        channelController.simulate(channel: channel, change: .update(channel), typingUsers: nil)
        channelController.simulate(channel: channel, change: .update(channel), typingUsers: nil)

        XCTAssertEqual(viewModel.channelScheduledMessages.scheduledMessages.count, 2)
        XCTAssertEqual(updates, [viewModel.channelScheduledMessages])
    }

    // MARK: - Scheduled Message Sent Now

    func test_scheduledMessageSentNow_showsTheSnackBarWithAnAction() {
        let channelController = makeChannelController()
        let viewModel = makeBannerViewModel(channelController: channelController, scheduledMessages: [])

        viewModel.eventsController(viewModel.eventsController, didReceiveEvent: makeSentEvent(cid: channelController.cid))

        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Snackbar.sent)
        XCTAssertEqual(viewModel.snackBarAction?.title, L10n.Composer.ScheduledMessagesBanner.view)
    }

    func test_scheduledMessageSentByTheServerAtItsDate_showsNoSnackBar() {
        let channelController = makeChannelController()
        let viewModel = makeBannerViewModel(channelController: channelController, scheduledMessages: [])

        viewModel.eventsController(
            viewModel.eventsController,
            didReceiveEvent: makeSentEvent(cid: channelController.cid, sentNow: false)
        )

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_scheduledMessageSentNow_inAnotherChannel_showsNoSnackBar() {
        let viewModel = makeBannerViewModel(scheduledMessages: [])

        viewModel.eventsController(viewModel.eventsController, didReceiveEvent: makeSentEvent(cid: .unique))

        XCTAssertNil(viewModel.snackBarText)
    }

    func test_scheduledReplySentNow_showsTheSnackBarInItsThreadOnly() {
        let channelController = makeChannelController()
        let messageController = makeScheduleReplyController()
        let channelViewModel = makeBannerViewModel(channelController: channelController, scheduledMessages: [])
        let threadViewModel = makeBannerViewModel(
            channelController: channelController,
            messageController: messageController,
            scheduledMessages: []
        )
        let otherThreadViewModel = makeBannerViewModel(
            channelController: channelController,
            messageController: makeScheduleReplyController(),
            scheduledMessages: []
        )
        let event = makeSentEvent(cid: channelController.cid, parentMessageId: messageController.messageId)

        for viewModel in [channelViewModel, threadViewModel, otherThreadViewModel] {
            viewModel.eventsController(viewModel.eventsController, didReceiveEvent: event)
        }

        XCTAssertNil(channelViewModel.snackBarText)
        XCTAssertEqual(threadViewModel.snackBarText, L10n.ScheduledMessages.Snackbar.sent)
        XCTAssertNil(otherThreadViewModel.snackBarText)
    }

    func test_snackBarAction_asksTheMessageListToJumpToTheLatestSentMessage() throws {
        let channelController = makeChannelController()
        let messageController = makeScheduleReplyController()
        let viewModel = makeBannerViewModel(
            channelController: channelController,
            messageController: messageController,
            scheduledMessages: []
        )
        viewModel.eventsController(
            viewModel.eventsController,
            didReceiveEvent: makeSentEvent(cid: channelController.cid, parentMessageId: messageController.messageId)
        )
        let latestEvent = makeSentEvent(cid: channelController.cid, parentMessageId: messageController.messageId)
        viewModel.eventsController(viewModel.eventsController, didReceiveEvent: latestEvent)
        let jumped = expectation(forNotification: .jumpToMessageNotification, object: nil) { notification in
            let request = notification.object as? JumpToMessageRequest
            return request?.cid == channelController.cid
                && request?.parentMessageId == messageController.messageId
                && request?.messageId == latestEvent.messageId
        }

        let action = try XCTUnwrap(viewModel.snackBarAction)
        action.action()

        wait(for: [jumped], timeout: defaultTimeout)
    }

    // MARK: - Scheduled Message Edit

    func test_fillEditedScheduledMessage_fillsTheContentAndAllMentions() {
        let user = ChatUser.mock(id: "martin", name: "Martin")
        let group = makeUserGroup(name: "Dream Team")
        let scheduledMessage = ScheduledMessage.mock(message: .mock(
            text: "@Martin @admin @here hello",
            showReplyInChannel: true,
            mentionedUsers: [user],
            mentionedHere: true,
            mentionedChannel: true,
            mentionedGroups: [group],
            mentionedRoles: ["admin"]
        ))
        let (viewModel, _) = makeScheduledEditViewModel(scheduledMessage: scheduledMessage)

        viewModel.fillEditedScheduledMessage()

        XCTAssertTrue(viewModel.isEditingScheduledMessage)
        XCTAssertEqual(viewModel.text, "@Martin @admin @here hello")
        XCTAssertEqual(viewModel.mentionedUsers.map(\.id), ["martin"])
        XCTAssertEqual(viewModel.mentionedRoles, ["admin"])
        XCTAssertEqual(viewModel.mentionedGroups.map(\.id), [group.id])
        XCTAssertTrue(viewModel.mentionsHere)
        XCTAssertTrue(viewModel.mentionsChannel)
        XCTAssertTrue(viewModel.showReplyInChannel)
    }

    func test_scheduledMessageEdit_sendsNoKeystrokesAndKeepsTheDraft() {
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(cid: channelController.cid!, draftMessage: .mock(text: "Draft text"))
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(channelController: channelController)
        viewModel.utils = .init(messageListConfig: .init(draftMessagesEnabled: true))
        viewModel.fillEditedScheduledMessage()

        viewModel.text = "Edited"
        viewModel.text = ""
        viewModel.text = "Edited"
        editedScheduledMessage.value = nil
        viewModel.fillDraftMessage()

        XCTAssertFalse(viewModel.isEditingScheduledMessage)
        XCTAssertNotNil(viewModel.editedScheduledMessage)
        XCTAssertEqual(viewModel.text, "Edited")

        viewModel.updateDraftMessage(quotedMessage: nil)
        viewModel.text = ""

        XCTAssertEqual(channelController.sendKeystrokeEvent_callCount, 0)
        XCTAssertEqual(channelController.deleteDraftMessage_callCount, 0)
        XCTAssertEqual(channelController.updateDraftMessage_callCount, 0)
    }

    func test_scheduledMessageEdit_suppressesTypedCommandsAndDisablesPollsAndScheduling() {
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(
            cid: channelController.cid ?? .unique,
            config: .mock(commands: [.init(name: "giphy", description: "", set: "", args: "")]),
            ownCapabilities: [.sendMessage, .sendPoll, .scheduleMessage]
        )
        let (viewModel, _) = makeScheduledEditViewModel(channelController: channelController)

        viewModel.text = "/gi"

        XCTAssertNil(viewModel.composerCommand)
        XCTAssertFalse(viewModel.canSendPoll)
        XCTAssertFalse(viewModel.canScheduleMessage)
        guard case .editing = viewModel.composerInputState else {
            return XCTFail("The composer should show the confirm edit button")
        }
    }

    func test_sendMessage_savesTheEditedScheduledMessageAndEndsTheEditWithoutWaitingForTheServer() {
        let channelController = makeChannelController()
        let scheduledMessage = ScheduledMessage.mock(
            id: "scheduled",
            message: .mock(text: "Hello", extraData: ["key": .string("value")], isSilent: true),
            quotedMessageId: "quoted"
        )
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: scheduledMessage,
            channelController: channelController
        )
        viewModel.fillEditedScheduledMessage()
        viewModel.text = "Edited"
        editedScheduledMessage.value = .mock(
            id: scheduledMessage.id,
            message: scheduledMessage.message,
            quotedMessageId: "updated-quote"
        )
        var didSaveScheduledMessageCallCount = 0
        viewModel.didSaveScheduledMessage = { didSaveScheduledMessageCallCount += 1 }

        viewModel.sendMessage()

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 1)
        XCTAssertEqual(channelController.updateScheduledMessage_id, "scheduled")
        XCTAssertEqual(channelController.updateScheduledMessage_text, "Edited")
        XCTAssertEqual(channelController.updateScheduledMessage_quotedMessageId, "updated-quote")
        XCTAssertEqual(channelController.updateScheduledMessage_extraData, ["key": .string("value")])
        XCTAssertEqual(channelController.updateScheduledMessage_silent, true)
        XCTAssertNil(channelController.updateScheduledMessage_scheduledAt)
        XCTAssertEqual(channelController.createNewMessageCallCount, 0)
        XCTAssertNotNil(editedScheduledMessage.value)

        channelController.updateScheduledMessage_completion?(.success(.mock(id: "scheduled")))

        XCTAssertNil(editedScheduledMessage.value)
        XCTAssertFalse(viewModel.errorShown)
        XCTAssertEqual(didSaveScheduledMessageCallCount, 1)
    }

    func test_sendMessage_ofAScheduledReply_savesTheReply() {
        let messageController = makeScheduleReplyController()
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: .mock(id: "scheduled", message: .mock(text: "Hello", showReplyInChannel: true)),
            messageController: messageController
        )
        viewModel.fillEditedScheduledMessage()

        viewModel.sendMessage()

        XCTAssertEqual(messageController.updateScheduledReplyCallCount, 1)
        XCTAssertEqual(messageController.updateScheduledReply_id, "scheduled")
        XCTAssertEqual(messageController.updateScheduledReply_text, "Hello")
        XCTAssertEqual(messageController.updateScheduledReply_showReplyInChannel, true)

        messageController.updateScheduledReply_completion?(.success(.mock(id: "scheduled")))

        XCTAssertNil(editedScheduledMessage.value)
    }

    func test_sendMessage_ofAMessageTheServerFailedToSendWithAFutureTime_asksForANewTimeFirst() {
        let channelController = makeChannelController()
        let (viewModel, _) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                scheduledAt: Date().addingTimeInterval(3600),
                status: .failed,
                failure: .serverFailedPublishing(.init(reason: .channelFrozen))
            ),
            channelController: channelController
        )
        viewModel.text = "Edited"
        let sheetShown = expectation(description: "time sheet shown")
        let cancellable = viewModel.$scheduledMessageSheet.sink { sheet in
            if case .reschedule = sheet { sheetShown.fulfill() }
        }

        viewModel.sendMessage()
        wait(for: [sheetShown], timeout: defaultTimeout)
        cancellable.cancel()

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 0)
    }

    func test_sendMessage_whenTheSDKCantSaveTheEditedScheduledMessage_keepsTheEditAndShowsWhy() {
        let channelController = makeChannelController()
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(channelController: channelController)
        viewModel.fillEditedScheduledMessage()
        viewModel.text = "Edited"
        var didSaveScheduledMessageCallCount = 0
        viewModel.didSaveScheduledMessage = { didSaveScheduledMessageCallCount += 1 }

        viewModel.sendMessage()
        channelController.updateScheduledMessage_completion?(.failure(ClientError.ScheduledMessageQuotesADeletedMessage()))

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 1)
        XCTAssertEqual(didSaveScheduledMessageCallCount, 0)
        XCTAssertNotNil(editedScheduledMessage.value)
        XCTAssertEqual(viewModel.text, "Edited")
        XCTAssertFalse(viewModel.isSendingMessage)
        XCTAssertEqual(viewModel.snackBarText, "The quoted message was deleted")
    }

    func test_canSaveEditedScheduledMessage_whileTheAttachmentsLoad_isFalse() {
        let attachmentsConverter = DeferredAttachmentsConverter()
        let (viewModel, _) = makeScheduledEditViewModel()
        viewModel.attachmentsConverter = attachmentsConverter

        viewModel.fillEditedScheduledMessage()

        XCTAssertFalse(viewModel.canSaveEditedScheduledMessage)
        attachmentsConverter.completion?(TotalAddedAssets())
        XCTAssertTrue(viewModel.canSaveEditedScheduledMessage)
    }

    func test_sendMessage_ofAFailedMessageWhoseTimePassed_asksForANewTimeFirst() {
        let channelController = makeChannelController()
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                scheduledAt: Date().addingTimeInterval(-60),
                status: .failed,
                failure: .localDeviceFailedScheduling(.init(reason: .requestFailed))
            ),
            channelController: channelController
        )
        viewModel.text = "Edited"
        let sheetShown = expectation(description: "time sheet shown")
        let cancellable = viewModel.$scheduledMessageSheet.sink { sheet in
            if case .reschedule = sheet { sheetShown.fulfill() }
        }

        viewModel.sendMessage()
        wait(for: [sheetShown], timeout: defaultTimeout)
        cancellable.cancel()

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 0)

        var didSaveScheduledMessageCallCount = 0
        viewModel.didSaveScheduledMessage = { didSaveScheduledMessageCallCount += 1 }
        let date = Date().addingTimeInterval(3600)
        viewModel.saveEditedScheduledMessage(scheduledAt: date)

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 1)
        XCTAssertEqual(channelController.updateScheduledMessage_scheduledAt, date)

        channelController.updateScheduledMessage_completion?(.success(.mock()))

        XCTAssertNil(viewModel.scheduledMessageSheet)
        XCTAssertNil(editedScheduledMessage.value)
        XCTAssertEqual(didSaveScheduledMessageCallCount, 1)
    }

    func test_saveEditedScheduledMessage_ofAMessageTheServerFailedToSend_schedulesANewMessageThenDeletesTheFailedOne() {
        let channelController = makeScheduledMessageSpyChannelController()
        let user = ChatUser.mock(id: "user", name: "Anna")
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                id: "failed",
                message: .mock(text: "Hello", extraData: ["key": .string("value")], isSilent: true),
                quotedMessageId: "quoted",
                status: .failed,
                failure: .serverFailedPublishing(.init(reason: .channelFrozen))
            ),
            channelController: channelController
        )
        viewModel.fillEditedScheduledMessage()
        viewModel.text = "Edited @Anna"
        viewModel.mentionedUsers = [user]
        let date = Date().addingTimeInterval(3600)

        viewModel.saveEditedScheduledMessage(scheduledAt: date)

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 0)
        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertEqual(channelController.scheduleMessage_text, "Edited @Anna")
        XCTAssertEqual(channelController.scheduleMessage_scheduledAt, date)
        XCTAssertEqual(channelController.scheduleMessage_silent, true)
        XCTAssertEqual(channelController.scheduleMessage_quotedMessageId, "quoted")
        XCTAssertEqual(channelController.scheduleMessage_mentionedUserIds, ["user"])
        XCTAssertEqual(channelController.scheduleMessage_extraData, ["key": .string("value")])
        XCTAssertNil(channelController.deleteScheduledMessage_id)

        channelController.scheduleMessage_completion?(.success(.mock(id: "new")))

        XCTAssertEqual(channelController.deleteScheduledMessage_id, "failed")
        XCTAssertNil(editedScheduledMessage.value)
    }

    func test_saveEditedScheduledMessage_whenTheEditWasRejectedAsNotEditable_schedulesANewMessage() {
        let channelController = makeScheduledMessageSpyChannelController()
        let (viewModel, _) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                id: "failed",
                message: .mock(text: "Hello"),
                status: .failed,
                failure: .serverRejectedScheduling(.init(reason: .scheduledMessageNotEditable, message: "Not editable"))
            ),
            channelController: channelController
        )
        viewModel.fillEditedScheduledMessage()

        viewModel.saveEditedScheduledMessage(scheduledAt: Date().addingTimeInterval(3600))
        channelController.scheduleMessage_completion?(.success(.mock(id: "new")))

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 0)
        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertEqual(channelController.deleteScheduledMessage_id, "failed")
    }

    func test_saveEditedScheduledMessage_ofAFailedReply_schedulesANewReply() {
        let channelController = makeScheduledMessageSpyChannelController()
        let messageController = makeScheduleReplyController()
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                id: "failed",
                message: .mock(text: "Hello", showReplyInChannel: true),
                status: .failed,
                failure: .serverFailedPublishing(.init(reason: .channelFrozen))
            ),
            channelController: channelController,
            messageController: messageController
        )
        viewModel.fillEditedScheduledMessage()
        let date = Date().addingTimeInterval(3600)

        viewModel.saveEditedScheduledMessage(scheduledAt: date)

        XCTAssertEqual(messageController.updateScheduledReplyCallCount, 0)
        XCTAssertEqual(messageController.scheduleReplyCallCount, 1)
        XCTAssertEqual(messageController.scheduleReply_text, "Hello")
        XCTAssertEqual(messageController.scheduleReply_showReplyInChannel, true)
        XCTAssertEqual(messageController.scheduleReply_scheduledAt, date)

        messageController.scheduleReply_completion?(.success(.mock(id: "new")))

        XCTAssertEqual(channelController.deleteScheduledMessage_id, "failed")
        XCTAssertNil(editedScheduledMessage.value)
    }

    func test_saveEditedScheduledMessage_whenSchedulingTheNewMessageFails_keepsTheFailedMessageAndTheEdit() {
        let channelController = makeScheduledMessageSpyChannelController()
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                id: "failed",
                message: .mock(text: "Hello"),
                status: .failed,
                failure: .serverFailedPublishing(.init(reason: .channelFrozen))
            ),
            channelController: channelController
        )
        viewModel.fillEditedScheduledMessage()
        viewModel.text = "Edited"

        viewModel.saveEditedScheduledMessage(scheduledAt: Date().addingTimeInterval(3600))
        channelController.scheduleMessage_completion?(.failure(ClientError.ScheduledMessagesChannelLimitReached(limit: 1)))

        XCTAssertNil(channelController.deleteScheduledMessage_id)
        XCTAssertEqual(editedScheduledMessage.value?.id, "failed")
        XCTAssertEqual(viewModel.text, "Edited")
        XCTAssertFalse(viewModel.isSendingMessage)
        XCTAssertEqual(viewModel.snackBarText, L10n.ScheduledMessages.Failure.channelLimit)
    }

    func test_saveEditedScheduledMessage_whenDeletingTheFailedMessageFails_endsTheEditWithoutAnError() {
        let channelController = makeScheduledMessageSpyChannelController()
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                id: "failed",
                message: .mock(text: "Hello"),
                status: .failed,
                failure: .serverFailedPublishing(.init(reason: .channelFrozen))
            ),
            channelController: channelController
        )
        viewModel.fillEditedScheduledMessage()

        viewModel.saveEditedScheduledMessage(scheduledAt: Date().addingTimeInterval(3600))
        channelController.scheduleMessage_completion?(.success(.mock(id: "new")))
        channelController.deleteScheduledMessage_completion?(ClientError("Offline"))

        XCTAssertNil(editedScheduledMessage.value)
        XCTAssertNil(viewModel.snackBarText)
    }

    func test_saveEditedScheduledMessage_ofAMessageWhoseEditTheServerRejected_updatesIt() {
        let channelController = makeScheduledMessageSpyChannelController()
        let (viewModel, _) = makeScheduledEditViewModel(
            scheduledMessage: .mock(
                id: "failed",
                message: .mock(text: "Hello"),
                scheduledAt: Date().addingTimeInterval(3600),
                status: .failed,
                failure: .serverRejectedScheduling(.init(reason: .scheduledLimitChannel, message: "Limit"))
            ),
            channelController: channelController
        )
        viewModel.fillEditedScheduledMessage()

        viewModel.saveEditedScheduledMessage()

        XCTAssertEqual(channelController.updateScheduledMessageCallCount, 1)
        XCTAssertEqual(channelController.updateScheduledMessage_id, "failed")
        XCTAssertEqual(channelController.scheduleMessageCallCount, 0)
    }

    func test_showScheduledMessageList_presentsTheScheduledMessageList() {
        let viewModel = makeBannerViewModel(scheduledMessages: [.mock(status: .scheduled)])

        viewModel.showScheduledMessageList()

        XCTAssertTrue(viewModel.scheduledMessageListShown)
    }

    func test_scheduledMessageEdit_hidesTheBannerOfTheChannel() {
        let channelController = makeChannelController()
        channelController.channel_mock = makeBannerChannel(scheduledMessages: [.mock(status: .scheduled)])

        let (viewModel, _) = makeScheduledEditViewModel(channelController: channelController)

        XCTAssertFalse(viewModel.canShowScheduledMessagesBanner)
    }

    func test_editedScheduledMessageAsMessage_isTheMessageAndEndsTheEditWhenCleared() {
        let (viewModel, box) = makeScheduledEditViewModel()

        XCTAssertEqual(viewModel.editedScheduledMessageAsMessage?.wrappedValue?.text, "Hello")

        viewModel.editedScheduledMessageAsMessage?.wrappedValue = nil

        XCTAssertNil(box.value)
        XCTAssertNil(viewModel.editedScheduledMessageAsMessage)
    }

    func test_scheduledMessageEdit_whenTheMessageIsSent_endsTheEditAndShowsASnackBar() {
        let scheduledMessage = ScheduledMessage.mock(id: "scheduled")
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(scheduledMessage: scheduledMessage)
        viewModel.text = "Edited"
        viewModel.scheduledMessageSheet = .reschedule(
            message: scheduledMessage,
            time: ScheduledMessageTimeSheet(usage: nil, preview: ScheduledMessagePreview(title: "Scheduled", subtitle: "Edited"))
        )

        viewModel.eventsController(
            viewModel.eventsController,
            didReceiveEvent: ScheduledMessageSentEvent(scheduledMessage: scheduledMessage, messageId: "scheduled", sentNow: false, createdAt: Date())
        )

        XCTAssertNil(editedScheduledMessage.value)
        XCTAssertNil(viewModel.scheduledMessageSheet)
        XCTAssertEqual(viewModel.snackBarText, L10n.Composer.ScheduleMessage.Error.alreadySent)
        XCTAssertNotNil(viewModel.snackBarIcon)
    }

    func test_scheduledMessageEdit_whenTheMessageIsDeleted_endsTheEdit() {
        let scheduledMessage = ScheduledMessage.mock(id: "scheduled")
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(scheduledMessage: scheduledMessage)

        viewModel.eventsController(
            viewModel.eventsController,
            didReceiveEvent: ScheduledMessageDeletedEvent(scheduledMessage: scheduledMessage, createdAt: Date())
        )

        XCTAssertNil(editedScheduledMessage.value)
    }

    func test_scheduledMessageEdit_whenDeletedWhileLoadingUsage_doesNotShowTheTimeSheet() throws {
        let channelController = DeferredScheduledUsageChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient
        )
        let scheduledMessage = ScheduledMessage.mock(scheduledAt: Date().addingTimeInterval(-60), status: .failed)
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(
            scheduledMessage: scheduledMessage,
            channelController: channelController
        )
        viewModel.text = "Edited"

        viewModel.saveEditedScheduledMessage()
        let completeUsage = try XCTUnwrap(channelController.usageCompletion)
        viewModel.scheduledMessageEventReceived(
            ScheduledMessageDeletedEvent(scheduledMessage: scheduledMessage, createdAt: Date())
        )
        completeUsage(channelController.scheduledMessagesUsage_result)

        XCTAssertNil(editedScheduledMessage.value)
        XCTAssertNil(viewModel.scheduledMessageSheet)
    }

    func test_scheduledMessageEdit_whenTheMessageStartsSending_cantBeSaved() {
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(scheduledMessage: .mock(id: "scheduled"))
        viewModel.text = "Edited"

        viewModel.eventsController(
            viewModel.eventsController,
            didReceiveEvent: ScheduledMessageUpdatedEvent(scheduledMessage: .mock(id: "scheduled", status: .sending), createdAt: Date())
        )

        XCTAssertEqual(editedScheduledMessage.value?.status, .sending)
        XCTAssertFalse(viewModel.canSaveEditedScheduledMessage)
    }

    func test_scheduledMessageEdit_ignoresTheEventsOfOtherMessages() {
        let (viewModel, editedScheduledMessage) = makeScheduledEditViewModel(scheduledMessage: .mock(id: "scheduled"))

        viewModel.eventsController(
            viewModel.eventsController,
            didReceiveEvent: ScheduledMessageDeletedEvent(scheduledMessage: .mock(id: "other"), createdAt: Date())
        )

        XCTAssertEqual(editedScheduledMessage.value?.id, "scheduled")
    }

    // MARK: - Upload File Capability

    func test_addingUploads_followsTheUploadFileCapability() {
        let actions: [(name: String, add: (MessageComposerViewModel) -> Void)] = [
            ("photo", { $0.imageTapped(self.defaultAsset) }),
            ("file", { $0.addFileURLs([self.mockURL]) }),
            ("camera", { $0.cameraImageAdded(self.defaultAsset) }),
            ("paste", { $0.imagePasted(self.testImage) })
        ]

        for testCase in uploadCapabilityCases {
            for action in actions {
                let viewModel = makeCapabilityViewModel(ownCapabilities: testCase.ownCapabilities)

                action.add(viewModel)

                XCTAssertEqual(
                    viewModel.composerAssets.count,
                    testCase.allowed ? 1 : 0,
                    "\(action.name) with \(testCase.name)"
                )
            }
        }
    }

    func test_customAttachmentTapped_whenUploadsAreNotAllowed_addsUpToTheMaximumCount() {
        let viewModel = makeCapabilityViewModel(ownCapabilities: [.sendMessage])
        let maxCount = chatClient.config.maxAttachmentCountPerMessage

        for _ in 0...maxCount {
            viewModel.customAttachmentTapped(CustomAttachment(id: .unique, content: .mockFile))
        }

        XCTAssertEqual(viewModel.addedCustomAttachments.count, maxCount)
    }

    func test_canUploadFile_whenOverridden_changesTheInputStateAndPickerAvailability() {
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(
            cid: .unique,
            config: .mock(commands: []),
            ownCapabilities: [.sendMessage, .uploadFile]
        )
        let viewModel = UploadsDisabledViewModel(channelController: channelController, messageController: nil)

        if case .allowAudioRecording = viewModel.composerInputState {
            XCTFail("Voice recording should not be available")
        }
        XCTAssertFalse(viewModel.isAttachmentPickerAvailable)
    }

    func test_voiceRecording_followsTheUploadFileCapability() {
        for testCase in uploadCapabilityCases {
            let viewModel = makeCapabilityViewModel(ownCapabilities: testCase.ownCapabilities)

            var allowsAudioRecording = false
            if case .allowAudioRecording = viewModel.composerInputState { allowsAudioRecording = true }

            XCTAssertEqual(allowsAudioRecording, testCase.allowed, "mic with \(testCase.name)")
            XCTAssertEqual(
                viewModel.shouldShowRecordingGestureOverlay,
                testCase.allowed,
                "gesture overlay with \(testCase.name)"
            )
        }
    }

    func test_isAttachmentPickerAvailable_withoutPollsAndCommands_followsTheUploadFileCapability() {
        for testCase in uploadCapabilityCases {
            let viewModel = makeCapabilityViewModel(ownCapabilities: testCase.ownCapabilities)

            XCTAssertEqual(viewModel.isAttachmentPickerAvailable, testCase.allowed, testCase.name)
        }
    }

    func test_isAttachmentPickerAvailable_whenUploadsAreNotAllowed_dependsOnPollsAndCommands() {
        let giphy = Command(name: "giphy", description: "", set: "", args: "")
        let cases: [(name: String, commands: [Command], pollsEnabled: Bool, available: Bool)] = [
            ("neither", [], false, false),
            ("polls", [], true, true),
            ("commands", [giphy], false, true),
            ("polls and commands", [giphy], true, true)
        ]

        for testCase in cases {
            let viewModel = makeCapabilityViewModel(
                ownCapabilities: [.sendMessage, .sendPoll],
                config: ChannelConfig(pollsEnabled: testCase.pollsEnabled, commands: testCase.commands)
            )

            XCTAssertEqual(viewModel.isAttachmentPickerAvailable, testCase.available, testCase.name)
        }
    }

    func test_isAttachmentPickerAvailable_whileEditingAScheduledMessage_requiresTheUploadFileCapability() {
        let cases: [(name: String, ownCapabilities: Set<ChannelCapability>, available: Bool)] = [
            ("not allowed", [.scheduleMessage, .sendMessage, .sendPoll], false),
            ("allowed", [.scheduleMessage, .sendMessage, .sendPoll, .uploadFile], true)
        ]

        for testCase in cases {
            let channelController = makeChannelController()
            channelController.channel_mock = .mock(
                cid: .unique,
                config: ChannelConfig(
                    pollsEnabled: true,
                    commands: [Command(name: "giphy", description: "", set: "", args: "")]
                ),
                ownCapabilities: testCase.ownCapabilities
            )
            let (viewModel, _) = makeScheduledEditViewModel(channelController: channelController)

            XCTAssertFalse(viewModel.instantCommands.isEmpty)
            XCTAssertEqual(viewModel.isAttachmentPickerAvailable, testCase.available, testCase.name)
        }
    }

    func test_openingAttachmentPicker_followsTheUploadFileCapability() {
        for testCase in uploadCapabilityCases {
            let viewModel = makeCapabilityViewModel(ownCapabilities: testCase.ownCapabilities)

            viewModel.pickerTypeState = .expanded(.media)

            XCTAssertEqual(viewModel.pickerState, testCase.allowed ? .photos : .commands, testCase.name)
        }
    }

    func test_openingAttachmentPicker_whenUploadsAreNotAllowed_replacesUploadPages() {
        let giphy = Command(name: "giphy", description: "", set: "", args: "")
        let cases: [(name: String, commands: [Command], pollsEnabled: Bool, expected: AttachmentPickerState)] = [
            ("polls", [], true, .polls),
            ("polls and commands", [giphy], true, .commands),
            ("commands", [giphy], false, .commands)
        ]
        let uploadPages: [AttachmentPickerState] = [.camera, .files, .photos]

        for testCase in cases {
            for page in uploadPages {
                let viewModel = makeCapabilityViewModel(
                    ownCapabilities: [.sendMessage, .sendPoll],
                    config: ChannelConfig(pollsEnabled: testCase.pollsEnabled, commands: testCase.commands)
                )
                viewModel.change(pickerState: page)

                viewModel.pickerTypeState = .expanded(.media)

                XCTAssertEqual(viewModel.pickerState, testCase.expected, "\(page) with \(testCase.name)")
            }
        }
    }

    func test_openingAttachmentPicker_whenChannelLoadsWithoutTheCapability_startsWithCommands() {
        let channelController = makeChannelController()
        let viewModel = makeCapabilityViewModel(ownCapabilities: nil, channelController: channelController)
        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.sendMessage])

        viewModel.pickerTypeState = .expanded(.media)

        XCTAssertEqual(viewModel.pickerState, .commands)
    }

    func test_openingAttachmentPicker_whenEditingStartsAfterSelectingPolls_startsWithPhotos() {
        let viewModel = makeCapabilityViewModel(
            ownCapabilities: [.sendMessage, .sendPoll, .uploadFile],
            config: ChannelConfig(pollsEnabled: true)
        )
        viewModel.change(pickerState: .polls)
        viewModel.pickerTypeState = .expanded(.media)
        XCTAssertEqual(viewModel.pickerState, .polls)

        viewModel.pickerTypeState = .expanded(.none)
        viewModel.editedMessage = .constant(.mock(text: "Edited"))
        viewModel.pickerTypeState = .expanded(.media)

        XCTAssertEqual(viewModel.pickerState, .photos)
    }

    func test_editingMessage_leavesOnlyUploadsInTheAttachmentPicker() {
        let cases: [(name: String, ownCapabilities: Set<ChannelCapability>, available: Bool)] = [
            ("not allowed", [.sendMessage, .sendPoll], false),
            ("allowed", [.sendMessage, .sendPoll, .uploadFile], true)
        ]

        for testCase in cases {
            let viewModel = makeCapabilityViewModel(
                ownCapabilities: testCase.ownCapabilities,
                config: ChannelConfig(
                    pollsEnabled: true,
                    commands: [Command(name: "giphy", description: "", set: "", args: "")]
                )
            )
            XCTAssertTrue(viewModel.canSendPoll, testCase.name)
            XCTAssertTrue(viewModel.isAttachmentPickerAvailable, testCase.name)

            viewModel.editedMessage = .constant(.mock(text: "Edited"))

            XCTAssertFalse(viewModel.canSendPoll, testCase.name)
            XCTAssertEqual(viewModel.isAttachmentPickerAvailable, testCase.available, testCase.name)
        }
    }

    func test_openingAttachmentPicker_whenUploadsAreNotAllowed_keepsTheSelectedPage() {
        let viewModel = makeCapabilityViewModel(ownCapabilities: [.sendMessage])
        viewModel.change(pickerState: .custom)

        viewModel.pickerTypeState = .expanded(.media)

        XCTAssertEqual(viewModel.pickerState, .custom)
    }

    func test_uploadFileCapability_whenItChanges_takesEffect() {
        let channelController = makeChannelController()
        let viewModel = makeCapabilityViewModel(
            ownCapabilities: [.sendMessage],
            channelController: channelController
        )

        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.sendMessage, .uploadFile])
        viewModel.imageTapped(defaultAsset)

        XCTAssertEqual(viewModel.composerAssets.count, 1)

        channelController.channel_mock = .mock(cid: .unique, ownCapabilities: [.sendMessage])
        viewModel.imageTapped(defaultAsset)

        XCTAssertEqual(viewModel.composerAssets.count, 1)
    }

    func test_sendMessage_withTextOnly_whenUploadsAreNotAllowed_sendsTheMessage() {
        let channelController = makeChannelController()
        let viewModel = makeCapabilityViewModel(ownCapabilities: [.sendMessage], channelController: channelController)
        viewModel.text = "Hello"

        viewModel.sendMessage()

        XCTAssertEqual(channelController.createNewMessageCallCount, 1)
        XCTAssertFalse(viewModel.errorShown)
    }

    func test_scheduleMessage_withTextOnly_whenUploadsAreNotAllowed_schedulesTheMessage() {
        let channelController = makeChannelController()
        let viewModel = makeCapabilityViewModel(
            ownCapabilities: [.scheduleMessage, .sendMessage],
            channelController: channelController
        )
        viewModel.text = "Later"

        XCTAssertTrue(viewModel.canScheduleMessage)
        viewModel.scheduleMessage(at: Date().addingTimeInterval(3600))

        XCTAssertEqual(channelController.scheduleMessageCallCount, 1)
        XCTAssertEqual(channelController.scheduleMessage_text, "Later")
    }

    func test_fillDraftMessage_whenUploadsAreNotAllowed_keepsRemovableAttachments() throws {
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(
            cid: .unique,
            ownCapabilities: [.sendMessage],
            draftMessage: .mock(text: "Draft", attachments: existingAttachments)
        )
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: nil)
        viewModel.attachmentsConverter = SynchronousAttachmentsConverter()

        viewModel.fillDraftMessage()

        try assertExistingAttachmentsAreKeptAndRemovable(in: viewModel)
    }

    func test_fillEditedMessage_whenUploadsAreNotAllowed_keepsRemovableAttachments() throws {
        let viewModel = makeCapabilityViewModel(ownCapabilities: [.sendMessage])
        viewModel.attachmentsConverter = SynchronousAttachmentsConverter()

        viewModel.fillEditedMessage(.mock(text: "Edited", attachments: existingAttachments))

        try assertExistingAttachmentsAreKeptAndRemovable(in: viewModel)
    }

    func test_fillEditedScheduledMessage_whenUploadsAreNotAllowed_keepsRemovableAttachments() throws {
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(
            cid: .unique,
            ownCapabilities: [.scheduleMessage, .sendMessage]
        )
        let (viewModel, _) = makeScheduledEditViewModel(
            scheduledMessage: .mock(message: .mock(text: "Later", attachments: existingAttachments)),
            channelController: channelController
        )

        viewModel.fillEditedScheduledMessage()

        try assertExistingAttachmentsAreKeptAndRemovable(in: viewModel)
    }

    func test_scheduledMessageEdit_whenUploadsAreNotAllowed_blocksAddingAttachments() {
        let channelController = makeChannelController()
        channelController.channel_mock = .mock(
            cid: .unique,
            ownCapabilities: [.scheduleMessage, .sendMessage]
        )
        let (viewModel, _) = makeScheduledEditViewModel(channelController: channelController)
        viewModel.fillEditedScheduledMessage()

        viewModel.imageTapped(defaultAsset)
        viewModel.imagePasted(testImage)

        XCTAssertTrue(viewModel.composerAssets.isEmpty)
    }

    func test_tappingSelectedAttachments_whenUploadsAreNotAllowed_removesThem() {
        let viewModel = makeCapabilityViewModel(ownCapabilities: [.sendMessage])
        let asset = defaultAsset
        let customAttachment = CustomAttachment(id: .unique, content: .mockFile)
        viewModel.composerAssets = [.addedAsset(asset)]
        viewModel.addedCustomAttachments = [customAttachment]

        viewModel.imageTapped(asset)
        viewModel.customAttachmentTapped(customAttachment)

        XCTAssertTrue(viewModel.composerAssets.isEmpty)
        XCTAssertTrue(viewModel.addedCustomAttachments.isEmpty)
    }

    // MARK: - private

    private let uploadCapabilityCases: [(name: String, ownCapabilities: Set<ChannelCapability>?, allowed: Bool)] = [
        ("neither capability", [.sendMessage], false),
        ("upload-file only", [.sendMessage, .uploadFile], true),
        ("create-attachment only", [.createAttachment, .sendMessage], false),
        ("both capabilities", [.createAttachment, .sendMessage, .uploadFile], true),
        ("channel not loaded", nil, true)
    ]

    private var existingAttachments: [AnyChatMessageAttachment] {
        ChatChannelTestHelpers.fileAttachments + ChatChannelTestHelpers.voiceRecordingAttachments
    }

    private func makeCapabilityViewModel(
        ownCapabilities: Set<ChannelCapability>?,
        config: ChannelConfig = .mock(commands: []),
        channelController: ChatChannelController_Mock? = nil
    ) -> MessageComposerViewModel {
        let channelController = channelController ?? makeChannelController()
        channelController.channel_mock = ownCapabilities.map { .mock(cid: .unique, config: config, ownCapabilities: $0) }
        XCTAssertEqual(channelController.channel == nil, ownCapabilities == nil)
        return MessageComposerViewModel(channelController: channelController, messageController: nil)
    }

    private func assertExistingAttachmentsAreKeptAndRemovable(
        in viewModel: MessageComposerViewModel,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        XCTAssertEqual(viewModel.composerAssets.count, 1, file: file, line: line)
        XCTAssertEqual(viewModel.addedVoiceRecordings.count, 1, file: file, line: line)

        let asset = try XCTUnwrap(viewModel.composerAssets.first, file: file, line: line)
        let voiceRecording = try XCTUnwrap(viewModel.addedVoiceRecordings.first, file: file, line: line)
        viewModel.removeAttachment(with: asset.id)
        viewModel.removeAttachment(with: voiceRecording.url.absoluteString)

        XCTAssertTrue(viewModel.composerAssets.isEmpty, file: file, line: line)
        XCTAssertTrue(viewModel.addedVoiceRecordings.isEmpty, file: file, line: line)
    }

    private final class ScheduledMessageBox {
        var value: ScheduledMessage?
        init(_ value: ScheduledMessage?) { self.value = value }
    }

    private func makeScheduledEditViewModel(
        scheduledMessage: ScheduledMessage = .mock(message: .mock(text: "Hello")),
        channelController: ChatChannelController_Mock? = nil,
        messageController: ChatMessageController? = nil
    ) -> (MessageComposerViewModel, ScheduledMessageBox) {
        let channelController = channelController ?? makeChannelController()
        let box = ScheduledMessageBox(scheduledMessage)
        let viewModel = MessageComposerViewModel(channelController: channelController, messageController: messageController)
        viewModel.attachmentsConverter = SynchronousAttachmentsConverter()
        viewModel.editedScheduledMessage = Binding(get: { box.value }, set: { box.value = $0 })
        return (viewModel, box)
    }

    private func makeScheduledMessageSpyChannelController() -> ScheduledMessageSpyChannelController {
        ScheduledMessageSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient
        )
    }

    private func makeBannerChannel(
        cid: ChannelId = .unique,
        limit: Int? = nil,
        ownCapabilities: Set<ChannelCapability> = [.sendMessage, .scheduleMessage],
        scheduledMessages: [ScheduledMessage]
    ) -> ChatChannel {
        .mock(
            cid: cid,
            config: .mock(scheduledMessagesMaxPerChannel: limit),
            ownCapabilities: ownCapabilities,
            scheduledMessages: scheduledMessages
        )
    }

    private func makeBannerViewModel(
        channelController: ChatChannelController_Mock? = nil,
        limit: Int? = nil,
        ownCapabilities: Set<ChannelCapability> = [.sendMessage, .scheduleMessage],
        messageController: ChatMessageController? = nil,
        scheduledMessages: [ScheduledMessage]
    ) -> MessageComposerViewModel {
        let channelController = channelController ?? makeChannelController()
        channelController.channel_mock = makeBannerChannel(
            cid: channelController.cid ?? .unique,
            limit: limit,
            ownCapabilities: ownCapabilities,
            scheduledMessages: scheduledMessages
        )
        return MessageComposerViewModel(channelController: channelController, messageController: messageController)
    }

    private func makeSentEvent(
        cid: ChannelId?,
        parentMessageId: MessageId? = nil,
        sentNow: Bool = true
    ) -> ScheduledMessageSentEvent {
        let id = String.unique
        return ScheduledMessageSentEvent(
            scheduledMessage: .mock(id: id, cid: cid ?? .unique, message: .mock(id: id, parentMessageId: parentMessageId)),
            messageId: id,
            sentNow: sentNow,
            createdAt: Date()
        )
    }

    private func makeScheduleReplyController() -> ChatMessageController_Mock {
        ChatMessageController_Mock(
            client: chatClient,
            cid: .unique,
            messageId: .unique,
            replyPaginationHandler: chatClient.makeMessagesPaginationStateHandler()
        )
    }

    private func makeComposerDraftsViewModel(
        channelController: ChatChannelController,
        messageController: ChatMessageController?
    ) -> MessageComposerViewModel {
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: messageController
        )
        viewModel.utils = .init(messageListConfig: .init(draftMessagesEnabled: true))
        return viewModel
    }

    private func makeComposerViewModel() -> MessageComposerViewModel {
        MessageComposerTestUtils.makeComposerViewModel(chatClient: chatClient)
    }

    private func makeUserGroup(name: String) -> UserGroup {
        UserGroup(createdAt: .init(), id: .unique, name: name, updatedAt: .init())
    }

    private func populateAllMentionTypes(in viewModel: MessageComposerViewModel) {
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.user(.mock(id: .unique, name: "Martin"))]
        )
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.role(Role.mock(name: "admin"))]
        )
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.group(makeUserGroup(name: "Dream Team"))]
        )
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.here]
        )
        viewModel.checkForMentionedUsers(
            commandId: "mentions",
            extraData: ["mentionSuggestion": MentionSuggestion.channel]
        )
    }

    private func makeGiphyCommand() -> ComposerCommand {
        let displayInfo = CommandDisplayInfo(
            displayName: "Giphy",
            icon: UIImage(systemName: "photo") ?? UIImage(),
            format: "/giphy [text]",
            isInstant: true
        )
        return ComposerCommand(
            id: "/giphy",
            typingSuggestion: TypingSuggestion.empty,
            displayInfo: displayInfo
        )
    }
    
    private func makeChannelController(
        messages: [ChatMessage] = []
    ) -> ChatChannelController_Mock {
        MessageComposerTestUtils.makeChannelController(
            chatClient: chatClient,
            messages: messages
        )
    }

    private func makeChannelForCooldown(
        cooldownDuration: Int,
        lastMessageFromCurrentUser: ChatMessage?,
        ownCapabilities: Set<ChannelCapability> = [.sendMessage, .uploadFile]
    ) -> ChatChannel {
        ChatChannel(
            cid: .unique,
            name: nil,
            imageURL: nil,
            isHidden: false,
            config: .mock(),
            ownCapabilities: ownCapabilities,
            lastActiveMembers: [],
            typingUsers: [],
            lastActiveWatchers: [],
            unreadCount: .noUnread,
            cooldownDuration: cooldownDuration,
            extraData: [:],
            latestMessages: lastMessageFromCurrentUser.map { [$0] } ?? [],
            lastMessageFromCurrentUser: lastMessageFromCurrentUser,
            pinnedMessages: [],
            pendingMessages: [],
            muteDetails: nil,
            draftMessage: nil,
            activeLiveLocations: [],
            pushPreference: nil
        )
    }
    
    private func generateURL() -> URL {
        NSURL.fileURL(
            withPath: NSTemporaryDirectory() + UUID().uuidString + ".png"
        )
    }
    
    private func writeMockData(for url: URL) {
        let data = UIImage(systemName: "checkmark")?.pngData()
        try? data?.write(to: url)
    }

    private func makeImageData() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
        }.pngData()!
    }

    /// Writes a real (decodable) one-frame video to a temporary `.mp4` so that a thumbnail
    /// can be generated, exercising the picked-video path end to end.
    private func makeVideoFileURL(width: Int = 16, height: Int = 16) throws -> URL {
        let url = URL.newTemporaryFileURL().appendingPathExtension("mp4")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(
            mediaType: .video,
            outputSettings: [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: width,
                AVVideoHeightKey: height
            ]
        )
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: nil
        )
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        var pixelBuffer: CVPixelBuffer?
        CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32ARGB, nil, &pixelBuffer)
        adaptor.append(try XCTUnwrap(pixelBuffer), withPresentationTime: .zero)
        input.markAsFinished()

        let expectation = XCTestExpectation(description: "Finish writing video")
        writer.finishWriting { expectation.fulfill() }
        wait(for: [expectation], timeout: 5.0)
        return url
    }

    // MARK: - Deferred Channel Creation

    func test_sendMessage_whenDeferredChannelCreationFailsImmediately_restoresTextAndCancelsDelayedClear() {
        let deferredController = DeferredSendSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        let viewModel = MessageComposerViewModel(
            channelController: deferredController,
            messageController: nil
        )
        viewModel.text = "Keep my draft"

        viewModel.sendMessage()

        XCTAssertEqual(deferredController.createNewMessageCallCount, 1)
        deferredController.capturedCompletions.first?(.failure(ClientError.ConnectionError()))

        XCTAssertEqual(viewModel.text, "Keep my draft")
        XCTAssertFalse(viewModel.isSendingMessage)
        XCTAssertTrue(viewModel.errorShown)

        let afterDelay = expectation(description: "wait past clearTextDelay")
        DispatchQueue.main.asyncAfter(deadline: .now() + MessageComposerViewModel.clearTextDelay + 0.05) {
            afterDelay.fulfill()
        }
        wait(for: [afterDelay], timeout: 1.0)
        XCTAssertEqual(viewModel.text, "Keep my draft")
    }

    func test_sendMessage_whenDeferredChannelCreationFailsAfterClear_restoresTextWhenEmpty() {
        let deferredController = DeferredSendSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        let viewModel = MessageComposerViewModel(
            channelController: deferredController,
            messageController: nil
        )
        viewModel.text = "Restore me"

        viewModel.sendMessage()

        let clearedExpectation = expectation(description: "text cleared after delay")
        DispatchQueue.main.asyncAfter(deadline: .now() + MessageComposerViewModel.clearTextDelay + 0.05) {
            clearedExpectation.fulfill()
        }
        wait(for: [clearedExpectation], timeout: 1.0)
        XCTAssertTrue(viewModel.text.isEmpty)

        deferredController.capturedCompletions.first?(.failure(ClientError.ConnectionError()))

        XCTAssertEqual(viewModel.text, "Restore me")
        XCTAssertTrue(viewModel.errorShown)
    }

    func test_sendMessage_whenDeferredChannelCreationFailsAfterClear_doesNotOverwriteNewText() {
        let deferredController = DeferredSendSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        let viewModel = MessageComposerViewModel(
            channelController: deferredController,
            messageController: nil
        )
        viewModel.text = "First message"

        viewModel.sendMessage()

        let clearedExpectation = expectation(description: "text cleared after delay")
        DispatchQueue.main.asyncAfter(deadline: .now() + MessageComposerViewModel.clearTextDelay + 0.05) {
            clearedExpectation.fulfill()
        }
        wait(for: [clearedExpectation], timeout: 1.0)

        viewModel.text = "Typing second"
        deferredController.capturedCompletions.first?(.failure(ClientError.ConnectionError()))

        XCTAssertEqual(viewModel.text, "Typing second")
        XCTAssertTrue(viewModel.errorShown)
    }

    func test_sendMessage_whenDeferredChannelCreationInFlight_allowsQueueingNextMessage() {
        let deferredController = DeferredSendSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        let viewModel = MessageComposerViewModel(
            channelController: deferredController,
            messageController: nil
        )
        viewModel.text = "First message"

        let firstCompletion = expectation(description: "first send completion")
        viewModel.sendMessage {
            firstCompletion.fulfill()
        }
        XCTAssertEqual(deferredController.createNewMessageCallCount, 1)

        let clearedExpectation = expectation(description: "text cleared after delay")
        DispatchQueue.main.asyncAfter(deadline: .now() + MessageComposerViewModel.clearTextDelay + 0.05) {
            clearedExpectation.fulfill()
        }
        wait(for: [clearedExpectation], timeout: 1.0)
        XCTAssertTrue(viewModel.text.isEmpty)
        XCTAssertFalse(viewModel.isSendingMessage)

        viewModel.text = "Second message"
        let secondCompletion = expectation(description: "second send completion")
        viewModel.sendMessage {
            secondCompletion.fulfill()
        }
        XCTAssertEqual(deferredController.createNewMessageCallCount, 2)
        XCTAssertEqual(deferredController.capturedTexts, ["First message", "Second message"])

        deferredController.capturedCompletions[0](.success("msg-1"))
        deferredController.capturedCompletions[1](.success("msg-2"))
        wait(for: [firstCompletion, secondCompletion], timeout: 1.0)
        XCTAssertFalse(viewModel.errorShown)
    }

    func test_uncreatedDeferredChannel_composerCapabilityDefaults() {
        let deferredController = DeferredSendSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        let viewModel = MessageComposerViewModel(
            channelController: deferredController,
            messageController: nil
        )

        XCTAssertTrue(viewModel.canSendMessage)
        XCTAssertTrue(viewModel.canUploadFile)
        XCTAssertFalse(viewModel.canSendPoll)
        XCTAssertFalse(viewModel.canScheduleMessage)
    }

    func test_updateDraftMessage_whilePendingPostSendClear_doesNotSaveDraft() {
        let utils = Utils(messageListConfig: MessageListConfig(draftMessagesEnabled: true))
        streamChat = StreamChat(chatClient: chatClient, utils: utils)
        let deferredController = DeferredSendSpyChannelController(
            channelQuery: ChannelQuery(cid: .unique),
            channelListQuery: nil,
            client: chatClient,
            isChannelAlreadyCreated: false,
            createsChannelOnFirstMessage: true
        )
        let viewModel = MessageComposerViewModel(
            channelController: deferredController,
            messageController: nil
        )
        viewModel.text = "Ready for launch!"

        viewModel.sendMessage()
        viewModel.updateDraftMessage(quotedMessage: nil)

        XCTAssertEqual(deferredController.updateDraftMessageCallCount, 0)
    }
}

private final class DeferredSendSpyChannelController: ChatChannelController_Mock, @unchecked Sendable {
    var capturedCompletions: [@MainActor (Result<MessageId, Error>) -> Void] = []
    var capturedTexts: [String] = []
    var updateDraftMessageCallCount = 0

    override func updateDraftMessage(
        text: String,
        isSilent: Bool = false,
        attachments: [AnyAttachmentPayload] = [],
        mentionedUserIds: [UserId] = [],
        quotedMessageId: MessageId? = nil,
        command: Command? = nil,
        extraData: [String: RawJSON] = [:],
        completion: (@MainActor (Result<DraftMessage, Error>) -> Void)? = nil
    ) {
        updateDraftMessageCallCount += 1
        super.updateDraftMessage(
            text: text,
            isSilent: isSilent,
            attachments: attachments,
            mentionedUserIds: mentionedUserIds,
            quotedMessageId: quotedMessageId,
            command: command,
            extraData: extraData,
            completion: completion
        )
    }

    override func createNewMessage(
        messageId: MessageId? = nil,
        text: String,
        pinning: MessagePinning? = nil,
        isSilent: Bool = false,
        attachments: [AnyAttachmentPayload] = [],
        mentionedUserIds: [UserId] = [],
        mentionedHere: Bool = false,
        mentionedChannel: Bool = false,
        mentionedGroupIds: [String] = [],
        mentionedRoles: [String] = [],
        quotedMessageId: MessageId? = nil,
        skipPush: Bool = false,
        skipEnrichUrl: Bool = false,
        restrictedVisibility: [UserId] = [],
        location: NewLocationInfo? = nil,
        extraData: [String: RawJSON] = [:],
        completion: (@MainActor (Result<MessageId, Error>) -> Void)? = nil
    ) {
        capturedTexts.append(text)
        if let completion {
            capturedCompletions.append(completion)
        }
        super.createNewMessage(
            messageId: messageId,
            text: text,
            pinning: pinning,
            isSilent: isSilent,
            attachments: attachments,
            mentionedUserIds: mentionedUserIds,
            mentionedHere: mentionedHere,
            mentionedChannel: mentionedChannel,
            mentionedGroupIds: mentionedGroupIds,
            mentionedRoles: mentionedRoles,
            quotedMessageId: quotedMessageId,
            skipPush: skipPush,
            skipEnrichUrl: skipEnrichUrl,
            restrictedVisibility: restrictedVisibility,
            location: location,
            extraData: extraData,
            completion: completion
        )
    }
}

enum MessageComposerTestUtils {
    @MainActor static func makeComposerViewModel(chatClient: ChatClient) -> MessageComposerViewModel {
        let channelController = makeChannelController(chatClient: chatClient)
        let viewModel = MessageComposerViewModel(
            channelController: channelController,
            messageController: nil
        )
        return viewModel
    }
    
    static func makeChannelController(
        chatClient: ChatClient,
        messages: [ChatMessage] = []
    ) -> ChatChannelController_Mock {
        ChatChannelTestHelpers.makeChannelController(
            chatClient: chatClient,
            messages: messages
        )
    }
}

private final class MentionsProviderCommandsConfig: CommandsConfig {
    let mentionsSymbol = "@"
    let instantCommandsSymbol = "/"
    private let provider: MentionSuggestionsProvider

    init(provider: MentionSuggestionsProvider) {
        self.provider = provider
    }

    func makeCommandsHandler(with channelController: ChatChannelController) -> CommandsHandler {
        let mentionsCommandHandler = MentionsCommandHandler(
            channelController: channelController,
            commandSymbol: mentionsSymbol,
            provider: provider
        )
        return DefaultCommandsConfig.makeCommandsHandler(
            mentionsCommandHandler: mentionsCommandHandler,
            channelController: channelController
        )
    }
}

private final class DelayedMentionSuggestionsProvider: MentionSuggestionsProvider, @unchecked Sendable {
    private let suggestions: [MentionSuggestion]
    private let delayNanoseconds: UInt64
    private let onStarted: @Sendable () -> Void
    private let onFinished: @Sendable () -> Void

    init(
        suggestions: [MentionSuggestion],
        delayNanoseconds: UInt64,
        onStarted: @escaping @Sendable () -> Void,
        onFinished: @escaping @Sendable () -> Void
    ) {
        self.suggestions = suggestions
        self.delayNanoseconds = delayNanoseconds
        self.onStarted = onStarted
        self.onFinished = onFinished
    }

    func mentionSuggestions(for request: MentionSuggestionsRequest) async throws -> [MentionSuggestion] {
        onStarted()
        defer { onFinished() }
        try await Task.sleep(nanoseconds: delayNanoseconds)
        try Task.checkCancellation()
        return suggestions
    }
}

private final class CustomScheduledMessageComposerActionsViewModel: MessageComposerViewModel {
    override func scheduledMessageComposerActions() -> [ScheduledMessageComposerAction] {
        [ScheduledMessageComposerAction(title: "In an hour", icon: UIImage()) {}]
    }
}

private final class UploadsDisabledViewModel: MessageComposerViewModel {
    override var canUploadFile: Bool { false }
}

private final class CustomScheduledMessageErrorTextViewModel: MessageComposerViewModel {
    override func scheduledMessageErrorText(for error: Error) -> String {
        "Custom error"
    }
}

private final class DeferredScheduledUsageChannelController: ChatChannelController_Mock, @unchecked Sendable {
    var usageCompletion: (@MainActor (Result<ScheduledMessagesUsage, Error>) -> Void)?

    override func scheduledMessagesUsage(completion: @escaping @MainActor (Result<ScheduledMessagesUsage, Error>) -> Void) {
        usageCompletion = completion
    }
}

private final class ScheduledMessageSpyChannelController: ChatChannelController_Mock, @unchecked Sendable {
    var scheduleMessage_silent: Bool?
    var scheduleMessage_mentionedUserIds: [UserId]?
    var scheduleMessage_quotedMessageId: MessageId?
    var scheduleMessage_extraData: [String: RawJSON]?
    var deleteScheduledMessage_id: String?
    var deleteScheduledMessage_completion: (@MainActor (Error?) -> Void)?

    override func scheduleMessage(
        messageId: MessageId? = nil,
        text: String,
        silent: Bool = false,
        attachments: [AnyAttachmentPayload] = [],
        mentionedUserIds: [UserId] = [],
        mentionedHere: Bool = false,
        mentionedChannel: Bool = false,
        mentionedGroupIds: [String] = [],
        mentionedRoles: [String] = [],
        quotedMessageId: MessageId? = nil,
        skipPush: Bool = false,
        scheduledAt: Date,
        extraData: [String: RawJSON] = [:],
        completion: (@MainActor (Result<ScheduledMessage, Error>) -> Void)? = nil
    ) {
        scheduleMessage_silent = silent
        scheduleMessage_mentionedUserIds = mentionedUserIds
        scheduleMessage_quotedMessageId = quotedMessageId
        scheduleMessage_extraData = extraData
        super.scheduleMessage(text: text, scheduledAt: scheduledAt, completion: completion)
    }

    override func deleteScheduledMessage(id: String, completion: (@MainActor (Error?) -> Void)? = nil) {
        deleteScheduledMessage_id = id
        deleteScheduledMessage_completion = completion
    }
}

private final class DeferredAttachmentsConverter: MessageAttachmentsConverter {
    var completion: (@MainActor (TotalAddedAssets) -> Void)?

    override func attachmentsToAssets(
        _ attachments: [AnyChatMessageAttachment],
        completion: @escaping @MainActor (TotalAddedAssets) -> Void
    ) {
        self.completion = completion
    }
}
