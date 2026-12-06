#!/usr/bin/env python3
"""Writes the theme values' code and the modern theme's file from tools/theme/values.txt.

    python -I tools/theme/make_theme.py            # writes the three files
    python -I tools/theme/make_theme.py --check    # exit code 1 when one of them is out of date

    io/theme_values.bi        the values' shared variables and the numbers of the words
    io/theme_values.bm        theme_defaults and theme_set
    themes/modern/THEME.DAT   every value at its default, with its comment

BASIC cannot look a variable up by its name, so each value needs a line in each of these. The
table keeps them in step, as tools/tuning/knobs.txt does for the tuning knobs. The reader of a
theme's file, and the checks of a value that theme_set calls, are in io/theme_file.bm.
"""

from __future__ import annotations

import re
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TABLE = Path(__file__).resolve().parent / "values.txt"
NOTE = "Written by tools/theme/make_theme.py from tools/theme/values.txt. Do not edit."

# The 16 colors by their numbers, as a theme's file may name them.
COLOR_NAMES = ["black", "blue", "green", "cyan", "red", "magenta", "brown", "gray", "dark gray",
               "light blue", "light green", "light cyan", "light red", "light magenta", "yellow",
               "white"]

FILE_HEAD = """\
; Civil War Strategy: the modern theme.
;
; A theme is a folder of themes/ with a THEME.DAT like this one, and a line in themes/THEMES.LST,
; which gives the name the Utility menu shows (Display, then Theme). To make a theme, copy this
; folder, change the values, and add a line for it to THEMES.LST.
;
; Each line is "name = value". A ";" starts a comment. A value left out keeps the value below,
; so a theme's file may hold only the lines it changes. A name the game does not know, or a value
; that the name does not allow, stops the game with a message naming the file and the line.
;
; A color is one of the 16 colors of the screen, by its number or by its name: 0 black, 1 blue,
; 2 green, 3 cyan, 4 red, 5 magenta, 6 brown, 7 gray, 8 dark gray, 9 light blue, 10 light green,
; 11 light cyan, 12 light red, 13 light magenta, 14 yellow, 15 white. The game does not check
; that two colors differ: a menu's highlight in its frame's color cannot be seen.
;
; The palette sets the red, green and blue of each of the 16 colors, as six hexadecimal digits:
; palette_1 = 000060 shows everything in color 1 in a darker blue, the pictures included. The
; defaults are the colors of the screen of the DOS game, SCREEN 12.
;
; A picture file in the theme's folder, of a name that graphics/ has (MTN.PNG, FACE1.PNG), is
; drawn in place of the one in graphics/. It must be of the same size, in the 16 colors.
;
; The values below are the modern theme's own. Keep this file as it is: the game's defaults are
; the same values, and a new theme starts from a copy.
;
; Written by tools/theme/make_theme.py from tools/theme/values.txt, which is where a value is
; added or its default changed.
"""


@dataclass(frozen=True)
class Value:
    name: str
    kind: str
    words: tuple[str, ...]
    default: str
    about: str
    group: str

    @property
    def var(self) -> str:
        return "theme_" + self.name + {"file": "$", "rgb": "&"}.get(self.kind, "")

    def word_const(self, word: str) -> str:
        return f"THEME_{self.name}_{word}".upper()

    @property
    def basic_default(self) -> str:
        """The default as the code sets it."""
        if self.kind == "file":
            return f'"{self.default}"'
        if self.kind == "word":
            return self.word_const(self.default)
        if self.kind == "color":
            return str(COLOR_NAMES.index(self.default))
        return f"&H{self.default.upper()}&"


def read_table() -> list[Value]:
    values, group = [], ""
    for n, line in enumerate(TABLE.read_text(encoding="utf-8").splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("["):
            group = line.strip("[]")
            continue
        parts = [p.strip() for p in line.split("|", 3)]
        if len(parts) != 4:
            sys.exit(f"values.txt line {n}: needs name | kind | default | what it is")
        name, kind_text, default, about = parts
        kind, *words = kind_text.split()
        if not re.fullmatch(r"[a-z][a-z0-9_]*", name):
            sys.exit(f"values.txt line {n}: a name is lower-case letters, digits and _")
        if kind not in ("file", "word", "color", "rgb"):
            sys.exit(f"values.txt line {n}: unknown kind {kind}")
        if (kind == "word") != bool(words):
            sys.exit(f"values.txt line {n}: only a word value lists its words")
        if kind == "word" and default not in words:
            sys.exit(f"values.txt line {n}: the default is not one of the words")
        if kind == "color" and default not in COLOR_NAMES:
            sys.exit(f"values.txt line {n}: a color's default is a color's name")
        if kind == "rgb" and not re.fullmatch(r"[0-9a-f]{6}", default):
            sys.exit(f"values.txt line {n}: an rgb default is six lower-case hexadecimal digits")
        if kind == "file" and not re.fullmatch(r"[A-Za-z0-9_.-]+", default):
            sys.exit(f"values.txt line {n}: a file's default is a file name without a folder")
        if ";" in about or '"' in about:
            sys.exit(f"values.txt line {n}: no ; or quote in the text")
        values.append(Value(name, kind, tuple(words), default, about, group))
    names = [v.name for v in values]
    for name in names:
        if names.count(name) > 1:
            sys.exit(f"values.txt: {name} is there twice")
    return values


def make_bi(values: list[Value]) -> str:
    lines = [f"' The theme's values: shared variables, and the numbers of the words. {NOTE}"]
    for v in values:
        for number, word in enumerate(v.words, 1):
            lines.append(f"CONST {v.word_const(word)} = {number}")
    for v in values:
        lines.append(f"DIM SHARED {v.var}")
    return "\n".join(lines) + "\n"


def make_bm(values: list[Value]) -> str:
    out = [f"' The theme's values: their defaults and their names. {NOTE}",
           "' load_theme and the FUNCTIONs that check a value are in io/theme_file.bm.",
           "",
           "' Sets every value to its default, the modern theme's.",
           "SUB theme_defaults"]
    out += [f"    {v.var} = {v.basic_default}" for v in values]
    out += ["END SUB",
            "",
            "' Sets the value named key$ to value$. why$ is \"\" when it was set; otherwise it says why",
            "' not: no value of that name, or a value$ that the name does not allow.",
            "SUB theme_set (key$, value$, why$)",
            "    why$ = \"\"",
            "    SELECT CASE key$"]
    for v in values:
        out.append(f"        CASE \"{v.name}\"")
        if v.kind == "file":
            out += ["            IF theme_file_ok(key$, value$, why$) THEN",
                    f"                {v.var} = value$",
                    "            END IF"]
        elif v.kind == "word":
            out += [f"            number = theme_word(key$, value$, \"{' '.join(v.words)}\", why$)",
                    "            IF number > 0 THEN",
                    f"                {v.var} = number",
                    "            END IF"]
        elif v.kind == "color":
            out += ["            number = theme_color(key$, value$, why$)",
                    "            IF why$ = \"\" THEN",
                    f"                {v.var} = number",
                    "            END IF"]
        else:
            out += ["            rgb& = theme_rgb&(key$, value$, why$)",
                    "            IF why$ = \"\" THEN",
                    f"                {v.var} = rgb&",
                    "            END IF"]
    out += ["        CASE ELSE",
            "            why$ = \"unknown name: \" + key$",
            "    END SELECT",
            "END SUB"]
    # The locals go at the top of the SUB, after its first line.
    at = out.index("SUB theme_set (key$, value$, why$)") + 1
    out[at:at] = ["    DIM number AS INTEGER", "    DIM rgb&"]
    return "\n".join(out) + "\n"


def dat_value(v: Value) -> str:
    return v.default


def make_dat(values: list[Value]) -> str:
    out = [FILE_HEAD.rstrip("\n")]
    width = max(len(f"{v.name} = {dat_value(v)}") for v in values) + 2
    group = None
    for v in values:
        if v.group != group:
            group = v.group
            out += ["", f"; {group}."]
        about = v.about
        if v.kind == "word":
            about += f" ({', '.join(v.words)})"
        out.append(f"{v.name} = {dat_value(v)}".ljust(width) + f"; {about}")
    return "\n".join(out) + "\n"


def main(argv: list[str] | None = None) -> int:
    check = "--check" in (argv if argv is not None else sys.argv[1:])
    values = read_table()
    files = {"io/theme_values.bi": make_bi(values), "io/theme_values.bm": make_bm(values),
             "themes/modern/THEME.DAT": make_dat(values)}
    stale = 0
    for name, text in files.items():
        path = ROOT / name
        # The line ends of the working tree may be CR LF; compare and write LF.
        now = path.read_bytes().replace(b"\r\n", b"\n") if path.exists() else None
        if now == text.encode("utf-8"):
            continue
        stale += 1
        if check:
            print(f"out of date: {name} (run tools/theme/make_theme.py)")
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(text.encode("utf-8"))
            print(f"wrote {name}")
    if not check:
        print(f"{len(values)} values")
    return 1 if check and stale else 0


if __name__ == "__main__":
    sys.exit(main())
