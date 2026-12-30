"""A variable is declared with its first value:  python -m unittest discover -s tests -p "test_*.py"

The rule and its exceptions are in docs\\devnotes.md. tools\\refactor\\declare_with_value.py finds the
variables, and its `apply` joins the lines.
"""

import sys
import unittest

from test_ascii import ROOT

sys.path.insert(0, str(ROOT / "tools" / "refactor"))
from declare_with_value import rewrite  # noqa: E402
from use_compound_assignment import game_files  # noqa: E402


def sub(*body):
    """The lines of a SUB with this body."""
    return ["SUB show (side)", *(f"    {line}" for line in body), "END SUB"]


class DeclareWithValue(unittest.TestCase):
    """A DIM and the first real value of its variable are one line."""

    def test_joins_the_dim_and_the_first_value(self):
        """The DIM moves down to the assignment, whose comment stays."""
        new, joined, stays = rewrite(sub(
            "DIM total AS LONG",
            "DIM title$",
            "",
            "CALL clear_screen()",
            "total = side_cash(side) ' note",
            'title$ = "total = "',
            "PRINT title$; total",
        ))
        self.assertEqual(new, sub(
            "CALL clear_screen()",
            "DIM total AS LONG = side_cash(side) ' note",
            'DIM title$ = "total = "',
            "PRINT title$; total",
        ))
        self.assertEqual((joined, stays), (["total", "title"], []))

    def test_leaves_a_plain_dim(self):
        """A DIM stays plain where the first value is not the real one, or not the first use."""
        for why, body in [
            ("a blank start", ["n = 0", "PRINT n"]),
            ("a blank start", ["n = FALSE ' note", "PRINT n"]),
            ("its first value is replaced right after", ["n = 5", "IF side = 1 THEN", "    n = 6", "END IF"]),
            ("its first value is replaced right after", ["n = 5", "k = 1", "IF k = 1 THEN", "    n = 6", "END IF"]),
            ("its first value is replaced right after", ["n = 5", "' note", "n = 6"]),
            ("its first value is inside a block", ["IF side = 1 THEN", "    n = 6", "END IF"]),
            ("its first value is inside a block", ["$IF WASM THEN", "    n = 6", "$END IF"]),
            ("its first use is no assignment", ["CALL count_ships(n)", "n = 6"]),
            ("its first value reads it", ["n = n + 1"]),
        ]:
            lines = sub("DIM n AS INTEGER", *body)
            new, joined, stays = rewrite(lines)
            self.assertEqual((new, joined), (lines, []), body)
            self.assertEqual(stays, [(2, "n", why)])

    def test_joins_where_a_later_if_only_adds(self):
        """An IF that adds to the value, or one further down, does not replace it."""
        for body in [
            ["n = 5", "IF side = 1 THEN", "    n += 6", "END IF"],
            ["n = 5", "PRINT n", "IF side = 1 THEN", "    n = 6", "END IF"],
            ["n = 5", "down = 1", "format$ = title$"],
            ["n = 5", "IF side = 1 THEN", "    PRINT n", "END IF", "n = 6"],
        ]:
            new, joined, _ = rewrite(sub("DIM n AS INTEGER", *body))
            self.assertEqual(new, sub("DIM n AS INTEGER = 5", *body[1:]))
            self.assertEqual(joined, ["n"])

    def test_a_name_that_starts_like_a_loop_opens_none(self):
        """`down = 1` is no DO, so the value after it is not inside a block."""
        new = rewrite(sub("DIM n AS INTEGER", "down = 1", "n = 5"))[0]
        self.assertEqual(new, sub("down = 1", "DIM n AS INTEGER = 5"))

    def test_the_game_declares_its_variables_with_their_values(self):
        """No DIM of the game is one that the script would join."""
        files = game_files()
        self.assertIn(ROOT / "rules" / "battle.bm", files)
        problems = []
        for path in files:
            for name in rewrite(path.read_text(encoding="ascii").splitlines())[1]:
                where = path.relative_to(ROOT).as_posix()
                problems.append(f"{where}: declare `{name}` with its first value")
        self.assertEqual(problems, [], "\n" + "\n".join(problems))


if __name__ == "__main__":
    unittest.main()
