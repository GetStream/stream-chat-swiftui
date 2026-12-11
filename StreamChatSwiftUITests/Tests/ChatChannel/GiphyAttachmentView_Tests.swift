//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamChat
import StreamChatCommonUI
@testable import StreamChatSwiftUI
import StreamSwiftTestHelpers
import SwiftUI
import XCTest

@MainActor final class GiphyAttachmentView_Tests: StreamChatTestCase {
    // MARK: - Accessibility Label

    func test_giphyAccessibilityLabel_whenTitleIsPresent_includesTitle() {
        let view = makeView(giphyTitle: "happy cat")

        XCTAssertEqual(view.giphyAccessibilityLabel, "Giphy, happy cat")
    }

    func test_giphyAccessibilityLabel_whenTitleIsNil_isJustGiphy() {
        let view = makeView(giphyTitle: nil)

        XCTAssertEqual(view.giphyAccessibilityLabel, "Giphy")
    }

    func test_giphyAccessibilityLabel_whenTitleIsEmpty_isJustGiphy() {
        let view = makeView(giphyTitle: "")

        XCTAssertEqual(view.giphyAccessibilityLabel, "Giphy")
    }

    func test_giphyAccessibilityLabel_whenTitleIsWhitespaceOnly_isJustGiphy() {
        let view = makeView(giphyTitle: "   \n\t  ")

        XCTAssertEqual(view.giphyAccessibilityLabel, "Giphy")
    }

    func test_giphyAccessibilityLabel_whenTitleHasSurroundingWhitespace_isTrimmed() {
        let view = makeView(giphyTitle: "  happy cat  ")

        XCTAssertEqual(view.giphyAccessibilityLabel, "Giphy, happy cat")
    }

    // MARK: - Loading

    func test_lazyGiphyView_whenSourceChangesWhileLoading_removesThePreviousGIF() throws {
        StreamAsyncImageTestHooks.syncResolver = nil
        let mediaLoader = try XCTUnwrap(streamChat?.utils.mediaLoader as? MediaLoader_Mock)
        let firstURL = URL(string: "https://media.giphy.com/media/first/giphy.gif")!
        let secondURL = URL(string: "https://media.giphy.com/media/second/giphy.gif")!
        mediaLoader.loadImageResults[firstURL] = animatedResult
        let source = CurrentValueContainer(firstURL)
        let hostingController = showView(LazyGiphySourceChangeTestView(source: source))
        XCTAssertTrue(waitUntil { !self.animatedImageViews(in: hostingController.view).isEmpty })

        let secondLoadStarted = expectation(description: "Second load started")
        mediaLoader.loadImageTaskHandler = { url, _ in
            if url == secondURL { secondLoadStarted.fulfill() }
        }
        source.value = secondURL
        wait(for: [secondLoadStarted], timeout: defaultTimeout)
        hostingController.view.layoutIfNeeded()

        XCTAssertTrue(animatedImageViews(in: hostingController.view).isEmpty)
    }

    func test_lazyGiphyView_whenOnlyTheQueryChanges_keepsTheGIFAndDoesNotReload() throws {
        StreamAsyncImageTestHooks.syncResolver = nil
        let mediaLoader = try XCTUnwrap(streamChat?.utils.mediaLoader as? MediaLoader_Mock)
        let signedURL = URL(string: "https://us-east4.gcp.stream-io-cdn.com/1/attachments/a.gif?Signature=first")!
        let resignedURL = URL(string: "https://us-east4.gcp.stream-io-cdn.com/1/attachments/a.gif?Signature=second")!
        mediaLoader.loadImageResults[signedURL] = animatedResult
        mediaLoader.loadImageResults[resignedURL] = animatedResult
        let source = CurrentValueContainer(signedURL)
        let hostingController = showView(LazyGiphySourceChangeTestView(source: source))
        XCTAssertTrue(waitUntil { !self.animatedImageViews(in: hostingController.view).isEmpty })
        let loadCount = mediaLoader.loadImageCallCount

        source.value = resignedURL
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        hostingController.view.layoutIfNeeded()

        XCTAssertEqual(animatedImageViews(in: hostingController.view).count, 1)
        XCTAssertEqual(mediaLoader.loadImageCallCount, loadCount)
    }

    func test_lazyGiphyView_loadsWithoutResize() throws {
        StreamAsyncImageTestHooks.syncResolver = nil
        let mediaLoader = try XCTUnwrap(streamChat?.utils.mediaLoader as? MediaLoader_Mock)
        let url = URL(string: "https://us-east4.gcp.stream-io-cdn.com/1/attachments/a.gif?Signature=first")!

        showView(LazyGiphyView(source: url, width: 100))

        XCTAssertTrue(waitUntil { mediaLoader.loadImageCallCount > 0 })
        XCTAssertEqual(mediaLoader.loadImageOptions.count, 1)
        XCTAssertNil(mediaLoader.loadImageOptions.first?.resize)
    }

    // MARK: - Helpers

    private var animatedResult: Result<MediaLoaderImage, Error> {
        .success(MediaLoaderImage(image: MediaLoader_Mock.defaultLoadedImage, animatedImageData: Data("GIF89a".utf8)))
    }

    private func animatedImageViews(in view: UIView) -> [StreamAnimatedImageView] {
        let own = (view as? StreamAnimatedImageView).map { [$0] } ?? []
        return own + view.subviews.flatMap { animatedImageViews(in: $0) }
    }

    private func waitUntil(timeout: TimeInterval = defaultTimeout, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
        return condition()
    }

    private func makeView(
        giphyTitle: String?
    ) -> GiphyAttachmentView<DefaultViewFactory> {
        let attachment = ChatMessageGiphyAttachment(
            id: .unique,
            type: .giphy,
            payload: GiphyAttachmentPayload(
                title: giphyTitle,
                previewURL: ChatChannelTestHelpers.testURL,
                actions: []
            ),
            downloadingState: nil,
            uploadingState: nil
        )
        .asAnyAttachment

        let message = ChatMessage.mock(
            id: .unique,
            cid: .unique,
            text: "",
            author: .mock(id: .unique),
            attachments: [attachment]
        )

        return GiphyAttachmentView(
            factory: DefaultViewFactory.shared,
            message: message,
            width: 300,
            isFirst: true,
            scrolledId: .constant(nil)
        )
    }
}

private class CurrentValueContainer<T>: ObservableObject {
    @Published var value: T
    init(_ value: T) {
        self.value = value
    }
}

@MainActor
private struct LazyGiphySourceChangeTestView: View {
    @ObservedObject var source: CurrentValueContainer<URL>

    var body: some View {
        LazyGiphyView(source: source.value, width: 100)
    }
}
