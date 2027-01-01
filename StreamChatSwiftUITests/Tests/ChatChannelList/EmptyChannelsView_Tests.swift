//
// Copyright © 2027 Stream.io Inc. All rights reserved.
//

import SnapshotTesting
@testable import StreamChat
@testable import StreamChatSwiftUI
import XCTest

class EmptyChannelsView_Tests: StreamChatTestCase {
    func test_emptyChannelsView_snapshot() {
        // Given
        let view = EmptyChannelsView()
            .frame(width: 375, height: 600)

        // Then
        AssertSnapshot(view, size: CGSize(width: 375, height: 600))
    }

    func test_emptyChannelsView_accessibilityExtraExtraExtraLarge_snapshot() {
        // Given
        let view = EmptyChannelsView()
            .environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)
            .frame(width: 375, height: 600)

        // Then
        AssertSnapshot(view, size: CGSize(width: 375, height: 600))
    }
}
