---
name: customizable-component
description: Design and build customizable SwiftUI components, public views, view models, and ViewFactory slots in StreamChatSwiftUI. Use when creating a new screen or component, adding ViewFactory methods, designing customization APIs, or refactoring existing views for extensibility.
---

# Creating Customizable Components in StreamChatSwiftUI

Follow this workflow whenever building a new SwiftUI feature or adding customization hooks to an existing one.

## Workflow Checklist

```
Progress:
- [ ] Step 1: Audit existing views, helpers, and iOS 14+ compatibility
- [ ] Step 2: Budget ViewFactory slots (<= ~3 coarse slots) + composable public views
- [ ] Step 3: Design Options classes, extensible state types, and config boundaries
- [ ] Step 4: Structure ViewModel state, overridable hooks, and error/retry paths
- [ ] Step 5: Verify SwiftUI pitfalls, accessibility, and Dynamic Type
- [ ] Step 6: Run pre-PR checks (lint, format, tests, public API & size audit)
```

---

## Step 1: Audit Before Designing

1. **Reuse existing SDK helpers and views** before creating new ones:
   - Check `Sources/StreamChatSwiftUI/CommonViews/` (`EmptyContentView`, `SnackBarView`, `SearchBar`, avatars, etc.), `Sources/StreamChatSwiftUI/Utils/`, and `StreamChatCommonUI`.
   - Extract shared domain checks (such as 1:1 direct-message detection) onto the model/helper layer instead of duplicating heuristics inside views.
2. **Modify shared view vs. create a new view**:
   - If a new design significantly diverges from a legacy shared component (different chrome, focus behavior, cancel action, hit targets), prefer a dedicated component over layering mode flags onto the legacy view.
   - Avoid breaking existing public defaults on shared views unless the change is a clear bug fix; document any behavioral change in `CHANGELOG.md`.
3. **Verify the deployment floor (`Package.swift`: `.iOS(.v14)`)**:
   - Any SwiftUI API introduced after iOS 14 (`@FocusState`, `.searchable(isPresented:)`, `NavigationStack`, `.scrollDismissesKeyboard`, etc.) must have a working fallback down to iOS 14. Test or trace both branches so core interactions do not silently no-op on older iOS versions.

---

## Step 2: Customization Budget (`ViewFactory` vs. Composable Public Views)

Every `associatedtype` added to `ViewFactory` multiplies generic specializations across the SDK, increasing compile time and binary size.

### Keep `ViewFactory` Coarse (Target <= ~3 Slots per Feature)

Split customization at **feature-level boundaries**, not sub-elements:

| Slot Boundary | Purpose | Example |
| --- | --- | --- |
| **Content / Screen** | Full screen layout, state switching, or injecting custom sections above/below default content | `make…ContentView(options:)` |
| **Section / Item** | One repeating unit (header, rows, placeholder rows, section error) — reused across main screen and "See all" | `make…Section(options:)` |
| **Destination** | Screen pushed/displayed when selecting an item (can cover multiple item kinds via optional fields on one Options class) | `make…Destination(options:)` |

**Do NOT add `ViewFactory` methods for:**
- Titles, labels, or single text styles (pass configuration or style parameters into the composable view instead).
- Individual empty, loading, or error sub-views in isolation (expose the default sub-views as `public` so apps overriding the content/section slot can compose them).
- Separate row factories per item kind when one section/row slot with typed row content covers all of them.

### Make Default Views Public and Composable

Instead of exploding `ViewFactory`, make the default views `public` and give them `@ViewBuilder` slots or styling parameters so customers can customize one piece without rebuilding the feature:

```swift
// Default content view allows injecting custom sections while keeping built-in states & layout
public struct MyFeatureContentView<Factory: ViewFactory, Top: View, Bottom: View>: View {
    public init(
        options: MyFeatureContentViewOptions,
        @ViewBuilder topContent: @escaping () -> Top,
        @ViewBuilder bottomContent: @escaping () -> Bottom
    ) { ... }
}

// Convenience init when no custom slots are needed
public extension MyFeatureContentView where Top == EmptyView, Bottom == EmptyView {
    init(options: MyFeatureContentViewOptions) { ... }
}
```

```swift
// Default section view allows replacing just the row while keeping header, loading placeholders, and section error
public struct MyFeatureSectionView<Row: View>: View {
    public init(
        options: MyFeatureSectionOptions,
        @ViewBuilder row: @escaping (MyFeatureRowContent) -> Row
    ) { ... }
}
```

### Overlays & Chrome as Public `ViewModifier`s

- Put transient overlays (such as opening/loading snack bars) in a `public struct …ContainerViewModifier: ViewModifier` applied by `DefaultViewFactory`.
- **Document this explicitly** in the `///` doc comment of every `ViewFactory` method whose default implementation applies the modifier, so custom overrides know to re-apply it or provide their own.

---

## Step 3: Public API & Options Shape

### Options Classes

Place all options types for a feature in `Sources/StreamChatSwiftUI/ViewFactory/Options/<Feature>ViewFactoryOptions.swift`:

- Declare as `public final class <Slot>Options` with `public let` properties and a `public init`.
- Conform to `Sendable` whenever every stored property is `Sendable` (annotate UI callbacks with `@MainActor`).
- Keep internal plumbing (`Binding`, internal navigation coordinators, internal layout flags) `internal` and out of the `public init`.
- When a single destination slot serves multiple result kinds, carry optional typed destination payloads on one options class rather than adding separate factory methods.

### Extensible State / Kind Types

Model any public set of states or kinds that could grow in future releases as a `struct` with `rawValue` and `static let` constants, **not** a `public enum`:

```swift
public struct MyFeatureOpeningState: Hashable, Sendable, CustomStringConvertible {
    public let rawValue: String

    init(rawValue: String) {
        self.rawValue = rawValue
    }

    public var description: String { rawValue }
}

public extension MyFeatureOpeningState {
    static let loading = Self(rawValue: "loading")
    static let failed = Self(rawValue: "failed")
}
```

### Config vs. Private Constants

- Only put real customer-facing behavioral settings in `*Config`.
- Keep layout/UI tuning constants (max widths, preview lengths, row counts) `private` on the view that owns them — do not create `…Metrics` enum buckets.

---

## Step 4: ViewModel & State Architecture

- **Single presentation state**: Derive screen-level presentation (idle, loading, empty, results, error) from one state enum rather than independent boolean flags that can conflict.
- **Keep internals encapsulated**: Keep `chatClient` and low-level plumbing `private` unless there is a clear public use case.
- **Route every code path through overridable hooks**: If the view model exposes an `open` or `public` factory/hook method (for example creating a channel controller), ensure cached/fast paths call it too — not just the cold network path.
- **Handle failure and retry on every async transition**:
  - Never leave a pushed destination or loader stuck on an infinite spinner when a network call fails; surface an error state with a retry action.
  - When a retry replaces a transient error state (such as a snack bar), ensure the retry creates a distinct state or attempt identity so the previous view's `onDismiss` callback cannot wipe out the newly displayed state.

---

## Step 5: SwiftUI & Quality Traps

- **No `.onReceive(Just(value))` for syncing state**: `Just` fires on every `body` evaluation and can trigger infinite update loops (99% CPU). Use `.onChange(of: value)` and compare normalized/capped values before writing back.
- **No `.if(_:transform:)`**: Apply modifiers unconditionally with neutral values (`""`, `[]`, `0`, `.clear`) to preserve SwiftUI view identity.
- **Reset `@StateObject` when destinations change**: When the same view type can be rendered for different items/controllers in a split view or detail column, attach `.id(...)` tied to the destination identity so `@StateObject` re-initializes cleanly.
- **Accessibility & Dynamic Type**:
  - Test at both default and accessibility text sizes (`accessibilityExtraExtraExtraLarge`): allow text to wrap cleanly, preserve minimum touch target sizes, and avoid clipping.
  - Provide localized `L10n` accessibility labels and traits; use tokens/colors/fonts from `InjectedValuesExtensions.swift` and verify light & dark mode.
- **Doc comments**: Add concise `///` docs on `public` declarations only (never on `internal`, `private`, or tests), and keep docs strictly aligned with what the default implementation actually does.

---

## Step 6: Pre-PR Review Gate

Before opening or updating a PR:

1. **Lint & format**:
   - `swiftlint lint --config .swiftlint.yml --strict` (watch for rules like `implicit_optional_initialization`, e.g. avoid `var callback: (() -> Void)? = nil`).
   - `swiftformat --config .swiftformat --lint .`
2. **Public API & size audit**:
   - Count new `ViewFactory` methods — can any two slots be merged or replaced with a composable parameter on a public default view?
   - Check that no new `public` types or properties were exposed unnecessarily.
3. **Dependencies & Xcode project**:
   - Confirm every new file is added to the matching target in `StreamChatSwiftUI.xcodeproj/project.pbxproj`.
   - Confirm `Package.swift`, `Package.resolved`, and `project.pbxproj` do not point at an unreleased feature branch before merging.
4. **Tests**:
   - Add unit tests for view model state transitions, error/retry flows, and customization hooks, plus snapshot tests on **iPhone 17 Pro (iOS 26.5)**.
   - Reuse built-in call-recording arrays on mocks instead of custom counter actors, and wait for initial render before asserting state-guarded view transitions.
