//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChatSwiftUI
import SwiftUI
import XCTest

@MainActor
final class SnackBarView_Tests: StreamChatTestCase {
    @Injected(\.images) private var images

    func test_snackBarView_default() {
        let view = SnackBarView(text: "Muted Elena Barros")
            .frame(width: 375)

        AssertSnapshot(view, variants: [.defaultLight, .defaultDark])
    }

    func test_snackBarView_longText() {
        let view = SnackBarView(text: "Muted a user with a very long display name that should be truncated")
            .frame(width: 375)

        AssertSnapshot(view, variants: [.defaultLight])
    }

    func test_snackBarView_unmute() {
        let view = SnackBarView(text: "Unmuted Elena Barros")
            .frame(width: 375)

        AssertSnapshot(view, variants: [.defaultLight])
    }

    func test_snackBarView_extraExtraExtraLarge() {
        let view = SnackBarView(text: "Hold to record. Release to save.")
            .frame(width: 375)

        AssertSnapshot(view, variants: [.extraExtraExtraLargeLight])
    }

    func test_snackBarView_actionIconAndSpinner() {
        let view = VStack(spacing: 16) {
            SnackBarView(text: "Scheduled message sent", action: .init(title: "View") {})
            SnackBarView(text: "Commands can't be scheduled", icon: images.snackBarError)
            SnackBarView(text: "Still sending. Try again in a moment.", icon: images.snackBarError, showsSpinner: true)
        }
        .padding()
        .frame(width: 375)

        AssertSnapshot(view)
    }

    func test_duration_isFiveSecondsByDefault() {
        XCTAssertEqual(SnackBarView(text: "Muted Elena Barros").duration, 5)
    }

    func test_duration_isLongerWithAnAction() {
        XCTAssertEqual(SnackBarView(text: "Error loading more", action: .init(title: "Try again") {}).duration, 8)
    }

    func test_duration_isTheOneGiven() {
        XCTAssertEqual(SnackBarView(text: "Error loading more", duration: 2, action: .init(title: "Try again") {}).duration, 2)
    }
}
