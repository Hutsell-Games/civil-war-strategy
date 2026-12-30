#!/usr/bin/env python3
"""Join a DIM and the variable's first value (QB64Rust's DIMINIT extension, 2026-12-30).

    python -I tools/refactor/declare_with_value.py report   # which variables keep a plain DIM, and why; changes nothing
    python -I tools/refactor/declare_with_value.py apply    # rewrites the files

`DIM scale AS INTEGER` at the top of a SUB and `scale = size + 1` further down become
`DIM scale AS INTEGER = size + 1`, where the assignment stood. The line does what the assignment did, so nothing
is computed at another time. The first line that names the variable must be that assignment, and it must stand
outside every loop, IF and SELECT CASE.

The DIM stays plain where the first value is not the real one:

- a blank start: 0, FALSE or "";
- a value that is replaced right after: in the assignments that follow it, or in the IF or SELECT CASE after them.

The generated files, tests/ and tools/ are left alone. tests/test_declare_with_value.py fails on a DIM that
`apply` would join.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tests"))
sys.path.insert(0, str(ROOT / "tools" / "refactor"))
from test_style import split_comment  # noqa: E402
from declare_loop_counters import START, code_of, scopes  # noqa: E402
from use_compound_assignment import game_files  # noqa: E402

DIM = re.compile(r"\s*(DIM +(\w+)([%&!#$]?)(?: +AS +[\w ]+?)?)\s*$", re.I)
OPEN = re.compile(r"\s*((FOR|DO|WHILE|SELECT +CASE)\b|\$?IF\b.*\bTHEN\s*$)", re.I)
CLOSE = re.compile(r"\s*((NEXT|LOOP|WEND|END +SELECT|END +IF)\b|\$END +IF\b)", re.I)
CHOICE = re.compile(r"\s*(IF|SELECT +CASE)\b", re.I)
# An assignment to a plain variable, or a DIM with a value.
SETS = re.compile(r"\s*(DIM +)?\w+[%&!#$]?( +AS +\w+)? = ", re.I)
BLANK = re.compile(r'0|FALSE|""', re.I)


def depths(codes, first, end):
    """How many loops, IFs and SELECT CASEs each line of the scope stands in, by line."""
    depth = 0
    found = {}
    for i in range(first, end):
        if CLOSE.match(codes[i]):
            depth -= 1
        found[i] = depth
        if OPEN.match(codes[i]):
            depth += 1
    return found


def replaced_next(codes, depth, at, end, assigns):
    """Whether the variable gets another value right after line at: in the assignments that follow it, or in the
    IF or SELECT CASE after them."""
    after = at + 1
    while after < end and (not codes[after].strip() or SETS.match(codes[after])):
        if assigns.match(codes[after]):
            return True
        after += 1
    if after == end or not CHOICE.match(codes[after]):
        return False
    for i in range(after + 1, end):
        if depth[i] == depth[after]:
            return False
        if assigns.match(codes[i]):
            return True
    return False


def join(lines, codes, depth, at, end):
    """(the assignment's line, None) for the DIM of line at, or (None, why it stays plain)."""
    _, name, suffix = DIM.match(codes[at]).groups()
    # A member (`city.name`) is not a use, and neither is another variable of the name with another suffix.
    tail = re.escape(suffix) if suffix in ("$", "&", "!", "#") else r"%?(?![$&!#])"
    word = re.compile(rf"(?<![\w.]){name}(?!\w){tail}", re.I)
    assigns = re.compile(rf"\s*{name}(?!\w){tail} = ", re.I)
    first = next((i for i in range(at + 1, end) if word.search(codes[i])), None)
    if first is None:
        return None, "nothing uses it"
    if not assigns.match(codes[first]):
        return None, "its first use is no assignment"
    if depth[first] > 0:
        return None, "its first value is inside a block"
    value = codes[first][assigns.match(codes[first]).end():].strip()
    if word.search(value):
        return None, "its first value reads it"
    # In codes every string is empty, so the blank start is looked for in the line itself.
    if BLANK.fullmatch(split_comment(lines[first])[0].split(" = ", 1)[1].strip()):
        return None, "a blank start"
    if replaced_next(codes, depth, first, end, assigns):
        return None, "its first value is replaced right after"
    return first, None


def rewrite(lines):
    """(the new lines, the names joined, [(line number, name, why its DIM stays plain)])."""
    codes = [code_of(line) for line in lines]
    new = list(lines)
    joined = []
    stays = []
    for first, end in scopes(codes):
        depth = depths(codes, first, end)
        for at in range(first, end):
            found = DIM.match(codes[at])
            if not found or depth[at] > 0:
                continue
            target, why = join(lines, codes, depth, at, end)
            if target is None:
                stays.append((at + 1, found.group(2), why))
                continue
            if "'" in lines[at]:
                stays.append((at + 1, found.group(2), "its DIM has a comment"))
                continue
            line = lines[target]
            indent = line[:len(line) - len(line.lstrip())]
            new[target] = f"{indent}{found.group(1)} = {line.split(' = ', 1)[1]}"
            new[at] = None
            joined.append(found.group(2))
        # No blank line right after the header, where the DIM lines were.
        if START.match(codes[first]) and new[first + 1] is None:
            rest = next(i for i in range(first + 1, end) if new[i] is not None)
            if not new[rest].strip():
                new[rest] = None
    return [line for line in new if line is not None], joined, stays


def main():
    """Report on the game's files, or rewrite them."""
    if sys.argv[1:] not in (["report"], ["apply"]):
        sys.exit(__doc__)
    total = 0
    for path in game_files():
        name = path.relative_to(ROOT).as_posix()
        new, joined, stays = rewrite(path.read_bytes().decode("ascii").split("\n"))
        for number, variable, why in stays:
            print(f"stays: {name}:{number}: {variable}  ({why})")
        total += len(joined)
        if joined and sys.argv[1] == "apply":
            path.write_bytes("\n".join(new).encode("ascii"))
    print(f"{total} variables {'declared' if sys.argv[1] == 'apply' else 'to declare'} with their first value")


if __name__ == "__main__":
    main()
