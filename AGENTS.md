Guidance for AI coding agents (Copilot, Cursor, Aider, Claude, etc.) working in this repository. Human readers are welcome, but this file is written for tools.

### Repository purpose

This repo hosts Stream's SwiftUI Chat SDK for iOS. It builds on the core client and provides SwiftUI-first chat components (views, view models, modifiers) for messaging apps.

Agents should prioritize accessibility and high test coverage when changing code. Avoid doing any source-breaking changes without adding deprecations.

### Public repository

This repository is public. Every commit, and every pull request, even a closed one, can be read by anyone, and removing content once it was pushed needs GitHub Support. Never add details of Stream's private backend or internal tooling, in code, docs, scripts, agent instructions or skills:
- database names, schemas, tables and columns;
- service names, ports, topology and internal hostnames;
- names, paths and layout of private repositories, and their binaries and flags;
- internal environment variables, feature flags, test profiles and credentials;
- logs, configs or command output from those systems.

The public API, as the SDK uses it, is fine. Tooling and agent skills that need backend internals, such as running the backend locally, belong in a private repository. If a change needs such details, stop and ask instead of committing them.

### Tech & toolchain

- Language: Swift 6.0 (strict concurrency enabled — `swift-tools-version:6.0`)
- Primary distribution: Swift Package Manager (SPM)
- Project file: `StreamChatSwiftUI.xcodeproj` (used for builds and tests; SPM manifest does not declare test targets)
- Xcode: 16.x or newer (Apple Silicon supported)
- Platforms / deployment targets: iOS 14+, macOS 11+ (see `Package.swift`; do not lower targets without approval)
- CI: GitHub Actions + Fastlane (see `.github/workflows/smoke-checks.yml`)
- Linting: SwiftLint (v0.65.1) — config in `.swiftlint.yml`
- Formatting: SwiftFormat (v0.58.2) — config in `.swiftformat`
- Code generation: SwiftGen (v6.5.1) — generates `L10n.swift` for localization strings
- Git hooks: lefthook (`lefthook.yml`) — runs SwiftLint fix + SwiftFormat on pre-commit, SwiftLint strict on pre-push
- Tool versions are pinned in `Githubfile`, each with the SHA-256 of its download, which `Scripts/bootstrap.sh` verifies. When changing a version, update its checksums too (`shasum -a 256 <file>`)

### Dependencies

- **StreamChat** and **StreamChatCommonUI** from [`stream-chat-swift`](https://github.com/GetStream/stream-chat-swift) (version requirement in `Package.swift`)

### Project layout (high level)

```
Sources/
  StreamChatSwiftUI/         # Main SDK: views, view models, theming, utils
    ChatChannel/             # Channel view & sub-components
    ChatChannelList/         # Channel list view & view model
    ChatComposer/            # Message composer
    ChatMessageList/         # Message list rendering
    ChatThreadList/          # Thread list
    CommonViews/             # Shared/reusable SwiftUI views
    Generated/               # Auto-generated (L10n.swift, version) — do not edit manually
    Resources/               # Localization files (en.lproj, etc.)
    Utils/                   # Utilities, common helpers
    ViewFactory/             # ViewFactory protocol & default implementation

DemoAppSwiftUI/              # Demo/sample app (use to validate UI changes)
StreamChatSwiftUITests/      # Unit & snapshot tests for the SDK
StreamChatSwiftUITestsApp/   # Test harness app for E2E tests
StreamChatSwiftUITestsAppTests/  # E2E / UI automation tests
Scripts/                     # Helper scripts (bootstrap, dependency updates, docs)
fastlane/                    # Fastlane lanes for CI (build, test, release)
```

When editing near other packages (e.g., StreamChat or StreamChatUI), prefer extending the SwiftUI layer rather than duplicating logic from dependencies.

### New files & target membership

When creating new source or resource files, add them to the correct Xcode target(s). Update the project (e.g. `project.pbxproj`) so each new file is included in the appropriate target's "Compile Sources" (or "Copy Bundle Resources" for assets). Match the target(s) used by sibling files in the same directory (e.g. `Sources/StreamChatSwiftUI/` → StreamChatSwiftUI target; `StreamChatSwiftUITests/` → StreamChatSwiftUITests target). Omitting target membership will cause build failures or unused files.

### Local setup (SPM)

1. Open the repository in Xcode (root contains `Package.swift` and `StreamChatSwiftUI.xcodeproj`).
2. Resolve packages.
3. Choose an iOS Simulator (e.g., iPhone 17 Pro) and Build.

Optional: run `Scripts/bootstrap.sh` to install pinned versions of SwiftLint, SwiftFormat, and SwiftGen, and to set up lefthook git hooks.

### Demo app

The `DemoAppSwiftUI` target is a fully functional sample app. Prefer running it to validate UI changes. Keep demo configs free of credentials and use placeholders like `YOUR_STREAM_KEY`.

### Schemes

Available shared schemes (under `StreamChatSwiftUI.xcodeproj/xcshareddata/xcschemes/`):
  - `StreamChatSwiftUI` — builds the SDK framework
  - `DemoAppSwiftUI` — builds and runs the demo app
  - `StreamChatSwiftUITestsApp` — builds and runs the E2E test harness

Agents must query existing schemes before invoking xcodebuild.

### Build & test commands (CLI)

Prefer Xcode for day-to-day work; use CLI for CI parity & automation.

Build (Debug):

```
xcodebuild \
  -scheme StreamChatSwiftUI \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -configuration Debug build
```

Run tests:

```
xcodebuild \
  -scheme StreamChatSwiftUI \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -configuration Debug test
```

If the device is not available, use one of the active booted devices, like so:

```
xcodebuild \
  -scheme StreamChatSwiftUI \
  -destination "platform=iOS Simulator,OS=any,name=$(xcrun simctl list devices booted | grep '(Booted)' | head -1 | sed 's/ (.*)//')" \
  -configuration Debug test
```

### Linting & formatting

SwiftLint (strict mode):

```
swiftlint lint --config .swiftlint.yml --strict
```

SwiftFormat (check only — no edits):

```
swiftformat --config .swiftformat --lint .
```

SwiftFormat (auto-fix):

```
swiftformat --config .swiftformat .
```

Respect `.swiftlint.yml` and `.swiftformat` rules. Do not broadly disable rules; scope exceptions and justify in PRs.

### CI overview

CI is driven by Fastlane (see `fastlane/Fastfile`). Key lanes:

- `test_ui` — runs unit/snapshot tests
- `test_e2e_mock` — runs E2E tests against a mock server
- `build_demo` — builds the demo app
- `build_test_app_and_frameworks` — builds test app and SDK frameworks

The `smoke-checks.yml` workflow is the primary PR gate. It runs linting, formatting validation, unit tests, E2E tests, and demo app builds.

### Generated code

Do not manually edit files in `Sources/StreamChatSwiftUI/Generated/`:
- `L10n.swift` — generated by SwiftGen from localization `.strings` files. Edit the `.strings` source files instead.
- `SystemEnvironment+Version.swift` — updated automatically during releases.
- `L10n_template.stencil` — the SwiftGen template for localization generation.

### Localization

The SDK uses `defaultLocalization: "en"`. String resources live in `Sources/StreamChatSwiftUI/Resources/en.lproj/`. After modifying `.strings` files, regenerate `L10n.swift` by running SwiftGen (or let CI handle it). Always use `L10n` accessors for user-facing strings rather than raw string literals.

### Concurrency model

The project uses Swift 6.0 strict concurrency. Many public types and view models are annotated with `@MainActor`. When adding new code:
- Mark SwiftUI view models and UI-bound types as `@MainActor`
- Use `Sendable` conformances where needed for cross-isolation transfers
- Avoid introducing data races; the compiler will enforce actor isolation

### Development guidelines

Code documentation

- Write doc comments (`///`) only for `public` declarations — types, methods, and properties that are part of the SDK's public API.
- Do not add doc comments to `internal`, `private`, or test code.
- Keep doc comments concise: a one-line summary; add parameter/return docs only when they are not obvious from the signature.
- Do not add inline comments narrating what the code or a change does; comment only non-obvious constraints or reasoning.

Accessibility & UI quality

- Ensure components have accessibility labels, traits, and dynamic type support.
- Support both light/dark mode.
- Use the tokens, colors, fonts, utils etc all from `InjectedValuesExtensions.swift`.
- When using Figma MCP, all the tokens, colors and fonts are available in the `InjectedValuesExtensions.swift` file with the same names.

SwiftUI view code

- Do not use the `.if(_:transform:)` modifier, or a custom modifier with an `if`/`else` in its body, to apply a modifier conditionally. The two branches are different views to SwiftUI, so toggling the condition changes the view's identity: its state resets, transitions run, and the view is rebuilt, which also costs performance.
- Apply the modifier unconditionally and put the condition in its value, using an empty value (`""`, `[]`, `0`, `.clear`) for "nothing":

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

- When the condition decides a whole group of modifiers, move it into a `ViewModifier` (or the options of a view factory modifier) that is always applied and handles the "off" case through its values.
- Use an `if`/`else` in the view body only when the branches really are different views.

Component & ViewFactory design

- Keep `ViewFactory` methods minimal: aim for at most ~3 coarse slots per feature (for example content, section/row, destination). Every `associatedtype` on `ViewFactory` multiplies generic specializations, build time, and binary size.
- Do not add factory methods for titles, isolated states (empty/loading/error), or minor sub-elements. Instead, expose the default views as `public` and composable (via `@ViewBuilder` slots or init parameters) so apps can wrap or partially override them without reimplementing the feature.
- Pass every `ViewFactory` slot's inputs through a single `public final class …Options` type under `Sources/StreamChatSwiftUI/ViewFactory/Options/`. Conform to `Sendable` when all stored properties are `Sendable`, and keep internal plumbing (`Binding`, internal navigation closures) `internal`.
- Model growable state or kind types as a `public struct` with `rawValue` and `static let` constants rather than a `public enum`, so future cases are non-breaking.
- Keep layout constants `private` on the view that owns them rather than creating `…Metrics` enum namespaces or exposing non-config tuning values.
- Reuse existing SDK helpers and views before writing new ones, and verify every SwiftUI API against the `.iOS(.v14)` deployment floor in `Package.swift`.
- For new features or major component customization work, read `.cursor/skills/customizable-component/SKILL.md` before designing the public API.

Testing policy

- Add/extend tests in `StreamChatSwiftUITests/Tests/` (mirrors the source directory structure)
- Test infrastructure (mocks, shared helpers) lives in `StreamChatSwiftUITests/Infrastructure/`
- Prefer using `AssertSnapshot` from `StreamSwiftTestHelpers` instead of using the SnapshotTesting framework directly.
- Run and record snapshot tests on the **iPhone 17 Pro (iOS 26.5)** simulator to match CI (`IOS_SIMULATOR_DEVICE` in `.github/workflows/smoke-checks.yml`). Other devices or OS versions render differently (e.g. the system search bar) and fail against the reference images.
- Avoid using `AssertAsync`; use `XCTestExpectation` directly whenever possible.
- Reuse existing call-recording properties on mocks instead of introducing ad-hoc counter actors, and wait for initial render before asserting state-guarded view transitions.

### E2E tests & runtime UI debugging (mock server)

**Use sparingly.** E2E tests take a long time to run (~30–90s per test including the build; the full suite far longer). Only reach for them for complex investigations that need a real running app — e.g. scroll behavior, keyboard interactions, layout races, animation glitches — or when explicitly asked to use them. For everything else, prefer unit/snapshot tests or the demo app.

Setup

- E2E tests live in `StreamChatSwiftUITestsAppTests` and run against the `StreamChatSwiftUITestsApp` harness with a local mock server (no real backend).
- Tests subclass `StreamTestCase`, which expects the mock server driver on port 4568. Start it with `bundle exec fastlane start_mock_server` (clones `GetStream/stream-chat-test-mock-server` and runs its `driver.rb`); stop it with `bundle exec fastlane stop_mock_server`.
- If every test fails immediately in setup with an HTTP status assertion (e.g. `("200") is not equal to ("0")` / "Failed connecting to mock server"), the driver is not running — restart it before digging further.

Running a single test:

```
xcodebuild -project StreamChatSwiftUI.xcodeproj \
  -scheme StreamChatSwiftUITestsApp \
  -destination 'platform=iOS Simulator,id=<booted-udid>' \
  -only-testing:StreamChatSwiftUITestsAppTests/<TestClass>/<testMethod> test
```

Writing a temporary repro test

- Add a file under `StreamChatSwiftUITestsAppTests/Tests/`, subclass `StreamTestCase`, and drive the app with the existing robots and page objects: `backendRobot.generateChannels(channelsCount:messagesCount:)`, `userRobot.login().waitForChannelListToLoad().openChannel()`, `MessageListPage.Composer.inputField`, etc.
- To exercise a non-default `MessageListConfig` or `Utils` option, append a launch argument in the test's `setUpWithError` (before calling `super`) and read `ProcessInfo.processInfo.arguments` in `StreamChatSwiftUITestsApp/StartPage.swift`.
- Delete the repro test and revert any `StartPage.swift` changes before committing.

Observing what happens at runtime

- Screenshots: `XCUIScreen.main.screenshot().pngRepresentation` written from the test to a `/tmp` path is the most reliable visual check (the runner executes on the host, so `/tmp` is directly readable). `xcrun simctl io booted recordVideo` frequently fails with "Resource busy" — prefer screenshot bursts at key moments.
- App-side telemetry: `print`/`NSLog` from the app process does not appear in `xcodebuild` output (only the test runner's logs do), and unified-log queries are unreliable. Instead, have the instrumentation append lines to a file in `NSTemporaryDirectory()` and pull it after the run via `xcrun simctl get_app_container <udid> io.getstream.iOS.StreamChatSwiftUITestsApp data` (file is under `<container>/tmp/`). Note `xcodebuild` may boot a different simulator between runs; when in doubt locate the file with `find ~/Library/Developer/CoreSimulator/Devices/*/data/Containers/Data/Application -maxdepth 3 -name <file> -mmin -5`.
- Scroll-view telemetry: for scroll/offset bugs, a temporary `UIViewRepresentable` that walks up `superview` to find the enclosing `UIScrollView` and logs `contentOffset`/`contentSize`/insets on a `CADisplayLink` (added to the run loop in `.common` mode) gives frame-accurate traces. It must be placed **inside** the `ScrollView` content (e.g. as a `.background` of the stack), not on the `ScrollView` itself, or it will never find the scroll view. Combine with event markers logged from the code paths under suspicion to correlate causes with offset changes.
- Remove every piece of temporary instrumentation from SDK sources before committing.

### Branching & changelog

- The default integration branch is `develop`. Feature branches are merged into `develop`.
- Name branches with a type prefix and a short kebab-case description, e.g. `add/dynamic-search-debounce`, `fix/empty-search-results`, `docs/channel-search`.
- Prefer prefixes that match the change type: `add/`, `fix/`, `docs/`, etc. Do **not** use personal name prefixes (e.g. `nuno/...`) or ticket IDs (e.g. `ios-1932`, `IOS-1932`) in branch names.
- Update `CHANGELOG.md` under the `# Upcoming` section when making client-facing changes (follow the Keep a Changelog format with the file's existing `### ✅ Added`, `### 🐞 Fixed`, `### 🔄 Changed` subsections).
- After a release, `# Upcoming` holds only an empty `### 🔄 Changed` placeholder. When adding the first entry, remove that empty placeholder, unless the new entry belongs under `### 🔄 Changed`.
- Only update `CHANGELOG.md` **after the PR has been opened**, so the entry can include the PR link (e.g. `[#1234](https://github.com/GetStream/stream-chat-swiftui/pull/1234)`). Push the changelog update as a follow-up commit on the same branch.
- Keep changelog entries as short and high-level as possible. Describe the user-visible outcome in one line and do not explain implementation details, file names, or internal APIs.

### Commits

- Start commit subject lines with a capital letter.
- Do not end commit subject lines with a period.
- Keep the subject line concise (ideally under 72 characters); put additional context in the body separated by a blank line.
- Do **not** include ticket IDs or Linear issue keys in commit subjects (e.g. avoid `[IOS-1932]` prefixes). Link tickets from the PR instead.

### Pull Requests

- Use the Github CLI to create a PR and use the Linear MCP to link the relevant issue assigned to me.
- When creating a PR, the base branch should be the `develop` branch.
- Make sure that the PR respects the PR template in `.github/PULL_REQUEST_TEMPLATE.md`.
- Make sure to fill the template with atomic information, do not mention things that were done and then reverted in this same PR.
- Do not write "Made with Cursor" in the PR description.

### Review comments

When asked to reply to review comments on GitHub:

- Keep replies clear and concise: state the outcome and the fact that decides it in a sentence or two, without restating the comment.
- A reply that says a change was made must let the reviewer see it without searching a larger diff: link the commit when it holds only this fix; otherwise link the exact lines in the commit's diff as a bare URL, `https://github.com/GetStream/<repo>/commit/<full sha>#diff-<sha256 of the file path>R<start>-R<end>` (`L` instead of `R` for removed lines), or quote the changed lines. Don't mention the plain SHA as well, since GitHub turns it into a link to the whole commit.
- Commit each review fix separately, so its reply can link the whole commit.
- A no-action reply explains the reason with the facts found, and links no commit.
- To correct a posted reply, edit it with `gh api -X PATCH repos/GetStream/<repo>/pulls/comments/<id>` instead of adding another.
