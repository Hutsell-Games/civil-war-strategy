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

The resolved items are in
[archived/qb64-friction-completed.md](archived/qb64-friction-completed.md): the
two lints, `ENUM`, section 6 and the SINGLE fractions of section 7. Sections keep
their numbers, so there is no section 6 here.

## What QB64Rust makes of this list (2026-11-28)

Reviewed on 2026-11-28 from QB64Rust's side. Its records are in QB64Rust's
`docs\DECISIONS.md` and `docs\SOMEDAY.md`; this section only says where each item went.

- **Worth building behind the extension switch (sections 5 and 7).** `BYVAL`
  for BASIC procedures; it would replace calls such as
  `menu_army_recruit((current_side))`. After it come defaults on `TYPE` fields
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

**Evidence.** `cws.bi` has 16 enums, a checked type (`ENUM`, turned on in
`qb64rust.toml`): the kinds of the events table's entries, results that a SUB
gives back and modes that a SUB takes. Other groups are still plain `CONST`s,
stored and passed as ordinary integers: the victory rules `VICTORY_MONTH`
through `VICTORY_WIPED_OUT`, the sides `SIDE_UNION` and `SIDE_REBEL`, and the
option values such as `GRAPHICS_*` and `SOUND_*`.

**Cost and current answer.** For those groups, prefixes and comments identify
the group; its membership is not expressed in the variable or parameter type. A
wrong group's integer can look valid. This is a maintenance risk, not a recorded
failure here.

**QB64Rust question.** None for those groups: `ENUM` is built, and making them
enums is the game's work. It must preserve the numeric values used by files. Mixed
city-or-state values such as `fleet_city()` need a separate decision; an enum
alone would not model their full range.

## 5. Call syntax does not identify inputs and outputs

**Evidence.** [ui/army.bm](../ui/army.bm), `menu_army_select`, returns
`army` and `city` through parameters; `battle_strengths`
([rules/battle.bm](../rules/battle.bm)) fills two arrays. [rules/army/leaders.bm](../rules/army/leaders.bm), `army_generate_name`, changed both its
army argument and its name result. It was fixed to work on a local copy,
and `TestRomanLeavesItsTarget` in the rule suite checks that. Calls such as
`menu_army_recruit((current_side))` in `cws.bas` use an expression to pass a copy
of shared state.

**Cost and current answer.** A reader must consult the procedure to learn which
arguments change. Pure single-result procedures have become FUNCTIONs. In
`rules/`, so have commands that change state and return a status, and procedures
with several results (QB64Rust's `RETURNVALUE`). Elsewhere those remain SUBs with
explicit parameters, and array results do everywhere.

**QB64Rust question.** Would parameter intent declarations or diagnostics make
these contracts clearer? Multiple return values are built. A FUNCTION with
several results is called only by a statement that takes them, never inside an
expression, so a state-changing command may use them. Default reference passing remains necessary for
existing programs.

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

**Every fractional knob is a DOUBLE.** A fraction in a SINGLE variable rounds
differently in a product than the same fraction written in the code. QB64Rust's
`single-fraction` lint warns of it. The measurement is in
[the archive](archived/qb64-friction-completed.md#7-a-number-and-a-variable-do-not-multiply-alike).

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

## 9. One question about a side and an army needs two functions

**Evidence (2026-12-12).** [rules/army.bm](../rules/army.bm) has
`side_is_computers (side)`, which holds the rule. It also has
`army_is_computers (army)`, which only calls `side_is_computers(army_side(army))`.
Three callers ask with a side (`rules/turn.bm`, `ui/turn.bm`, `ui/victory.bm`).
Two ask with an army (`ui/army.bm`, `ui/battle.bm`). The same step from army
to side shows up in other places: `ui/battle.bm` writes
`side_color_of(army_side(...))` four times.

**Cost and current answer.** Every question about a side that callers also ask
about an army needs a second function, with its own comment and tests. The
alternative is writing `army_side(...)` at each call, which makes the calls
longer. The user prefers the wrapper to the longer calls, so both functions stay.

**QB64Rust question.** QB64Rust has no overloading of a program's own SUBs and
FUNCTIONs. Overloading alone would not help here anyway: a side
(`SIDE_UNION`, `SIDE_REBEL`, plain `CONST`s in `cws.bi`) and an army number are
both integers. Two capabilities might remove the wrapper:

- Distinct types for sides and armies. For example, a side could be an `ENUM`.
  Overloading by type could then tell the two calls apart.
- The method syntax proposed in QB64Rust's `studies\48` §4.2, where
  `army.is_computers` is shorthand for a FUNCTION whose first parameter is the
  record. It needs records, and the game keeps parallel arrays (see "Records
  already work" below).

Neither is built.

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
workaround used, and the smallest capability that might remove it. A resolved
example moves, with its outcome, to
[archived/qb64-friction-completed.md](archived/qb64-friction-completed.md).
Record compiler trials with their versions when a feature decision depends on
compiler behavior.

The next additions should come from moving the map, pictures and rule constants
in step 1, and the remaining presentation and texts in steps 2 and 3. Keep those
observations separate from this initial evidence; those moves have not happened
yet. Revisit the QB64Rust feature decision when the engine split has a concrete
interface to assess.
