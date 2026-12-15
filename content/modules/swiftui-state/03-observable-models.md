# Observable Models

`@State` and `@Binding` work best for small values. When data comes with logic, such as loading from the network, validating input or saving, put it in a model class and mark it `@Observable` (iOS 17 and later).

```swift
import Observation

@Observable
final class ProfileModel {
    var name = ""
    var isSaving = false

    func save() async {
        isSaving = true
        defer { isSaving = false }
        // call your API here
    }
}
```

SwiftUI tracks which properties a view's `body` actually reads, and only redraws that view when one of *those* changes.

## Owning a model

The view that creates the model keeps it in `@State`, exactly like a value:

```swift
struct ProfileScreen: View {
    @State private var model = ProfileModel()

    var body: some View {
        ProfileForm(model: model)
    }
}
```

## Editing a model in a child

Pass the model down as a normal property. If the child needs bindings to its properties, for a `TextField` for example, mark it `@Bindable`:

```swift
struct ProfileForm: View {
    @Bindable var model: ProfileModel

    var body: some View {
        Form {
            TextField("Name", text: $model.name)
            Button("Save") {
                Task { await model.save() }
            }
            .disabled(model.isSaving)
        }
    }
}
```

## Coming from ObservableObject?

| Before iOS 17 | With Observation |
| --- | --- |
| `class Model: ObservableObject` | `@Observable class Model` |
| `@Published var name` | `var name` |
| `@StateObject var model` | `@State var model` |
| `@ObservedObject var model` | `var model` (or `@Bindable`) |

Both styles still work, and you'll see `ObservableObject` in plenty of existing code, including parts of this app.
