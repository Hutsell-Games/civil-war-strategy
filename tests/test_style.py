"""Style rules of the BASIC source, checked on its text:  python -m unittest discover -s tests -p "test_*.py"

A flag set from a comparison puts the comparison in parentheses (docs\\modernize-plan.md, "Names
and declarations"). BASIC writes both assignment and comparison with "=", so

    raze = menu_choice = 2

reads as a chain. The rule asks for

    raze = (menu_choice = 2)

The check finds a line of one assignment whose value has a comparison (=, <>, <, >, <=, >=)
outside any parentheses. A value already wrapped whole, such as (a = b), passes, and so does
(a = b) AND c, whose comparison is inside parentheses.
"""

import re
import unittest
from pathlib import Path

from test_ascii import ROOT, sources

# The start of a line that is a statement, not an assignment.
KEYWORDS = {
    "if", "elseif", "else", "for", "const", "dim", "redim", "shared", "static", "case", "do",
    "loop", "while", "wend", "select", "print", "call", "let", "return", "type", "declare",
}

# The target of an assignment: a name with its type suffix, and an index in parentheses. Or the name and
# type of a DIM with a value.
TARGET = re.compile(r"\s*(?:DIM +)?([A-Za-z_][A-Za-z0-9_.]*[!%&#$~`]*)(?: +AS +\w+)?\s*", re.I)


def split_comment(line):
    """The code of line and its comment ("" when none): the comment starts at a ' outside a string."""
    in_string = False
    for i, char in enumerate(line):
        if char == '"':
            in_string = not in_string
        elif char == "'" and not in_string:
            return line[:i], line[i:]
    return line, ""


def top_level(text):
    """The characters of text outside strings and parentheses, others replaced by a space."""
    out = []
    depth = 0
    in_string = False
    for char in text:
        if char == '"':
            in_string = not in_string
            out.append(" ")
        elif in_string:
            out.append(" ")
        elif char == "(":
            depth += 1
            out.append(" ")
        elif char == ")":
            depth -= 1
            out.append(" ")
        else:
            out.append(char if depth == 0 else " ")
    return "".join(out)


def wrapped_whole(value):
    """Whether value is one pair of parentheses around the whole of it."""
    value = value.strip()
    if not (value.startswith("(") and value.endswith(")")):
        return False
    depth = 0
    in_string = False
    for i, char in enumerate(value):
        if char == '"':
            in_string = not in_string
        elif in_string:
            continue
        elif char == "(":
            depth += 1
        elif char == ")":
            depth -= 1
            if depth == 0 and i < len(value) - 1:
                return False
    return True


def bare_comparison(line):
    """For an assignment whose value has a comparison outside parentheses: (start, value, comment),
    where start is the line up to and including "= ". None for any other line."""
    code, comment = split_comment(line.rstrip("\r\n"))
    match = TARGET.match(code)
    if not match or match.group(1).lower() in KEYWORDS:
        return None
    rest = code[match.end():]
    # An index: target(...) =
    if rest.startswith("("):
        depth = 0
        for i, char in enumerate(rest):
            depth += char == "("
            depth -= char == ")"
            if depth == 0:
                break
        rest = rest[i + 1:]
    head = len(code) - len(rest)
    found = re.match(r"\s*[-+*]?=\s*", rest)
    if not found:
        return None
    value = rest[found.end():].rstrip()
    if not value or ":" in top_level(value) or wrapped_whole(value):
        return None
    if not re.search(r"<>|<=|>=|[=<>]", top_level(value)):
        return None
    return code[:head + found.end()], value, comment


class FlagStyle(unittest.TestCase):
    """Every comparison that a variable takes is in parentheses."""

    def test_finds_the_bare_forms(self):
        self.assertIsNotNone(bare_comparison("    raze = menu_choice = 2"))
        self.assertIsNotNone(bare_comparison('    autoplay = ENVIRON$("CWS_AUTOPLAY") = "1"'))
        self.assertIsNotNone(bare_comparison("        met(i) = amount! <= limit! ' note"))
        self.assertIsNotNone(bare_comparison("    matches(i) += side = current_side"))
        self.assertIsNotNone(bare_comparison("    DIM raze AS INTEGER = menu_choice = 2"))

    def test_passes_the_other_forms(self):
        for line in [
            "    raze = (menu_choice = 2)",
            "    shown = (side = current_side) OR (players <> 2)",
            "    total = total + 1",
            "    total += 1",
            "    IF a = b THEN c = 1",
            "    CONST A = 1",
            "    DIM raze AS INTEGER = (menu_choice = 2)",
            "    DIM SHARED grid(5) AS INTEGER",
            '    message$ = "a = b"',
            "    share! = (size / count)",
            "    x = f(a = b)",
        ]:
            self.assertIsNone(bare_comparison(line), line)

    def test_comparisons_taken_by_a_variable_are_in_parentheses(self):
        problems = []
        for path in sources():
            for number, line in enumerate(path.read_text(encoding="ascii").splitlines(), 1):
                if bare_comparison(line):
                    where = f"{path.relative_to(ROOT).as_posix()}:{number}"
                    problems.append(f"{where}: put the comparison in parentheses: {line.strip()}")
        self.assertEqual(problems, [], "\n" + "\n".join(problems))


if __name__ == "__main__":
    unittest.main()
