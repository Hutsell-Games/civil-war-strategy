' Two helper files are modules; their names are imported bare, so the included files call them as before.
IMPORT Numbers FROM "rules/numbers.bm"
IMPORT at_least, at_most, kept_between, cycle_next FROM Numbers
IMPORT Text FROM "io/text.bm"
IMPORT text_take_item, text_read_line, text_key_value, text_line_error, text_trim FROM Text
IMPORT text_unquote, text_is_number, text_last_space, text_replace FROM Text
OPTION _EXPLICIT
DEFINT A-Z
' The window opens at 1280 by 960, the size of the screen (window_open). The player may resize it,
' and the screen is scaled to fill it, smoothly, so that its thin lines stay when it is made
' smaller. Alt+Enter goes full screen.
$RESIZE:SMOOTH
' The icon of cws.exe and of its window: a shield of blue and gray with a gold star.
$EXEICON:'./graphics/cws.ico'
' $INCLUDE: 'cws.bi'
DIM replay AS INTEGER
DIM message$
DIM main_menu_start AS INTEGER
DIM action AS FilesAction
DIM ended AS INTEGER
DIM new_game AS INTEGER
DIM month_over AS INTEGER
DIM title_choice AS INTEGER
DIM picked AS INTEGER

' Set first, so that the window of a data file's error message has the title too.
_TITLE "Civil War Strategy"
CALL script_mute()
replay = FALSE
' Each game: the title, then the main menu until the game ends or a new one is asked for.
' main_menu_start, the row the main menu starts on, is kept from one game to the next.
DO
    CALL script_seed()
    CALL game_new()
    CALL stop_on_load_error(event_file_error$)
    CALL stop_on_load_error(tuning_error$)
    IF NOT replay THEN
        CALL load_theme()
        CALL stop_on_load_error(theme_error$)
        CALL window_open()
    END IF
    CALL show_title(replay)
    replay = TRUE
    CALL script_start()
    ' The title menu, and for a new game the scenario menu. Esc there goes back to the title menu,
    ' and so does Resume Saved Game when no game is loaded.
    DO
        CALL menu_title()
        title_choice = menu_choice
        IF title_choice = TITLE_QUIT THEN
            SYSTEM
        END IF
        picked = scenario_now
        IF title_choice = TITLE_RESUME THEN
            CLS
            ' The Load menu in the title menu's colors; from Files it has the main menu's.
            menu_color = theme_menu_dialog
            menu_highlight = theme_menu_dialog_highlight
            CALL menu_load_game()
            IF menu_choice < 1 THEN
                picked = 0
            END IF
        ELSE
            CALL menu_scenario(picked)
        END IF
        IF picked = 0 THEN
            CALL draw_title()
        END IF
    LOOP UNTIL picked > 0
    IF title_choice <> TITLE_RESUME THEN
        ' Another scenario than the one loaded: the game starts again on it.
        IF picked <> scenario_now THEN
            scenario_now = picked
            CALL game_new()
            ' The scenario's own TUNING.DAT is read only here, so its errors are found here.
            CALL stop_on_load_error(tuning_error$)
        END IF
        CALL show_new_game()
    END IF
    ' In a two-player game the first player's turn screen comes once the game is chosen, not over
    ' the title.
    IF opt_players = PLAYERS_TWO THEN
        CALL draw_player_turn()
        CALL draw_map()
    END IF
    ' The game is the autosave from its start, so that the autosave of a game before it, one
    ' that has ended included, is not offered again.
    IF opt_autosave THEN
        CALL save_game_file(AUTOSAVE_SLOT)
    END IF
    new_game = FALSE
    DO
        IF autoplay THEN
            ' The computer plays the player's side, then ends the turn as F7 does.
            CALL ai_player_turn()
            menu_choice = MENU_END_TURN_KEY
        ELSE
            CALL menu_main(main_menu_start)
        END IF
        ended = FALSE
        SELECT CASE menu_choice
            CASE MAIN_TROOPS
                IF turn_troops_closed THEN
                    CALL turn_close_recruiting()
                ELSE
                    CALL menu_army_recruit(current_side)
                    main_menu_start = MAIN_MOVES
                END IF
            CASE MAIN_MOVES
                CALL menu_army_move()
                main_menu_start = MAIN_MOVES
            CASE MAIN_SHIPS
                IF NOT turn_navy_done THEN
                    CALL menu_navy_commands(current_side)
                END IF
                main_menu_start = MAIN_RAILROAD
            CASE MAIN_RAILROAD
                CALL menu_main_railroad()
            CASE MAIN_END_TURN
                CALL menu_main_end_turn(ended)
                IF NOT ended THEN
                    main_menu_start = MAIN_SHIPS
                END IF
            CASE MAIN_INFORM
                CALL menu_main_inform()
                main_menu_start = MAIN_INFORM
            CASE MAIN_COMMANDS
                main_menu_start = MAIN_COMMANDS
                CALL menu_commands()
            CASE MAIN_UTILITY
                main_menu_start = MAIN_UTILITY
                CALL menu_utility()
            CASE MAIN_FILES
                main_menu_start = MAIN_FILES
                CALL menu_files(action)
                SELECT CASE action
                    CASE FilesAction.NewGame
                        new_game = TRUE
                    CASE FilesAction.Quit
                        SYSTEM
                    CASE FilesAction.Back
                        ' The main menu again.
                END SELECT
            CASE MENU_END_TURN_KEY
                ended = TRUE
            CASE ELSE
                main_menu_start = MAIN_TROOPS
        END SELECT
        IF ended THEN
            CALL turn_reset_commands()
            CALL turn_next_player(month_over)
            IF NOT month_over THEN
                CALL draw_player_turn()
                CALL draw_map()
            ELSE
                message$ = "--------> EVENTS FOR " + month_name$(turn_month) + " " + STR$(turn_year) + " --------"
                CALL scribe_message(message$, MessageDisplay.HistoryOnly)
                CALL turn_resolve()
                CALL turn_collect_income()
                CALL turn_clear_orders()
                main_menu_start = MAIN_TROOPS
                IF opt_players = PLAYERS_TWO THEN
                    CALL draw_player_turn()
                    CALL draw_map()
                END IF
                CALL check_victory_conditions()
                IF game_over THEN
                    new_game = TRUE
                END IF
            END IF
            ' Autosave: the game at each turn's end, with no message. A save does not record what
            ' the turn has done so far (a load opens Troops, Moves and Ships again), so it is taken
            ' only here. A game that has ended is not saved.
            IF opt_autosave AND NOT game_over THEN
                CALL save_game_file(AUTOSAVE_SLOT)
            END IF
        END IF
    LOOP UNTIL new_game
LOOP
' The map's letters, for DRAW: A to Z (show_title reads them).
DATA "U2E2F2D2BU1L3","U4R3F1G1L2BR2BF1G1L2","H1U2E1R2F1BD2G1L1"
DATA "U4R3F1D1D1G1L2","U4R3BD2BL1L2D2R3","U4R3BD2BL1L2","H1U2E1R3BD2L2BD2R2U1"
DATA "U4BD2BR1R3U2BD3D1","R1U4L1R2BL1BD4R1","R1E1U3BG3F1","U4BR3G2F2"
DATA "U4BD4BR1R1","U4F2E2D4","U4F4U4","H1U2E1R2F1D2G1L1","U4R3F1G1L2"
DATA "H1U2E1R2F1D2G1L1BE1F1R1","U4R3F1G1L2BR1F2","R3E1H1L2H1E1R3"
DATA "U4L2BR3R1","H1U3BR4D3G1L1","H2U2BR4D2G2","H2U2BF3BU1D1F1E2U2"
DATA "E4BD4H4","U2H2BR4G2","E4L4BD4R4"

' Loads the theme's fonts (theme_load_fonts), makes the screen and shows it (screen_show), which
' fits the window.
SUB window_open
    CALL theme_load_fonts()
    CALL stop_on_load_error(theme_error$)
    screen_image = _NEWIMAGE(SCREEN_PIXEL_WIDTH, SCREEN_PIXEL_HEIGHT, 12)
    CALL theme_apply_palette(screen_image)
    CALL screen_show()
END SUB

' Stops the game with the error of a data file that could not be read: message$, which is ""
' when the file was read.
SUB stop_on_load_error (message$)
    IF message$ <> "" THEN
        PRINT message$
        END
    END IF
END SUB

' $INCLUDE: 'rules/army.bm'
' $INCLUDE: 'rules/army/combine.bm'
' $INCLUDE: 'rules/army/leaders.bm'
' $INCLUDE: 'rules/army/recruit.bm'
' $INCLUDE: 'rules/army/supply.bm'
' $INCLUDE: 'rules/city.bm'
' $INCLUDE: 'rules/battle.bm'
' $INCLUDE: 'rules/navy.bm'
' $INCLUDE: 'rules/railroad.bm'
' $INCLUDE: 'rules/setup.bm'
' $INCLUDE: 'rules/events.bm'
' $INCLUDE: 'rules/turn.bm'
' $INCLUDE: 'rules/victory.bm'
' $INCLUDE: 'ai/forces.bm'
' $INCLUDE: 'ai/army.bm'
' $INCLUDE: 'ai/navy.bm'
' $INCLUDE: 'ai/railroad.bm'
' $INCLUDE: 'commands/army.bm'
' $INCLUDE: 'commands/city.bm'
' $INCLUDE: 'commands/navy.bm'
' $INCLUDE: 'commands/railroad.bm'
' $INCLUDE: 'ui/menu.bm'
' $INCLUDE: 'ui/main_menu.bm'
' $INCLUDE: 'ui/orders.bm'
' $INCLUDE: 'ui/city.bm'
' $INCLUDE: 'ui/railroad.bm'
' $INCLUDE: 'ui/files.bm'
' $INCLUDE: 'ui/options.bm'
' $INCLUDE: 'ui/reports.bm'
' $INCLUDE: 'ui/screen.bm'
' $INCLUDE: 'ui/messages.bm'
' $INCLUDE: 'ui/battle.bm'
' $INCLUDE: 'ui/army.bm'
' $INCLUDE: 'ui/navy.bm'
' $INCLUDE: 'ui/turn.bm'
' $INCLUDE: 'ui/ai.bm'
' $INCLUDE: 'ui/events.bm'
' $INCLUDE: 'ui/victory.bm'
' $INCLUDE: 'ui/help.bm'
' $INCLUDE: 'draw/map.bm'
' $INCLUDE: 'draw/icons.bm'
' $INCLUDE: 'draw/ships.bm'
' $INCLUDE: 'draw/pictures.bm'
' $INCLUDE: 'game/victory_screens.bm'
' $INCLUDE: 'game/tunes.bm'
' $INCLUDE: 'game/colors.bm'
' $INCLUDE: 'io/files.bm'
' $INCLUDE: 'io/events_file.bm'
' $INCLUDE: 'io/tuning_file.bm'
' $INCLUDE: 'io/tuning_knobs.bm'
' $INCLUDE: 'io/theme_file.bm'
' $INCLUDE: 'io/theme_values.bm'
' $INCLUDE: 'io/script.bm'
