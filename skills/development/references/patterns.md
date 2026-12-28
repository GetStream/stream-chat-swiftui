# Design patterns by layer

New code follows the pattern of the layer it joins. Paths are relative to `Sources/StreamChatSwiftUI/`. The rule labels are explained in the [development](../SKILL.md) skill.

"Follow" names files to copy the shape from. "Do not copy" names files that predate the pattern or are exceptions on purpose.

## `ViewFactory` (`ViewFactory/`)

- `required` A new requirement has a default implementation in `extension ViewFactory` in `DefaultViewFactory.swift`. Without one, every app with its own factory stops compiling.
- `required` The method takes one Options object and has a doc comment that says what the view is for and when it is shown.
- `convention` The default implementation unpacks the options, creates the view model when the view needs one, and returns the view as `some View`. It holds no logic.
- `convention` Add few slots. See "Choose the customization points" in [components](components.md).
- Follow: `makeScheduledMessageCustomTimeView(options:)`, `makeUnifiedSearchContentView(options:)`.

## Options types (`ViewFactory/Options/`)

- `required` An Options type is a `public final class` with `public let` properties and a `public init`. Text input that the view edits is a `@Binding`. A property added later has a default value in the init.
- `convention` All Options types of a feature are in `<Feature>ViewFactoryOptions.swift`. They are `Sendable` when every stored property is, and UI callbacks are `@MainActor`.
- `convention` Internal plumbing, such as a `Binding` or a navigation closure, stays `internal` and out of the public init.
- Follow: `ScheduledMessageViewFactoryOptions.swift`, `UnifiedSearchViewFactoryOptions.swift`.
- Do not copy: the non-final `StreamTextViewOptions` and `AttachmentTextViewOptions`.

## `Styles` (`Styles.swift`)

- `required` A new requirement has a default in `extension Styles`.
- `convention` Presentation around a view, such as a navigation bar or a sheet's height, is a `Styles` modifier. The view applies it last in its own body.
- `convention` One modifier per screen. Do not share a modifier between screens and switch it with a flag in its options.
- Follow: `makeScheduledMessageComposerContainerModifier(options:)` and `makeScheduledMessageListActionsContainerModifier(options:)`.

## Views

- `convention` A new view's init takes plain values, not an Options object. When the view owns a view model, the init takes `viewModel: @autoclosure @escaping () -> VM` and stores it with `StateObject(wrappedValue: viewModel())`, so it is created once. Values that only create the view model stay out of the init.
- `convention` One exception: a public content or section view that apps rebuild inside a factory method can take that method's Options, as `UnifiedSearchContentView` does.
- `convention` When a view has a view model, the view has no computed properties that build texts, combine state into a decision, search a collection or create controllers. A value that depends on `@Environment` is a view model method with a parameter.
- Follow: `ScheduledMessageList/ScheduledMessageListView.swift`, `ChatComposer/ScheduledMessage/ScheduledMessageCustomTimeView.swift`.
- Do not copy: released views with an `options:` init or an optional view model parameter that is created eagerly, such as `ChannelInfoActionsView`. Changing them breaks apps.

## View models

- `required` A view model is a `@MainActor` class. One that apps can subclass is `open`, conforms to `ObservableObject` and has a factory method in `ViewFactory/ViewModelsFactory.swift` when it drives a screen that apps open themselves.
- `convention` It conforms to the StreamChat controller's delegate itself, keeps the controller in a property and sets `controller.delegate = self`. No helper class for the delegate and no Combine publishers of the controller.
- `convention` One state enum drives the screen (loading, empty, loaded, failed). No independent flags that can contradict each other.
- `convention` A list shows the items in the controller's order and loads the next page when a row near the end appears. It does not sort them again and does not load all pages at once. When the order is wrong, the query or the controller changes.
- `convention` The actions of a screen are an `open func` on its view model that returns the default actions. Texts for errors are an `open func` too. No closure or error formatter in a config.
- `required` An overridable method is declared in the class body. Swift cannot override methods from extensions.
- `convention` Every path, cached or from the network, goes through the overridable method when there is one.
- `convention` A failed request leaves no endless spinner. Show an error with a retry. A retry gets a new state or identity, so that the dismissal of the previous error does not clear the new state.
- `convention` `chatClient` and controllers are `private` unless apps need them.
- Follow: `ScheduledMessageList/ScheduledMessageListViewModel.swift` for the delegate, the state enum and `actions(for:)`. `ChatChannelInfoViewModel.participantActions(for:)` for actions.
- Do not copy: the size of `ChatChannelViewModel.swift` and `MessageComposerViewModel.swift`, and the action closures in `MessageListConfig` and `ChannelListConfig`.

## Composer features

- `convention` The logic of a composer feature is in a `MessageComposerViewModel+<Feature>.swift` extension. The class body keeps the stored properties, the hook calls and the overridable methods, which call an internal `default…` method in the extension. No separate handler object.
- Follow: `MessageComposerViewModel+ScheduledMessages.swift`, `MessageComposerViewModel+Recording.swift`.

## Configs (`Utils.swift`)

- `convention` A formatter or an option goes into the config of its feature: `channelListConfig`, `composerConfig`, `messageListConfig`, `pollsConfig`, `unifiedSearchConfig`. A feature gets its own `public final class <Feature>Config` when it has more than one option. Members do not repeat the feature's name.
- `convention` Only settings that change behavior for apps. Layout constants stay private in the view.
- Follow: `UnifiedSearch/UnifiedSearchConfig.swift`, `ChatChannelList/ChannelListConfig.swift` except its action closure.

## Public values that can grow

- `required` A set of kinds, states or statuses that can grow is a `public struct` with a `rawValue` and static constants. Adding a case to a public enum breaks every app that switches over it.
- `convention` Its `init(rawValue:)` is internal unless apps need values of their own.
- Follow: `UnifiedSearchOpeningState` in `ViewFactory/Options/UnifiedSearchViewFactoryOptions.swift`.

## Helpers

- `convention` Code that several files of a feature share is an extension on the type it works with, in a file such as `Date+ScheduledMessages.swift`. No namespace enums.
- `convention` Bool argument labels read without `is`.

## Async code

- `convention` An `async` function that can fail throws. It never returns `Result`.
- `convention` Bridge a completion API with `withCheckedThrowingContinuation` and `continuation.resume(with: result)`. Check first whether StreamChat has an async variant.
- `pitfall` A `Task { }` in a view or view model runs on the main actor. Blocking work, such as decoding or file access, needs its own queue or an async API that leaves the main actor.
