---
name: release
description: A release of Civil War Strategy - the version question, the version in the game and its documents, the changelog, the pinned QB64Rust commit, the tests, the build on GitHub, the tag and the GitHub release with its zip. Use when the user wants to release the game, publish a new version, tag a version, or says "release".
---

# A release of Civil War Strategy

The steps of a release, in order. Claude wrote them on 2026-12-06 at the user's request. Only the
changelog rule in section 2 is the user's own ruling (user, 2026-11-15); the rest is Claude's proposal
until the user changes or confirms it.

The project rules of `..\QB64Rust\AGENTS.md` still hold here. In particular: the user stages and commits,
no Claude attribution in a commit or a release, and nothing private goes into the repo or the zip.

## 1. Ask which version

**First, before anything else.** Ask the user which version the release is, with the panel's view and a
recommendation. Base it on what changed since the last release:

- the last release: `gh release list`, and its tag (`git tag --list`);
- the commits since that tag: `git log --oneline <last tag>..HEAD`;
- the "Unreleased" section of `CHANGELOG.md`, and any version section after the last tag that never got
  a GitHub release (1.7 was such a section on 2026-12-06).

The tags so far are `1.54`, `v1.6` and `1.61`. From now on a tag is `v<version>`, such as `v1.8`, as
QB64Rust's tags are (user, 2026-12-06).

## 2. Set the version

Without being asked again, change the version everywhere the game shows it:

- the title screen: `PRINT "v<version>"` in `draw_title`, `draw\pictures.bm`;
- the manual: line 3 of `docs\CWS.DOC` ("Civil War Strategy Game version <version>");
- the quick reference: line 1 of `docs\CWSDOC.TXT`.

Then search for the old version to find any other place: `git grep -n "<old version>"` (leave out
`tests\out` and the changelog's older sections).

The changelog: the heading "## Unreleased" in `CHANGELOG.md` becomes `## Version <version>`, with a line
under it that gives the release date. A new, empty "## Unreleased" goes above it. A released version's
section is not changed afterwards (user, 2026-11-15, `docs\modernize-plan.md`). If the version is the
number of a section that already exists but was never released (such as 1.7), ask the user whether the
"Unreleased" entries join that section or become a new version.

## 3. Pin the compiler

The game is built with a released QB64Rust, normally its newest: `gh release list -R davidshq/QB64Rust`.
In `.github\workflows\build.yml`, set `QB64RUST_REF` to that release's tag, such as `v0.5.0`. That way
the release can be built again from its tag. If the game needs a QB64Rust fix that is not released yet,
pin the commit instead and say so in the release notes.

Download that release's Windows zip into a new, empty folder under `tests\out\` (git ignores it):

```
gh release download v0.5.0 -R davidshq/QB64Rust -p "qb64rust-win-x64-0.5.0.zip" -D tests\out\qb64rust-0.5.0
```

Unzip it there. Its `qb64rust.exe` is the compiler of sections 4 and 6. `play.py` still takes the screen
tools from `..\QB64Rust`; check they match the tag (`git -C ..\QB64Rust diff --stat <tag> -- tools\screen
tools\legacy_tests\press_any_key.py` prints nothing).

## 4. Run the tests

On the host, with the environment variable `QB64RUST` set to the downloaded `qb64rust.exe`, which
`play.py` uses in place of `..\QB64Rust\target\release\qb64rust.exe`:

```
python -m unittest discover -s tests -p "test_*.py"
& $env:QB64RUST test tests\rules_test.bas      # PowerShell
python tests\play.py check
```

The title screen changed in section 2, so the scripts whose screens show it fail `check`. Look at the
PNG of each difference: when the only difference is the version on the title screen, record those
scripts again (`python tests\play.py record <name> ...`) and name them in the commit message. Any other
difference is a fault to fix before the release.

Then give the user the files to stage and a commit message ("Release version <version>"). Read
`git status --short` and `git diff --cached` before writing it.

## 5. Build on GitHub

`Build` runs only on a push to `main`, so a pull request gets no CI. Before the merge, start it on the
branch by hand (`gh workflow run build.yml --ref <branch>`) and wait for it to pass.

After the user commits and pushes `main` (or merges the branch into it):

1. The workflow `Build` runs on the push. If it did not, start it: `gh workflow run build.yml --ref main`.
   Watch it with `gh run watch` in the background.
2. All of its jobs must pass: `build` (the game and its Windows tests) and `scripts` (the whole-game
   scripts on Linux). A failure is fixed and pushed, and the build runs again.
3. Download the artifact `civil-war-strategy` into a new, empty folder outside the repo, such as
   `tests\out\release\<version>\` (git ignores `tests\out`):
   `gh run download <run id> -n civil-war-strategy -D tests\out\release\<version>\civil-war-strategy`.

## 6. Check the zip

1. Check the folder holds `cws.exe`, `CWS.CFG`, `HISCORE.CWS`, `README.md`, `CHANGELOG.md`, `LICENSE`,
   `graphics`, `scenarios`, `themes`, and `docs` with `CWS.DOC` and `CWSDOC.TXT`.
2. Scan the text files for private paths, user names and machine names.
3. Run `cws.exe` once from that folder and check that the title screen shows the new version. This opens
   a window on the user's desktop, so ask first. The game's sources hold no `SHELL` (checked 2026-12-06).
4. Zip the folder as `civil-war-strategy-game-<version with dots as dashes>.zip`, the name the 1.61
   release used (`civil-war-strategy-game-1-61.zip`). Its files go in one top folder,
   `civil-war-strategy-<version>/`, as 1.61's did. Git Bash has no `zip`: copy the folder to that
   name and use PowerShell's `Compress-Archive`, then check with `unzip -l` that the paths use `/`.
   The only path in `cws.exe` is the GitHub runner's (`D:/a/civil-war-strategy/...`), which is
   expected.

## 7. The tag and the GitHub release

Pushing a tag and publishing a release are outward-facing, so they are the user's steps. Claude may run
them only with the user's yes for each command.

1. **The tag** on the commit that passed the build: `git tag v<version> <commit>`, then
   `git push origin v<version>`.
2. **The notes**: write them from the version's section of `CHANGELOG.md`, short, for players. Name
   the QB64Rust release the game was built with. Show them to the user before publishing.
3. **The release**:
   `gh release create v<version> <zip> --title "Civil War Strategy Game <version>" --notes-file <notes>`.
   It becomes the "Latest" release.
4. **Check it**: `gh release view v<version>` shows the zip and the notes, and `gh release list`
   marks it "Latest".
