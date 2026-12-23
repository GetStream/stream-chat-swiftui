//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import Foundation
import XCTest

enum GroupedChannelsPage {
    static var unreadCount: XCUIElement { app.staticTexts["GroupUnreadCount"] }

    static var groupCells: XCUIElementQuery { app.buttons.matching(identifier: "GroupedChannelCell") }

    static func groupCell(withName name: String) -> XCUIElement {
        cell(withName: name, in: groupCells)
    }

    static func allChannelsCell(withName name: String) -> XCUIElement {
        cell(withName: name, in: app.buttons.matching(identifier: "AllChannelsCell"))
    }

    private static func cell(withName name: String, in cells: XCUIElementQuery) -> XCUIElement {
        cells.containing(NSPredicate(format: "identifier == 'ChatTitleView' AND label == %@", name)).firstMatch
    }
}
