# Contributing

Bug reports, ideas and pull requests are welcome. For a larger change, open an issue first so we can agree on the approach.

## Set up

You need macOS 14 or later and the Command Line Tools (`xcode-select --install`). Full Xcode isn't required.

```sh
swift build            # debug build
swift run SelfTest     # tests the git engine on throwaway repositories
./build.sh             # builds dist/GitBar.app
./build.sh install     # also copies it to /Applications and opens it
```

## Where things are

- `Sources/GitCore` runs git and parses its output. It has no UI code.
- `Sources/GitBar` is the app. `Store.swift` holds its state and actions; the other files are views.
- `Sources/SelfTest` checks GitCore from start to finish. It's a plain executable because XCTest needs Xcode.

Debug builds can save a picture of each screen: `.build/debug/GitBar --snapshots <folder>`. This commits and merges in the selected repository, so use one you can throw away.

## Before you open a pull request

- Run `swift run SelfTest`. If you change GitCore, add a check for it.
- Use `@LocalState` instead of `@State`. `LocalState.swift` explains why.
- Anything that can lose work needs a confirmation, or a way back.
- Include a screenshot for visual changes.

## Releasing

1. Change `VERSION` in `build.sh` and add an entry to `CHANGELOG.md`.
2. Run `./build.sh release`, which creates a universal `dist/GitBar.zip`.
3. Run `gh release create v<version> dist/GitBar.zip`.
