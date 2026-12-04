# What QB64 made awkward in Civil War Strategy

Started 2026-11-14 for [modernize-plan.md](modernize-plan.md), phase 11 step 5
(requested 2026-11-12). Keep adding evidence as the war's content leaves the engine.
This starts with the port and modernization work already done; phase 11 step 1
has not been completed.

The strongest case so far is for scope and visibility across files. Smaller cases
concern named groups of constants, parameter intent and diagnostics. These are
inputs to a QB64Rust decision, not decisions to add features. The game no longer
needs to build with QB64pe (user, 2026-11-30), so it may use QB64Rust's language
extensions once they are built.

## What QB64Rust makes of this list (2026-11-28)

Reviewed on 2026-11-28 from QB64Rust's side. Its records are in QB64Rust's
`docs\DECISIONS.md` and `docs\SOMEDAY.md`; this section only says where each item went.

- **Built as lints, which change no program (sections 6 and 7).** `never-set`
  warns about a SUB's or FUNCTION's local variable that is read but never set. It
  names the array of the same name when there is one, as `side_cash()` was for
  `ai_fortify`. `single-fraction` warns where a SINGLE variable holding a fraction
  such as `.3` is multiplied and the result stored in an integer. Both are given in
  included files too, since this game's code is all in `.bm` files. On the port
  before commit `87c054d`, `never-set` reports `side_cash` in `ai/forces.bm`. On the
  original `CWSTRAT.BAS` (QB64Rust's `tests\programs\civil-war-strategy`), it reports
  `index` in `SUB events`, the mercenaries of rule change G20, and `index` in
  `SUB menu`, line 4809, where `CASE 5` prints `armyname$(index)` with `index`
  always 0. Whether the port's menu keeps that is not checked.
- **Worth building behind the extension switch, when it exists (sections 4, 5 and 7).**
  `ENUM` comes first, as a checked type that would catch a `REDRAW_*` value passed
  where a `VICTORY_*` one belongs. Constants with a scope alone would not. QB64Rust
  built it on 2026-11-30 (OpenSpec change `extensions-switch-enum`, not yet in a
  release): a file turns it on with `$EXTENSIONS:ENUM`, and QB64pe then rejects
  that file. The game turned it on for every file on 2026-11-30 (`qb64rust.toml`). The
  five kinds of the events table's entries, four results that a SUB gives back
  and seven modes that a SUB takes are enums now, in `cws.bi`; their
  `SELECT CASE` blocks must name every member or have a `CASE ELSE`. `BYVAL`
  for BASIC procedures comes second; it would replace calls such as
  `menu_army_recruit((current_side))`. After them come defaults on `TYPE` fields
  and fields by name, which would replace most of `make_knobs.py`'s output. The
  knobs would first have to move into a `TYPE`.
- **Worth it, but only after a design (sections 1 and 2).** Module scope has the
  strongest evidence and the most risk. Private names alone would not have saved
  `fleet_at_sea`, since both names were meant to be seen everywhere; that needs
  qualified names. Keeping drawing and keyboard input out of `rules\` stays a
  project check under any module system. Revisit it when the engine split has an
  interface, as "Keeping the evidence current" says.
- **Not a compiler feature (sections 3 and 8).** One `.bm` file that includes the
  procedure files, included by both `cws.bas` and `tests/rules_test.bas`, removes
  the double list in plain BASIC. The positional `CITIES.GRD` is the game's format
  choice.

## 1. Files do not give names a scope

**Evidence.** [cws.bas](../cws.bas) textually includes the procedure files, and
[cws.bi](../cws.bi) holds their shared declarations and constants. Moving a SUB
to `game\` changes its home but does not give it a private namespace. During the
2026-11-13 predicate extraction, both compilers rejected the proposed FUNCTION
`fleet_at_sea`: it collides with `FLEET_AT_SEA` because names ignore case. The
function is now `fleet_is_at_sea` in [rules/navy.bm](../rules/navy.bm).
The failed name is recorded in the
[completed structure review](archived/devnotes-completed.md#done-the-review-of-the-structure-of-the-games-code), under
"Item 2, the state predicates".

**Cost and current answer.** Names need project-wide coordination. Subject
prefixes such as `army_`, `menu_` and `event_` provide that coordination by
convention; a move between folders provides no isolation.

**QB64Rust question.** Would qualified names and private declarations let a
`game` file and an engine file coexist with fewer coordinated renames? This is
concrete evidence for module scope. It does not establish a need for separate
compilation, a package manager or dynamic plugins.

## 2. Folder boundaries need checks outside BASIC

**Evidence.** Rules and computer decisions once used the menu's shared arrays
and selection as scratch space and results. The completed structure review's
"The menu's globals are a return channel" records the uses and their removal.
Current [rules/army/combine.bm](../rules/army/combine.bm), `army_list_combine_cities`,
and [rules/army/recruit.bm](../rules/army/recruit.bm), `army_recruit_cities`, fill caller-provided
arrays instead.
[tests/test_layers.py](../tests/test_layers.py) checks forbidden calls, screen
statements and access to menu state. Its `ALLOWED` table is currently empty.

**Cost and current answer.** `OPTION _EXPLICIT` catches undeclared names, but
does not stop rules from using declared UI state. The Python check enforces the
project's boundaries by reading source text. It is an additional tool to maintain.

**QB64Rust question.** Private state and explicit imports could enforce access
to names at compilation. This needs more than namespaces alone. A module system
would not automatically prohibit drawing or keyboard input; those restrictions
would still need a project check or a separately designed compiler facility.

## 3. The application and tests assemble the same source twice

**Evidence.** [cws.bas](../cws.bas) and
[tests/rules_test.bas](../tests/rules_test.bas) each list the procedure includes.
Both include `cws.bi`, including declarations for menus, pictures and test hooks.
[devnotes.md](devnotes.md), items 1 to 3, records why the original three linked
BASIC modules became one included program and why procedures and picture arrays
had to be moved so tests could include them without the main loop.

**Cost and current answer.** A file move must update both entry points. The
[modernization archive](archived/devnotes-completed.md#done-modernizing-the-code-of-civil-war-strategy), phase 9 step 7,
records a preceding commit that renamed files without updating the includes;
the next step repaired the build. Explicit include lists currently keep the
application and test program assembled correctly.

**QB64Rust question.** Could a module declare its own dependencies so application
and test entry points import the same unit? Dependency handling would address
this cost; scoped names alone would not. This example does not measure a build
speed benefit from separate compilation.

## 4. Groups of constants still share the integer domain

**Evidence.** `cws.bi` groups constants for menu results, event effects,
condition subjects, relations, redraw modes and victory rules. For example,
`REDRAW_NONE`, `REDRAW_FLEETS` and `REDRAW_MAP` describe `event_redraw()`, while
`VICTORY_MONTH` through `VICTORY_WIPED_OUT` describe victory results. These values
are stored and passed as ordinary integers. The completed structure review
explicitly identified the lack of `ENUM` as an input to this list.

**Cost and current answer.** Prefixes and comments identify the groups; their
membership is not expressed in the variable or parameter type. A wrong group's
integer can look valid. This is a maintenance risk, not a recorded failure here.

**QB64Rust question.** Would named enum groups improve declarations and checks?
Distinguish scoped integer constants from checked enum types: only the latter
would diagnose mixing groups. Preserve the numeric values used by files. Mixed
city-or-state values such as `fleet_city()` need a separate decision; an enum
alone would not model their full range.

## 5. Call syntax does not identify inputs and outputs

**Evidence.** [rules/battle.bm](../rules/battle.bm), `battle_fight`, returns
`winner`, `loser` and `rounds` through parameters; `battle_strengths` fills two
arrays. [rules/army/leaders.bm](../rules/army/leaders.bm), `army_generate_name`, changed both its
army argument and its name result until 2026-11-27. It now works on a local copy,
and `TestRomanLeavesItsTarget` in the rule suite checks that. Calls such as
`menu_army_recruit((current_side))` in `cws.bas` use an expression to pass a copy
of shared state.

**Cost and current answer.** A reader must consult the procedure to learn which
arguments change. Pure single-result procedures have become FUNCTIONs; commands
that change state and return a status remain SUBs. Multiple outputs and array
results remain explicit parameters.

**QB64Rust question.** Would parameter intent declarations or diagnostics make
these contracts clearer? Multiple return values are another possibility, but
these examples do not choose a syntax or justify converting state-changing
commands into expressions. Default reference passing remains necessary for
existing programs.

## 6. A scalar and an array can conceal a mistaken reference

**Evidence.** [ai/forces.bm](../ai/forces.bm), `ai_fortify`, explicitly declares
local scalar `side_cash`, while the shared array is also named `side_cash()`.
The fortification stop test reads the scalar, which stays zero, rather than
the side's funds. The comment preserves this original behavior. The
modernization archive's phase 10 notes also record this distinction.

**Cost and current answer.** Declaring the scalar satisfies `OPTION _EXPLICIT`
while preserving a misleading name. This is a known behavior kept by the
refactor, not a new fix to make as part of this list.

**Outcome (2026-11-15).** The user ruled it a typo. The test now reads
`side_cash(side)`, and the local scalar is gone
([rule-changes.md](rule-changes.md), G26).

**QB64Rust question.** An optional warning for a same-named scalar and visible
array, or a local never assigned before it is read, could expose this case.
Whether an existing warning already covers it should be checked before adding
one. Namespaces alone would not resolve an explicitly declared local scalar.

## 7. Editable events require a parser and a shared table

**Evidence.** [io/events_file.bm](../io/events_file.bm) parses event names,
conditions, effects and chance factors into the parallel arrays in `cws.bi`.
It calls `text_is_number` (`io/text.bm`) to validate numbers before conversion, and `load_events`
reports recognized definition errors through shared `event_file_error$`.
[rules/events.bm](../rules/events.bm) consumes the resulting table.

**Cost and current answer.** Moving events to data removed the need to rebuild
for content edits, but introduced parsing, limits and validation code. Some of
that work is inherent in the chosen event format. Private table state and a
clear loader result could improve the interface; modules would not remove the
parser.

**QB64Rust question.** Keep this as evidence to revisit if other ports repeat
the same parsing work. It does not yet justify a new language feature or a
general serialization library.

**Second case (2026-11-16).** [io/tuning_file.bm](../io/tuning_file.bm) reads
`scenarios/TUNING.DAT`, "name = value" lines, with the same trim, comment and
`text_is_number` steps. Each knob is a shared variable and a `CASE` of
`tuning_set`, because BASIC cannot look a variable up by its name. With 135
knobs, a Python script writes those lines from a table
(`tools/tuning/make_knobs.py`): a code generator outside the language, as the
folder rules needed a checker outside it (section 2).

**A number and a variable do not multiply alike.** A fraction written in the
code is a DOUBLE in a product, but the same fraction in a SINGLE variable is
not: `.3 * 95` assigned to an INTEGER gives 28 as a literal and 29 from a SINGLE.
Over the game's fractions and 0 to 3000, 112 products round differently, with
both compilers (2026-11-16). So every fractional knob is a DOUBLE. Nothing
warns of this; a named constant (`CONST`) would not have the problem, but a
constant cannot be read from a file.

## 8. A positional data file takes no new field

**Evidence.** On 2026-11-14 four city numbers in `rules\setup.bm` and
`ai\navy.bm` became constants in `cws.bi` (`VARY_REBEL_FLEET_CITY` and three
more; [the completed structure review](archived/devnotes-completed.md#done-the-review-of-the-structure-of-the-games-code)). A city's own column in
`CITIES.GRD` would have fitted better. But `load_cities`
([io/files.bm](../io/files.bm)) reads each line by position with `INPUT #`.
A new field changes the layout of both scenarios' files and of any scenario a
player made, and an old file then reads wrong without an error.

**Cost and current answer.** A war-wide `CONST` is the cheap place left. It holds
one value for the whole war, not one for each scenario or city.

**QB64Rust question.** None yet. A keyed format, such as the sections of
`EVENTS.DAT`, would take new fields; that is the game's format choice, not a
language feature.

## Findings that do not justify modules or records

- **Records already work.** Phase 10's
  [record trials](archived/devnotes-completed.md#done-modernizing-the-code-of-civil-war-strategy) measured strings, field
  arguments, copies, swaps and file input in both compilers. Records were
  reverted because longer field expressions bought little and whole-record
  copying would change which fields the game preserves. Shared arrays stay
  arrays, as decided on 2026-11-12.
- **War-specific choices still need design work.** Fixed city numbers, side
  privileges and Civil War rule constants would remain war-specific inside a
  module. Moving them behind a module name does not satisfy the second-war test.
- **DOS compatibility is a separate concern.** The GOSUB-stack and drawing
  differences measured in [the port archive](archived/devnotes-completed.md)
  required control-flow and pixel adjustments. They are evidence for
  compatibility work, not module scope.

## Keeping the evidence current

For each phase 11 step, add a concrete procedure or file, the obstruction, the
workaround used, and the smallest capability that might remove it. Keep resolved
examples and their outcomes. Record compiler trials with their versions when a
feature decision depends on compiler behavior.

The next additions should come from moving the map, pictures and rule constants
in step 1, and the remaining presentation and texts in steps 2 and 3. Keep those
observations separate from this initial evidence; those moves have not happened
yet. Revisit the QB64Rust feature decision when the engine split has a concrete
interface to assess.
