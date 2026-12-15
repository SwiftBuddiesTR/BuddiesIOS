# How Modules Work

Everything in the **Learn** tab lives as plain files in the [BuddiesIOS repository](https://github.com/SwiftBuddiesTR/BuddiesIOS/tree/dev/content). There is no admin panel and no special access: if you can open a pull request, you can publish a module.

## The pieces

```
content/
├── manifest.json            ← which modules appear, and in what order
└── modules/
    └── swift-optionals/     ← one folder per module (the folder name is its slug)
        ├── module.json      ← title, summary, level, authors, lesson list
        ├── 01-what-is-an-optional.md
        └── 02-unwrapping.md
```

- **`manifest.json`** lists module slugs. A module that isn't listed here won't show up.
- **`module.json`** describes the module and lists its lessons in order.
- **Lessons** are Markdown files. Headings, lists, links, images, tables and code blocks all render in the app.

## What happens after merge

When a change under `content/` lands on the `dev` branch, a GitHub Action calls the `buddies-content-sync` function. It reads every file, checks it, and updates the app's database in a single step. If anything is invalid (a missing file, a bad slug), nothing changes and the Action fails with a list of problems, so a broken PR can never wipe out live lessons.

The app picks up the new content the next time someone opens the Learn tab.
