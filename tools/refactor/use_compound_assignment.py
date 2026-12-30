#!/usr/bin/env python3
"""Write `n = n + 1` as `n += 1`, and the same with - and * (QB64Rust's OPASSIGN extension, 2026-12-29).

    python -I tools/refactor/use_compound_assignment.py report   # what stays long, and why; changes nothing
    python -I tools/refactor/use_compound_assignment.py apply    # rewrites the files

A line is rewritten only where the result is the same. `t += v` is `t = t + (v)`, so these stay long:

- `t = t - a + b` and `t = t * a + b`, which mean something else with the parentheses;
- `t = t + a + b` where t, a or b can be a fraction, since adding a and b first can round differently. That is
  one with a suffix, a decimal point, `/`, `^` or a function such as `RND`, or a name some file declares
  `AS SINGLE`, `AS DOUBLE` or `AS _FLOAT`.

`t = a * t` becomes `t *= a`. The generated files, tests/ and tools/ are left alone.
tests/test_compound_assignment.py fails on a line that `apply` would rewrite.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tests"))
from test_ascii import sources  # noqa: E402
from test_style import split_comment, top_level, wrapped_whole  # noqa: E402

SKIP = ("io/tuning_knobs", "io/theme_values", "tests/", "tools/")
NAME = re.compile(r"[A-Za-z_][A-Za-z0-9_.]*[!%&#$~`]*")
LOGIC = re.compile(r"[=<>]|\b(AND|OR|XOR|EQV|IMP|NOT|_ANDALSO|_ORELSE)\b", re.I)
ARITHMETIC = re.compile(r" ([-+*/\\^]|MOD) ", re.I)
FRACTION = re.compile(r"[!#./^]|\b(RND|TIMER|VAL|SQR|EXP|LOG|SIN|COS|TAN|ATN|CSNG|CDBL)\b", re.I)
WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
# `x AS SINGLE` or `x(5) AS SINGLE`, and the list after `DIM AS SINGLE`.
FRACTION_NAME = re.compile(r"\b(?!(?:DIM|REDIM|STATIC|SHARED|_PRESERVE)\b)(\w+)(?:\([^()]*\))? +AS +"
                           r"(?:SINGLE|DOUBLE|_FLOAT)\b", re.I)
FRACTION_LIST = re.compile(r"\b(?:DIM|REDIM|STATIC|SHARED|_PRESERVE) +AS +(?:SINGLE|DOUBLE|_FLOAT) +(.+)", re.I)


def game_files():
    """The game's BASIC files that are written by hand."""
    return [path for path in sources() if not path.relative_to(ROOT).as_posix().startswith(SKIP)]


def fraction_names(lines):
    """The names, in lower case, that these lines declare AS SINGLE, AS DOUBLE or AS _FLOAT."""
    names = set()
    for line in lines:
        code = split_comment(line)[0]
        names.update(name.lower() for name in FRACTION_NAME.findall(code))
        listed = FRACTION_LIST.search(code)
        if listed:
            names.update(word.lower() for word in WORD.findall(top_level(listed.group(1))))
    return names


def all_fraction_names():
    """fraction_names of every BASIC file. A name counts in every file, whichever SUB declares it."""
    return fraction_names(line for path in sources() for line in path.read_text(encoding="ascii").splitlines())


def target_end(code, start):
    """The end of the name at start and of its index, or None when no name is there."""
    match = NAME.match(code, start)
    if not match:
        return None
    end = match.end()
    if code[end:end + 1] == "(":
        depth = 0
        while end < len(code):
            depth += (code[end] == "(") - (code[end] == ")")
            end += 1
            if depth == 0:
                break
    return end


def rewrite(line, fractions):
    """(the new line, None), (None, why it stays long), or (None, None) for any other line.
    fractions holds the names that fraction_names finds."""
    code, comment = split_comment(line)
    start = len(code) - len(code.lstrip())
    end = target_end(code, start)
    if end is None or not code.startswith(" = ", end):
        return None, None
    text = code.rstrip()
    target, rest = text[start:end], text[end + 3:]
    first = re.match(re.escape(target) + r" ([-+*]) (.+)$", rest)
    last = re.match(r"(.+) \* " + re.escape(target) + "$", rest)
    if first:
        op, value = first.groups()
    elif last and not ARITHMETIC.search(top_level(last.group(1))):
        op, value = "*", last.group(1)
    else:
        return None, None
    top = top_level(value)
    if LOGIC.search(top) or ":" in top:
        return None, "a comparison or logic"
    if op == "*" and ARITHMETIC.search(top):
        return None, "more after the product"
    if re.search(r" [-+] ", top):
        if op == "-":
            return None, "more after the difference"
        words = {word.lower() for word in WORD.findall(rest)}
        if "$" not in target and (FRACTION.search(rest) or words & fractions):
            return None, "a sum of fractions"
    if wrapped_whole(value):
        value = value.strip()[1:-1]
    return f"{code[:end]} {op}= {value}{code[len(text):]}{comment}", None


def main():
    """Report on the game's files, or rewrite them."""
    if sys.argv[1:] not in (["report"], ["apply"]):
        sys.exit(__doc__)
    fractions = all_fraction_names()
    total = 0
    for path in game_files():
        name = path.relative_to(ROOT).as_posix()
        lines = path.read_bytes().decode("ascii").split("\n")
        changed = 0
        for i, line in enumerate(lines):
            new, why = rewrite(line, fractions)
            if new:
                lines[i] = new
                changed += 1
            elif why:
                print(f"stays: {name}:{i + 1}: {line.strip()}  ({why})")
        total += changed
        if changed and sys.argv[1] == "apply":
            path.write_bytes("\n".join(lines).encode("ascii"))
    print(f"{total} lines {'rewritten' if sys.argv[1] == 'apply' else 'to rewrite'}")


if __name__ == "__main__":
    main()
