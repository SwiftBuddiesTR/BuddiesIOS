# @State: a View's Own Data

SwiftUI views are structs that get recreated all the time. A plain `var` inside one would reset on every redraw, so SwiftUI keeps view-owned data somewhere else and hands it back to you through `@State`.

```swift
struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Tapped \(count) times") {
            count += 1
        }
    }
}
```

Changing `count` tells SwiftUI the view is out of date, and `body` runs again with the new value.

## Rules of thumb

- **Mark it `private`.** `@State` belongs to the view that declares it. If someone else needs to set it, that's a sign it should live higher up.
- **Give it an initial value.** SwiftUI only uses the initial value the first time the view appears. Passing a new value through `init` later won't reset it.
- **Keep it small.** `@State` is a great fit for UI details such as whether a sheet is showing, the text in a search field, or the selected tab.

## One source of truth

Each piece of data should have exactly one owner. If two views each keep their own `@State` copy of the same value, they will drift apart. The next lesson shows how to share one value instead.
