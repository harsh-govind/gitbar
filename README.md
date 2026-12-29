<img src="docs/images/icon.png" width="96" alt="">

# GitBar

**[gitbar.devs.dev](https://gitbar.devs.dev)**

If GitBar is useful to you, please star it. Homebrew asks for 225 stars before it can join the official list, the first step towards a plain `brew install gitbar`.

A git client that lives in the macOS menu bar. Click the icon, review your changes, commit, push, and get back to work.

It's a native Swift app with no Dock icon and no dependencies. It runs the `git` already on your Mac.

![Choosing which lines of a file to commit](docs/images/changes.png)

## Install

With [Homebrew](https://brew.sh):

```sh
brew install harsh-govind/tap/gitbar
```

Or download `GitBar.zip` from the [latest release](https://github.com/harsh-govind/gitbar/releases/latest), unzip it, and move `GitBar.app` to Applications.

Either way, macOS blocks it the first time you open it, because the app isn't notarized by Apple. Go to **System Settings → Privacy & Security** and choose **Open Anyway**.

GitBar checks for a new version once a day. Click **Update** and it installs the new version and reopens. `brew upgrade gitbar` works too. If you already have GitBar in Applications, add `--force` to the install command to let Homebrew take over.

If you'd rather not run a download you can't verify, build it yourself:

```sh
git clone https://github.com/harsh-govind/gitbar.git
cd gitbar
./build.sh install
```

GitBar needs macOS 14 or later, on Apple silicon or Intel. It also needs git, which comes with the Command Line Tools: `xcode-select --install`.

## What it does

- **Repositories:** add one folder, or a parent folder to add every repository inside it. Clone, create, or publish to GitHub.
- **All repositories:** see everything uncommitted, unpushed or out of date in one list, then fetch or pull it all at once.
- **Changes:** commit whole files, blocks or single lines. Amend, undo, stash, ignore and discard. Discarded files go to the Trash.
- **Co-authors:** pick people from the repository's history, or add someone new.
- **Diffs:** coloured code, in one column or side by side, with or without whitespace changes, and as much of the surrounding file as you want.
- **Branches:** search, switch, create, rename and delete. Switching with uncommitted work asks whether to stash it or bring it along.
- **Merging:** merge, squash or rebase, and see conflicts before you start. Resolve each conflict in the app by keeping either side or both, or open your editor.
- **History:** browse any branch, or compare it with yours to see which commits each one is missing. Reorder, squash and reword commits before you push them. Select several commits to see them as one change, squash them, or cherry-pick them together. Revert, reset, tag, or branch from a commit.
- **At a glance:** the menu bar icon shows a dot, or a count, when a repository has uncommitted or unpushed work.
- **Syncing:** fetch, pull, push and force push with lease.
- **Pull requests:** list, check out and create them, see whether their checks passed, and get a notification when yours finish.

![Comparing two versions side by side](docs/images/side-by-side.png)

![Resolving a merge conflict](docs/images/conflict.png)

### Signing in

GitBar has no login of its own. It uses the credentials git already has (keychain or SSH), then falls back to the [GitHub CLI](https://cli.github.com). Signing in with `gh auth login` also turns on publishing, the pull request list, and picking from your repositories when cloning.

### Shortcuts

| Shortcut | Action |
|---|---|
| ⌃⌥G | Open or close GitBar from any app |
| ⌘1 / ⌘2 | Changes / History |
| ⌘0 | All repositories |
| ⌘T / ⌘B | Repositories / Branches |
| ⌘O | Add folder |
| ⇧⌘N | New branch |
| ⌘Return | Commit |
| ⌘P / ⇧⌘P | Push / Pull |
| ⌘R | Refresh |
| ⌘E | Open in editor |
| ⌘, | Settings |
| Esc | Close the top layer, then the window |

You can change ⌃⌥G in settings. Right-click the menu bar icon for Add Folder, Open at Login and Quit.

## Privacy

The app has no analytics, account or server. The website counts visits with PostHog, without cookies. GitBar connects to your git remotes, to GitHub through `gh` if you use it, and to GitHub once a day to look for a new version. You can turn that last one off in settings. Updates are signed, and GitBar refuses any that don't match. While the window is open, it fetches the current repository about every 10 minutes.

## Contributing

Bug reports, ideas and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). GitBar is an independent project and isn't affiliated with GitHub.
