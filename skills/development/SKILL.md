---
name: development
description: >-
  Implement or fix behavior in Stream Chat SwiftUI (StreamChatSwiftUI).
  Use for code changes, new screens and components, ViewFactory, Styles and Options customization points, view models, and debugging scroll, keyboard or layout bugs.
---

# Development

1. Apply the rules in [AGENTS.md](../../AGENTS.md). They take precedence over this skill. Older code does not always follow them, so do not copy a neighbour that breaks one. The common case is doc comments: internal, private and test declarations get no `///`, even where the declarations next to them have it. AGENTS.md names the one exception. Use a `//` line only for a non-obvious constraint.
2. Open the reference for the area the change touches:

   | The change touches | Read |
   | --- | --- |
   | A new screen, component or customization point | [components](references/components.md), then the two below |
   | `ViewFactory/`, `Styles.swift`, a view model, an Options or config type | [patterns](references/patterns.md) |
   | Any SwiftUI view or modifier | [swiftui](references/swiftui.md) |
   | A scroll, keyboard, layout or animation bug that unit and snapshot tests cannot show | [debugging](references/debugging.md) |

3. When the change needs new data or behavior from StreamChat, look for an existing call first. The UIKit demo app in `stream-chat-swift` often shows it. Behavior that every UI SDK needs belongs in StreamChat, not in a view model here.
4. Never edit generated code by hand. See "Generated code" in AGENTS.md.
5. Verify the change with the [test](../test/SKILL.md) skill before reporting it as done.

## Rule labels

The references label each rule:

- `required`: breaking it fails the build or CI, breaks users, or breaks something the layer's current code relies on.
- `convention`: the team's choice. Follow it unless the task says otherwise.
- `pitfall`: a mistake that has cost time before.
