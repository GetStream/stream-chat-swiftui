//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChatSwiftUI
import SwiftUI
import XCTest

@MainActor
final class NotificationView_Tests: StreamChatTestCase {
    func test_notificationView_snapshot() {
        let view = VStack(spacing: 16) {
            NotificationView(
                style: .info,
                title: "2 of 10 scheduled in this channel",
                description: "Sent in your time zone (GMT+2)"
            )
            NotificationView(style: .error, title: "Pick a time in the future")
        }
        .padding()
        .frame(width: 375)

        AssertSnapshot(view)
    }
}
