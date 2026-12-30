# Notes for coding agents

This repo is the QB64 port of W. R. Hutsell's Civil War Strategy Game. It is built with QB64Rust only,
from the repo beside it (`..\QB64Rust`). QB64pe cannot build it, since it uses QB64Rust's `ENUM`. The
original DOS source is on the branch `canonical-source` and is never changed.

## Where to look

- [README.md](README.md): how to build and run the game, and what its folders hold.
- [docs/file-layout.md](docs/file-layout.md): which file holds what, and the rule of each folder
  (`tests\test_layers.py` checks them).
- [docs/modernize-plan.md](docs/modernize-plan.md): the plan and its working rules.
- [TODO.md](TODO.md): open work. [docs/SOMEDAY.md](docs/SOMEDAY.md): ideas for later.
  [docs/NOT-DOING.md](docs/NOT-DOING.md): changes that were turned down.
- [tests/README.md](tests/README.md): the tests and how to run them.
- `openspec\`: changes that need a design.

## Build and test

```
qb64rust -x cws.bas                                   # writes build\cws.exe
python -m unittest discover -s tests -p "test_*.py"   # Python tests, folder rules, ASCII-only source
qb64rust test tests\rules_test.bas                    # unit tests
python tests\play.py check                            # whole-game scripts against the recorded screens
```

A change that alters a recorded screen fails `play.py check`. If the change was meant, record the
script again (`python tests\play.py record <name>`) and name it in the commit message.

## Rules

- **The user stages and commits.** Leave changes in the working tree and say which files to stage, with
  a commit message. No AI attribution in commit messages or releases.
- **Nothing private goes into the repo**: no full local paths, machine names, tokens or passwords.
- **Every source file is plain ASCII.** DOS characters are written as their codes, such as `CHR$(201)`.
- **Keep the records in the same change as the code:**
  - a gameplay-rule or AI change from the DOS game goes in [docs/rule-changes.md](docs/rule-changes.md);
  - interface and port details go in [docs/devnotes.md](docs/devnotes.md);
  - a change players notice goes under "Unreleased" at the top of [CHANGELOG.md](CHANGELOG.md). A
    released version's section is not changed.
- **Finished work moves to the archive**, `docs\archived\devnotes-completed.md`, as a section of that
  one file. A done `TODO.md` item is removed, not archived. The resolved items of
  `qb64-friction.md` have a file of their own, `docs\archived\qb64-friction-completed.md`.
- **A document says what is true now.** When a fact changes, rewrite the sentence that states it.
  Do not append "since <date>", "since then", "as of <date>" or "until <date>" notes beside the old
  text. What is no longer true moves to the archive. `CHANGELOG.md` and `rule-changes.md` are
  records of changes, so their history stays.
- **What the port finds about the compiler goes to QB64Rust**, not here: a bug, a test program, a
  divergence from QB64pe or QB 4.5.
- **The game's records stay here**, not in QB64Rust: its plans, decisions, status and to-do items.
- **Tests may run on the host.** `play.py` runs the game on a desktop of its own that is never shown.
  The game runs no `SHELL`, so no console window opens; keep it so, or hide any `SHELL` it gains.

## Releases

Follow the skill [.claude/skills/release/SKILL.md](.claude/skills/release/SKILL.md): the version, where
the game shows it, the changelog, the pinned QB64Rust commit, the tests, the build on GitHub, the zip,
and the tag and GitHub release. Pushing a tag and publishing a release are the user's steps.
