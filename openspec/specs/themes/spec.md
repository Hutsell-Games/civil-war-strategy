# themes Specification

## Purpose
A theme sets how the game looks: the font, how the cities' names are drawn, the 16 palette colors,
the colors of the screen's parts, and pictures of its own. The player picks one in the menu.
Themes change only the look: the screen's size and layout, and the game's rules, are the same
under every theme.

## Requirements

### Requirement: Themes are folders named in a list

The game SHALL read the themes it offers from `themes\THEMES.LST`. Each line of the list names a
folder of `themes\` and the name the theme shows in the menu. The first theme of the list is the
default. The game SHALL ship two themes, `modern` first and `original` second.

#### Scenario: A theme is added

- **WHEN** a person copies `themes\modern` to `themes\mine` and adds a line for `mine` to
  `themes\THEMES.LST`
- **THEN** the Theme menu shows three themes, in the list's order

#### Scenario: The list is missing

- **WHEN** the game starts and `themes\THEMES.LST` is not there or names no theme
- **THEN** the game stops with a message that names the file

### Requirement: A theme file holds lines of name and value

A theme's `THEME.DAT` SHALL hold lines of the form `name = value`. A `;` SHALL start a comment,
on a line of its own or after a value. A value that a theme leaves out SHALL keep its default,
which is the value of the `modern` theme. A theme with no `THEME.DAT` SHALL look as `modern`
does.

#### Scenario: A theme sets one value

- **WHEN** a theme's file holds only the line `palette_2 = 004000`
- **THEN** the land is drawn in that green and everything else looks as under `modern`

#### Scenario: A comment after a value

- **WHEN** a line reads `city_names = strokes ; the DOS game's capitals`
- **THEN** the value is `strokes`

### Requirement: A line that cannot be read is reported with its file and line

The game SHALL refuse a theme file that has a line without `=`, a name it does not know, or a
value that the name does not allow. The message SHALL name the file, the line's number and the
reason. At startup the game SHALL stop with the message. When the player picks the theme in the
menu, the game SHALL show the message and keep the theme in use.

#### Scenario: An unknown name at startup

- **WHEN** `CWS.CFG` names a theme whose file has `colour_land = 2` on line 7
- **THEN** the game stops with a message that names the theme's `THEME.DAT`, line 7, and says
  the name is not known

#### Scenario: A value out of range, picked in the menu

- **WHEN** the player picks a theme whose file has `union = 16`
- **THEN** the bottom line shows the file, the line and the allowed range, and the screen stays
  in the theme that was in use

### Requirement: A theme sets the font

A theme SHALL be able to name the font file of the screen's text, as `font`. The game SHALL look
for the file in the theme's folder and then in `graphics\`. The game SHALL refuse a theme whose
font file is missing, cannot be loaded, or does not give text cells of 16 by 32 pixels.

#### Scenario: A theme's own font

- **WHEN** a theme has `font = MINE.TTF` and `themes\mine\MINE.TTF` is a monospace font
- **THEN** every text of the game shows in that font, at the same rows and columns

#### Scenario: A font that is not there

- **WHEN** a theme names a font file that is in neither folder
- **THEN** the theme is refused with a message that names the font file

### Requirement: A theme sets how the cities' names are drawn

A theme SHALL be able to set `city_names` to `printed` or `strokes`. `printed` SHALL print each
name in the theme's font, in small letters, placed clear of the cities' marks and of other
names. `strokes` SHALL draw each name in capitals of the game's own strokes, at a fixed place
below its city. For printed names a theme SHALL be able to set `city_name_outline` to `outline`,
`cleared` or `none`. The colors of a city's name, a port's name and the outline SHALL be roles.

#### Scenario: Stroke capitals

- **WHEN** a theme has `city_names = strokes`
- **THEN** each city's name is in stroke capitals, in the color of the role `city_name`, or of
  `port_name` for a port

#### Scenario: Black printed names on cleared land

- **WHEN** a theme has `city_name_outline = cleared` and `city_name = black`
- **THEN** each name is printed in black on a box of the land's or the sea's color

### Requirement: The screen's size and layout are the same under every theme

The screen SHALL be 1280 by 960 pixels, with lines one pixel thin, under every theme. No theme
value SHALL change it. The layout of every screen SHALL be the same under every theme: each text
stays at its row and column, and each drawing at its place.

#### Scenario: A menu under both themes

- **WHEN** the main menu shows under `modern` and under `original`
- **THEN** the screen is 1280 by 960 in both, and the menu's rows are at the same text rows and
  columns

### Requirement: The original theme

Under `original`, the screen's text SHALL be in the VGA font of the DOS game, at twice its size,
and the cities' names SHALL be stroke capitals, black, and light green for a port. Everything
else SHALL look as under `modern`.

#### Scenario: The map under the original theme

- **WHEN** the theme is `original` and the map shows
- **THEN** the names are black stroke capitals, a port's name is light green, the panel's text
  is in the VGA font, and the rivers, roads, flags and city marks are as under `modern`

### Requirement: A theme sets the palette

A theme SHALL be able to set the red, green and blue of each of the 16 colors, as `palette_0` to
`palette_15`, each a hexadecimal `rrggbb`. The defaults SHALL be the colors of SCREEN 12. The
palette SHALL apply to everything on the screen, the drawn pictures and the picture files
included.

#### Scenario: A darker sea

- **WHEN** a theme has `palette_1 = 000060`
- **THEN** the sea, the Union's panel and every other use of color 1 show in that blue

#### Scenario: A value that is not a color

- **WHEN** a theme has `palette_1 = blue`
- **THEN** the theme is refused, and the message says that the value must be six hexadecimal
  digits

### Requirement: A theme sets which color a part of the screen uses

A theme SHALL be able to set a role to one of the 16 colors, by its number or by its name. The
roles SHALL cover the two sides' colors, the map's names, the menus' frames and highlights, and
the colors of messages. `themes\modern\THEME.DAT` SHALL list every role with its default and a
comment that says what it colors. The drawn pictures (the ships, the cannon, the victory screens)
have no roles.

#### Scenario: The Union in another color

- **WHEN** a theme has `union = light green`
- **THEN** the Union's cities, its line in the reports and its bar of victory points are light
  green

### Requirement: The map's ground follows the palette

The map's land, sea, rivers and borders SHALL have no roles: the game reads their color numbers
back to fill the map and to place the names. The palette SHALL color them.

#### Scenario: The land in another green

- **WHEN** a theme wants the land darker
- **THEN** it sets `palette_2`, and the map is filled and its names placed as under `modern`

### Requirement: A theme may replace a picture

When a theme's folder holds a picture file of a name that `graphics\` has, the game SHALL draw
the theme's file. Otherwise it SHALL draw the one in `graphics\`.

#### Scenario: A theme's own mountains

- **WHEN** `themes\mine\MTN.PNG` is there and the theme is `mine`
- **THEN** the map shows that file's mountains

#### Scenario: No picture of its own

- **WHEN** a theme's folder has no `FACE1.PNG`
- **THEN** the game draws `graphics\FACE1.PNG`

### Requirement: The modern theme is the look the game had before themes

Under `modern`, every screen SHALL be the same, pixel for pixel, as before this change.

#### Scenario: The recorded scripts

- **WHEN** the scripts of `tests\scripts` run under `modern`
- **THEN** every checkpoint matches the screen recorded before this change, apart from the
  Display menu's new row

### Requirement: The player picks the theme, and the choice is kept

The Utility menu's Display entry SHALL offer a Theme menu that lists the themes by their names.
Picking one SHALL apply it at once and draw the screen again. The choice SHALL be written to
`CWS.CFG` when it is made, and SHALL be in use at the next start. The theme SHALL NOT be part of
a saved game or of a scenario: loading a game leaves the theme as it is.

#### Scenario: Picking a theme

- **WHEN** the player picks Original in the Theme menu
- **THEN** the map is drawn again in the original theme, and the game goes on from where it was

#### Scenario: The next start

- **WHEN** the player picked Original, quit without saving, and starts the game again
- **THEN** the title shows in the original theme

#### Scenario: A settings file from before themes

- **WHEN** `CWS.CFG` has the 17 fields of an earlier version
- **THEN** the game starts in the first theme of the list

#### Scenario: A theme that is gone

- **WHEN** `CWS.CFG` names a theme that the list does not hold
- **THEN** the game starts in the first theme of the list

#### Scenario: A saved game

- **WHEN** a game saved under `modern` is loaded while the theme is `original`
- **THEN** the game shows in the original theme

### Requirement: The cities' names are no longer a tuning knob

The tuning files SHALL no longer take `map_name_style`. A saved game that holds the knob SHALL
still load, with the cities' names drawn as the theme says.

#### Scenario: A tuning file with the old knob

- **WHEN** `scenarios\TUNING.DAT` has the line `map_name_style = 1`
- **THEN** the game stops with the tuning files' message for a name it does not know

#### Scenario: A saved game with the old knob

- **WHEN** a saved game lists `map_name_style=1` among its knobs
- **THEN** the game loads, and the names are drawn as the theme's `city_names` says
