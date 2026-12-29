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

```
Sources/
  GitCore/          runs git and parses its output, with no UI code
    Git/            one file per area: commit, branches, merge, sync…
    Diff/  Highlighting/  Checks/  Models/  Shell/  Updates/  Constants/
  GitBar/           the app
    App/            app delegate, window and menus
    Store/          state in Store.swift, actions in one extension per area
    Views/          one folder per feature, one view per file
    Types/  Constants/  Services/  Support/
    Debug/          screenshots, in debug builds only
  SelfTest/         checks GitCore from start to finish
  ReleaseTool/      signs updates
```

SelfTest is a plain executable because XCTest needs Xcode. Debug builds can save a picture of each screen with `.build/debug/GitBar --snapshots <folder>`. This commits and merges in the selected repository, so use one you can throw away.

The website is plain HTML, CSS and JavaScript in `docs`, with no build step. Preview it with `python3 -m http.server -d docs`.

## Code style

- No comments. Use clear names and small functions, and put background that can't be seen in the code in this file.
- One type or view per file, in the folder of its feature. Aim for under 100 lines.
- Fixed values go in `Constants`, shared types in `Types`, saved settings in `Preferences`.
- One view modifier per line. Run `swift format -i -r Sources` before committing.

## Good to know

- Use `@LocalState` instead of `@State`. Newer SDKs make `@State` a macro whose plugin only ships with full Xcode, and the alias avoids it.
- Pass `--literal-pathspecs` only to commands that take file names. Set for everything, it breaks `git stash` and people's hooks.
- A commit works on a backup of the index, which is put back if anything fails, such as a pre-commit hook.
- A partial commit is refused if the file changed after its lines were picked.
- Look stashes up by hash. `stash@{n}` moves when others are added or removed.
- Squash and reorder run a real `git rebase`. Its files live in `.git/gitbar-rewrite`, because a conflict can pause it for a long time.

## Before you open a pull request

- Run `swift run SelfTest`. If you change GitCore, add a check for it.
- Anything that can lose work needs a confirmation, or a way back.
- Include a screenshot for visual changes.

## Releasing

1. Change `VERSION` in `build.sh` and add an entry to `CHANGELOG.md`.
2. Run `./build.sh release`. It creates a universal `dist/GitBar.zip` and signs it in `dist/update.json`.
3. Run `gh release create v<version> dist/GitBar.zip dist/update.json`. Installed copies read `update.json` from the latest release, so always include it.
4. In [homebrew-tap](https://github.com/harsh-govind/homebrew-tap), set the new `version` in `Casks/gitbar.rb`, and `sha256` to the output of `shasum -a 256 dist/GitBar.zip`.

Signing needs the maintainer's private key in `~/.gitbar/update-key`. Its public half is in `Updates.swift`. Never commit the private key. If it's lost, installed copies can't update themselves any more and people have to download the next version by hand.

In a fork, run `swift run ReleaseTool create-key`, then put the key it prints in `Updates.swift`, along with your own addresses.
