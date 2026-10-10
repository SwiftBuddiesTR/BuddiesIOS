# What Is an Optional?

An optional is a value that might be missing. Swift makes that possibility part of the type, so the compiler can make sure you handle it.

```swift
var nickname: String? = nil   // may hold a String, or nothing
nickname = "Buddy"
```

`String?` is shorthand for `Optional<String>`, an enum with two cases:

```swift
enum Optional<Wrapped> {
    case none
    case some(Wrapped)
}
```

## Why bother?

In many languages any reference can secretly be `null`, and you only find out at runtime. In Swift, a plain `String` can **never** be `nil`. If a value can be missing, the type says so, and you can't use it as a `String` until you've dealt with the missing case.

```swift
let input = "42"
let number = Int(input)   // Int? — the string might not be a number
// number + 1             // ❌ compile error: value might be nil
```

That compile error is the point: Swift moves a whole class of crashes from runtime to compile time.
