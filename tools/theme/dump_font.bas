' Writes the built-in 8 by 16 font of SCREEN 12 as text, for tools/theme/make_vga_font.py.
' The file named on the command line gets a line for each character code 0 to 255: the code, the
' Unicode code point that a TrueType font is asked for when the program prints that code
' (_MAPUNICODE), and the 16 rows of its pixels from the top, each as two hexadecimal digits with
' the leftmost pixel in the high bit. The pixels are read back from an image the font was printed
' on, so they are the font as the runtime draws it.
$SCREENHIDE
DEFINT A-Z
DIM image AS LONG
DIM code AS INTEGER
DIM row AS INTEGER
DIM column AS INTEGER
DIM bits AS INTEGER
DIM text$
DIM out$

out$ = COMMAND$
IF out$ = "" THEN
    PRINT "Usage: dump_font <output file>"
    SYSTEM 1
END IF

' The 256 characters in 16 rows of 16, white on black.
image = _NEWIMAGE(16 * 8, 16 * 16, 12)
_DEST image
_SOURCE image
_FONT 16
COLOR 15, 0
CLS
FOR code = 0 TO 255
    _PRINTSTRING ((code MOD 16) * 8, (code \ 16) * 16), CHR$(code)
NEXT code

OPEN out$ FOR OUTPUT AS #1
FOR code = 0 TO 255
    text$ = LTRIM$(STR$(code)) + " " + HEX$(_MAPUNICODE(code))
    FOR row = 0 TO 15
        bits = 0
        FOR column = 0 TO 7
            IF POINT((code MOD 16) * 8 + column, (code \ 16) * 16 + row) <> 0 THEN
                bits = bits OR 2 ^ (7 - column)
            END IF
        NEXT column
        text$ = text$ + " " + RIGHT$("0" + HEX$(bits), 2)
    NEXT row
    PRINT #1, text$
NEXT code
CLOSE #1
SYSTEM
