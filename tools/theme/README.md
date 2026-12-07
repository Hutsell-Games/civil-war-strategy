# The theme tools

A theme sets how the game looks: the font, how the cities' names are drawn, the colors. Each theme
is a folder of `themes\`, with a `THEME.DAT` of `name = value` lines and a line in
`themes\THEMES.LST`. A player picks one in the Utility menu, under Display, then Theme.
`themes\modern\THEME.DAT` lists every value and says what it does.

## The values: `values.txt` and `make_theme.py`

`values.txt` has a line for each value a theme can set: its name, its kind, its default and what
it is. `make_theme.py` writes three files from it:

- `io\theme_values.bi`: the variables (`theme_<name>`) and the numbers of the words;
- `io\theme_values.bm`: `theme_defaults` and `theme_set`;
- `themes\modern\THEME.DAT`: every value at its default, with its comment.

```
python -I tools\theme\make_theme.py            # writes the three files
python -I tools\theme\make_theme.py --check    # exit code 1 when one is out of date
```

To add a value: add its line to `values.txt`, run `make_theme.py`, and use the variable in the
code. `tests\test_theme.py` checks that the three files are current and that every value is used.

## The VGA font: `make_vga_font.py`

The original theme's text is in the font the game drew with before its text was in Terminus: the
runtime's built-in VGA font of SCREEN 12, 8 by 16 pixels. The screen's text cells are 16 by 32
now, and the runtime has no built-in font of that size for a graphics screen. So the theme names
a TrueType file, `themes\original\VGA16.TTF`, made from the built-in font:

1. `dump_font.bas`, built with QB64Rust, prints the 256 characters in `_FONT 16` and writes their
   pixels, with the Unicode code point that the runtime asks a TrueType font for each code
   (`_MAPUNICODE`).
2. `make_vga_font.py` turns each lit pixel into a square of the outline, 64 font units a side
   with an em of 1024 units. Loaded at 32 pixels, a pixel of the font is a block of 2 by 2 on the
   screen; loaded at 16, it is one pixel.
3. It writes the file with fontTools, then builds and runs `check_vga_font.bas`. That program
   prints the 256 characters with the file at 16 and at 32 pixels and compares every pixel with
   `_FONT 16`, drawn at twice the size for 32. The tool fails unless every pixel is the same.

```
pip install --user fonttools
python tools\theme\make_vga_font.py [--qb64rust <path of qb64rust.exe>]
```

It runs without `-I`, which would leave out a package installed with `--user`. Only this tool
needs fontTools: the `.TTF` file is kept in the repo, so the game's build and its players need
neither the tool nor fontTools.

Two things the check found, which the tool now handles:

- FreeType runs its auto-hinter on a TrueType font that has no font program (`fpgm`) and a
  control value program (`prep`) of 7 bytes or less (`ftobjs.c` in QB64Rust's
  `libqb\internal\c\parts\video\font\freetype`). The auto-hinter stretched glyphs by a pixel:
  103 of the 256 characters differed. The font has an `fpgm` of one instruction that does nothing,
  so FreeType uses its TrueType hinter, which leaves these outlines as they are.
- A program built by QB64Rust starts in its own folder, so the tool gives `dump_font.exe` and
  `check_vga_font.exe` full paths.

Where the pixels come from: libqb fills its 8 by 16 font from `file_chrset16_raw` (`libqb.cpp`),
which is part of QB64-PE's runtime, under its MIT license. The game is already built with that
runtime. The license's notice is beside the font, in `themes\original\VGA16-LICENSE.TXT`, so that
it goes with every copy of the theme's folder. The characters' design goes back to IBM's VGA. US copyright law does not protect a
typeface as a design (37 CFR 202.1(e)). fontTools is under the MIT license.
