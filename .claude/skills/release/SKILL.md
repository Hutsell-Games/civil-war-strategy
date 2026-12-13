---
name: release
description: A release of Civil War Strategy - the version question, the version in the game and its documents, the changelog, the pinned QB64Rust commit, the tests, the build on GitHub, the tag and the GitHub release with its zip. Use when the user wants to release the game, publish a new version, tag a version, or says "release".
---

# A release of Civil War Strategy

The steps of a release, in order. Claude wrote them on 2026-12-06 at the user's request. The user's own
rulings are the changelog rule in section 2 (user, 2026-11-15) and the four steps taken from QB64Rust's
release skill, each marked "(user, 2026-12-12)". The rest is Claude's proposal until the user changes or
confirms it.

The project rules of `..\QB64Rust\AGENTS.md` still hold here. In particular: the user stages and commits,
no Claude attribution in a commit or a release, and nothing private goes into the repo or the zip.

## 1. Ask which version

**First, before anything else.** Ask the user which version the release is, with the panel's view and a
recommendation. Base it on what changed since the last release:

- the last release: `gh release list`, and its tag (`git tag --list`);
- the commits since that tag: `git log --oneline <last tag>..HEAD`;
- the "Unreleased" section of `CHANGELOG.md`, and any version section after the last tag that never got
  a GitHub release (1.7 was such a section on 2026-12-06).

The tags so far are `1.54`, `v1.6`, `1.61`, `v1.7` and `v1.8`. From now on a tag is `v<version>`, such
as `v1.8`, as QB64Rust's tags are (user, 2026-12-06). `v1.7` was added on 2026-12-12 to the commit
that released it, `039e402`; 1.7 has no GitHub release.

## 2. Set the version

Without being asked again, change the version everywhere the game shows it:

- the title screen: `PRINT "v<version>"` in `draw_title`, `draw\pictures.bm`;
- the manual: line 3 of `docs\CWS.DOC` ("Civil War Strategy Game version <version>");
- the quick reference: line 1 of `docs\CWSDOC.TXT`.

Then search for the old version to find any other place: `git grep -n "<old version>"` (leave out
`tests\out` and the changelog's older sections). Search the documents also for text that points at the
coming version, with `git grep -n -i` ("next release", "next version", "not yet released"), and fix it
(user, 2026-12-12).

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

Start `play.py check` in the background as soon as sections 2 and 3 are done, and keep working while it
runs: draft the release notes of section 7.2 from the changelog. Only recording scripts again and the
commit wait for its result (user, 2026-12-12).

Then give the user the files to stage and a commit message ("Release version <version>"). Read
`git status --short` and `git diff --cached` before writing it.

## 5. The pull request and the build on GitHub

The release goes into `main` through a pull request, as 1.8 did (#32) (user, 2026-12-12). After the user
commits and pushes the branch:

1. `git fetch origin`. If `origin/main` has commits the branch lacks, check for conflicts first
   (`git merge-tree --write-tree HEAD origin/main`), then merge `origin/main` into the branch. A conflict
   is resolved by reading both sides; marking a file resolved is `git add`, which needs the user's yes in
   the permission prompt. Push.
2. `Build` runs only on a push to `main`, so a pull request gets no CI. Start it on the branch by hand
   (`gh workflow run build.yml --ref <branch>`) and watch it in the background. When step 1 brought in
   commits from `main`, this build is the only test of the merged code: section 4 ran before them.
3. Open the pull request with `gh pr create --base main`. Its description says what the release brings
   (from the version's section of `CHANGELOG.md`), the QB64Rust release it is built with, and the steps
   still to come. No Claude attribution.
4. The branch's build must pass before the merge. Never merge the pull request without the user's word.

While a build runs, keep working: finish the release notes. The merge, the download of the artifact
and section 6 wait for it.

After the user merges the pull request into `main`:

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

1. **The tag** on the commit the merge made on `main`, once its build passed. It is annotated, as 1.61's
   and QB64Rust's tags are (user, 2026-12-12):
   `git tag -a v<version> -m "Civil War Strategy <version>" <commit>`, then
   `git push origin v<version>`.
2. **The notes**: write them from the version's section of `CHANGELOG.md`, short, for players. Name
   the QB64Rust release the game was built with. Show them to the user before publishing.
3. **The release**:
   `gh release create v<version> <zip> --title "Civil War Strategy Game <version>" --notes-file <notes>`.
   It becomes the "Latest" release.
4. **Check it**: `gh release view v<version>` shows the zip and the notes, and `gh release list`
   marks it "Latest".
