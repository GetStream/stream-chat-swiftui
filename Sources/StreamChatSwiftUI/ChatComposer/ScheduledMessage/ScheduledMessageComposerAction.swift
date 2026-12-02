//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

import StreamChat
import UIKit

/// An action in the schedule message sheet.
public final class ScheduledMessageComposerAction: Identifiable, Sendable {
    public var id: String {
        title
    }

    public let title: String
    public let icon: UIImage
    /// A Boolean value indicating whether the row has a chevron, for an action that opens another view.
    public let showsChevron: Bool
    public let action: @MainActor () -> Void

    public init(
        title: String,
        icon: UIImage,
        showsChevron: Bool = false,
        action: @escaping @MainActor () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.showsChevron = showsChevron
        self.action = action
    }
}

extension ScheduledMessageComposerAction {
    /// Returns the default actions of the schedule message sheet: tomorrow morning, tomorrow afternoon, Monday morning
    /// and picking a custom time.
    ///
    /// The Monday action is left out when Monday is tomorrow. The times don't check the app's maximum lead time, so
    /// with a limit shorter than a week, return your own actions from
    /// ``ScheduledMessagesConfig/supportedScheduledMessageComposerActions``.
    @MainActor public static func defaultActions(
        for options: SupportedScheduledMessageComposerActionsOptions
    ) -> [ScheduledMessageComposerAction] {
        let formatter = InjectedValues[\.utils].scheduledMessagesConfig.dateFormatter
        let icon = InjectedValues[\.images].scheduleMessageTime
        let tomorrowMorning = Date.tomorrowMorning
        let mondayMorning = Date.nextMondayMorning
        let dates = [tomorrowMorning, Date.tomorrowAfternoon, mondayMorning == tomorrowMorning ? nil : mondayMorning]
        let customTime = ScheduledMessageComposerAction(
            title: L10n.Composer.ScheduleMessage.customTime,
            icon: icon,
            showsChevron: true,
            action: options.onCustomTime
        )
        return dates.compactMap { $0 }.map { date in
            ScheduledMessageComposerAction(title: formatter.format(date), icon: icon) {
                options.onSchedule(date)
            }
        } + [customTime]
    }
}
