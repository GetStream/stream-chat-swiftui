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

### Skills

Skills live in `skills/`. Before changing code, read the development skill. Before writing or running tests, read the test skill. Open `SKILL.md` directly if automatic discovery is unavailable.

| Task | Skill |
| --- | --- |
| Implement or fix behavior, design a component or customization point | [development](skills/development/SKILL.md) |
| Add tests, run checks, verify a change | [test](skills/test/SKILL.md) |

### Tech & toolchain

- Language: Swift 6.0 (strict concurrency enabled — `swift-tools-version:6.0`)
- Primary distribution: Swift Package Manager (SPM)
- Project file: `StreamChatSwiftUI.xcodeproj` (used for builds and tests; SPM manifest does not declare test targets)
- Xcode: 26.x or newer (Apple Silicon supported)
- Platforms / deployment targets: iOS 14+, macOS 11+ (see `Package.swift`; do not lower targets without approval)
- CI: GitHub Actions + Fastlane (see `.github/workflows/smoke-checks.yml`)
- Linting: SwiftLint (v0.65.1) — config in `.swiftlint.yml`
- Formatting: SwiftFormat (v0.64.8) — config in `.swiftformat`
- Code generation: SwiftGen (v6.5.1) — generates `L10n.swift` for localization strings
- Git hooks: lefthook (`lefthook.yml`) — runs SwiftLint fix + SwiftFormat on pre-commit, SwiftLint strict on pre-push
- Tool versions are pinned in `Githubfile`, each with the SHA-256 of its download, which `Scripts/bootstrap.sh` verifies. When changing a version, update its checksums too (`shasum -a 256 <file>`)

### Dependencies

- **StreamChat** and **StreamChatCommonUI** from [`stream-chat-swift`](https://github.com/GetStream/stream-chat-swift) (requirement in `Package.swift`). Between releases the requirement is a revision on its `develop` branch. `Package.swift` and `project.pbxproj` must name the same one. Do not merge a PR that points at a feature branch.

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
    ScheduledMessageList/    # Scheduled message list
    UnifiedSearch/           # Search for users, channels and messages
    Utils/                   # Utilities, common helpers
    ViewFactory/             # ViewFactory protocol, default implementation, Options types
    Styles.swift             # Styles protocol: view modifiers apps can replace

DemoAppSwiftUI/              # Demo/sample app (use to validate UI changes)
GroupedChannels/             # Sample app for grouped channels (`queryGroupedChannels`)
StreamChatSwiftUITests/      # Unit & snapshot tests for the SDK
StreamChatSwiftUITestsApp/   # Test harness app for E2E tests
StreamChatSwiftUITestsAppTests/  # E2E / UI automation tests
Scripts/                     # Helper scripts (bootstrap, docs)
skills/                      # Agent skills
fastlane/                    # Fastlane lanes for CI (build, test, release)
```

When editing near other packages (e.g., StreamChat or StreamChatUI), prefer extending the SwiftUI layer rather than duplicating logic from dependencies.

### New files & target membership

`Sources/`, `DemoAppSwiftUI/`, `StreamChatSwiftUITestsApp/` and `StreamChatSwiftUITestsAppTests/` are synchronized folders owned by their targets. Adding, moving or deleting an ordinary file there needs no `project.pbxproj` change. Edit the project only to keep a file out of its folder's target (such as `Info.plist`) or to share a file with another target.

`StreamChatSwiftUITests/` has no owning target. Its `membershipExceptions` entry for the StreamChatSwiftUITests target in `project.pbxproj` is an include list. Add every new file there to that list, with its path relative to the folder. A test file that is not listed is not compiled, so its tests never run and nothing fails.

### Local setup (SPM)

1. Open the repository in Xcode (root contains `Package.swift` and `StreamChatSwiftUI.xcodeproj`).
2. Resolve packages.
3. Choose an iOS Simulator (e.g., iPhone 17 Pro) and Build.

Optional: run `Scripts/bootstrap.sh` to install pinned versions of SwiftLint, SwiftFormat, and SwiftGen, and to set up lefthook git hooks.

### Demo app

The `DemoAppSwiftUI` target is a fully functional sample app. Prefer running it to validate UI changes. Keep demo configs free of credentials and use placeholders like `YOUR_STREAM_KEY`.

### Schemes

Available shared schemes (under `StreamChatSwiftUI.xcodeproj/xcshareddata/xcschemes/`):
  - `StreamChatSwiftUI` — builds the SDK framework and runs its unit and snapshot tests
  - `DemoAppSwiftUI` — builds and runs the demo app
  - `DemoAppSwiftUI-RTL` — runs the demo app in a right-to-left layout
  - `GroupedChannels` — builds and runs the grouped channels sample app
  - `StreamChatSwiftUITestsApp` — builds and runs the E2E test harness

Agents must query existing schemes before invoking xcodebuild.

### Build & test commands (CLI)

Build and test commands, and the checks to run before handoff, are in the [test](skills/test/SKILL.md) skill.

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
- `build_grouped_channels` — builds the grouped channels sample app
- `build_test_app_and_frameworks` — builds test app and SDK frameworks
- `run_swift_format` — runs SwiftFormat and SwiftLint validation
- `validate_public_interface` — comments public API changes on the PR

The `smoke-checks.yml` workflow is the primary PR gate. It runs linting, formatting validation, public interface checks, unit tests, E2E tests, and demo app builds.

### Generated code

Do not manually edit files in `Sources/StreamChatSwiftUI/Generated/`:
- `L10n.swift` — generated by SwiftGen from localization `.strings` files. Edit the `.strings` source files instead.
- `SystemEnvironment+Version.swift` — updated automatically during releases.
- `L10n_template.stencil` — the SwiftGen template for localization generation. Ask before changing it.

### Localization

The SDK uses `defaultLocalization: "en"`. String resources live in `Sources/StreamChatSwiftUI/Resources/en.lproj/`. After modifying `.strings` files, regenerate `L10n.swift` with SwiftGen. Building the StreamChatSwiftUI target in Xcode does this when SwiftGen is installed. CI does not check or commit it. Always use `L10n` accessors for user-facing strings rather than raw string literals. `L10n` is internal, so a new key does not change the public API.

### Concurrency model

The project uses Swift 6.0 strict concurrency. View models and UI-bound types are `@MainActor`. The rules for each layer are in [patterns](skills/development/references/patterns.md).

### Development guidelines

Code documentation

- Write doc comments (`///`) only for `public` declarations — types, methods, and properties that are part of the SDK's public API.
- Do not add doc comments to `internal`, `private`, or test code. One exception: a reusable internal view that implements a Figma design system component gets a short one that names the component, as `InlineNotificationView` does.
- Keep doc comments concise: a one-line summary; add parameter/return docs only when they are not obvious from the signature.
- Do not add inline comments narrating what the code or a change does; comment only non-obvious constraints or reasoning.

Accessibility & UI quality

- Ensure components have accessibility labels, traits, and dynamic type support.
- Support both light/dark mode.
- Use the tokens, colors, fonts, utils etc all from `InjectedValuesExtensions.swift`.
- When using Figma MCP, all the tokens, colors and fonts are available in the `InjectedValuesExtensions.swift` file with the same names.

SwiftUI, components and customization

- Verify every SwiftUI API against the iOS 14 deployment target. Newer APIs need a fallback.
- View code rules are in [swiftui](skills/development/references/swiftui.md). Rules for `ViewFactory`, `Styles`, Options types and view models are in [patterns](skills/development/references/patterns.md).
- Before designing a new screen, component or customization point, read [components](skills/development/references/components.md).

Public API design

- Model a set of values that can grow, such as kinds, states or statuses, as a `struct` with a `rawValue` and static constants, as `UnifiedSearchOpeningState` does, rather than an `enum`: adding a case to a public enum breaks every app that switches over it. Use an `enum` only for a set that cannot grow, such as directions.

Testing policy

- Add/extend tests in `StreamChatSwiftUITests/Tests/` (mirrors the source directory structure). Test infrastructure (mocks, shared helpers) lives in `StreamChatSwiftUITests/Infrastructure/`.
- Run and record snapshot tests on the **iPhone 17 Pro (iOS 26.5)** simulator to match CI (`IOS_SIMULATOR_DEVICE` in `.github/workflows/smoke-checks.yml`). Other devices or OS versions render differently and fail against the reference images.
- E2E tests run in CI. Do not run the suite locally. For a bug that needs a running app, see [debugging](skills/development/references/debugging.md).

Security & credentials

- Never commit API keys or customer data.
- Never commit details of Stream's private backend or internal tooling (see "Public repository").
- Example code must use obvious placeholders (e.g., `YOUR_STREAM_KEY`).

### Branching & changelog

- The default integration branch is `develop`. Feature branches are merged into `develop`.
- Name branches with a type prefix and a short kebab-case description, e.g. `add/dynamic-search-debounce`, `fix/empty-search-results`, `docs/channel-search`.
- Prefer prefixes that match the change type: `add/`, `fix/`, `docs/`, etc. Do **not** use personal name prefixes (e.g. `nuno/...`) or ticket IDs (e.g. `ios-1932`, `IOS-1932`) in branch names.
- Update `CHANGELOG.md` under the `# Upcoming` section when making client-facing changes (follow the Keep a Changelog format with the file's existing `### ✅ Added`, `### 🐞 Fixed`, `### 🔄 Changed`, `### 🎭 New Localizations` subsections, in that order).
- List new localization keys under `### 🎭 New Localizations`, not under `### ✅ Added`: ``- Add `message.actions.edit.window-expired` key [#1234](…)``.
- After a release, `# Upcoming` holds only an empty `### 🔄 Changed` placeholder. When adding the first entry, remove that empty placeholder, unless the new entry belongs under `### 🔄 Changed`.
- Only update `CHANGELOG.md` **after the PR has been opened**, so the entry can include the PR link (e.g. `[#1234](https://github.com/GetStream/stream-chat-swiftui/pull/1234)`). Push the changelog update as a follow-up commit on the same branch.
- Keep changelog entries as short and high-level as possible. Describe the user-visible outcome in one line and do not explain implementation details, file names, or internal APIs.

### Commits

- Start commit subject lines with a capital letter.
- Do not end commit subject lines with a period.
- Keep the subject line concise (ideally under 72 characters); put additional context in the body separated by a blank line.
- Do **not** include ticket IDs or Linear issue keys in commit subjects (e.g. avoid `[IOS-1932]` prefixes). Link tickets from the PR instead.

### Pull Requests

- Use the Github CLI to create a PR and use the Linear MCP to link the relevant issue assigned to the current user.
- When creating a PR, the base branch should be the `develop` branch.
- Make sure that the PR respects the PR template in `.github/PULL_REQUEST_TEMPLATE.md`.
- Make sure to fill the template with atomic information, do not mention things that were done and then reverted in this same PR.
- Do not add agent attribution, such as "Made with Cursor", to the PR description.

### Review comments

When asked to reply to review comments on GitHub:

- Keep replies clear and concise: state the outcome and the fact that decides it in a sentence or two, without restating the comment.
- A reply that says a change was made must let the reviewer see it without searching a larger diff: link the commit when it holds only this fix; otherwise link the exact lines in the commit's diff as a bare URL, `https://github.com/GetStream/<repo>/commit/<full sha>#diff-<sha256 of the file path>R<start>-R<end>` (`L` instead of `R` for removed lines), or quote the changed lines. Don't mention the plain SHA as well, since GitHub turns it into a link to the whole commit.
- Commit each review fix separately, so its reply can link the whole commit.
- A no-action reply explains the reason with the facts found, and links no commit.
- To correct a posted reply, edit it with `gh api -X PATCH repos/GetStream/<repo>/pulls/comments/<id>` instead of adding another.

### Maintain the skills

Each rule lives in one place: here, or in one skill when it matters only for that task.

- When a file path, name, command, version or described behavior here or in a skill no longer matches the code, correct it as part of the current change. This includes guidance that your own change makes outdated. Check the correction against the code, keep it to the outdated lines, and mention it in your summary.
- Adding, removing or changing a rule is the team's decision. Tell the user and propose the text. Code that breaks a rule does not make the rule outdated.
