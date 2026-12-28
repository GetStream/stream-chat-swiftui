---
name: test
description: >-
  Add or change tests and verify a change in Stream Chat SwiftUI.
  Use for writing unit and snapshot tests, running lint and tests, and checking a change before handoff.
---

# Test

Tests live in `StreamChatSwiftUITests/Tests/`, which mirrors the source tree. Mocks, assertions and helpers live in `StreamChatSwiftUITests/Infrastructure/`. The rule labels (`required`, `convention`, `pitfall`) are explained in the [development](../development/SKILL.md) skill.

## Test design

- `convention` A test class inherits from `StreamChatTestCase`, which sets up a mocked `ChatClient`, a mock media loader and synchronous image loading.
- `convention` New tests go into the existing test file of the type. Add a file only for a new type.
- `convention` Wait on a publisher: `$property.first { condition }.sink { _ in expectation.fulfill() }`, with `defaultTimeout`. Do not queue a `DispatchQueue.main.async` behind the work, and do not use `AssertAsync` in new tests. Existing tests keep theirs.
- `convention` Do not add a seam to the implementation, such as an injected clock, only for a test. Set the state through what the type already exposes and take a snapshot.
- `convention` Do not seed the database. Use the controller mocks or override the view model in a subclass.
- `convention` Test the behavior the change adds. Do not add a test that repeats an existing one, or that covers logic-free code, such as a memberwise init, or a mock.
- `convention` A new `ViewFactory` method gets a test of its default view in `Tests/Utils/ViewFactory_Tests.swift`.

## Snapshot tests

- `convention` New snapshot tests call `AssertSnapshot(view)` from `StreamSwiftTestHelpers`, or `assertSnapshotWithoutVisualEffects` for views with Liquid Glass, with the default variants: small dark, light, very large text and right-to-left. Do not narrow them, even when a neighbouring test does.
- `pitfall` Snapshots need the simulator named in AGENTS.md. Check the active destination right before each run, because switching the scheme or reloading the project can reset it.
- `pitfall` When nearly every snapshot test fails, the run was on another simulator. Check the destination before suspecting the change, and delete images recorded there.
- Look at every newly recorded image before reporting it as correct.
- `pitfall` The confirm button in the navigation bar can be invisible in light images from `assertSnapshotWithoutVisualEffects`: the icon is white and its background is not rendered. Check that button in the dark image or in the app.

## Mocks

- `pitfall` Controller mocks inherit from the real controllers. Setting a `delegate` starts a real database observer, whose first callback overwrites state the test set by hand. Give the mock the same data, or set its `state_mock` or `state_simulated` to a value other than `.initialized`.
- `pitfall` "NSFetchRequest could not locate an NSEntityDescription" means that a test reached the database with an entity missing from `Infrastructure/Shared/StreamChatModel.xcdatamodeld`, a copy of StreamChat's model that no script updates. Keep the test away from the database first. Update the copy only when a test needs the entity.
- `pitfall` Reading `UIPasteboard.general.string` in a unit test waits for the paste permission and never returns. Compare `changeCount` before and after instead.

## Project membership

- `required` A new file in `StreamChatSwiftUITests/` is added to the `membershipExceptions` list of the StreamChatSwiftUITests target in `project.pbxproj`. A file that is not listed is not compiled, and nothing fails. See "New files & target membership" in AGENTS.md.

## Running checks

- Run the tests of the types you changed (`RunSomeTests`, or `-only-testing:` on the command line). Run the whole `StreamChatSwiftUI` plan when the change touches a shared view, `ViewFactory`, `Styles` or a helper used across the SDK. CI runs everything.
- Lint and format the changed Swift files. The commands are in AGENTS.md, and lefthook runs both tools on commit.
- `required` A run that executed 0 tests is not a pass, and a run that was cancelled or timed out is incomplete. Report the executed test count, and check that each new test is in the results.
- With the Xcode MCP tools, use the project inside the current checkout, because results from another worktree prove nothing about this change. Opening the project can rewrite `project.pbxproj`. Tell the user when `git status` shows that.
- After a public API change, build `DemoAppSwiftUI`. After a layout change or a new directional image, run the `DemoAppSwiftUI-RTL` scheme. For scroll, keyboard and animation changes, see [debugging](../development/references/debugging.md).
- CI posts the public interface report on the PR. It does not see computed properties declared in extensions. It compares members by position, so one member added in the middle of a type shows the later ones as removed and added.
- `pitfall` After the StreamChat pin changes, stale build products can give "Cannot find … in scope" for a member that exists, or run an unrelated StreamChat method. Delete the `Build` folder of this checkout's DerivedData folder (its `info.plist` names the project) and build again. Do not change code for it.

## Commands

Use these when the Xcode MCP tools are not available. Take the device and the OS version from `IOS_SIMULATOR_DEVICE` in `.github/workflows/smoke-checks.yml`.

Build:

```
xcodebuild \
  -project StreamChatSwiftUI.xcodeproj \
  -scheme StreamChatSwiftUI \
  -destination 'platform=iOS Simulator,name=<device>,OS=<version>' \
  -configuration Debug build
```

Run one test class:

```
xcodebuild \
  -project StreamChatSwiftUI.xcodeproj \
  -scheme StreamChatSwiftUI \
  -testPlan StreamChatSwiftUI \
  -destination 'platform=iOS Simulator,name=<device>,OS=<version>' \
  -only-testing:StreamChatSwiftUITests/<TestClass> test
```

The E2E suite (`StreamChatSwiftUITestsAppTests`) runs in CI only. A single temporary E2E test for debugging is described in [debugging](../development/references/debugging.md).
