"""A loop's counter is declared in its FOR line:  python -m unittest discover -s tests -p "test_*.py"

The rule and its exceptions are in docs\\devnotes.md. tools\\refactor\\declare_loop_counters.py finds the
counters, and its `apply` moves them.
"""

import sys
import unittest

from test_ascii import ROOT

sys.path.insert(0, str(ROOT / "tools" / "refactor"))
from declare_loop_counters import rewrite  # noqa: E402
from use_compound_assignment import game_files  # noqa: E402


class LoopCounters(unittest.TestCase):
    """A counter that only its loops use is declared in their FOR lines."""

    def test_moves_a_counter_into_each_of_its_loops(self):
        """The DIM goes, and every loop of the counter declares it."""
        lines = [
            "SUB show (side)",
            "    DIM army AS INTEGER",
            "    DIM total AS LONG",
            "    FOR army = 1 TO 3 ' note",
            "        total += army_size(army)",
            "    NEXT army",
            "    FOR army = 5 TO 1 STEP -1",
            "        CALL draw(army)",
            "    NEXT",
            '    PRINT "army"; this.army; total \' army',
            "END SUB",
        ]
        new, moved, stays = rewrite(lines)
        self.assertEqual(new, [
            "SUB show (side)",
            "    DIM total AS LONG",
            "    FOR army AS INTEGER = 1 TO 3 ' note",
            "        total += army_size(army)",
            "    NEXT army",
            "    FOR army AS INTEGER = 5 TO 1 STEP -1",
            "        CALL draw(army)",
            "    NEXT",
            '    PRINT "army"; this.army; total \' army',
            "END SUB",
        ])
        self.assertEqual((moved, stays), (["army"], []))

    def test_leaves_a_counter_that_is_used_outside_its_loops(self):
        """A counter read after its loop, set before it, or read in its own FOR line keeps its DIM."""
        for before, loop, after in [
            ("    x = 1", "    FOR k = 1 TO 6", "    IF k > 6 THEN"),
            ("    k = 2", "    FOR k = 1 TO 6", "    x = 1"),
            ("    x = 1", "    FOR k = 1 TO k + 6", "    x = 1"),
        ]:
            lines = ["SUB a", "    DIM k AS INTEGER", before, loop, "    NEXT k", after, "END SUB"]
            new, moved, stays = rewrite(lines)
            self.assertEqual((new, moved), (lines, []))
            self.assertEqual([name for _, name, _ in stays], ["k"])

    def test_looks_at_one_procedure_at_a_time(self):
        """The same name in the next SUB does not keep a DIM, nor does it get the counter's type."""
        lines = ["SUB a", "    DIM k AS LONG", "    FOR k = 1 TO 6", "    NEXT k", "END SUB",
                 "SUB b (k)", "    FOR k = 1 TO 6", "    NEXT k", "END SUB"]
        new, moved, _ = rewrite(lines)
        self.assertEqual(new, ["SUB a", "    FOR k AS LONG = 1 TO 6", *lines[3:]])
        self.assertEqual(moved, ["k"])

    def test_the_game_declares_its_counters_in_their_loops(self):
        """No DIM of the game is one that the script would move."""
        files = game_files()
        self.assertIn(ROOT / "rules" / "battle.bm", files)
        problems = []
        for path in files:
            moved = rewrite(path.read_text(encoding="ascii").splitlines())[1]
            for name in moved:
                where = path.relative_to(ROOT).as_posix()
                problems.append(f"{where}: declare `{name}` in its FOR line, not in a DIM")
        self.assertEqual(problems, [], "\n" + "\n".join(problems))


if __name__ == "__main__":
    unittest.main()
