#!/usr/bin/env python3
"""Declare a loop's counter in its FOR line (QB64Rust's DIMINIT extension, 2026-12-30).

    python -I tools/refactor/declare_loop_counters.py report   # which counters stay in a DIM, and why; changes nothing
    python -I tools/refactor/declare_loop_counters.py apply    # rewrites the files

`DIM army AS INTEGER` and `FOR army = 1 TO 3` become `FOR army AS INTEGER = 1 TO 3`. Such a counter is known only
from its FOR line to its NEXT. So a counter keeps its DIM when its SUB or FUNCTION names it anywhere else, as
where it is read after an EXIT FOR. A counter that is a parameter, a STATIC or a shared variable is left alone.

The generated files, tests/ and tools/ are left alone. tests/test_loop_counters.py fails on a DIM that `apply`
would remove.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tests"))
sys.path.insert(0, str(ROOT / "tools" / "refactor"))
from test_style import split_comment  # noqa: E402
from use_compound_assignment import game_files  # noqa: E402

DIM = re.compile(r"\s*DIM +(\w+) +AS +([\w ]+?)\s*$", re.I)
FOR = re.compile(r"\s*FOR +(\w+)( *=)", re.I)
ANY_FOR = re.compile(r"\s*FOR\b", re.I)
NEXT = re.compile(r"\s*NEXT\b", re.I)
START = re.compile(r"\s*(SUB|FUNCTION)\b", re.I)
END = re.compile(r"\s*END +(SUB|FUNCTION)\b", re.I)
STRING = re.compile(r'"[^"]*"')


def code_of(line):
    """The code of a line: no comment, and each string empty."""
    return STRING.sub('""', split_comment(line)[0])


def scopes(codes):
    """(first, end) of each SUB and FUNCTION, and of each stretch of the main program between them."""
    first = 0
    for i, code in enumerate(codes):
        if START.match(code):
            if i > first:
                yield first, i
            first = i
        elif END.match(code):
            yield first, i + 1
            first = i + 1
    if first < len(codes):
        yield first, len(codes)


def loops(codes, first, end):
    """(FOR line, NEXT line) of each loop of the scope. The source has one statement a line."""
    opened = []
    for i in range(first, end):
        if ANY_FOR.match(codes[i]):
            opened.append(i)
        elif NEXT.match(codes[i]):
            yield opened.pop(), i


def rewrite(lines):
    """(the new lines, the names declared in a FOR line, [(line number, name, why its DIM stays)])."""
    codes = [code_of(line) for line in lines]
    new = list(lines)
    moved = []
    stays = []
    for first, end in scopes(codes):
        spans = list(loops(codes, first, end))
        for at in range(first, end):
            found = DIM.match(codes[at])
            if not found:
                continue
            name, kind = found.groups()
            own = [(a, b) for a, b in spans
                   if FOR.match(codes[a]) and FOR.match(codes[a]).group(1).lower() == name.lower()]
            if not own:
                continue
            # A member (`city.name`) is not a use, and neither is another variable of the name with a suffix.
            word = re.compile(rf"(?<![\w.]){name}(?![\w$!#&~`])", re.I)
            outside = [i for i in range(first, end) if i != at and word.search(codes[i])
                       and not any(a <= i <= b for a, b in own)]
            if outside:
                stays.append((at + 1, name, f"line {outside[0] + 1} names it outside its loops"))
            elif any(len(word.findall(codes[a])) > 1 for a, _ in own):
                stays.append((at + 1, name, "its FOR line reads it"))
            elif split_comment(lines[at])[1]:
                stays.append((at + 1, name, "its DIM has a comment"))
            else:
                for a, _ in own:
                    new[a] = FOR.sub(lambda m: f"{m.group(0)[:-len(m.group(2))]} AS {kind}{m.group(2)}", lines[a], count=1)
                new[at] = None
                moved.append(name)
    return [line for line in new if line is not None], moved, stays


def main():
    """Report on the game's files, or rewrite them."""
    if sys.argv[1:] not in (["report"], ["apply"]):
        sys.exit(__doc__)
    total = 0
    for path in game_files():
        name = path.relative_to(ROOT).as_posix()
        new, moved, stays = rewrite(path.read_bytes().decode("ascii").split("\n"))
        for number, counter, why in stays:
            print(f"stays: {name}:{number}: {counter}  ({why})")
        total += len(moved)
        if moved and sys.argv[1] == "apply":
            path.write_bytes("\n".join(new).encode("ascii"))
    print(f"{total} counters {'moved' if sys.argv[1] == 'apply' else 'to move'} into their FOR lines")


if __name__ == "__main__":
    main()
