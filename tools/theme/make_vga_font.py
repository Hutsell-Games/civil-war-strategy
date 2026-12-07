#!/usr/bin/env python3
"""Makes themes/original/VGA16.TTF, a TrueType font of the built-in 8 by 16 font of SCREEN 12.

    pip install --user fonttools
    python tools/theme/make_vga_font.py [--qb64rust <path of qb64rust.exe>]

(Not python -I, which leaves out the packages installed with --user.)

The original theme's text is in the font the game drew with before its text was in Terminus: the
runtime's built-in VGA font, 8 by 16 pixels. The screen's text cells are 16 by 32 now, and the
runtime has no built-in font of that size for a graphics screen, so the theme names a font file.

1. tools/theme/dump_font.bas, built with QB64Rust, prints each of the 256 characters in _FONT 16
   and writes its pixels and the Unicode code point the runtime maps it to (_MAPUNICODE).
2. This file turns each row's runs of lit pixels into rectangles of the outline, on a grid of 64
   units a pixel with an em of 1024 units. Loaded at 32 pixels (_LOADFONT ..., 32, "MONOSPACE"),
   a pixel of the font is a block of 2 by 2 on the screen, and a cell is 16 by 32; loaded at 16, it
   is the built-in font itself. The ascender is 12 pixels and the descender 4, so the baseline
   falls on a whole pixel and the 16 rows fill the cell.
3. The font is written with fontTools (MIT license), which only this tool needs. The .TTF file is
   kept in the repo, so the game's build and its players need neither.

The pixels are QB64-PE's (libqb's file_chrset16_raw, under QB64-PE's MIT license for its runtime),
whose design goes back to IBM's VGA. tools/theme/README.md says more.
"""

from __future__ import annotations

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.ttProgram import Program

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
OUT = ROOT / "themes" / "original" / "VGA16.TTF"
DEFAULT_QB64RUST = ROOT.parent / "QB64Rust" / "target" / "release" / "qb64rust.exe"

UNITS_PER_EM = 1024
PIXEL = 64            # units of one pixel of the font: 16 rows fill the em
WIDTH = 8             # pixels of a cell
ASCENT_ROWS = 12      # rows above the baseline; the other 4 are below it


def dump_font(qb64rust: Path, folder: Path) -> list[tuple[int, int, list[int]]]:
    """Builds and runs dump_font.bas: (code, Unicode code point, 16 rows of bits) for each code."""
    exe = folder / "dump_font.exe"
    text = folder / "font.txt"
    subprocess.run([str(qb64rust), "-x", str(HERE / "dump_font.bas"), "-o", str(exe)], check=True)
    subprocess.run([str(exe), str(text)], check=True)
    chars = []
    for line in text.read_text(encoding="ascii").splitlines():
        parts = line.split()
        code, unicode_point = int(parts[0]), int(parts[1], 16)
        rows = [int(p, 16) for p in parts[2:]]
        if len(rows) != 16:
            sys.exit(f"dump_font: code {code} has {len(rows)} rows, not 16")
        chars.append((code, unicode_point, rows))
    if [c for c, _, _ in chars] != list(range(256)):
        sys.exit("dump_font: the codes are not 0 to 255")
    return chars


def glyph_of(rows: list[int]):
    """A glyph of rectangles, one for each run of lit pixels in a row. Each runs clockwise, as
    TrueType's outer contours do."""
    pen = TTGlyphPen(None)
    for row, bits in enumerate(rows):
        top = (ASCENT_ROWS - row) * PIXEL
        bottom = top - PIXEL
        column = 0
        while column < WIDTH:
            if bits & (0x80 >> column):
                start = column
                while column < WIDTH and bits & (0x80 >> column):
                    column += 1
                left, right = start * PIXEL, column * PIXEL
                pen.moveTo((left, bottom))
                pen.lineTo((left, top))
                pen.lineTo((right, top))
                pen.lineTo((right, bottom))
                pen.closePath()
            else:
                column += 1
    return pen.glyph()


def build_font(chars: list[tuple[int, int, list[int]]]) -> FontBuilder:
    names = [".notdef"] + [f"cp{code:03d}" for code, _, _ in chars]
    glyphs = {".notdef": glyph_of([0] * 16)}
    cmap = {}
    for code, unicode_point, rows in chars:
        glyphs[f"cp{code:03d}"] = glyph_of(rows)
        # Code 0 is no character; the others are mapped as the runtime asks for them.
        if unicode_point and unicode_point not in cmap:
            cmap[unicode_point] = f"cp{code:03d}"
    advance = WIDTH * PIXEL
    ascent, descent = ASCENT_ROWS * PIXEL, (16 - ASCENT_ROWS) * PIXEL
    fb = FontBuilder(UNITS_PER_EM, isTTF=True)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    metrics = {}
    for name in names:
        glyph = glyphs[name]
        glyph.recalcBounds(fb.font["glyf"])
        metrics[name] = (advance, getattr(glyph, "xMin", 0))
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=ascent, descent=-descent, lineGap=0)
    fb.setupNameTable({
        "familyName": "VGA16",
        "styleName": "Regular",
        "uniqueFontIdentifier": "VGA16 Regular",
        "fullName": "VGA16 Regular",
        "psName": "VGA16-Regular",
        "version": "Version 1.0",
        "copyright": "Pixels of QB64-PE's built-in 8 by 16 font (MIT license); made by "
                     "tools/theme/make_vga_font.py of Civil War Strategy",
    })
    fb.setupOS2(sTypoAscender=ascent, sTypoDescender=-descent, sTypoLineGap=0,
                usWinAscent=ascent, usWinDescent=descent, xAvgCharWidth=advance,
                fsType=0)
    fb.font["OS/2"].panose.bProportion = 9  # monospaced
    fb.setupPost(isFixedPitch=1)
    # FreeType runs its auto-hinter on a TrueType font with no font program (fpgm) and a control
    # value program (prep) of 7 bytes or less (ftobjs.c, in QB64Rust's libqb). The auto-hinter
    # moves rows to its own zones and stretches glyphs by a pixel. A font program that does
    # nothing makes it use the TrueType hinter, which leaves these outlines, all on the pixel
    # grid and with no instructions of their own, as they are.
    fpgm = newTable("fpgm")
    fpgm.program = Program()
    fpgm.program.fromAssembly(["PUSHB[ ]", "0", "POP[ ]"])
    fb.font["fpgm"] = fpgm
    return fb


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--qb64rust", type=Path, default=DEFAULT_QB64RUST, help="the compiler to build dump_font.bas with")
    args = p.parse_args(argv)
    if not args.qb64rust.is_file():
        sys.exit(f"no compiler at {args.qb64rust}; name it with --qb64rust")
    with tempfile.TemporaryDirectory() as folder:
        chars = dump_font(args.qb64rust, Path(folder))
        fb = build_font(chars)
        OUT.parent.mkdir(parents=True, exist_ok=True)
        fb.save(str(OUT))
        print(f"wrote {OUT.relative_to(ROOT).as_posix()}: {len(chars)} characters")
        report = check_font(args.qb64rust, Path(folder))
    print(report, end="")
    return 0 if report.rstrip().endswith("same") else 1


def check_font(qb64rust: Path, folder: Path) -> str:
    """Builds and runs check_vga_font.bas on the file just written: its report, which ends with
    "same" when every pixel at 16 and at 32 is the built-in font's. A program of QB64Rust starts
    in its own folder, so it is given full paths."""
    exe = folder / "check_vga_font.exe"
    report = folder / "report.txt"
    subprocess.run([str(qb64rust), "-x", str(HERE / "check_vga_font.bas"), "-o", str(exe)], check=True)
    subprocess.run([str(exe), str(OUT), str(report)], check=True)
    return report.read_text(encoding="ascii")


if __name__ == "__main__":
    sys.exit(main())
