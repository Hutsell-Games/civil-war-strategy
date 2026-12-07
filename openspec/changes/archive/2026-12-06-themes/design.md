## Context

How the game looks now, and where the code says so (read 2026-12-06, branch `use-enums`):

- **The screen.** `window_open` (`cws.bas`) makes a 1280 by 960 image in the 16 colors of
  SCREEN 12. `screen_show` (`ui\screen.bm`) maps the DOS game's 640 by 480 coordinates onto it,
  so lines are one pixel thin. **This stays under every theme** (user, 2026-12-06).
- **The font.** `window_open` loads `graphics\TERMINUS.TTF` at 32 pixels for the screen's text
  and at 16 for the cities' names. Until `4ae8a11` the text was in the built-in VGA font of
  SCREEN 12, 8 by 16 pixels.
- **City names.** `draw_city_names` (`draw\map.bm`) prints them in Terminus, in small letters,
  with an outline, moved aside where they would cross a mark (`city_name_place`). The tuning
  knob `map_name_style` picks one of three looks; the default is white letters in a black
  outline, and light cyan for a port. Until `4ae8a11` the names were capitals of the game's own
  strokes (`map_font$()`), black, and light green for a port, each letter at a fixed place from
  its city. `draw_map_letter` still draws such letters at the DOS game's weight, for the
  COMMERCE box.
- **Colors.** `cws.bi` names 15 of the 16 colors (`COLOR_BLACK` to `COLOR_WHITE`). The code uses
  those names 191 times in 26 files. `game\colors.bm` already gives the sides' colors through
  four functions. The map, the ships, the cannon and the victory screens use literal numbers:
  about 1,100 `LINE`, `CIRCLE`, `PSET`, `DRAW` and `COLOR` statements, most of them in
  `draw\ships.bm` (351), `draw\map.bm` (263) and `game\victory_screens.bm` (216).
- **Settings.** `CWS.CFG` is one line of 17 numbers (`CONFIG_FIELDS`). The Display menu holds
  four speeds and "Reg Color" or "Alt Color" (`opt_alt_colors`, which is not saved).
- **The tuning files.** `tools\tuning\knobs.txt` lists each knob with its default and range.
  `make_knobs.py` writes the variables, the setter and `scenarios\TUNING.DAT` from it.
  `tuning_read` (`io\tuning_file.bm`) reads `name = value` lines and reports an error with the
  file and the line.
- **The tests.** 44 scripts compare a hash of the screen at each checkpoint with a recorded one
  (`tests\play.py`).

The user's answers of 2026-12-06 that this design follows:

- "Original" is the look before the font became a modern font and before the color of the
  cities' names changed. It is not the DOS game's screen size.
- The themes are named `modern` and `original`.
- Roles are part of this change.
- A theme may carry a font file of its own.
- A theme may carry pictures of its own: `original` does not go back to the old pictures, but
  `modern` may get new ones later.

## Goals / Non-Goals

**Goals:**

- A person changes the game's look by editing a text file, without building the game.
- Two themes ship: the look of today, and the look before the font and the names changed.
- The player picks a theme in the game, and the choice lasts.
- The `modern` theme changes no pixel, so the recorded scripts stay as they are.
- A wrong theme file gives a message with the file and the line, never a wrong screen.

**Non-Goals:**

- The screen's size and the weight of its lines. Both are the same under every theme.
- New pictures for either theme, a theme's own sounds, or new layouts.
- Roles for the drawn pictures (ships, cannon, victory screens).

## Decisions

### D1. A theme is a folder, listed in `themes\THEMES.LST`

`themes\modern\THEME.DAT` and `themes\original\THEME.DAT`, with `themes\THEMES.LST` naming the
folders and the name each shows in the menu. This is how `scenarios\` works, so the code that
reads the list and builds the menu follows `load_scenario_list` and `menu_scenario`.

The other way is one file a theme, `themes\modern.dat`, found by listing the folder. A folder
gives a theme a place for a font of its own. A list file gives the menu its order and its
names, and avoids listing a folder, which the page build cannot do the same way.

### D2. `THEME.DAT` uses the tuning files' syntax, with typed values

A line is `name = value`, and `;` starts a comment. A value is a whole number, a color
(`rrggbb` in hexadecimal for the palette, a number 0 to 15 or a color's name for a role), a
file's name, or a word from a short list (`strokes`, `printed`). `tuning_read` accepts only
numbers, so the theme gets a reader of its own, `io\theme_file.bm`. It shares the line handling
that is already in `io\text.bm` (`text_read_line$`, `text_key_value`, `text_line_error$`).

Each theme is read on top of the built-in defaults, which are the `modern` look. So
`original\THEME.DAT` holds only the lines that differ, and a theme written for an older version
of the game still loads when the game gains a value.

### D3. The values come from one list, as the knobs do

`tools\theme\values.txt` has a line for each value: its name, its kind, its default, and what
it is. `tools\theme\make_theme.py` writes `io\theme_values.bi`, `io\theme_values.bm` (the
defaults and the setter, one `CASE` a name) and `themes\modern\THEME.DAT`, with every value and
its comment. So `modern\THEME.DAT` is the documentation a theme's author reads, as
`scenarios\TUNING.DAT` is for the knobs.

`make_knobs.py` is not stretched to do both. The knobs are numbers with ranges and relations
and are kept in saved games; a theme's values are of several kinds and are kept nowhere. What
the two tools share is small.

### D4. What a theme sets

Three groups, built in this order. Each is useful without the next.

1. **Text.**
   - `font`: a font file, looked for in the theme's folder and then in `graphics\`. The default
     is `TERMINUS.TTF`. The game loads it at 32 pixels for the screen's text, in cells of 16 by
     32, and at 16 for printed city names.
   - `city_names`: `printed` (today's small letters in the font, placed clear of marks) or
     `strokes` (capitals of the game's own strokes at their fixed places, drawn at the DOS
     game's weight by `draw_map_letter`).
   - `city_name_outline`: `outline`, `cleared` (the land cleared under the name) or `none`. It
     covers what `map_name_style` picks today. `strokes` has no outline.
   - The names' colors are roles: `city_name`, `port_name` and `city_name_outline_color`.
2. **Palette.** `palette_0` to `palette_15`, each `rrggbb`. The defaults are the colors of
   SCREEN 12.
3. **Roles.** A name for each part of the screen that has one color by intent, with a color
   number as its value. Each default is the number the code used before themes. The survey of
   task 4.1 found 196 places that set a color: 47 menu settings, the 7 of `game\colors.bm`, and
   about 140 others. It fixed this list (user, 2026-12-06):
   - the sides: `union`, `rebel`, `union_bright`, `rebel_bright`, `union_panel`, `rebel_panel`,
     `neutral_city` (`game\colors.bm`). Two places took the other side's panel color as
     `8 - side_color`, which holds only for blue and gray; they call `side_panel_color`;
   - the map: the cities' names, `city_name`, `port_name` and `city_name_outline_color`;
   - the menus, three kinds with a frame and a highlight each: `menu` and `menu_highlight` (red
     and light cyan: the main menu and every menu in its style), `menu_pick` and
     `menu_pick_highlight` (cyan and white: picking an army, a city, a leader or where to go),
     `menu_dialog` and `menu_dialog_highlight` (magenta and white: the title menu, the
     scenarios, Quit, Supply, Random Events);
   - the messages: `message` (light cyan), `prompt` (yellow), `warning` (light red), `emphasis`
     (white) and `alert_box` (red).

   **The map's land, sea, rivers and borders have no roles; the palette colors them.** The code
   reads these numbers back: `paint_fill` fills up to a border of color 10, and
   `map_color_under` counts pixels of 1 (sea) and 2 (land) to clear the ground under a name. A
   theme that gave the land the sea's number would break both. `palette_1`, `palette_2` and
   `palette_10` change their look safely.

   **Six menu colors stay fixed**: the light blue frame of building a ship, the dark gray menu
   at the game's end and the white highlight of its red one, and the highlights light green (a
   move's To), light magenta (Retreat) and yellow (a naval battle, Victory Conditions). They are
   used once each; a role can be added later with a line in `values.txt`. The drawn pictures
   (the ships, the cannon, the victory screens, the title's box) have no roles either.

### D5. The `original` theme

`themes\original\THEME.DAT` sets:

- `font = VGA16.TTF`, a font file in the theme's folder;
- `city_names = strokes`;
- `city_name = black` and `port_name = light green`, as the code before `4ae8a11` drew them.

The VGA font needs a file. Before `4ae8a11` the text was in the built-in font of SCREEN 12,
8 by 16 pixels, and the screen's text cells are now 16 by 32. QB64Rust has no built-in font of
that size for a graphics screen (`docs\reference\entries\_font.md` in QB64Rust: fonts 8, 14 and
16, and the double-width fonts 9, 15 and 17 on a text screen only). Printing through a hidden
small screen and copying it at twice the size would mean changing every `PRINT` of the game.

So the game gets a TrueType file made from the built-in font itself, by a tool of this repo,
`tools\theme\make_vga_font.py`:

1. A small BASIC program, `tools\theme\dump_font.bas`, built with QB64Rust, prints each of the
   256 characters in `_FONT 16` on a graphics screen and writes the pixels it reads back with
   `POINT` to a text file.
2. The Python tool turns each lit pixel into a square of the outline, on a grid where 16 rows
   are the font's height, and writes `themes\original\VGA16.TTF` with fontTools.
3. The `.ttf` file is committed. The build and the player need neither the tool nor fontTools.

Loaded at 32 pixels, each of the font's pixels is then a block of 2 by 2, the same pixels as
the built-in font drawn at twice the size. Task 2.1 checks that before anything is built on it.

The font's pixels are QB64pe's: libqb fills its 8 by 16 font from `file_chrset16_raw`
(`libqb.cpp`, line 26163 in QB64Rust's copy), under QB64-PE's MIT license for the runtime. The
game is already built with that runtime, under the same license. The design of those
characters goes back to IBM's VGA. US copyright law does not protect a typeface as a design
(37 CFR 202.1(e), "typeface as typeface"); the Copyright Office is quoted as treating a bitmap
font the same way, though that statement was read second hand. fontTools is under the MIT
license (its README on GitHub and its documentation).

The other way is "Px437 IBM VGA 8x16" from The Ultimate Oldschool PC Font Pack by VileR
(int10h.org), a remake of the same font. Two listings give its license as Creative Commons
Attribution-ShareAlike 4.0; its own license text was not read. Question 1 compares the two.

"Alt Color" changed the stroke names' color to gray before `4ae8a11`. That comes back with
`strokes`: under "Alt Color" a name that would be black is gray.

### D6. The choice is the 18th field of `CWS.CFG`, set in the Display menu

`config_write` adds the theme's folder name, as a quoted string, after the 17 numbers.
`config_read` takes an old file of 17 fields as it is and uses the first theme of the list. A
name that the list does not hold also gives the first theme.

The Display menu gets a row "Theme", which opens a menu of the themes. Picking one reads its
file, loads its font, sets the palette and draws the screen again. A theme is the player's
choice, not the game's: it is not in a saved game and not in a scenario.

`CWS.CFG` is written only by Save and New Game today (`config_write_totals` writes the battle
totals alone). A theme picked and not saved would be lost at Quit. So picking a theme writes
its field at once, the way `config_write_totals` writes its four.

### D7. A wrong theme file

At startup, a `THEME.DAT` with a line that cannot be read stops the game with the message, as
`stop_on_load_error` does for the font. Picked from the menu, the same file gives the message on
the bottom line and the theme in use stays. A font file that is missing or cannot be loaded is
such an error. A missing `themes\THEMES.LST` or an empty one stops the game at startup: the
build always ships it.

### D8. Tests

- **`modern` changes nothing.** `tests\data\CWS.CFG` has 17 fields, so every script runs under
  the first theme, `modern`. All scripts pass without `record`, apart from those that show the
  Display menu's new row. This is the check of each task group.
- **`original`.** A script names its theme in its header, `#! theme original`, which `play.py`
  passes as `CWS_THEME`, read only under a script, as `CWS_TUNING` is. Three scripts are
  recorded under it: the title and a first turn with the map, a battle, and the reports.
- **`original` by eye.** The recorded screens show that the theme does not change by accident,
  not that it is right. Before recording, the user looks at PNGs of its screens
  (`play.py explore`).
- **The reader.** Unit tests in `tests\rules_test.bas` for each kind of value and each error,
  and `tests\test_theme.py` checks that `modern\THEME.DAT` and `io\theme_values.bm` are what
  `make_theme.py` writes, as `tests\test_tuning.py` does for the knobs.
- **Picking a theme.** One script picks `original` in the Display menu and comes back to
  `modern`.
- **Layers.** `rules\` and `ai\` read no theme value; `tests\test_layers.py` gains that check.

### D9. `map_name_style` leaves the knobs

Its line leaves `tools\tuning\knobs.txt`, and `make_knobs.py` writes the knob files again. A
saved game that lists `map_name_style=1` still loads: `tuning_apply_list` passes over a knob it
does not know. Its three looks are the theme's `city_name_outline` with the names' color roles:

| `map_name_style` | `city_name_outline` | `city_name` | `port_name` | outline's color |
|---|---|---|---|---|
| 1 | `outline` | black | blue | white |
| 2 (default) | `outline` | white | light cyan | black |
| 3 | `cleared` | black | white | the land's or the sea's |

### D10. A picture in the theme's folder wins over `graphics\`

`load_picture` (`draw\pictures.bm`) looks for the file in the theme's folder first, then in
`graphics\`. This covers the ten pictures: `CWSICON.PNG`, `FACE1.PNG` to `FACE5.PNG`,
`FORT0.PNG` to `FORT2.PNG` and `MTN.PNG`. Neither theme ships a picture now, so no screen
changes. A replacement must have the size of the one it replaces and the 16 colors of
SCREEN 12; the game does not check either. The window's icon, `graphics\cws.ico`, is set when
the program is built and stays the same under every theme.

## Risks / Trade-offs

- **A role given the wrong color changes a recorded screen.** → Each role's default is the
  number the code has today, and the scripts run after each file is converted.
- **A palette can make two roles the same color**, so a menu's highlight cannot be seen. → The
  game does not check this. `modern\THEME.DAT` says so in its comments.
- **A font of another shape.** A font that does not fit cells of 16 by 32 would break every
  screen's layout. → The game asks for a monospace font at 32 pixels and refuses a theme whose
  font gives another cell size.
- **The VGA font file may not render as the VGA font's pixels** at 32 pixels in QB64Rust's
  font renderer: smoothing or hinting could blur the squares' edges. → Task 2.1 checks it
  before anything is built on it, pixel for pixel against `_FONT 16` drawn at twice the size.
  If it fails, the task stops and asks.
- **The page build.** A build that copies the data folders by name and leaves out `themes\`
  gives a game with no list of themes. → The game stops with a clear message. The game's own
  builds copy `themes\`: `qb64rust.toml`, `build.yml` and `play.py`, whose wasm run is the page.
  `pretzel-wargames` has no page build since `a758b7f` ("removing individual games for time
  being"), so task 5.4 had nothing to change there (2026-12-06).

## Migration Plan

Each task group ends with the scripts passing, so each can be committed alone.

1. The list, the reader, the generated values, and the choice in `CWS.CFG` and the Display
   menu. Two themes exist and differ in nothing yet.
2. Text: `font` and the cities' names. `original` now has its look.
3. Palette.
4. Roles, a file at a time.
5. Documents.

An old `CWS.CFG` works as it is. Rolling back is reverting the commits: a `CWS.CFG` with 18
fields is read by the older game, which takes its 17 and leaves the last.

## Open Questions

1. **The VGA font: make it from the built-in font, or ship VileR's remake?** (D5.)
   - Pragmatic engineer: make it. The tool is about 100 lines and a short BASIC program, and
     it is written once.
   - QB64 engineer: make it. Its pixels are the ones the game drew before `4ae8a11`, because
     they come from the same runtime. A remake is close, but nothing guarantees it is the same.
   - Compiler engineer and Rust engineer: no view; no compiler change is needed.
   - Test engineer: make it. Task 2.1 can then compare it with `_FONT 16` and expect no pixel
     to differ.
   - A person who checks licenses (added because this is a license question): make it. It
     stays under the MIT terms the game is already built under, and needs no Creative Commons
     attribution or share-alike notice beside the game.
   - **Recommendation: make it** (`tools\theme\make_vga_font.py`).
2. **Does "Reg Color / Alt Color" stay a setting?** It is in Hutsell's DOS source
   (`CWSTRAT.BAS` line 492 of the first commit, `5d75791`), not something the port added.
   **Recommendation: leave it a setting**, working under every theme, with the gray names back
   under `strokes` (D5).
