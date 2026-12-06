## Why

The game has one look, and it is written into the code. Since the commit "Double the screen"
(`4ae8a11`, 2026-11-28) its text is in Terminus Bold, and the cities' names are printed in that
font, white in a black outline. Before, the text was in the VGA font of the DOS game, and the
names were the DOS game's stroke capitals, in black. That look can no longer be had. A player
who wants it, or wants other colors, has to change the code.

The tuning files already show the pattern for the game's balance: a text file of `name = value`
lines that a person edits without building the game. This change does the same for the look.

## What Changes

- A **theme** is a folder of `themes\`, with a `THEME.DAT` of `name = value` lines in the syntax
  of the tuning files. `themes\THEMES.LST` lists the themes, as `scenarios\SCENARIOS.LST` lists
  the maps.
- Two themes ship: `modern`, the look the game has now, and `original`, the look before the font
  and the cities' names changed. A person adds a theme by copying a folder and adding a line to
  the list.
- A theme sets three kinds of things in its `THEME.DAT`:
  - **the text**: the font of the screen's text, and how the cities' names are drawn (stroke
    capitals or printed, and in which colors);
  - **the palette**: the red, green and blue of each of the 16 colors;
  - **the roles**: which of the 16 colors a part of the screen uses, such as the Union's color,
    a menu's frame and its highlighted row. The land and the sea follow the palette.
- A theme may bring a font file of its own, in its folder.
- A picture file in a theme's folder is drawn in place of the one of the same name in
  `graphics\`. Neither theme ships pictures of its own yet; `modern` may get new ones later.
- The player picks the theme in the Utility menu, under Display. The choice is kept in `CWS.CFG`
  and applies at once.
- A line the game cannot read stops with a message that names the file and the line, as a tuning
  file's does.
- The tuning knob `map_name_style` goes away: the cities' names belong to the theme. A saved game
  that holds the knob still loads, since a knob the game no longer knows is passed over.
- The `modern` theme changes no pixel: the recorded scripts pass without being recorded again.

Not in this change:

- **The screen's size.** It stays 1280 by 960 with thin lines under every theme (user,
  2026-12-06). A theme does not bring back the DOS game's 640 by 480.
- New pictures for either theme, and a theme's own sounds or tunes.
- New colors for the drawn pictures: the ships, the cannon and the victory screens keep their
  color numbers, and follow a theme only through its palette.
- The Display menu's "Reg Color" and "Alt Color", and the Graphics setting. Both stay settings.
- A theme chosen by a scenario.

## Capabilities

### New Capabilities

- `themes`: the theme folders and their list, the `THEME.DAT` file and its errors, what a theme
  can set, the two themes that ship, and how the player picks one and where the choice is kept.

### Modified Capabilities

None. This repo has no specs yet; `themes` is its first.

## Impact

- **New files**: `themes\THEMES.LST`, `themes\modern\THEME.DAT`, `themes\original\THEME.DAT`, a
  VGA font file in `themes\original\` with the tool that makes it, `io\theme_file.bm` (the reader),
  `io\theme_values.bi` and `io\theme_values.bm` (written by a tool, as `io\tuning_knobs.bm` is),
  `tools\theme\values.txt` and `tools\theme\make_theme.py`.
- **Changed code**: `window_open` (`cws.bas`), `draw_city_names` (`draw\map.bm`), `load_picture` (`draw\pictures.bm`),
  `game\colors.bm`, `config_read` and `config_write` (`io\files.bm`), `menu_option_display`
  (`ui\options.bm`), and each place that names a color a role replaces (191 uses of `COLOR_*` in
  26 files, and the literal color numbers of the map).
- **Data and builds**: `CWS.CFG` gains an 18th field. `themes` joins `[build]` `copy` in
  `qb64rust.toml`, `DATA_FOLDERS` in `tests\play.py`, and the artifact of
  `.github\workflows\build.yml`. `pretzel-wargames` has no page build to change since its commit
  `a758b7f`.
- **Tests**: unit tests of the reader in `tests\rules_test.bas`, a `tests\test_theme.py` beside
  `tests\test_tuning.py`, a script that picks a theme, and scripts recorded under `original`.
- **Documents**: `README.md`, `CHANGELOG.md`, `docs\CWS.DOC` (the Utility menu),
  `docs\file-layout.md`, `docs\devnotes.md`, and `tools\tuning\knobs.txt`.
