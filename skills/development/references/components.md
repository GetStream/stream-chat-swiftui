# Components and customization points

Use this when adding a screen or component, or when adding a way to customize one. The rules for each type are in [patterns](patterns.md), and the rules for view code are in [swiftui](swiftui.md). Paths are relative to `Sources/StreamChatSwiftUI/`.

## 1. Look for what exists

- `convention` Check `CommonViews/`, `Utils/` and `StreamChatCommonUI` before writing a view or helper: `StreamButton`, `EmptyContentView`, `SnackBarView`, `SearchBar`, the avatars.
- `convention` When a Figma design uses a `Core / …` component, build the screen from the matching reusable view. If there is none, add one to `CommonViews/` and use it. Do not lay the component out inside the feature view.
- `convention` Put a shared domain check, such as direct-message detection, in an extension on the model. Do not repeat it in views.
- `convention` When a new design differs a lot from a shared view (other chrome, focus behavior or hit targets), add a separate view instead of mode flags on the old one. Do not change the public defaults of a shared view unless the change fixes a bug.

## 2. Choose the customization points

Every `associatedtype` on `ViewFactory` multiplies generic specializations, build time and binary size. Aim for about three slots per feature:

| Slot | Covers | Example |
| --- | --- | --- |
| Content | The screen's layout and states | `makeUnifiedSearchContentView(options:)` |
| Section or item | One repeating unit | `makeScheduledMessageListItem(options:)` |
| Destination | What opens when an item is selected. One Options type can cover several item kinds | `makeChannelDestination(options:)` |

- `convention` No slot for a title, a label, or one empty, loading or error view. Apps that need those replace the content or section slot and compose the public views.
- `convention` No separate row slots per item kind when one row slot with typed content covers them.
- Pick the mechanism by what the app changes:

  | The app changes | Mechanism |
  | --- | --- |
  | The content of a view | `ViewFactory` slot, or a `@ViewBuilder` slot on a public view |
  | Presentation and chrome around a view | `Styles` modifier |
  | Behavior, formatters, options | The feature's config on `Utils` |
  | The list of actions, error texts | `open func` on the screen's view model |

## 3. Choose the visibility

This applies to new API. Existing public views stay public, also when they do not fit the split.

- `convention` Public: screens that apps open themselves, content and section views with `@ViewBuilder` slots, and list rows. Examples: `ScheduledMessageListView`, `UnifiedSearchContentView`, `UnifiedSearchSectionView`, `ScheduledMessageListItem`.
- `convention` Internal: every other view that `DefaultViewFactory` returns or a screen uses, such as sheet contents, banners, skeletons and retry buttons. Apps get them through the factory method. Examples: `ScheduledMessageComposerActionsView`, `ScheduledMessagesBannerView`.
- `required` A type that a public Options type or view model exposes is public as well.
- A content or section view is composable: an app changes one part and keeps the rest.

  ```swift
  public struct UnifiedSearchSectionView<Row: View>: View {
      public init(
          options: UnifiedSearchSectionOptions,
          showsHeader: Bool? = nil,
          @ViewBuilder row: @escaping (UnifiedSearchRowContent) -> Row
      ) { … }
  }
  ```

- `convention` A view with `@ViewBuilder` slots also has an init without them, in an extension where the slot is `EmptyView`, when the slots add content instead of replacing it.
- `convention` When the default factory method applies a public container modifier, such as one that shows an opening snack bar, say so in the doc comment of the `ViewFactory` method. An app that replaces the view has to apply it again.

## 4. Name it

- `convention` All types of a feature share one prefix, such as `ScheduledMessage…`. Two names never differ by a single letter. Tell siblings apart by the screen that shows them: `ScheduledMessageComposerAction` and `ScheduledMessageListAction`.
- `convention` Public names and doc comments do not name the presentation. Write "view" and "dismisses the view", not "sheet". Flags read `…Shown`, methods that open a view read `show…()`.

## 5. Cover both composer styles

- `convention` UI on or above the composer has one implementation for the docked (`RegularStyles`) and the floating (`LiquidGlassStyles`) placement. Follow the overlay for the suggestions container in `ChatComposer/MessageComposerView.swift`. Check the Figma frames for both styles first.
