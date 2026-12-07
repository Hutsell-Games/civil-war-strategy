"""Tests of the theme values' table, the files written from it, and the shipped themes (no game is run)."""
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "theme"))
import make_theme  # noqa: E402


class ThemeTest(unittest.TestCase):
    def test_written_files_are_current(self):
        # io/theme_values.bi, io/theme_values.bm and themes/modern/THEME.DAT match values.txt.
        self.assertEqual(0, make_theme.main(["--check"]))

    def test_modern_names_every_value_at_its_default(self):
        text = (ROOT / "themes" / "modern" / "THEME.DAT").read_text(encoding="utf-8")
        found = {m.group(1): m.group(2).strip() for m in re.finditer(r"^(\w+) = ([^;]*)", text, re.M)}
        self.assertEqual({v.name: v.default for v in make_theme.read_table()}, found)

    def test_every_value_is_used_in_the_code(self):
        # The generated file sets every value, so it does not count as a use.
        source = "\n".join(p.read_text(encoding="latin-1") for folder in ("ui", "commands", "draw", "game", "io")
                           for p in (ROOT / folder).rglob("*.bm") if p.name != "theme_values.bm")
        source += (ROOT / "cws.bas").read_text(encoding="latin-1")
        unused = [v.name for v in make_theme.read_table()
                  if not re.search(r"(?<![A-Za-z0-9_])" + re.escape(v.var) + r"(?![A-Za-z0-9_])", source)]
        self.assertEqual([], unused)

    def test_the_list_names_the_two_themes_and_their_folders_exist(self):
        lines = [line for line in (ROOT / "themes" / "THEMES.LST").read_text(encoding="utf-8").splitlines() if line.strip()]
        folders = [line.split(",")[0].strip().strip('"') for line in lines]
        self.assertEqual(["modern", "original"], folders)
        for folder in folders:
            self.assertTrue((ROOT / "themes" / folder).is_dir(), folder)

    def test_original_sets_only_known_values(self):
        names = {v.name for v in make_theme.read_table()}
        text = (ROOT / "themes" / "original" / "THEME.DAT").read_text(encoding="utf-8")
        used = re.findall(r"^\s*(\w+)\s*=", text, re.M)
        self.assertEqual([], [n for n in used if n not in names])

    def test_variables_take_their_kinds_suffix(self):
        values = {v.name: v for v in make_theme.read_table()}
        self.assertEqual("theme_font$", values["font"].var)
        self.assertEqual("theme_city_names", values["city_names"].var)


if __name__ == "__main__":
    unittest.main()
