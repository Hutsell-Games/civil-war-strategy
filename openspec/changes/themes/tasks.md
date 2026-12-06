Each group ends with `python tests\play.py check` passing on all scripts without `record`,
apart from the scripts a task names. Each group can be committed alone.

## 1. The list, the reader and the choice

- [x] 1.1 Write `tools\theme\values.txt` with the first values (`font`, `city_names`)
      and `tools\theme\make_theme.py`, which writes `io\theme_values.bi`, `io\theme_values.bm`
      and `themes\modern\THEME.DAT`
- [x] 1.2 Write `io\theme_file.bm`: read `themes\THEMES.LST`, read a `THEME.DAT` on top of the
      defaults, and report an error with its file and line (`io\text.bm`'s helpers)
- [x] 1.3 Add `themes\THEMES.LST`, and `themes\original\THEME.DAT` with no lines yet
- [x] 1.4 Add the theme's name as the 18th field of `CWS.CFG` (`config_read`, `config_write`,
      `CONFIG_FIELDS`), with a write of that field alone when a theme is picked; an old file and
      an unknown name give the first theme
- [x] 1.5 Read `CWS_THEME` under a script, and give `play.py` the header `#! theme <name>`
- [x] 1.6 Add the "Theme" row and the Theme menu to `menu_option_display` (`ui\options.bm`);
      record again the scripts that show the Display menu
- [x] 1.7 Load the theme in `cws.bas` before `window_open`, and stop on its error
- [x] 1.8 Add `themes` to `[build]` `copy` in `qb64rust.toml`, to `DATA_FOLDERS` in
      `tests\play.py`, and to the artifact of `.github\workflows\build.yml`
- [x] 1.9 Unit tests in `tests\rules_test.bas`: each kind of value, each error, the list, the
      18th field with an old file; `tests\test_theme.py` checks that the written files are
      what `make_theme.py` writes
- [x] 1.10 `tests\test_layers.py`: `rules\` and `ai\` read no theme value

## 2. Text: the font, the cities' names and the original theme

- [x] 2.1 Make the VGA font: `tools\theme\dump_font.bas` writes the 256 characters of
      `_FONT 16` as pixels, and `tools\theme\make_vga_font.py` (fontTools) writes
      `themes\original\VGA16.TTF` from them. Check it before building on it: load it at 32
      pixels with `"MONOSPACE"` and compare a screen of all 256 characters with `_FONT 16`
      drawn at twice the size. No pixel may differ. Stop and ask the user if any does
- [x] 2.2 `window_open`: load the screen's font and the names' font from the theme's `font`,
      looked for in the theme's folder and then in `graphics\`; refuse a font whose cells are
      not 16 by 32
- [x] 2.3 `draw_city_names`: `city_names = printed` with `city_name_outline` and the roles
      `city_name`, `port_name` and `city_name_outline_color`, which give the three looks of
      `map_name_style` (the table of design D9)
- [x] 2.4 `city_names = strokes`: the capitals of `map_font$()` at their fixed places, as the
      code of `4ae8a11^` placed them, drawn with `draw_map_letter`; gray under "Alt Color"
- [x] 2.5 Remove `map_name_style` from `tools\tuning\knobs.txt` and run `make_knobs.py`
- [x] 2.6 Picking a theme frees the fonts in use, loads the new ones and draws the screen
      again
- [x] 2.7 Fill `themes\original\THEME.DAT`: `font = VGA16.TTF`, `city_names = strokes`,
      `city_name = black`, `port_name = light green`. Say in `tools\theme\README.md` how the
      font is made and where its pixels come from (QB64-PE's runtime, MIT)
- [x] 2.8 `load_picture` looks in the theme's folder first, then in `graphics\`; a unit test
      with a picture in a test theme's folder
- [x] 2.9 Show the user PNGs of `original` (`play.py explore`): the title, the map, a menu, a
      report, a battle
- [x] 2.10 Record three scripts under `original` (the title and a first turn, a battle, the
      reports) and one script that picks `original` in the menu and comes back

## 3. The palette

- [x] 3.1 Add `palette_0` to `palette_15` to `values.txt`, with the colors of SCREEN 12 as
      defaults, read from the screen so that they are the ones in use
- [x] 3.2 Apply the palette when the screen is made and when a theme is picked, to the screen
      and to each picture loaded
- [x] 3.3 Check the Hall of Fame's text screen, which has a palette of its own
- [x] 3.4 Unit tests of the `rrggbb` values and their errors; one script under a test theme
      with a changed palette, in `tests\data`

## 4. The roles

- [x] 4.1 Survey the 191 uses of `COLOR_*` and the map's literal colors, and fix the list of
      roles in `values.txt`: name, default, what it colors. Add the list to `design.md`
- [x] 4.2 The sides' roles in `game\colors.bm`
- [x] 4.3 The menus' roles: the 28 places that set `menu_color` and those that set
      `menu_highlight`
- [x] 4.4 The map's roles in `draw\map.bm` and `draw\icons.bm`
- [x] 4.5 The text roles in `ui\`, a file at a time, with the scripts run after each
- [x] 4.6 Unit tests: a role by number, by name, out of range; one script under the test theme
      with two roles changed

## 5. Documents and the other repo

- [x] 5.1 `README.md` (the data folders, the screen), `CHANGELOG.md`, `docs\CWS.DOC` (the
      Utility menu and a section on themes), `docs\CWSDOC.TXT` if it names the Display menu
- [x] 5.2 `docs\file-layout.md` (the new files), `docs\devnotes.md` (a new row for
      themes), `tests\README.md` (`#! theme`, the scripts under `original`)
- [x] 5.3 `TODO.md`: remove what this change settles; `docs\SOMEDAY.md`: new pictures for `modern`, and a theme's own sounds
- [x] 5.4 `pretzel-wargames`: pack `themes\` into the page build (a change in that repo, on
      its own branch). Nothing to change: the repo has no page build since `a758b7f`, and the
      game's own builds pack `themes\` (design, Risks)
- [ ] 5.5 `openspec validate themes`, then archive the change
