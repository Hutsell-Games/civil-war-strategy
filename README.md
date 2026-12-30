# W.R. Hutsell's Civil War Strategy Game
A strategic level, one or two player wargame simulating the American Civil War (1861-1865).

See the [changelog](CHANGELOG.md) for player-facing changes in the current port and earlier releases.

## This branch: the QB64 port
W.R. Hutsell wrote the game in Microsoft BASIC PDS 7.1 for DOS and gave the source to Dave Mackey. The
original source is kept unchanged on the branch `canonical-source`.

To compile on Windows:

```
qb64rust -x cws.bas
```

It writes `build\cws.exe`. On Linux the same command builds a native executable, `build/cws`.

The build is not committed (`.gitignore`). It takes the name of the DOS program, `CWS.EXE`. A GitHub Actions
workflow (`.github\workflows\build.yml`) builds the game too. It runs on each
merge into `main`, and by hand once it is on `main` (Actions, Build, Run workflow). Its artifact
`civil-war-strategy` holds the game with its data files, ready to play. The workflow then runs the tests
(Python tests and unit tests on Windows, the whole-game scripts on Linux, natively and in the wasm build).

Run the program in `build`, as Run in VS Code does. Each build copies the game's data files there
(`[build]` `copy` in `qb64rust.toml`): `CWS.CFG`, `HISCORE.CWS`, `graphics`, `scenarios` and `themes`. A file is
copied when the copy in `build` is missing or older, so an edit of a map or of `scenarios\TUNING.DAT`
in the repo reaches the next build. The settings and Hall of Fame the game rewrites in `build` are kept,
and so are its saved games and history files. So playing never changes the repo's `CWS.CFG`,
`HISCORE.CWS` or saved games. Delete `build` to start again from the repo's files.

The program reads its pictures from `graphics` and its map, setup, leaders and special events from
`scenarios`, and the tuning knobs for playtesting from `scenarios\TUNING.DAT`, which says how to use
them. Each map is a folder of `scenarios`: `standard` and `alternate`. How the game looks comes from
`themes`: each theme is a folder with a `THEME.DAT` of its font, its colors and how the map's names
are drawn, listed in `themes\THEMES.LST`. The game comes with `modern`, the default, and `original`,
the DOS game's VGA font and capitals. A player picks one in the Utility menu, under Display, then
Theme. `themes\modern\THEME.DAT` says what each value does, and `tools\theme\README.md` how the
files are made.

The screen is 1280 by 960, twice the DOS game's 640 by 480, with its text in Terminus Bold
in the modern theme (`graphics\TERMINUS.TTF`, under the SIL Open Font License in `graphics\TERMINUS-OFL.TXT`). The window
opens at that size, or as large as fits on a smaller desktop (`window_open`, `cws.bas`). It can be
resized: drag its edge and the screen is scaled to fill it (`$RESIZE:SMOOTH`). Alt+Enter switches to
full screen and back.

F1 at a menu shows the quick help, [docs/CWSDOC.TXT](docs/CWSDOC.TXT), and the full manual is
[docs/CWS.DOC](docs/CWS.DOC).

The tests are described in [tests/README.md](tests/README.md). Work still to do is in [TODO.md](TODO.md), and
ideas for later in [docs/SOMEDAY.md](docs/SOMEDAY.md). Changes that were turned down are in
[docs/NOT-DOING.md](docs/NOT-DOING.md).

The original documentation of the game is in `docs`: the manual `CWS.DOC`. The DOS game's release notes (its `README.1ST`) are in [CHANGELOG.md](CHANGELOG.md).
The notes on the port are in [docs/devnotes.md](docs/devnotes.md).
The permanent record of gameplay-rule and AI changes from the canonical DOS game is
[docs/rule-changes.md](docs/rule-changes.md).
