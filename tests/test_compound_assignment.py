"""`n += 1`, not `n = n + 1`:  python -m unittest discover -s tests -p "test_*.py"

The rule and its exceptions are in docs\\devnotes.md. tools\\refactor\\use_compound_assignment.py finds the
lines, and its `apply` rewrites them.
"""

import sys
import unittest

from test_ascii import ROOT

sys.path.insert(0, str(ROOT / "tools" / "refactor"))
from use_compound_assignment import all_fraction_names, fraction_names, game_files, rewrite  # noqa: E402


class CompoundAssignment(unittest.TestCase):
    """A variable that is added to, subtracted from or multiplied is written with +=, -= or *=."""

    def test_rewrites_the_long_forms(self):
        """Each long form becomes the short one with the same result."""
        for line, short in [
            ("    n = n + 1 ' note", "    n += 1 ' note"),
            ("    cash(side) = cash(side) - cost", "    cash(side) -= cost"),
            ("    n = n - (a - b)", "    n -= a - b"),
            ("    weight = .5 * weight", "    weight *= .5"),
            ("    n = n + a + b", "    n += a + b"),
            ('    t$ = t$ + "." + a$', '    t$ += "." + a$'),
            ("    days = days + 1", "    days += 1"),
        ]:
            self.assertEqual(rewrite(line, {"days"}), (short, None), line)

    def test_leaves_a_line_whose_result_could_change(self):
        """A line stays long where the parentheses of `t = t + (v)` could change its result."""
        for line in [
            "    n = n - a + b",
            "    n = n * a + b",
            "    n = n + a! + b",
            "    n = n + a / 2 + b",
            "    n = n + days + b",
            "    n = n + 2 * Days + b",
            "    days = days + a + b",
        ]:
            new, why = rewrite(line, {"days"})
            self.assertIsNone(new, line)
            self.assertIsNotNone(why, line)

    def test_finds_the_names_declared_as_fractions(self):
        """Every way to declare a fraction without a suffix is found, and nothing else."""
        lines = [
            "    DIM edge AS SINGLE ' not note AS SINGLE",
            "    DIM SHARED count AS INTEGER, Share(5) AS DOUBLE",
            "SUB show (row, half AS SINGLE)",
            "    DIM AS _FLOAT first, second(size)",
        ]
        self.assertEqual(fraction_names(lines), {"edge", "share", "half", "first", "second"})

    def test_the_game_uses_the_short_form(self):
        """No line of the game is one that the script would rewrite."""
        files = game_files()
        self.assertIn(ROOT / "rules" / "battle.bm", files)
        fractions = all_fraction_names()
        problems = []
        for path in files:
            for number, line in enumerate(path.read_text(encoding="ascii").splitlines(), 1):
                new = rewrite(line, fractions)[0]
                if new:
                    where = f"{path.relative_to(ROOT).as_posix()}:{number}"
                    problems.append(f"{where}: write it as: {new.strip()}")
        self.assertEqual(problems, [], "\n" + "\n".join(problems))


if __name__ == "__main__":
    unittest.main()
