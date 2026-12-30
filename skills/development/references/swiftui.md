# SwiftUI view code

Applies to every view and modifier in `Sources/StreamChatSwiftUI/`. Paths are relative to that folder.

## View identity and state

- `required` Do not use `.if(_:transform:)`, or a modifier with an `if`/`else` in its body, to apply a modifier conditionally. The two branches are different views to SwiftUI, so a toggle resets state, runs transitions and rebuilds the view. Apply the modifier always and put the condition in its value, with an empty value (`""`, `[]`, `0`, `.clear`) for "nothing":

  ```swift
  // Avoid
  Button(action: onRemove) { icon }
      .if(isSelected) { $0.accessibilityAddTraits(.isSelected) }
      .if(isHighlighted) { $0.background(Color(colors.backgroundCoreHighlight)) }

  // Prefer
  Button(action: onRemove) { icon }
      .accessibilityAddTraits(isSelected ? .isSelected : [])
      .background(isHighlighted ? Color(colors.backgroundCoreHighlight) : .clear)
  ```

  Do not copy: the existing `.if` calls in `ChatChannelView.swift` and `ChatChannelListView.swift`.
- `convention` When a condition decides a whole group of modifiers, move it into a `ViewModifier` that is always applied and handles the "off" case through its values. Use `if`/`else` in a body only when the branches are different views.
- `pitfall` The same view type shown for another item, as in the detail column of a split view, keeps its `@StateObject`. Attach `.id(…)` with the item's identity.
- `pitfall` `.onReceive(Just(value))` runs on every update of the view, and writing state from it can loop forever. Use `onChange(of:)` to sync state. The one exception is `UnifiedSearchView.swift`, where `onChange(of:)` lost keystrokes. It forwards the text to the view model only when the capped value differs.

## iOS 14 fallbacks

- `required` An API newer than iOS 14 (`@FocusState`, `.task`, `.searchable`, `NavigationStack`) has an `#available` check and a fallback that works. Trace both branches, so that nothing silently stops working on an older system.
- `convention` Reusable wrappers for newer modifiers are extensions on `Compatibility`, called as `view.compatibility.task(id:)`. See `Utils/Common/Compatibility*.swift`. An `#available` check may use `if`/`else`, because its result never changes while the app runs.

## Styling

- `required` Colors, fonts, images and spacing come from `@Injected(\.colors)`, `\.fonts`, `\.images` and `\.tokens`. Do not hard-code them. Check light and dark mode.
- `required` User-facing strings come from `L10n`.
- `convention` "Today", "Tomorrow" and "Yesterday" come from a `DateFormatter` with `doesRelativeDateFormatting`, not from new keys. See `ScheduledMessageDateFormatter.swift`.
- `convention` Layout constants are `private` on the view that uses them. No `…Metrics` enums.
- `convention` Action rows (icon, title, spacer in a `Button` label) set no `.buttonStyle`. Draw disabled and destructive colors in the label, as `ChannelInfoActionsView` does.
- `convention` Child views in a view builder follow each other without blank lines.

## Accessibility

These rules apply to new and changed UI. Some existing views do not follow them, so do not copy a neighbour that lacks a label.

- `required` An icon-only button has an `accessibilityLabel` from `L10n` that follows its current action. Do not copy the hard-coded "Pause" and "Play" labels in `PlayPauseButton`.
- `required` A custom control, such as a view with a tap gesture, has the matching trait and a value that follows its state.
- `convention` A decorative image is hidden with `accessibilityHidden(true)`, and a row that reads as one item uses `accessibilityElement(children: .combine)`.
- `convention` Announce a change the user did not cause directly. In the composer use `ComposerAccessibilityAnnouncer`.
- `convention` Return VoiceOver focus after a dismissed view with `restoresAccessibilityFocusOnDismiss(of:)`.
- `convention` Do not show state through color or an icon alone.
- `convention` Text can grow: no fixed height on a text or its container. For the largest sizes, change the layout with `sizeCategory.isAccessibilityCategory`, as `ActionItemView` does.
- `convention` A tappable element is at least 44 points in both directions, also when its icon is smaller.
- `pitfall` `accessibilityIdentifier` is for UI tests. VoiceOver does not read it.

## Right-to-left layout

- `required` Use leading and trailing for edges, alignments and padding.
- `convention` A directional image or custom drawing mirrors with `flipsForRightToLeftLayoutDirection(true)`, as `VoiceRecordingTranscriptView` does.
- `pitfall` A `Shape` with named corners, a drag gesture's translation and a fixed rotation do not mirror by themselves. Read `\.layoutDirection`, as `MessageItemView` and `LinkAttachmentView` do.
- Check the result with the `DemoAppSwiftUI-RTL` scheme.
