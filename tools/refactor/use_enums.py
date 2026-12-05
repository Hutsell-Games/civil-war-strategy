#!/usr/bin/env python3
"""Replace groups of CONSTs with the members of an ENUM (2026-11-30).

    python tools/refactor/use_enums.py report
    python tools/refactor/use_enums.py apply

The game turns on QB64Rust's checked ENUM type in qb64rust.toml. Each group of GROUPS was a run of
CONSTs in cws.bi and is now an ENUM block there, written by hand with the same values. This
script only renames the uses: each CONST's name becomes the enum's name, a dot and the member,
as EFFECT_CITY_NEUTRAL becomes EventEffect.CityNeutral. It changes every source file of the game
and tests/rules_test.bas, outside string literals. A CONST line of a renamed name that is still
there stops `apply`, since the block replaces it. Uses that need more than a rename (a SELECT
CASE that must name every member, a unit test's AssertEqualInt) are edited by hand.
"""
import re
import sys
from pathlib import Path

GAME = Path(__file__).resolve().parents[2]
FOLDERS = ("ai", "commands", "draw", "game", "io", "rules", "ui")

# Each group: the enum's name, then each CONST and its member. The first four are the results that a
# SUB gives back through a parameter; the next five, the kinds of the events table's entries; the
# last seven, the modes that a SUB takes.
GROUPS = {
    "CombineStatus": {
        "COMBINE_SKIPPED": "Skipped",
        "COMBINE_TOO_LARGE": "TooLarge",
        "COMBINE_JOINED": "Joined",
    },
    "SupplyResult": {
        "SUPPLY_CUT_OFF": "CutOff",
        "SUPPLY_NO_CASH": "NoCash",
        "SUPPLY_BOUGHT": "Bought",
    },
    "BombardResult": {
        "BOMBARD_HOLDS": "Holds",
        "BOMBARD_CAPITAL_HOLDS": "CapitalHolds",
        "BOMBARD_TURNS_NEUTRAL": "TurnsNeutral",
    },
    "FilesAction": {
        "FILES_BACK": "Back",
        "FILES_NEW_GAME": "NewGame",
        "FILES_QUIT": "Quit",
    },
    "ChanceKind": {
        "CHANCE_NUMBER": "Number",
        "CHANCE_WEIGHT": "Weight",
        "CHANCE_YEAR": "Year",
        "CHANCE_DIFFICULTY": "Difficulty",
    },
    "EventEffect": {
        "EFFECT_NONE": "None",
        "EFFECT_POINTS": "Points",
        "EFFECT_ENEMY_POINTS_TIMES": "EnemyPointsTimes",
        "EFFECT_CASH": "Cash",
        "EFFECT_SHIPS": "Ships",
        "EFFECT_SHIPS_TO_PORT": "ShipsToPort",
        "EFFECT_REINFORCE": "Reinforce",
        "EFFECT_ARMIES_GROW": "ArmiesGrow",
        "EFFECT_ENEMY_ARMIES_TIMES": "EnemyArmiesTimes",
        "EFFECT_EXPERIENCE": "Experience",
        "EFFECT_CITY_NEUTRAL": "CityNeutral",
    },
    "ConditionSubject": {
        "SUBJECT_ROLL": "Roll",
        "SUBJECT_YEAR": "Year",
        "SUBJECT_MONTH": "Month",
        "SUBJECT_CITIES": "Cities",
        "SUBJECT_ONCE": "Once",
        "SUBJECT_REALISM": "Realism",
    },
    "ConditionRelation": {
        "RELATION_IS": "Is",
        "RELATION_ABOVE": "Above",
        "RELATION_BELOW": "Below",
        "RELATION_AT_LEAST": "AtLeast",
        "RELATION_AT_MOST": "AtMost",
    },
    "EventRedraw": {
        "REDRAW_NONE": "None",
        "REDRAW_FLEETS": "Fleets",
        "REDRAW_MAP": "Map",
    },
    # The modes that a SUB takes as a parameter. MapMark and NavyOrder were numbered from 1 as
    # CONSTs and are numbered from 0 as enums; neither is saved or shown.
    "MapMark": {
        "MARK_MOVE_LINE": "MoveLine",
        "MARK_RECRUIT": "Recruit",
        "MARK_EXPLOSION": "Explosion",
        "MARK_ERASE_ARMY": "EraseArmy",
        "MARK_ERASE_LINE": "EraseLine",
        "MARK_FLASH_FRAME": "FlashFrame",
        "MARK_BOX": "Box",
        "MARK_RESTORE": "Restore",
        "MARK_POINTER": "Pointer",
        "MARK_ROAD": "Road",
    },
    "PickPurpose": {
        "PICK_ANY": "Any",
        "PICK_DRILL": "Drill",
        "PICK_DETACH": "Detach",
    },
    "NavyOrder": {
        "NAVY_BUILD": "Build",
        "NAVY_ATTACK": "Attack",
        "NAVY_SAIL": "Sail",
        "NAVY_RAID": "Raid",
        "NAVY_INVADE": "Invade",
    },
    "MessageDisplay": {
        "SHOW_HISTORY_ONLY": "HistoryOnly",
        "SHOW_LINE": "Line",
        "SHOW_BOX": "Box",
    },
    "TrainDraw": {
        "DRAW_ERASE": "Erase",
        "DRAW_SHOW": "Show",
    },
    "SnapshotAction": {
        "SNAP_SAVE": "Save",
        "SNAP_RESTORE": "Restore",
    },
    "ArmyPicture": {
        "ANIMATE_TAKE_PICTURE": "Take",
        "ANIMATE_PICTURE_TAKEN": "Taken",
    },
}

RENAMES = {const: f"{enum}.{member}" for enum, members in GROUPS.items() for const, member in members.items()}
WORD = re.compile(r"\b(" + "|".join(sorted(RENAMES, key=len, reverse=True)) + r")\b")


def sources() -> list[Path]:
    files = [GAME / "cws.bas", GAME / "cws.bi", GAME / "tests" / "rules_test.bas"]
    for folder in FOLDERS:
        files += sorted((GAME / folder).rglob("*.b[im]"))
    return files


def rename_line(line: str) -> str:
    """The line with each name renamed outside its string literals."""
    parts = line.split('"')
    for i in range(0, len(parts), 2):
        parts[i] = WORD.sub(lambda m: RENAMES[m.group(1)], parts[i])
    return '"'.join(parts)


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] not in ("report", "apply"):
        print(__doc__)
        return 2
    apply = sys.argv[1] == "apply"
    const_line = re.compile(r"^\s*CONST\s+(" + "|".join(RENAMES) + r")\b", re.IGNORECASE)
    stops = []
    writes = {}
    total = 0
    for path in sources():
        text = path.read_bytes().decode("latin-1")
        lines = text.splitlines(keepends=True)
        changed = 0
        for n, line in enumerate(lines):
            if const_line.match(line):
                stops.append(f"{path.relative_to(GAME)}:{n + 1}: {line.strip()}")
            new = rename_line(line)
            if new != line:
                changed += 1
                lines[n] = new
        if changed:
            total += changed
            print(f"{path.relative_to(GAME)}: {changed} lines")
            writes[path] = "".join(lines)
    if stops:
        print("stopped: these CONST lines are still there")
        for s in stops:
            print(f"    {s}")
        return 1
    if apply:
        for path, text in writes.items():
            path.write_bytes(text.encode("latin-1"))
    print(f"{total} lines {'changed' if apply else 'to change'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
