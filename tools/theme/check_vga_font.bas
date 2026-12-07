' Checks themes/original/VGA16.TTF against the built-in 8 by 16 font of SCREEN 12, pixel for
' pixel: check_vga_font <font file> <report file>. The 256 characters are printed with the
' built-in font, and with the font file loaded at 16 pixels and at 32 ("MONOSPACE"). At 16 each
' pixel must be the built-in font's; at 32 each must be the built-in font's pixel at half its
' place. The report names the cell size of each load and the codes whose pixels differ, and ends
' with "same" or "differs". tools/theme/make_vga_font.py makes the file; tools/theme/README.md
' says how to run this.
$SCREENHIDE
DEFINT A-Z
DIM builtin AS LONG
DIM image AS LONG
DIM font AS LONG
DIM size AS INTEGER
DIM scale AS INTEGER
DIM code AS INTEGER
DIM x AS INTEGER
DIM y AS INTEGER
DIM differs AS INTEGER
DIM bad AS INTEGER
DIM shown AS INTEGER
DIM codes$
DIM row$
DIM got$
DIM font$
DIM out$
DIM want(127, 255) AS INTEGER

font$ = COMMAND$(1)
out$ = COMMAND$(2)
IF font$ = "" OR out$ = "" THEN
    PRINT "Usage: check_vga_font <font file> <report file>"
    SYSTEM 1
END IF
OPEN out$ FOR OUTPUT AS #1

' The built-in font's pixels.
builtin = _NEWIMAGE(16 * 8, 16 * 16, 12)
_DEST builtin
_SOURCE builtin
_FONT 16
COLOR 15, 0
CLS
FOR code = 0 TO 255
    _PRINTSTRING ((code MOD 16) * 8, (code \ 16) * 16), CHR$(code)
NEXT code
FOR y = 0 TO 255
    FOR x = 0 TO 127
        want(x, y) = POINT(x, y)
    NEXT x
NEXT y

FOR size = 16 TO 32 STEP 16
    scale = size \ 16
    font = _LOADFONT(font$, size, "MONOSPACE")
    IF font <= 0 THEN
        PRINT #1, "size"; size; ": the font could not be loaded"
        differs = -1
        _CONTINUE
    END IF
    image = _NEWIMAGE(16 * 8 * scale, 16 * 16 * scale, 12)
    _DEST image
    _SOURCE image
    _FONT font
    PRINT #1, "size"; size; ": cells of"; _FONTWIDTH; "by"; _FONTHEIGHT
    IF _FONTWIDTH <> 8 * scale OR _FONTHEIGHT <> 16 * scale THEN
        differs = -1
    END IF
    COLOR 15, 0
    CLS
    FOR code = 0 TO 255
        _PRINTSTRING ((code MOD 16) * 8 * scale, (code \ 16) * 16 * scale), CHR$(code)
    NEXT code
    codes$ = ""
    FOR code = 0 TO 255
        bad = 0
        FOR y = (code \ 16) * 16 * scale TO ((code \ 16) * 16 + 15) * scale + scale - 1
            FOR x = (code MOD 16) * 8 * scale TO ((code MOD 16) * 8 + 7) * scale + scale - 1
                IF POINT(x, y) <> want(x \ scale, y \ scale) THEN
                    bad = bad + 1
                END IF
            NEXT x
        NEXT y
        IF bad > 0 THEN
            codes$ = codes$ + STR$(code) + " (" + LTRIM$(STR$(bad)) + ")"
            ' The first few at 16: the built-in glyph and the file's, side by side.
            IF scale = 1 AND shown < 6 THEN
                shown = shown + 1
                PRINT #1, "code"; code; ": built-in | file"
                FOR y = (code \ 16) * 16 TO (code \ 16) * 16 + 15
                    row$ = ""
                    got$ = ""
                    FOR x = (code MOD 16) * 8 TO (code MOD 16) * 8 + 7
                        row$ = row$ + MID$(".#", 1 - (want(x, y) <> 0), 1)
                        got$ = got$ + MID$(".#", 1 - (POINT(x, y) <> 0), 1)
                    NEXT x
                    PRINT #1, "  "; row$; " | "; got$
                NEXT y
            END IF
            differs = -1
        END IF
    NEXT code
    IF codes$ = "" THEN
        PRINT #1, "size"; size; ": every pixel the same"
    ELSE
        PRINT #1, "size"; size; ": pixels differ in codes (pixels):"; codes$
    END IF
    _DEST builtin
    _FREEIMAGE image
    _FREEFONT font
NEXT size
IF differs THEN
    PRINT #1, "differs"
ELSE
    PRINT #1, "same"
END IF
CLOSE #1
SYSTEM
