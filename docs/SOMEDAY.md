# Someday

Ideas for the QB64 port that may be worth doing, but are not planned. Open work that is planned is in
[../TODO.md](../TODO.md).

## Bad saves and settings files stop the program

A missing or cut-short save (`cws<n>.sav`) or `CWS.CFG` stops the game with a runtime error. It does
not show a message. This was item 6 and the open part of item 7 of the code smells review of
2026-11-26 (finished items: `archived\devnotes-completed.md`), moved here on 2026-11-27 (user,
2026-11-27). The plan below came from a pragmatic engineer's review on 2026-11-27. It is not a
priority yet (user, 2026-11-27). It can be built without changing how the game plays, so the
recorded screens stay the same.

`load_game` (`io\files.bm`) returns a `problem$` only for a save of a scenario that is not in
`SCENARIOS.LST`. An empty or cut-short `cws<n>.sav` gives a runtime error (Input past end of file)
in the middle of the load. By then the load has changed part of the game, so an `ON ERROR` alone
would leave a game half loaded. This was a `TODO.md` entry, found on 2026-11-24 in a review of
`ui\files.bm`, and moved here on 2026-11-27 (user, 2026-11-27).

The files the game writes on the player's machine are the risk. The files that ship with the game
(`SCENARIOS.LST`, `CWS.INI`, `CWSLEAD.DAT`, `CITIES.GRD`) only break with a broken install or a
scenario being edited, and stopping there is acceptable. At most, a check at startup could show one
plain message when one of them is missing.

1. **Keep a save from being cut short.** `save_game` opens the save itself for output
   (`io\files.bm`), which empties the old save before the new one is written. A crash or a full disk
   then loses both. Write to a temporary file, then `KILL` the old save and `NAME` the new one, as
   `history_start` already does.
2. **Fall back to the defaults for `CWS.CFG`.** `config_read` is one `INPUT #` and then range
   checks. When the file is missing or short, take the defaults and write the file again.
3. **Check a save before loading it.** Read it one field per `INPUT #` into a string array, with an
   `EOF` check before each. Check the count, then set the game's values from the array. Nothing in
   the game changes until the whole file is known to be good. The count also tells which format the
   save has. It replaces the `IF NOT EOF(1)` tests by which `load_game` now decides which fields
   a save holds. A save has no version number, and still writes a field named `unused`.
   - The count is not one number. `done_count`, the count of events that have happened, comes in
     the middle of the file, so the length of a save depends on a value read from it. The four
     formats (none of the later fields; victory rules and events; then tuning; then battle
     totals) are told apart by reading the fields in order. A version line after the scenario
     line would end the guessing for new saves; old saves still need the walk.
   - This also splits `load_game`: about 60 of its 130 lines read the file, and the rest set
     things up after the load. Item 12 of `code-smells-review.md` (the field list written twice)
     is folded into this step.
   - `tests\make_save.py` writes a save by hand, so a change of the format changes it too.
4. **Stop `load_game` working around `config_read`.** `load_game` keeps the battle totals of all
   games aside while it calls `config_read`, and puts them back after, because `config_read` reads
   more than this caller needs.

The older readers in `io\files.bm` do not return an error's text, as the newer `io\events_file.bm`
and `io\tuning_file.bm` do. Making them alike is not worth doing for its own sake.

Not checked yet:

- That a one-field `INPUT #` after an `EOF` check never stops on a cut-short file. The measured case
  (2026-11-26) was one `INPUT #` of several variables. A test with a cut-short save must show it.
- That `VAL` of a field read as a string gives the same number as `INPUT #` into a number. The saves
  are written by `WRITE #`, so the values are plain. A test should load every recorded save both
  ways.

Not covered: `save_game` stops on its `OPEN` when the folder is read-only. It needs a design of its
own.

## Cosmetic effects draw from the game's dice

Two effects call the same `RND` as the rules. So the Sound and Graphics settings change the
battles, events and computer moves that come after them. This was item 1 of the code smells
review of 2026-11-26, moved here on 2026-11-27 (user, 2026-11-27).

- **The explosion's sound** (`draw_map_marker`, `draw\map.bm`) draws `RND` only when
  `opt_sound >= SOUND_EFFECTS`. It sits in loops of 3 by 7, so one explosion draws 21 numbers with
  the sound on and none with it off. The comment there says this keeps the original's behavior.
- **The schooner's sparks** (`draw_schooner`, `draw\ships.bm`) draw `RND` four times.
  `draw_schooner` runs only from `draw_fleet_sailing`, with `opt_graphics >= GRAPHICS_FULL` and a
  schooner as the lead ship. `draw_ironclad` draws none.

A normal game seeds with `RANDOMIZE TIMER`, so it cannot be replayed anyway. A scripted run or a
replay from a seed also needs the player's Sound and Graphics settings. Scripts mute sound with
`PLAY "V0"` but leave `opt_sound` as it is, so the explosion still draws under a script.

A random stream of its own for effects would fix it. It is a gameplay change: it needs a row in
`rule-changes.md`, and every script whose run reaches an explosion or a schooner's picture needs
`record` again.

## A menu that returns a value, not a row

The menu code (`ui\menu.bm`) has one global menu. A caller fills `menu_text$()` and
`menu_item_count`, then calls `menu_select(kind, start_row)`, and reads the row chosen from the
global `menu_choice`. There are 37 calls. The design below is Claude's, from a talk with the user
on 2026-12-03 about item 8 of the code smells review of 2026-11-29. The user asked for it to be
kept here (user, 2026-12-03). No screen and no key would change.

```basic
CALL menu_begin("Commands")
CALL menu_add("Cancel", COMMANDS_CANCEL)
CALL menu_add_if("Fortify", COMMANDS_FORTIFY, fort_affordable(current_side))
picked = menu_pick(MenuPreview.None, MenuKeys.Map, start_on)
```

1. **A menu returns a value, never a row.** `menu_add` stores a value with each row, and
   `menu_pick` is a FUNCTION that returns it. The row to start on is named by its value too. The
   title menu already works so (`menu_add_row`, `menu_value()`). The row constants of `cws.bi`
   (`COMMANDS_*`, `UTILITY_*`, `FILES_*`, `SHIPS_*`, `MAIN_*`) stay, but stop being positions. A
   row can then be added, hidden or moved without a change to the code that handles the choice.
2. **Closed is a flag on the row, not its text.** Today a closed row is one whose text is `"-"`
   (`menu_entry$`, `menu_entry_closed`). With a flag, the menu draws the `"-"`, and "start on the
   first open row" is one function. It is written by hand in `menu_main`, `menu_navy_items` and
   `menu_files`. The menu can also say that a closed row was picked, so `menu_commands` need not
   test `fort_affordable` once for the row and again to refuse it.
3. **`kind` becomes two enums.** One says what is shown beside the highlighted row: a city's
   box, an army's numbers, a pointer, the faces. The other says which keys work: F3 and F4, F7,
   or none.
4. **`MENU_RAW_KEYS` leaves the menu.** It picks no row. It is a pager for reports that uses the
   menu's drawing, and would be a SUB of its own.

Steps 1 and 2 give most of the gain, and can be built first.

What stays: the menu is filled again on each pass of a menu's loop, the choice is handled by
`SELECT CASE`, and a value is a number. One menu serves commands, cities and armies, so its value
cannot be one enum.

What needs care: some behavior is held in row numbers. The Commands menu comes back on row 2
after Capital, as the DOS game did (`ui\orders.bm`). The Ships menu starts on Sail when Build and
Attack are both closed (`menu_navy_items`). Each must be kept on purpose. The 49 scripts record
them, so a mistake fails a script.

## New pictures for the modern theme

The modern theme draws the DOS game's pictures (`graphics\*.PNG`: the mountains, the faces, the forts, the
icon) at twice their size. A picture file in `themes\modern\` of the same name would be drawn in place of
the one in `graphics\` (`graphic_file$`, `io\theme_file.bm`), so `modern` could have pictures of its own
while `original` keeps the DOS game's. A new picture must be of the same size and in the 16 colors, as the
header of `themes\modern\THEME.DAT` says (the user, 2026-12-06:
"eventually modern might have different ones"). The scripts that show the picture are recorded again.

## A theme's own sounds

A theme sets how the game looks, not how it sounds. The tunes are `PLAY` strings in `game\tunes.bm` and
the effects are `SOUND` calls. A theme could name its own tunes, such as a value per tune in `THEME.DAT`
holding a `PLAY` string, read as a theme's other values are. Not asked for; it would need a decision on
which sounds a theme may change.
1. **Stop phase 11 here and use Wars of Napoleon as the second war.** This answers the plan's
   open question 3.
   - Phase 11's test is "a second war is made by replacing `game\` and `scenarios\`". The real
     second war fails that test whatever steps 1 to 3 do: its strategic game has nationalities
     (`newarmy(..., nat%)`), `disband`, `equip.dat` and a hand-off to tactical battles.
   - `pretzel-wargames`' `README.md` measured 60% of Wars of Napoleon's strategic lines word for
     word in Civil War Strategy, with 53 procedures of the same name (2026-11-10). That was
     before the renames, so the overlap is no longer visible by name.
   - The useful next step is to run this repo's `tools\refactor` rename tables over Wars of
     Napoleon and measure again. That shows the engine boundary instead of guessing it.

## Not worth doing

- **The map's line work as a data file** (the plan's open question 2): `draw_map` is 336 lines
  of order-dependent `DRAW` and `PAINT`, and Wars of Napoleon's map should set the format.
- **Phase 11 steps 1 and 3**: moving the flags, ships and 24 texts only moves text until the
  engine's shape is known.
- **Unit tests for `ai\` and `commands\`**: the scripts already run all but about 11 lines
  ([modernize-plan.md](modernize-plan.md), "Lines that no test runs").
