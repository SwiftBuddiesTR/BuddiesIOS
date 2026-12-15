# Writing Good Lessons

A lesson should teach **one idea** well enough that the reader can use it today.

## Keep it short

Aim for 3–7 minutes of reading. The app estimates reading time from word count (about 200 words per minute, code blocks excluded). If a lesson grows past 10 minutes, split it.

## Show, then explain

Lead with a small, runnable example:

```swift
let names = ["Ada", "Grace", "Linus"]
let shortNames = names.filter { $0.count <= 4 }
print(shortNames) // ["Ada"]
```

Then explain *why* it works and where it breaks. Readers remember the code; the prose is there to make it stick.

## Formatting tips

- Start each lesson with a `# Heading`. It becomes the lesson title, so you don't need to repeat it in `module.json`.
- Use `##` for sections. Avoid going deeper than `###`.
- Put images in the module folder and link them relatively: `![Diagram](diagram.png)`.
- Link to Apple's documentation for anything you don't cover in depth.

## Pick the right level

| Level | Reader already knows |
| --- | --- |
| `beginner` | Basic Swift syntax |
| `intermediate` | SwiftUI and async/await basics |
| `advanced` | Concurrency, performance, or architecture trade-offs |
