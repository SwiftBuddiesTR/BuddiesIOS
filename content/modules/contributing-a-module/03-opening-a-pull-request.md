# Opening a Pull Request

1. **Fork** [SwiftBuddiesTR/BuddiesIOS](https://github.com/SwiftBuddiesTR/BuddiesIOS) and create a branch, for example `content/swift-actors`.
2. **Create a folder** under `content/modules/` named with your module's slug: lowercase words joined by hyphens, like `swift-actors`.
3. **Add `module.json`** and your lesson files. Copy an existing module as a starting point.
4. **Add your slug** to `content/manifest.json`, at the position where it should appear.
5. **Open a pull request** against `dev`. Describe who the module is for.

## Checking your work locally

Your editor can validate both JSON files against the schemas in `content/schema/`, because each file declares its `$schema`. In VS Code this works out of the box.

## Review

A maintainer will read the module for accuracy and clarity. Expect a few suggestions; that's part of how everyone learns here. Once it's merged, your name appears as the author in the app.

Thank you for sharing what you know. 🧡
