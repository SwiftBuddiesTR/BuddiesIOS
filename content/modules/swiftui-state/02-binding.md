# @Binding: Sharing Write Access

A child view often needs to change a value its parent owns: a toggle, a text field, a picker. Instead of copying the value, the parent passes a *binding*, a two-way reference to its state.

```swift
struct SettingsView: View {
    @State private var notificationsOn = false

    var body: some View {
        NotificationRow(isOn: $notificationsOn)
    }
}

struct NotificationRow: View {
    @Binding var isOn: Bool

    var body: some View {
        Toggle("Notifications", isOn: $isOn)
    }
}
```

The `$` prefix turns state into a binding. When `NotificationRow` flips the toggle, it writes straight into `SettingsView`'s `notificationsOn`, and both views update.

## When to use which

| The view... | Use |
| --- | --- |
| owns the value | `@State` |
| reads it but never changes it | a plain `let` |
| changes a value someone else owns | `@Binding` |

## Bindings in previews

Previews don't have a parent to own the state. Use `.constant` for a fixed value:

```swift
#Preview {
    NotificationRow(isOn: .constant(true))
}
```

The toggle won't move, but you can see both appearances quickly.
