# Unwrapping Optionals

To use the value inside an optional, you *unwrap* it. Pick the tool that matches what should happen when the value is missing.

## `if let`: do something only when there's a value

```swift
if let number = Int("42") {
    print(number + 1)
}
```

Since Swift 5.7 you can drop the repetition when the names match:

```swift
if let nickname {
    print("Hi, \(nickname)")
}
```

## `guard let`: exit early when there's no value

```swift
func greet(_ nickname: String?) {
    guard let nickname else { return }
    print("Hi, \(nickname)")   // nickname is a String from here on
}
```

Use `guard` when the rest of the function can't do anything useful without the value.

## `??`: fall back to a default

```swift
let displayName = nickname ?? "Anonymous"
```

## Optional chaining: keep going only if there's a value

```swift
let count = nickname?.count   // Int? — nil if nickname is nil
```

## `!`: force unwrap (rarely)

```swift
let url = URL(string: "https://swift.org")!
```

Force unwrapping crashes if the value is `nil`. Reserve it for values that are guaranteed by the programmer, like a hard-coded URL, never for user input or network data.
