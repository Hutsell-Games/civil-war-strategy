# Developer notes: the QB64 port

The port starts from `canonical-source`, the BASIC PDS 7.1 source as W.R. Hutsell gave it. It first changed that
source as little as possible so that the game builds with QB64Rust and with QB64pe, and so that its SUBs can be
tested. Then the code was modernized: formatted, renamed and split by topic
([modernize-plan.md](modernize-plan.md)). The plan of the port was `docs\port-study.md` (QB64Rust's study 46 until 2026-11-06), now
a section of `docs\archived\devnotes-completed.md`. It follows the ports of World War 2
(`Hutsell-Games/world-war-2`) and Civil War Battleset (`Hutsell-Games/civil-war-battleset`), both on a branch
`qb64rust`, and the principles in QB64Rust's `docs\PORTING-PDS.md`, section 0.

Before this port, `main` held an earlier port of 2024, made for QB64pe: one merged source file, with the DOS
programs and their features removed. This port does not build on it. It takes four graphics lines from it
(item 8) and the text of the help program (item 6).

This port replaced the 2024 port on `main` on 2026-11-14 (user, 2026-11-14). The branch `old-main`
keeps `main` as it was before: commit `b02d2188115c7d9e5182696631d0f0372e947de3`. The build workflow
(`.github\workflows\build.yml`) runs on merges into `main` only (D8).

The permanent record of gameplay-rule and AI changes from `canonical-source` is
[rule-changes.md](rule-changes.md). This file holds the port's technical changes and their reasons.
What each step of the port found is in
`archived\devnotes-completed.md`.
The ongoing evidence for possible QB64Rust language and tooling improvements is in
[qb64-friction.md](qb64-friction.md), phase 11 step 5 of the modernization plan.

## Build

```
qb64rust -x cws.bas -o cws.exe
```

`cws.exe` is the name of the DOS program, which is on `canonical-source` only ("Files removed", below). The
build runs from this folder: it reads `CWS.CFG`, `HISCORE.CWS`, `graphics\` and `scenarios\` beside it.
`tests\play.py` copies these into a folder of its own for each run.

Two helper files are modules (QB64Rust's `MODULES` extension, a trial): `rules\numbers.bm` is module
`Numbers` and `io\text.bm` is module `Text`. `cws.bas` and `tests\rules_test.bas` import them, with
each name imported bare, so the other files call them as before. `text_without_bom$` is not exported.
The plain variables `numbers` (`io\events_file.bm`) and `text$` may keep the modules' names: only a
record, an enum or a name with a dot may not.

## Format

The source is laid out by QB64Rust's formatter, with the settings in `qb64rust.toml`: upper-case keywords,
four spaces a level, every IF a block IF, and one statement a line. Format an include file inside its
program, so that its names take the program's spelling and the rewrites apply:

```
qb64rust -y commands/army.bm --program cws.bas -o commands/army.bm
qb64rust -y cws.bas -o cws.bas
```

Format Document in VS Code does the same. `tests\rules_test.bas` is left packed: checked as a program it has
errors, because `qb64rust test` supplies its `Assert` SUBs, so the formatter does not rewrite it.

Every call of a SUB is written with `CALL` and parentheses: `CALL menu_add("Cancel", 0)`, and
`CALL game_new()` for a SUB without parameters (user, 2026-12-29). A FUNCTION is used in an expression,
without `CALL`. QB64Rust's `CALLPARENS` extension refuses `menu_add "Cancel", 0`; it does not ask for
`CALL`, nor for the empty parentheses.

A variable that is added to, subtracted from or multiplied is written with `+=`, `-=` or `*=` (QB64Rust's
`OPASSIGN` extension): `side_cash(side) -= cost_fort`. `t += v` means `t = t + (v)`. So a line stays long
where those parentheses would change its result, as `leader_rating(leader) - 3 + 6 * RND` in
`rules\setup.bm`, or could change how a sum of fractions rounds, as in `battle_strengths`.
`tests\test_compound_assignment.py` keeps the rule.

A loop's counter is declared in its `FOR` line (QB64Rust's `DIMINIT` extension):
`FOR army AS INTEGER = 1 TO MAX_ARMIES`. It is known only from there to its `NEXT`. So a counter keeps its `DIM`
where its SUB uses it outside its loops too, as `theme_rgb&` (`io\theme_file.bm`) reads `position` after an
`EXIT FOR`. `tests\test_loop_counters.py` keeps the rule. `tests\rules_test.bas` keeps its `DIM` lines.

Another variable is declared where it gets its first value, with the same extension:
`DIM scale AS INTEGER = size + 1`. The `DIM` stays plain, at the top of the SUB, in these cases:

- the first value is a blank start (0, `FALSE` or `""`), or it is replaced right after, as in the `IF` below it;
- the first value is given inside a loop, an `IF`, a `$IF` or a `SELECT CASE`;
- the first use is no assignment to it alone, as when a SUB fills the variable or a FUNCTION gives several results.

`tests\test_declare_with_value.py` keeps the rule.

In `rules\`, a procedure that works out values gives them as a FUNCTION's results, not through its parameters
(QB64Rust's `RETURNVALUE` extension): `winner, loser, rounds = battle_fight(3, 6, 1, 21)`.

- A FUNCTION gives its results by `RETURN` or by assigning to their names, never both.
- One without parameters that changes the game is called with `()`, so that it does not look like a variable:
  `month_over = turn_next_player()`.
- A SUB keeps a parameter that it both reads and changes, as `best_leaders_army` of `army_combine_add`, and an
  array that it fills, with its count.

The other folders still have SUBs that give results through parameters.

## What was changed from `canonical-source`, and why

1. **One program, instead of three linked modules.** QB64 builds one source file. `CWSTRAT2.BAS` and
   `CWSMENU.BAS` were renamed to `.BM` (with `git mv`) and are included at the end of `CWSTRAT.BAS`. Their headers
   were removed: `DEFINT A-Z`, their `DECLARE` lines and the include of `cws14.bi`. The main module already has
   `DEFINT A-Z` and the include, and QB64 does not need a `DECLARE` for a SUB the program defines.
2. **The 28 SUBs of `CWSTRAT.BAS` moved to `CWSTRAT1.BM`.** A test file can then include `CWS14.BI` and the `.BM`
   files and get every SUB without the main module's code. They moved unchanged: when they were moved,
   `CWSTRAT.BAS` and `CWSTRAT1.BM` put back together gave the original `CWSTRAT.BAS` byte for byte.
3. **Three `DIM SHARED` arrays moved to `CWS14.BI`**: `graphic` and `Ncap` from `CWSTRAT.BAS`, and `graft` from
   `CWSMENU.BAS`. They are the pictures' arrays. A test file needs them too, and QB64 wants a `DIM SHARED`
   before the SUBs that use it.
4. **`DIR$` is written in `QB64.BM`** with QB64's `_FILES$`. It is World War 2's. No call changed: all 10 calls
   pass an argument. Without it, both compilers read `DIR$("*.sav")` as an array.
5. **The title screen, the burning capital and the picture of Lincoln are pictures in `docs\`.** The DOS game
   ran three DOS programs that have no source: `SHELL "cwstitle.exe"` at its start, `SHELL "cityburn.exe"` when
   a capital falls (`burn`, only with full graphics), and `SHELL "abelinco.exe"` at the Emancipation
   Proclamation (`events`). 64-bit Windows cannot run them. The three `SHELL` lines are comments now. Run in
   DOSBox 0.74-3 on 2026-11-06, the programs drew [CWSTITLE.png](CWSTITLE.png), [CITYBURN.png](CITYBURN.png)
   and [ABELINCO.png](ABELINCO.png). Each waits for a key. The game's own title screen, with the two flags and
   the menu, still shows. `burn` still draws the map again, as it did after the picture.
6. **The help screens are a text file in `docs\`, and the game shows it at F1.** F1 at a menu ran
   `SHELL "cwsdoc.com"`: a text viewer made with TXT2COM that holds four topics of help. The text is
   [CWSDOC.TXT](CWSDOC.TXT), as `main` keeps it, and the full manual is [CWS.DOC](CWS.DOC). On 2026-11-06
   the port removed F1 and the "F1 = HELP" label, as `main` did (`77136ba`; user, 2026-11-06). On
   2026-11-28 the user asked for it back. `help_show` ([ui/help.bm](../ui/help.bm)) reads `docs/CWSDOC.TXT`
   (`HELP_FILE`) and shows it as `CWSDOC.COM` did: the list of topics first, F1 to F4 for a topic, F5 back
   to the game. It also takes Esc, and Up, Down, PgUp and PgDn for Getting Started, which is longer than
   the screen. F1 works at the menus that take F3 and F4, and the label is back at the top right. The
   build copies the file to `docs\` beside the game (`qb64rust.toml`), as the playable folder of
   `build.yml` already had it. The script `help` shows each page.
7. **Every `GOSUB` routine in a SUB ends by `RETURN`.** QB64 keeps one `GOSUB` stack for the whole program
   (`archived\devnotes-completed.md`, "The searches", section 2). Two routines could leave their SUB:
   - `crsr` in `menu` (`CWSMENU.BM`): Esc, an entry chosen by its first letter, F7 at a main menu, and any key
     at a menu of switch 3 set `leave` to 1; Ctrl+B sets it to 2. The lines after `GOSUB crsr` go to `called`
     for 1 and to `boss` for 2, as the routine did.
   - `riot` in `events` (`CWSTRAT2.BM`): `IF control(who) = 1 THEN EXIT SUB` is now `... THEN RETURN`. Both
     lines that call it are `GOSUB riot: EXIT SUB`, so the SUB ends either way.
8. **Four graphics lines are changed as `main` changed them**, because QB64 draws three shapes differently from
   DOS and `PAINT` then floods the map (`archived\devnotes-completed.md`, "What DOS did that QB64 does not"):
   - the railroad's small train (`CWSTRAT.BAS`): `U8` is `U9` in its `DRAW` string;
   - the cannon's wheel (`cannon`, `CWSTRAT2.BM`): the arc `CIRCLE (x + 5, y), 29, 1, 4, 1.5, 1.4` has the
     radius 27;
   - `touchup` (`CWSTRAT2.BM`), with its `PAINT (502, 160), 1, 10` and `PAINT (108, 400), 1, 10`, is removed
     (U42).
9. **The data files are in folders**, named in `io\folders.bi`: the pictures in `graphics\`, and each map's
   map, setup and leaders in its folder of `scenarios\` (`standard\`, `alternate\`). `ALTMAP.BAT` is removed:
   the player picks the map after Start NEW Game, and a saved game names its map in its first line
   (`docs\archived\devnotes-completed.md`, "Plan: scenarios in folders"). `CWS.CFG`, `HISCORE.CWS`, the saved
   games and the history files stay beside the program.
10. **The test hooks**: `SCRIPT.BM`, included at the end of `CWSTRAT.BAS`, and calls to it in the sources. When
    the environment variable `CWS_SEED` is not set, the program behaves as before. Each changed line is listed
    in "The test hooks", below.

No feature of the game was removed. The formatting and the renamed variables are the modernization's
([modernize-plan.md](modernize-plan.md)). The text "Registered Edition" and the version stay. The DOS
line-drawing characters (code page 437), which both compilers draw as DOS did, and the control characters in
strings are written as their codes, such as `CHR$(201)`, `STRING$(57, 178)` or `CHR$(14)`. Every source file is then plain ASCII, which
editing tools that write UTF-8 can change; they refuse a whole file over one byte above 127.
`tests\test_ascii.py` keeps it so.

## The test hooks

`SCRIPT.BM` holds the hooks, as in the other two ports. `tests\README.md` ("How the game takes part") says what
each does for a script. The hooks act only when `CWS_SEED` is set. One shared variable, `scripted`, is added
at the end of `CWS14.BI`.

The lines changed for them:

| Where | Before | Now |
|---|---|---|
| `CWSTRAT.BAS`, before the title menu | `RANDOMIZE TIMER` | `CALL script_seed`, moved before each game's setup in `cws.bas` (G65) |
| `history_start`, `io/files.bm` | `SHELL "copy cws.his oldhist.ory"` | `NAME "cws.his" AS "oldhist.ory"`, after an old `oldhist.ory` is deleted, in normal play and scripts |
| `CWSTRAT.BAS`, the same place | `DATE$` | `scriptdate$` |
| `TICK`, `CWSTRAT2.BM` | | first line `IF scripttick(sec!) THEN EXIT SUB` |
| 12 loops `DO WHILE INKEY$ = "": LOOP` | | `CALL announce(1, "<letter>")` before each |
| `maxx`, `CWSTRAT2.BM` | `INPUT a$` | `CALL announce(4, ""): INPUT a$` |
| `crsr` in `menu`, `CWSMENU.BM` | `crsr:   a$ = INKEY$: IF a$ = "" GOTO crsr` | `crsr:   CALL announce(2, mtx$(0)): DO: a$ = INKEY$: LOOP WHILE a$ = ""` |

The menu's loop reads keys as before. Its label stays, so the wait is announced again after a key the menu
ignores.

Choices made here (`docs\archived\devnotes-completed.md`, the port study, section 4):

- **`TICK` of 99 seconds or more waits for a key** under a script, as in Civil War Battleset. The game uses
  `TICK 99` twice as "read this, then press a key": after Chk Links, and at "There are still defenders".
  Shorter pauses return at once.
- **Under a script the game is silent**: `scriptstart` runs `PLAY "V0"`, QB64's volume 0. A script may turn the
  sound on in the Utility menu, and the `SOUND` and `PLAY` statements then run and take their time, unheard.
  A script must not start with `noise` 2 in its `CWS.CFG`: the title music plays before `scriptstart` runs.
- **The history file is renamed in BASIC in all play** (`history_start`, `io/files.bm`). The original
  copied `cws.his` to `oldhist.ory` and then emptied it, so `NAME` does the same. It no longer needs
  Windows' `copy` command or opens a console window, and it works on Linux too.
- **The boss screen (Ctrl+B) announces no wait.** A keys file cannot give Ctrl+B, so no script reaches it.

## The tests

`tests\play.py`, `tests\make_scripts.py` and `tests\test_play.py` are Civil War Battleset's, changed for this
game. `tests\README.md` is their manual. `tests\rules_test.bas` has 23 unit tests of 12 SUBs and FUNCTIONs that
draw nothing, and of `DIR$` and two hooks.

There are 25 scripts. Eleven are written by hand; ten of these are the scripts that QB64Rust's own test corpus
plays on its copy of `main`'s game (`tests\corpus\screen\g12_game.*.keys` there), with this port's places in
place of that copy's numbers. Fourteen are generated: whole games in which the player only ends each turn.
QB64pe 4.7.0 and QB64Rust gave the same screens in every recording, twice each.

## Files removed

The port does not use these 14 files, so they are not on this branch. They stay on `canonical-source`. The
game was checked to run without each of them: no run of `tests\play.py` copied them.

| File | What it is |
|---|---|
| `CWS.EXE` | The DOS build of the game. The QB64 build takes its name |
| `CWSTITLE.EXE`, `CITYBURN.EXE`, `ABELINCO.EXE` | DOS programs with no source (item 5) |
| `CWSDOC.COM` | The DOS help viewer (item 6) |
| `CWSTRAT.OBJ`, `CWSTRAT2.OBJ`, `CWSMENU.OBJ` | PDS object files |
| `CWSTRAT.MAK`, `CWS.LNK`, `CWSMAK.BTM` | PDS build files |
| `GO.BAT`, `INSTALL.BAT`, `PRINTDOC.BAT` | DOS launchers |

`HISCORE.CWS` and `CWS.CFG` stay: the game opens both without checking that they exist. `tests\data\` holds a
copy of the empty `HISCORE.CWS` that came with the game, which every test run starts from.


## Port and interface differences from canonical

Moved from `rule-changes.md` on 2026-11-14. These describe interface, compatibility and
implementation differences, rather than game rules. Original U and P IDs are retained
so earlier references remain identifiable. Gameplay effects of loading, setup and
persisted victory/event state remain in [rule-changes.md](rule-changes.md).
These entries retain their original review dates and verification claims; moving them
is not a new source review or test run.

### Interface and save compatibility

| ID | Topic | Canonical behavior | Branch behavior and evidence |
|---|---|---|---|
| U1 | Load after creating the first save | The Files menu can set `filel` to 0 but does not restore it when a save appears, keeping Load disabled until a new-game initialization. | Rechecks the disk in both directions, enabling Load after a successful first save. [io/files.bm](../io/files.bm), `saved_games_check:230`; `0e32e1c`. |
| U2 | Resume without successfully loading a game | No save, cancellation, or failure can lead into the main menu without the normal map display. | Returns to the title menu until a game is actually loaded. [cws.bas](../cws.bas), title loop; `0e32e1c`. |
| U3 | F7 in a submenu | Any canonical plain menu accepts F7 and returns 99, which some callers treat as an array index or save slot. | F7 ends a turn only at the main menu. F3 and F4 remain available in plain menus, as in the canonical source (`CWSMENU.BAS:281-298`). At the title menu, F3 draws the map of March 1861 and F4 the Total Forces map before a game is picked. [ui/menu.bm](../ui/menu.bm), `menu_arrow_key:258`; `0e32e1c`. |
| U6 | Esc in Random Events options | The status line can show stale text from an earlier selection, held in main-module `t$`. | Reconstructs the displayed description from the setting currently in force. [ui/options.bm](../ui/options.bm), `menu_option_events:258`; `0e32e1c`. |
| U7 | Saved-game discovery | Canonical uses `*.sav` to determine whether any save exists, although its slot list only enumerates `cws1.sav` through `cws9.sav`. An unrelated `.sav` can enable Load without a valid listed slot. | Only those nine actual slot names count as saved games. [io/files.bm](../io/files.bm), `any_saved_game:238`. |
| U8 | Choosing and retaining a map | Canonical `ALTMAP.BAT` swaps the active files on disk, affecting subsequent launches too. | A Scenario menu follows Start NEW Game when multiple scenarios are listed. Esc returns to the title; one listed scenario skips the menu. The selected scenario remains active for later games in that process, but a fresh process starts with the list's first scenario. No file-swapping batch file is provided. [ui/main_menu.bm](../ui/main_menu.bm), `menu_scenario:175`; [rules/setup.bm](../rules/setup.bm), `game_new:184`; `2ba37f5`, `f97722d`. |
| U10 | Save format and map restoration | Canonical saves begin with numeric month/year/bonus/side data and contain no map identity. They load against whichever map files are installed. | Saves prepend the quoted scenario folder. Loading switches to that scenario's map/leaders when necessary. Unnamed old saves are assigned to the first scenario; an unknown named scenario is refused with a message. **New saves cannot be read directly by canonical**, which expects a numeric first field. [io/files.bm](../io/files.bm), `load_game:126`, `save_game:203`; `fe4d78d`. A save then has one more line: the tuning knobs off their defaults, as `name=value;` (`tuning_changes$`), or `""` when all are at their defaults, and the game's battle totals follow it (U21). Loading sets the defaults and then that list, whatever the tuning files now say. A save written before 2026-11-24 with every knob at its default has no such line. A knob's default is not saved, so changing one in `tools/tuning/knobs.txt` changes the game of every saved game that kept it. |
| U11 | No owned city during city-picker arrow navigation | Canonical `newcity` loops indefinitely searching for an owned city on Up/Down. | The search is bounded by `MAX_CITIES` and returns city 0 when none exists. [rules/city.bm](../rules/city.bm), `side_city_step:50`; `d8b845d`. |
| U12 | Enemy Forces in the army report | `CWSTRAT2.BAS:829` prints `INT(aggress! * x)`: the computer's strength ratio times the side's men. The ratio is 0 before the first month's end, so the first turn shows "000". It is computed once a month, and `CWSTRAT.BAS:2621` and `:2626` add .7 when the computer holds fewer than 11 cities. In the Enemy report it multiplies the enemy's men instead. The manual (section 3.9) calls it "the total strength of the enemy forces". | Prints the other side's men in the armies that hold a city, counted as Total Forces counts its own, from the first turn on. The Force summary (F4) already showed every army's strength. [rules/army.bm](../rules/army.bm), `side_troops`; [ui/reports.bm](../ui/reports.bm), `report_armies`. `db5deb2`. `TestSideTroops`; `commands` and `union-manassas` recorded again. |
| U13 | Income target in the Victory Conditions menu | `CWSTRAT2.BAS:272` builds "% Total Income" from `vicflag(3)`, the cities rule. The standard map has 80 for both, so it shows the right value by chance. The alternate map shows 70% while the game ends at 60%. | Shows the income rule, `victory_rule(VICTORY_INCOME)`. [ui/reports.bm](../ui/reports.bm), `menu_victory_conditions`. `db5deb2`. `war-rebel-altmap` and `war-union-altmap` recorded again. |
| U14 | Supply that would give nothing | The Commands menu always offers Supply (`CWSTRAT.BAS:269`). The Supply menu prints "CUT OFF !" for each army short of supplies that is cut off under Realism, and lists the others. With none listed it prints "All eligible ... armies have supplies". When the cash buys less than a day for the army picked, it prints "Not enough funds in the Treasury to supply ...". After a purchase the Commands menu comes back. | Supply shows as "-" unless the cash buys at least a day of supplies for an army the Supply menu lists. Choosing the "-" row prints "Not enough funds in the Treasury for supplies" when an army is listed, or "All eligible ... armies have supplies" when none is, and returns to the main menu. So the "CUT OFF !" lines show only while Supply can still give supplies. After a purchase that leaves Supply as "-", the main menu comes back, as Fortify does after the last fort the cash buys. Requested in [issue #19](https://github.com/Hutsell-Games/civil-war-strategy/issues/19). [ui/orders.bm](../ui/orders.bm), `menu_commands`; [rules/army/supply.bm](../rules/army/supply.bm), `side_can_supply`, `side_needs_supply`, `army_supply_days`. **Uncommitted** (2026-11-15). `TestSideCanSupply`; `refusals-rebel` has new steps (Esc from the Supply menu, a purchase that spends the cash, the refusal), and `commands` reaches Supply's "-" row with four Ups. `commands`, `join`, `two-player`, `union-events` and `union-manassas` recorded again for the "-". |
| U15 | The warning that a side nears the strength ratio | `CWSTRAT2.BAS:1803` joins the side's name and "side close to" with no space: "Unionside close to 3:1 strength ratio". | "Union side close to", as the warning of the income reads (line 1797). Found in the code review of 2026-11-16. [ui/victory.bm](../ui/victory.bm), `victory_warnings`. **Uncommitted** (2026-11-21). |
| U16 | "No - Press Onward to" after the enemy's capital was taken | The Options at a game's end name the enemy's capital, `city$(capcity(3 - side))` (`CWSTRAT2.BAS:1861`). When the player won by taking it, the capital is 0 and the row reads "No - Press Onward to NONE". | The row reads "No - Press Onward" when the enemy has no capital. Found in the code review of 2026-11-16. [ui/victory.bm](../ui/victory.bm), `end_game`. **Uncommitted** (2026-11-21). |
| U17 | Inform, Intelligence with an army on the train | `CWSTRAT2.BAS:874` lists every army with troops, `armysize(k) > 0`. The army on the train has city 0, so its box is placed at row 0, column -2, and `LOCATE` stops the game with "Illegal function call". | Lists the armies that hold a city (`army_in_city`); the army on the train is not shown. Found in the code review of 2026-11-21. [ui/reports.bm](../ui/reports.bm), `report_intelligence`. **Uncommitted** (2026-11-21). Not tested: the report draws, and no script takes it while a train runs. |
| U18 | Income in the army report | `CWSTRAT2.BAS:811` prints the side's income over `vptotal` plus 100 for each side that holds its capital. `vptotal` already holds both capitals' income (`CWSTRAT.BAS:169`), so the total was 200 too high. The percentage beside it used `vptotal` alone and was right. | Prints the income over `total_income`, the same total the percentage uses: "300 / 947" rather than "300 / 1147". Found 2026-11-13; fixed at the user's request, 2026-11-22. [ui/reports.bm](../ui/reports.bm), `report_armies`. **Uncommitted** (2026-11-22). `commands` and `union-manassas` recorded again. |
| U19 | A letter in the city picker | `CWSTRAT.BAS` `newcity` tries 39 cities after the first city with the letter when the side does not hold it, the first try being that city itself. So the city just before it was never looked at. When that was the only city the side held, the letter did nothing. | The search looks at all 39 other cities. Found 2026-11-14; fixed at the user's request, 2026-11-22. [rules/city.bm](../rules/city.bm), `side_city_by_letter`. **Uncommitted** (2026-11-22). `TestSideCityByLetter`. No recorded screen changed. |
| U20 | Income in the army report after Files, Load | `vptotal` is not saved, and `filer` case 2 does not set it. It is worked out at the month's end (`CWSTRAT.BAS:169`) and when the map is read (line 102). After a load the army report divides the side's income by the total of the game played before. A load of another scenario's save takes it from the map just read, with the earlier game's `usadv`. The wrong income and percentage show until the month's end. | `load_game` sets `total_income` to both saved incomes, as the month's end does. Found in the review of `io/files.bm` of 2026-11-23; fixed at the user's request, 2026-11-24. [io/files.bm](../io/files.bm), `load_game`. **Uncommitted** (2026-11-24). `TestLoadGameSetsTheTotalIncome`. |
| U21 | Battle totals: of the game, and of all games | `batwon()` and `casualty&()` live only in `CWS.CFG`, and nothing sets them to 0, not even a new game. The Battle Summary (Inform, and the game's end) shows them as one set, and `battsumm` writes them. A Load takes them from `CWS.CFG`, as the last Save of any slot or New Game wrote them. The game came with `CWS.CFG` holding 36 and 134 battles won and 3,992 and 5,041 hundred men lost. | Two sets. `side_battles_won()` and `side_casualties&()` are the game's: `game_reset` sets them to 0, `save_game` writes them on the save's last line, after the tuning line, and `load_game` reads them. A save without them loads with 0. `all_battles_won&()` and `all_casualties&()` count every game on this machine, in `CWS.CFG`'s same fields. A Load keeps them as they are in memory. The game's end and Files, Quit write them with `config_write_totals`, which leaves `CWS.CFG`'s settings as they are; Save and New Game write the settings as before. Closing the window loses the battles since `CWS.CFG` was last written. The Battle Summary shows "THIS WAR" and, under it, "ALL GAMES"; `battsumm` writes the game's. `CWS.CFG`, `tests/data/CWS.CFG` and `tests/play.py` start at 0. Asked for by the user, 2026-11-24. [io/files.bm](../io/files.bm), `load_game`, `save_game`, `config_write_totals`; [rules/battle.bm](../rules/battle.bm), `battle_apply_losses`; [rules/setup.bm](../rules/setup.bm), `game_reset`; [ui/reports.bm](../ui/reports.bm), `report_battle_summary`. **Uncommitted** (2026-11-24). `TestBattleCasualtiesBySide`, `TestGameResetClearsTheGamesBattleTotals`, `TestSaveGameKeepsTheBattleTotals`, `TestSaveGameWithoutBattleTotalsLoads`, `TestConfigWriteTotalsKeepsTheSettings`. `files`, `scenario-save` and `union-manassas` recorded again. |
| U22 | A city with two armies in the Fortify menu | `CWSTRAT.BAS:1240` `fortify` adds a row for each army of the side whose city can take a fort. A city with two armies shows twice. | The city gets one row. Found in the review of `ui/city.bm` and fixed, 2026-11-24. [ui/city.bm](../ui/city.bm), `menu_city_fortify`; [ui/menu.bm](../ui/menu.bm), `menu_has_value`. **Uncommitted** (2026-11-24). `TestMenuHasValue`; the script `given-up`. No recorded screen changed. |
| U23 | The main menu's highlight while Troops is "-" | `CWSTRAT.BAS:293` sets `chosit = 23` (Moves) whenever Troops is "-", with less than 100 in cash or recruiting closed. Moves, Ships and Railroad move the start only when it is on their own row (lines 294-296). So a side short of cash comes back to Moves, or the row after it, after Ships, Inform, COMMANDS, UTILITY or Files. With cash, the highlight comes back to the row the player left. | Troops moves the start to Moves only when the start is on Troops, as the other three rows do. The highlight comes back to the row the player left, with cash or without. Found in the review of `ui/main_menu.bm` and fixed at the user's request, 2026-11-24. [ui/main_menu.bm](../ui/main_menu.bm), `menu_main`. **Uncommitted** (2026-11-24). `refusals-rebel` (COMMANDS after the last Supply) and `union-events` (Railroad after Ships) recorded again; no other script changed. |
| U24 | Esc on the title menu | `CWSTRAT.BAS:231-236` acts on Resume (1) and Quit (3) only. Esc gives -1 (line 4859), so it starts a new game, as Start NEW Game does. Before this change, the port showed the scenario menu, or started the game when one scenario is listed. | Esc does nothing: the title menu is shown again, on Start NEW Game. Fixed at the user's request, 2026-11-24. [ui/main_menu.bm](../ui/main_menu.bm), `menu_title`. **Uncommitted** (2026-11-24). The script `title` presses Esc there; with the old code it stops at the scenario menu. |
| U25 | Keys in the Save Game and Load menus | `CWSTRAT.BAS` `filer` names each row `cws<n>.sav`, with " +" after a slot that holds a save (lines 1283-1285). Every row starts with C, so a digit does nothing, and C picks the first row: in Save Game it saves over `cws1.sav` at once. | Each row starts with its slot's number, "3 cws3.sav", and a digit picks that slot. A saved slot has the mark right after its name, so a row has at most 11 characters, as the right panel has room for. Load no longer sorts its rows; they come in slot order. [ui/files.bm](../ui/files.bm), `menu_load_game`, `menu_save_game`. **Uncommitted** (2026-11-24). `files` recorded again. |
| U26 | A train with an army aboard when the map is drawn again | `CWSTRAT.BAS` draws a train with an army aboard (`tinytrain`) when it is sent and after a Load (line 1277) only. Any other redraw of the map (`usa`), such as after a Save or a report, leaves it off until it arrives. Erasing a train (line 2446) leaves two pixels of the outline's tail beside its box. | `draw_map` draws each side's train that has an army aboard, before the armies' flags, so `menu_load_game` no longer draws it itself. Erasing a train covers the tail too (`draw_train`), and the train's arrival erases it that way (`railroad_arrive`). [draw/map.bm](../draw/map.bm), `draw_map`; [draw/icons.bm](../draw/icons.bm), `draw_train`; [commands/railroad.bm](../commands/railroad.bm), `railroad_arrive`. **Uncommitted** (2026-11-25). Scripts recorded again for the tail. |
| U27 | Esc at the Port menu of a new fleet | `CWSTRAT.BAS:1505` (`IF choose < 1 GOTO ships`) shows the Port menu again after Esc. The ship is already in `fleet$`, so the player cannot back out of building it. | Esc builds nothing: `navy_cancel_new_fleet` takes the ship off again, no cash is spent, and the Ships menu comes back. Found in the review of `ui/navy.bm` and fixed at the user's request, 2026-11-25. [ui/navy.bm](../ui/navy.bm), `menu_navy_build`. **Uncommitted** (2026-11-25). The script `navy-build` presses Esc there, then builds the fleet; `navy-build` recorded again. |
| U28 | The Ships menu's highlight when Build and Attack are both "-" | `CWSTRAT.BAS:1431-1435` sets `choose = 23` (Attack) when Build is "-", then `choose = 22` (Build) when Attack is "-". With both "-", for example a fleet off a neutral city or off its own port without the cash for a ship, the menu starts on the "-" of Build. | The menu starts on Sail. Found in the review of `ui/navy.bm` and fixed at the user's request, 2026-11-25. [ui/navy.bm](../ui/navy.bm), `menu_navy_items`. **Uncommitted** (2026-11-25). `navy` and `commands` recorded again (the highlight at their Invasion); no other script changed. |
| U29 | The Display menu's highlight on Very Slow | `CWSTRAT.BAS:486` starts the menu on `turbo! + 21`. Very Slow is stored as 8 seconds, which gives row 8 of 5, so the menu started on Fast. | The menu starts on Very Slow (`option_display_row`). Found in the review of `ui/options.bm` and fixed, 2026-11-25. [ui/options.bm](../ui/options.bm), `menu_option_display`; [rules/setup.bm](../rules/setup.bm), `option_display_row`. **Uncommitted** (2026-11-25). `TestOptionDisplaySpeed`. |
| U30 | The Random Events menu and its line | `CWSTRAT.BAS:537-566` does not set the menu's start, so it starts on OFF. The line below shows the row's text, so the setting in force kept the menu's "◄": "Random Events :  Favor Rebels ◄". U6 kept that text. | The menu starts on the setting in force (`option_event_balance_row`). The line shows the setting's name without the marker. (It showed a balance that no row gives, such as 1 from a `CWS.CFG` written by hand, as its number, until `config_read` made such a balance neutral in G62.) Found in the review of `ui/options.bm` and fixed, 2026-11-25. [ui/options.bm](../ui/options.bm), `menu_option_events`; [rules/setup.bm](../rules/setup.bm), `option_event_balance_row`. **Uncommitted** (2026-11-25). `TestOptionSetEventBalance`; `options` recorded again (the highlight and the line after Esc). |
| U31 | The History and Aggress messages | `CWSTRAT.BAS:645` prints "History is now" in whatever color the last menu left, its red. Line 662 prints the level with `PRINT`'s spaces: "Enemy Aggression : NORMAL ( 3 )". | History's message is light cyan, as the other Utility messages are, and Aggress reads "(3)". Found in the review of `ui/options.bm` and fixed, 2026-11-25. [ui/options.bm](../ui/options.bm), `menu_option_history`, `menu_option_aggression`. **Uncommitted** (2026-11-25). `rebel` recorded again for "(0)"; History's color is not tested. |
| U32 | The technical victory's line | When the time runs out, `CWSTRAT2.BAS:1873` goes to `death` without setting `t$`. The screen shows no points line, though both sides' points were just cut to 0.7, and `cws.his` gets the line left in `t$`: "END GAME VICTORY CONDITION 1 REACHED". | The screen shows "REBEL TECHNICAL VICTORY  VP's=" and the Rebels' points, where the other victories show theirs, and `cws.his` gets that line. Found in the review of `ui/victory.bm` and fixed, 2026-11-25. [ui/victory.bm](../ui/victory.bm), `end_game`. **Uncommitted** (2026-11-25). `events-south`, `events-union`, `long-event` and `war-union-1866` recorded again: only their `cws.his`. `war-union-1866` now takes a digest of that screen. |
| U33 | A commander's name in the Hall of Fame | `CWSTRAT2.BAS:687` takes the name as typed. The table prints it in a print zone of 14 columns, and the comma always prints a space before it moves to the next zone. So a Union name of 14 characters or more pushed its score into the Rebel column, and a Rebel name of 14 or more pushed its score past the box (QB64pe's `tab()` in `libqb.cpp`). `WRITE #` does not escape a quote: "Bob"s" came back from `HISCORE.CWS` as "Bob" (QB64pe, 2026-11-25). | The name keeps 12 characters and loses its quotes (`hall_of_fame_name$`). A name of only quotes is asked again. Found in the review of `ui/victory.bm` and fixed, 2026-11-25. [ui/victory.bm](../ui/victory.bm), `hall_of_fame`; [rules/victory.bm](../rules/victory.bm), `hall_of_fame_name$`. **Uncommitted** (2026-11-25). `TestHallOfFameName`. The scripts type "Tester", so none changed. |
| U34 | A missing or short `HISCORE.CWS` | `CWSTRAT2.BAS:666` opens the file for input and reads ten entries. A missing file, or one with fewer entries, stopped the game with a runtime error at the end of the game. | A missing file gives an empty Hall of Fame, as the one that ships, and the entries past a short file's end stay empty. The file is written whole at the end, as before. Found in the review of `ui/victory.bm` and fixed, 2026-11-25. [io/files.bm](../io/files.bm), `hall_of_fame_load`. **Uncommitted** (2026-11-25). `TestHallOfFameLoadMissingOrShortFile`. |
| U35 | A message box, and the computer's sea fight, left in the menu's rows | `CWSTRAT2.BAS:597-602` (`image2`) puts the message in `mtx$(1)` and measures it with `mxw`, which counts the heading left in `mtx$(0)` too. So a short message got a box as wide as the last menu's heading, and a menu being filled lost its first row, its place and its count of rows. The computer's sea fight (`CWSTRAT.BAS:1724-1726`) sets the menu's rows "Options", "Attack" and "Retreat", though no menu shows. | The box measures the message alone and keeps its place in locals, so the menu's rows are left as they were. The computer's sea fight sets no menu rows. Found in the code smells review of 2026-11-26 and fixed at the user's request, 2026-11-26. [ui/messages.bm](../ui/messages.bm), `show_message_box`; [commands/navy.bm](../commands/navy.bm), `navy_combat_auto`. **Uncommitted** (2026-11-26). No recorded screen changed. |
| U36 | A History setting other than 0 or 1, from a `CWS.CFG` written by hand | The history file is written when `history > 0` (`CWSTRAT2.BAS:1116`, `:1879`), while the Utility menu's check mark (`CWSTRAT.BAS:425`) and two messages (`:132`, `:644`) ask for `history = 1`. So at 2 the game wrote `cws.his` and the menu said History was off. | `config_read` makes any value but 0 on (1), and every place asks for `HISTORY_ON`. Found in the code smells review of 2026-11-26 and fixed at the user's request, 2026-11-26. [io/files.bm](../io/files.bm), `config_read`; `HISTORY_OFF` and `HISTORY_ON` in [cws.bi](../cws.bi). **Uncommitted** (2026-11-26). `TestConfigReadClampsHistory`. No recorded screen changed. |
| U37 | F3 and F4 at a menu with no map under it | `menu` (`CWSMENU.BAS:281`, `:293`) takes F3 (draw the screen again) and F4 (the force summary) at every menu called with `switch = 0`. At the title menu, the scenario menu and the naval fight's Attack or Retreat, F3 drew the map and the top bar over the screen, and F4 showed the map's forces and then the map. | Those three menus take neither key (`MENU_NO_KEYS`, which the Utility menu already was as `-1`). The other plain menus keep both. Found in the code review of 2026-11-26 and fixed at the user's request, 2026-11-26. [ui/main_menu.bm](../ui/main_menu.bm), `menu_title`, `menu_scenario`; [ui/navy.bm](../ui/navy.bm), `menu_navy_combat`; [ui/options.bm](../ui/options.bm), `menu_utility`. **Uncommitted** (2026-11-26). |
| U38 | The color of the month's "is blockaded" message | `CWSTRAT.BAS` sets `COLOR 13` after the "is blockaded" `PRINT` and before "is out of supplies". So a month's first blockade message showed in whatever color was set last, and the later ones in light magenta. | The color is set before either message, so every blockade message is light magenta, as the supply messages are. Found in the review of `ui/turn.bm` on 2026-11-25 and fixed at the user's request, 2026-11-27. [ui/turn.bm](../ui/turn.bm), `turn_date_and_supply`. **Uncommitted** (2026-11-27). The color is not tested. |
| U39 | The armies Army Drill and Detach offer | `CWSTRAT.BAS:478` (Drill) and Detach pick the army with `movefrom`, which lists every army without an order. Drill listed an army at experience 6, or at its leader's rating, and picking it printed "Army has reached maximum improvement through drilling" (line 480). Detach listed an army smaller than the least it detaches from (65, now the knob `min_detach_size`), and picking it printed "Too small to detach". The Commands menu always showed "Army Drill". | Drill lists only the armies that drill can still improve (`army_can_drill`), and Detach only those of `min_detach_size` troops or more (`army_can_detach`). The Commands menu shows Army Drill as "-" when no army with no order can drill (`side_can_drill`), as it does for Supply. Enter on that "-" says "No armies remain eligible for drills in" the month, as Drill did before when no army was free. Esc in Drill's lists now says nothing; the original (line 479) said "No armies remain eligible" then too. Detach with no army to offer says "No armies remain eligible to detach in" the month. Before, when no army was free, it went back to the main menu with no message. Asked for by the user, 2026-11-27. [ui/army.bm](../ui/army.bm), `menu_army_select`, `menu_army_offered`; [rules/army.bm](../rules/army.bm), `side_can_drill`, `army_can_detach`; [ui/orders.bm](../ui/orders.bm), `menu_commands`. **Uncommitted** (2026-11-27). `TestArmyCanDrillAndDetach`, `TestSideCanDrill`. `refusals-rebel` recorded again: Detach lists only Front Royal and is given up with Esc. Drill lists only Front Royal, after which Army Drill is "-". The last Detach says "No armies remain eligible to detach in May". The other 42 scripts did not change. |
| U40 | A city with several armies in the army picker | `movefrom` (`CWSTRAT.BAS:1478`), used by Moves, Railroad, Detach and Army Drill, adds a row for each army with no order. A city with two armies shows twice, and `refusals`' Railroad list showed Springfield on 11 rows. | The city gets one row (`menu_has_value`), as in Fortify (U22). Its armies are still offered in the Which list. Found in the review of U39 and fixed at the user's request, 2026-11-27. [ui/army.bm](../ui/army.bm), `menu_army_select`. **Uncommitted** (2026-11-27). `refusals` recorded again: its Railroad From list has 8 rows in place of 20. The other 42 scripts did not change. |
| U41 | What shows below the Rebels' victory picture | `rwin` (`CWSTRAT2.BAS:1038`) draws over the screen as it is, while `capitol`, the Union's picture, starts with `SCREEN 12` and `CLS` (line 141). The game's end shows the map, then the battle summary, then the picture, which ends at y 440. So below it stayed the summary's "press a key" in its black band, and the map's red at the bottom right (seen by the user, 2026-11-27). | `draw_rebel_victory` starts with `SCREEN 12` and `CLS`, as `draw_union_victory` does. Found in the code smells review (item 24) and fixed at the user's request, 2026-11-27. [game/victory_screens.bm](../game/victory_screens.bm), `draw_rebel_victory`. **Uncommitted** (2026-11-27). No script takes a checkpoint at a Rebel victory, so all 43 passed unchanged; the screen was seen only by the user. |
| U42 | The map after the month's moves, and after an army leaves a city | `touchup` (`CWSTRAT2.BAS:1367`) draws about 15 pieces of rivers, coasts and borders again, over whatever is on them. `tupdate` calls it after the month's moves, and `icon` calls it after erasing an army's flag at New Orleans (27) or Norfolk (28). The pieces cut through city dots and names: the letters of "MOBILE", the dots of Nashville and Vicksburg. Gaps that erased flags and move lines leave in other rivers and borders stay. So do pieces of a capital's picture after the city was taken, and the empty train box after a train arrives. Erasing a flag paints a green box, which also cuts the river or the coast under it. | After the month's moves, `draw_map_area` draws the map again over its area. The top line, the bottom line and the right panel stay. When `MapMark.EraseArmy` erases the flag of the last army in a city, it puts back the map under it as it was before the flags, with its roads and names, from a copy that `draw_map_marks` keeps (`draw_map_restore`; a green box when there is no copy, as after a theme that failed), then draws the city's mark again (`draw_city`). An army marching out (`animate_army`) and an erased train do the same (`draw_erase_flag`, [draw/icons.bm](../draw/icons.bm), 2026-12-12; `navy-losses` and the two Manassas scripts recorded again, where mountains, rivers, roads and city dots are whole after an army marched out). `draw_map_touchup` and the test of cities 27 and 28 are gone. Found in the code smells review (item 15) and changed at the user's request, 2026-11-27. [draw/map.bm](../draw/map.bm), `draw_map_area`, `draw_map_restore`, `draw_city`, `draw_commerce_box`; [ui/turn.bm](../ui/turn.bm), `turn_resolve`. **Uncommitted** (2026-11-27). 32 scripts recorded again: 235 of the 592 screens of the 43 scripts changed. Every change looked at matches what a fresh `draw_map` draws. |
| U43 | A fleet's ship icon | `shipicon` (`CWSTRAT.BAS:3846`) clears its oval with `PAINT (x + 3, y + 4), 9, 9`. Over an icon already there, the point is already light blue, so PAINT fills nothing and the new ship is drawn on the old one. `ships` draws the lead ship over the map as it is, and an ironclad goes to the front of the fleet (`:1582`). So the first ironclad built was drawn on the wooden ship in the same place. The icon also sets no DRAW scale and takes the last one set. The cross over a ship sunk (`:1927`, `S5`) and the Railroad Move train (`:328`, `S6`) leave theirs. So after the first ship sunk in a sea fight, the rows of ships were drawn larger than their ovals. | The icon blanks the oval's inside before it fills it, and sets `S8`, the game's scale. The port had a third cause of its own: `CLS` sets DRAW's scale back to `S4` (libqb's `sub_cls`). That was the DOS game's own scale, but half the port's. So every icon drawn after a `CLS` and before the map set `S8` again was half size: every sea fight, the fleet sailing, and some fleets on the map. A map could show one fleet at each size. Reported by the user and fixed at their request, 2026-12-10. [draw/ships.bm](../draw/ships.bm), `draw_ship_icon`. **Uncommitted** (2026-12-10). 12 scripts recorded again: `commands`, `navy`, `navy-build`, `navy-fights`, `navy-raid-back`, `original-commands`, `original-union-manassas`, `palette-theme`, `pass-union-altmap`, `refusals`, `union-manassas`, `war-rebel-altmap`. The screens looked at differ only in the icons: one size everywhere, and no old ship under a new one (`navy-build` at Mobile). The other pictures drawn after a `CLS` are in P11. A bare `VIEW` also sets the scale back to `S4` (libqb's `qbg_sub_view`), and `menu_select` ends with one, so every menu leaves `S4`. So the pictures drawn outside `draw_map_area` set `S8` themselves: the battle screen's cannon (`draw_cannon`) and a capital's fort mark drawn again mid-month (`draw_city`). The cross and the Railroad Move train set `S8` back after them. Found in the code review of 2026-12-11: after a Retreat menu during the month's moves, the later battles of that month drew the cannon at half size, and a capital's fort mark drawn again after a menu was half size. 14 scripts recorded again; each screen differs only in the cannon's sliver at the panel's edge (`files`, `navy-raid-back`, `pass-union-1861`, `war-union-1866`) or in the capitals' fort marks, now the size `draw_map_area` draws them (`commands`, `given-up`, `join`, `navy`, `navy-losses`, `original-commands`, `original-union-manassas`, `palette-theme`, `union-manassas`; `union-events` has both). |
| U44 | Autosave | The game is saved only when the player picks Files, Save and a slot. | The game saves itself to `autosave.sav` (`AUTOSAVE_SLOT`, slot 0 of `save_file_name$`) at a turn's end in the main loop of `cws.bas`, before a game's first main menu, and after a Load (`menu_load_game`) (user, 2026-12-10). It shows no message. It writes only `autosave.sav` (`save_game_file`): `CWS.CFG` is written by Save and New Game, as before autosave, so a two-player game's autosave after the Union's turn does not make the Rebels `CWS.CFG`'s side (user, 2026-12-11). A save does not record what the turn has done so far: a load opens Troops, Moves and Ships again (`turn_reset_commands`), so a save after each action would let a player recruit twice in a month by loading it. A game that has ended, or that New Game leaves, is not saved again; it keeps its `autosave.sav` until the next game begins: a new or resumed game saves itself before its first main menu, so the old game is not offered again (user, 2026-12-10). Until then a game that has ended can be loaded from its autosave, the state at the start of its last turn, and ended again; its battles then count twice in `CWS.CFG`'s totals, and it may enter the Hall of Fame again, as with a manual save. Autosave is on by default. The Files menu's new row, Autosave, between Save and New Game, turns it off or on and shows a check mark while it is on. `CWS.CFG` keeps the setting as its 19th field, after the theme's, and writes it only when Autosave is off; a file without it has Autosave on. Load and Resume Saved Game list the autosave first, as "A Autosave", since the file's name is wider than the panel's 11 characters. `any_saved_game` counts it. Asked for by the user, 2026-12-10. [cws.bas](../cws.bas); [ui/files.bm](../ui/files.bm), `menu_files`, `menu_load_game`; [io/files.bm](../io/files.bm), `config_read`, `config_write`, `config_write_autosave`, `save_file_name$`, `any_saved_game`. **Uncommitted** (2026-12-10). `TestConfigKeepsAutosave`, `TestAnySavedGameSeesTheAutosave`. `tests/play.py` starts every run with Autosave off, so that a run writes no `autosave.sav`. The script `files` turns it on and checks `autosave.sav`. `union-manassas` and `original-union-manassas` press Down once more to reach Quit. `files`, `help`, `theme-pick` (its `CWS.CFG`) and the two Manassas scripts recorded again; the other 39 scripts did not change. |

### DOS presentation, runtime and external files

| ID | Topic | Divergence |
|---|---|---|
| P1 | External title picture | Canonical runs `CWSTITLE.EXE` on its first launch without command-line text. The port omits that picture and its key wait. The internal flags/title/menu remain; a reference image is in `docs/CWSTITLE.png`. [ui/main_menu.bm](../ui/main_menu.bm), `show_title`; `1cff8db`. |
| P2 | Capital-burning picture | Canonical runs `CITYBURN.EXE` on a full-graphics capital capture, then returns to the game map. The port omits the picture and key wait. The later removal of `burn` also removes its extra map redraw. [commands/city.bm](../commands/city.bm), `city_capture`; `1cff8db`, `1727bf9`. |
| P3 | Lincoln picture | Canonical runs `ABELINCO.EXE` during Emancipation. The port keeps the event but omits the external picture and its wait, with the reference image kept in `docs/ABELINCO.png`. [ui/events.bm](../ui/events.bm); `1cff8db`. |
| P4 | F1 help | Canonical menus launch `CWSDOC.COM`, then redraw the map/menu, and the top bar advertises F1. The branch shows the same text from `docs/CWSDOC.TXT` in the game, with the same keys, F1 to F4 and F5, and also Esc and the keys that move through a long topic. It draws in the game's screen mode, where `CWSDOC.COM` had a text screen of its own. `77136ba` removed F1; it came back on 2026-11-28 (item 6). [ui/help.bm](../ui/help.bm), [ui/menu.bm](../ui/menu.bm), [ui/screen.bm](../ui/screen.bm). |
| P5 | Ctrl+B boss screen / screensaver | Canonical Ctrl+B enters `scrnsavr`; Ctrl+B exits it and restores the menu. It also reseeds/consumes the game's random generator. The branch removes this reachable feature and treats Ctrl+B as an unrecognized menu key. `1727bf9` called this dead-code removal, but a user can reach it from canonical menus. Canonical `CWSMENU.BAS:256`, `:487`; [ui/menu.bm](../ui/menu.bm). |
| P6 | Train, cannon and water pixels | The Railroad menu's train uses `U9` in place of `U8`; the cannon wheel arc radius is 27 instead of 29; the map's touchup, with its fills at `(502,160)` and `(108,400)`, is gone (U42). These accommodate QB64 drawing differences but are still visual divergences. [ui/main_menu.bm](../ui/main_menu.bm), [draw/pictures.bm](../draw/pictures.bm), [draw/map.bm](../draw/map.bm); `1cff8db`. |
| P7 | Window sizing | `$RESIZE:SMOOTH` permits resizing and scales the display; Alt+Enter permits fullscreen. The screen is 1280×960, and the window opens at that size, or as large as fits when the desktop is under 1280×1072, which leaves 112 pixels for the title bar, the frame and the taskbar (`window_open`, `window_fit`). Windows opens each new window lower than the last, and a window keeps its place when it shrinks, so a window whose bottom would be under the taskbar, or whose right edge is off the desktop, moves to the middle with `_SCREENMOVE _MIDDLE`. On the Hall of Fame's text screen `_WINDOWSIZELIMIT` counts characters, so `window_fit` gives it whole characters there. Canonical is a DOS display without this window behavior. [cws.bas](../cws.bas), line 5; `bc7c787`. |
| P8 | Data locations | Canonical opens map/setup/leader/graphics files beside the executable. The branch requires `graphics/`, `scenarios/SCENARIOS.LST`, and per-scenario folders. Old flat installations do not work unchanged. Config, scores, saves and history remain relative to the current working directory. [io/folders.bi](../io/folders.bi), [io/files.bm](../io/files.bm). |
| P9 | Events as editable data / startup failures | Canonical events are embedded in `events`. The branch reads `scenarios/EVENTS.DAT` on each new game, allowing conditions, effects, messages, ordering and chance to be changed without rebuilding. A missing/unreadable file or invalid definition can now stop startup; recognized parse errors report file/line/reason. The supplied definitions otherwise preserve the old event order and chance, apart from the mercenary fix [G20](rule-changes.md#explicit-gameplay-changes). [io/events_file.bm](../io/events_file.bm), [rules/events.bm](../rules/events.bm), [scenarios/EVENTS.DAT](../scenarios/EVENTS.DAT); `6c41775`. |
| P10 | Distributed executable/tooling | A modern single executable replaces the three linked BASIC modules and DOS build/launcher/install/print-help tools. Removed DOS binaries remain on canonical. Building and deploying the new program requires its new folder layout. This is an execution/deployment change, not an additional gameplay-rule change. [README.md](../README.md), [developer notes](#what-was-changed-from-canonical-source-and-why). |
| P11 | Screen of twice the size | The game draws on a 1280×960 screen in the DOS game's 640×480 coordinates: `WINDOW SCREEN` maps them (`screen_show`, `ui\screen.bm`). Text is Terminus Bold at 16×32, so `LOCATE` is unchanged; `DRAW` scales are doubled; `CLS` and a bare `VIEW`, which every menu ends with, set DRAW's scale back to `S4`, the DOS game's, so a picture drawn after either sets its own (U43): `draw_ship_icon` and `draw_union_victory` set `S8`, and the Rebels' victory picture has `s28` for the DOS game's `s14` (`draw_rebel_victory`). The generated scripts take a digest of the winner's picture (`ending` in `tests\make_scripts.py`); between them they show both sides' pictures and the technical victory. `POINT(2)` and `POINT(3)` read the pen; `clear_area` replaces `VIEW` and `CLS 1` with `LINE … BF`. `PAINT` is `paint_fill`, which fills the DOS game's pixels as blocks of 2×2, since an outline closed by two pixels side by side has a gap when lines are one pixel thin. For the same reason the map's DRAW letters (COMMERCE and the supply mark) are drawn four times half a pixel apart (`draw_map_letter`), so they look as the DOS game's at twice the size. The dotted roads and the dashed move lines are `line_styled` (`ui\screen.bm`), which draws each dot of `LINE`'s style as a block of 2×2: `LINE` itself made the dots one pixel small. City names are not DRAW letters any more: they are printed in Terminus at 8×16 with `_PRINTSTRING`, which takes the screen's own pixels (`draw_city_names`). The theme picks the look (P12): the `modern` theme's names are white letters in a black outline, light cyan for a port. A name is centered below its city, and one that would cross an earlier name, a city's mark or a flag's place moves the least that frees it, sideways or up to 10 pixels down (`city_name_place`, `city_name_is_free`); canonical draws every name in capitals below and left of its city, where some overlap. The pictures are doubled pixel for pixel. Canonical is the 640×480 display. |
| P12 | Themes | Canonical has one look: the VGA font of SCREEN 12, the map's names in black capitals of the game's own strokes, light green for a port, and the 16 colors of SCREEN 12. The port reads its look from a theme, a folder of `themes/` listed in `themes/THEMES.LST`, picked in the Utility menu under Display, Theme, and kept as the 18th field of `CWS.CFG`. A theme's `THEME.DAT` sets the font, how the names are drawn, the palette, and 21 roles: the names' colors, the sides' colors, three kinds of menu, five kinds of message. A picture file in its folder wins over `graphics/`. `modern` is the port's look, Terminus and printed names; `original` is canonical's font, made into `themes/original/VGA16.TTF` from the runtime's own 8×16 font, and its names. The land, sea, rivers and borders have no roles: the game reads their numbers back (`paint_fill`, `map_color_under`), so a theme changes them through the palette. OpenSpec change `themes` (2026-12-06). [io/theme_file.bm](../io/theme_file.bm), [tools/theme/README.md](../tools/theme/README.md). |

### Linux file access and history backups

References to shipped graphics, scenario files, `CWS.CFG` and `HISCORE.CWS` match their exact
uppercase filenames on case-sensitive filesystems. Saves and history files keep their lowercase
names. `history_start`
([io/files.bm](../io/files.bm)) renames `cws.his` to `oldhist.ory` with `NAME` in both normal and
scripted play, replacing the Windows-only `SHELL "copy ..."` and the script-only command parser. An
older `oldhist.ory` is deleted first, and no console window opens. Gameplay rules and
save contents are as canonical's.

On Linux, `tests/play.py` runs the game with ALSA's null playback device and a private
`XDG_RUNTIME_DIR`, clearing `PULSE_SERVER` and `WAYLAND_DISPLAY`, as QB64Rust's Linux runner
does. Otherwise a headless run keeps WSLg's audio connection, `SOUND` waits on queued audio, and
the sound scripts time out. Sound commands still run; only the test environment changes. How this
was checked: `archived\devnotes-completed.md`, "Linux file access and history backups".

### Added behavior when test mode is enabled

Canonical has no equivalent of `CWS_SEED`. With it unset, the hooks use normal time, date, sound and random draws; the gameplay differences in [rule-changes.md](rule-changes.md) still apply. With it set, [io/script.bm](../io/script.bm) adds these divergences:

- A fixed seed replaces `RANDOMIZE TIMER`.
- `CWS_DICE` can supply special-event draws. Consumed forced values replace real random draws, affecting the subsequent generator state too.
- Short timed pauses return immediately. Pauses of at least 99 seconds wait for a key instead of expiring on the timer.
- Audio volume is muted before the title music; later sound statements can still take time.
- New-game history uses the fixed date `01-01-2000`.
- Keyboard waits write prompt markers to emulated memory for the screen-test driver.
- With `CWS_AUTOPLAY=1` as well, the computer's code plays the player's side, and the game writes
  `autoplay.txt` and ends when a victory rule ends it (`tests/autoplay.py`, 2026-11-15).
- `CWS_TUNING` names a tuning file to read on top of `scenarios/TUNING.DAT` and the scenario's own
  (`load_tuning`, `io/tuning_file.bm`, 2026-11-16).

These hooks are intentional test features, not ordinary-play regressions.

### Edge state changed during extraction

Canonical `tupdate` keeps its local battle winner/loser across successive armies' moves. The extracted `turn_attack` initializes them anew for each call. If an inconsistent save gives an occupied city a zero-strength defender, the battle is skipped and the subsequent code can therefore act on different stale/zero army slots. This is a source-level difference on an invalid/inconsistent state, not an established normal-play regression. See [ui/turn.bm](../ui/turn.bm), `turn_attack`, and extraction commit `d7c9378`.
