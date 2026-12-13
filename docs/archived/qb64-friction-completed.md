# Done: what QB64 made awkward in Civil War Strategy

The resolved items of [qb64-friction.md](../qb64-friction.md), moved here on 2026-12-12. That
document keeps the open items. Sections keep the numbers they had there.

## What QB64Rust made of the list (2026-11-28): the parts that are built

Reviewed on 2026-11-28 from QB64Rust's side. Its records are in QB64Rust's `docs\DECISIONS.md`.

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
- **`ENUM`, built behind the extension switch (section 4).** `ENUM` came first, as
  a checked type that would catch a `REDRAW_*` value passed where a `VICTORY_*`
  one belongs. Constants with a scope alone would not. QB64Rust built it on
  2026-11-30 (OpenSpec change `extensions-switch-enum`): a file turns it on with
  `$EXTENSIONS:ENUM`, and QB64pe then rejects that file. The game turned it on for
  every file on 2026-11-30 (`qb64rust.toml`). The five kinds of the events table's
  entries, four results that a SUB gives back and seven modes that a SUB takes
  became enums in `cws.bi`; their `SELECT CASE` blocks must name every member or
  have a `CASE ELSE`.

## 4. Groups of constants shared the integer domain

**Evidence.** `cws.bi` grouped constants for menu results, event effects,
condition subjects, relations, redraw modes and victory rules. For example,
`REDRAW_NONE`, `REDRAW_FLEETS` and `REDRAW_MAP` described `event_redraw()`, while
`VICTORY_MONTH` through `VICTORY_WIPED_OUT` described victory results. These values
were stored and passed as ordinary integers. The completed structure review
explicitly identified the lack of `ENUM` as an input to this list.

**Cost and answer at the time.** Prefixes and comments identified the groups;
their membership was not expressed in the variable or parameter type. A wrong
group's integer could look valid. This was a maintenance risk, not a recorded
failure.

**QB64Rust question.** Would named enum groups improve declarations and checks?
Distinguish scoped integer constants from checked enum types: only the latter
would diagnose mixing groups. Preserve the numeric values used by files.

**Outcome (2026-11-30).** QB64Rust built `ENUM` as a checked type, and the game
uses it (the bullet above). The groups that are still plain constants are in
section 4 of `qb64-friction.md`.

## 6. A scalar and an array can conceal a mistaken reference

**Evidence.** [ai/forces.bm](../../ai/forces.bm), `ai_fortify`, explicitly declared
local scalar `side_cash`, while the shared array is also named `side_cash()`.
The fortification stop test read the scalar, which stayed zero, rather than
the side's funds. A comment preserved this original behavior. The
modernization archive's phase 10 notes also record this distinction.

**Cost and answer at the time.** Declaring the scalar satisfied
`OPTION _EXPLICIT` while preserving a misleading name. It was a known behavior
kept by the refactor.

**Outcome (2026-11-15).** The user ruled it a typo. The test now reads
`side_cash(side)`, and the local scalar is gone
([rule-changes.md](../rule-changes.md), G26).

**QB64Rust question.** An optional warning for a same-named scalar and visible
array, or a local never assigned before it is read, could expose this case.
Namespaces alone would not resolve an explicitly declared local scalar.

**Outcome (2026-11-28).** QB64Rust's `never-set` lint warns of it (the first
bullet above).

## 7. A number and a variable do not multiply alike

Found with the tuning knobs of section 7, "Editable events require a parser and a
shared table".

A fraction written in the code is a DOUBLE in a product, but the same fraction
in a SINGLE variable is not: `.3 * 95` assigned to an INTEGER gives 28 as a
literal and 29 from a SINGLE. Over the game's fractions and 0 to 3000, 112
products round differently, with both compilers (2026-11-16). So every
fractional knob is a DOUBLE. Nothing warned of this; a named constant (`CONST`)
would not have the problem, but a constant cannot be read from a file.

**Outcome (2026-11-28).** QB64Rust's `single-fraction` lint warns of it (the
first bullet above).
