#!/usr/bin/env python3
"""Rename one-letter locals that stand for something (2026-11-29).

    python tools/refactor/rename_loops.py report
    python tools/refactor/rename_loops.py apply

The renames of 2026-11-12 left `i`, `j`, `k`, `m` and `n` as they were. Most of them are not bare
counters: they hold an army, a city, a road or a side. LOCALS gives each SUB's renames, as in
rename_locals.py, whose checks this reuses. A one-letter name that is only a count, a pixel offset
or a radius is left alone. A SUB where the same letter holds different things in different loops
is not in the table; those were renamed by hand.

On top of rename_locals.py's checks, a new name that is a shared variable, a CONST, a SUB or a
FUNCTION anywhere in the program stops `apply`, since the local would hide it or clash with it.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rename_vars as rv  # noqa: E402
import rename_locals as rl  # noqa: E402

ARMY_I = {"i": "army"}
CITY_I = {"i": "city"}
SIDE_I = {"i": "side"}
SIDE_K = {"k": "side"}
ROAD_J = {"j": "road"}
ROW_I = {"i": "row"}
ENTRY_I = {"i": "entry"}

LOCALS = {
    # ai/
    "ai_army_orders": ARMY_I,
    "ai_army_order": ROAD_J,
    "ai_drill": ARMY_I,
    "ai_evaluate_move": ROAD_J,
    "ai_move_strength": ROAD_J,
    "ai_city_targeted": {"k": "army"},
    "ai_beyond_score": {"k": "road"},
    "city_nearby_enemy_strength": {"j": "road", "k": "far_road"},
    "ai_resupply": ARMY_I,
    "ai_fortify_pick": ARMY_I,
    "ai_count_armies": ARMY_I,
    "ai_recruit_pick": ENTRY_I,
    "ai_pick_port": ENTRY_I,
    "ai_railroad_army": {"i": "army", "j": "road"},
    "ai_railroad_city": CITY_I,
    # commands/
    "army_combine_gather": {"j": "army"},
    "army_recruit": ARMY_I,
    "navy_combat_begin": SIDE_K,
    "navy_combat_draw": {"i": "ship"},
    # draw/
    "animate_army": {"i": "tenths"},
    "draw_cities": {"i": "city", "j": "road"},
    "draw_city_names": {"k": "city"},
    "map_color_under": {"m": "image"},
    "draw_map_letter": {"k": "corner"},
    "draw_stack_markers": ARMY_I,
    "draw_commerce_box": {"j": "position"},
    "draw_army_flags": ARMY_I,
    "draw_move_lines": ARMY_I,
    "draw_map_marks": SIDE_K,
    "draw_fleet_sailing": {"i": "ship"},
    # game/
    "tune_note_end%": {"i": "position"},
    # io/
    "event_tests_cities": {"k": "condition"},
    "event_clear_row": {"k": "text_no"},
    "scenario_find": {"k": "scenario"},
    "load_scenario_leaders": {"i": "leader"},
    "load_scenario_armies": ARMY_I,
    "load_cities": {"i": "city", "j": "road"},
    "any_saved_game": {"k": "slot"},
    "config_write_totals": {"k": "item"},
    "save_battle_summary": SIDE_K,
    "hall_of_fame_load": {"i": "place"},
    "hall_of_fame_save": {"i": "place"},
    "text_is_number": {"k": "position"},
    "text_last_space": {"k": "position"},
    # rules/
    "side_troops": ARMY_I,
    "side_field_troops": ARMY_I,
    "side_strength": ARMY_I,
    "leader_return": {"i": "leader"},
    "army_pick_commander": ARMY_I,
    "side_needs_supply": ARMY_I,
    "side_can_supply": ARMY_I,
    "side_can_drill": ARMY_I,
    "army_list_combine_cities": {"i": "city", "j": "army"},
    "city_list_sort": ENTRY_I,
    "city_close_road_gaps": ROAD_J,
    "city_road_count": ROAD_J,
    "city_friendly_neighbors": ROAD_J,
    "side_city_by_letter": {"k": "candidate"},
    "city_fix_return_routes": {"i": "city", "j": "road", "k": "back_road"},
    "city_update_occupier": ARMY_I,
    "event_pick": {"k": "text_no"},
    "event_chance!": {"k": "factor"},
    "event_conditions_hold": {"k": "condition"},
    "event_possible": ARMY_I,
    "event_delivery_port": CITY_I,
    "event_apply": ARMY_I,
    "navy_list_shipyards": CITY_I,
    "navy_list_ports": CITY_I,
    "navy_note_raiding_side": SIDE_K,
    "navy_has_retreat_port": CITY_I,
    "navy_retreat": CITY_I,
    "railroad_route_count": {"j": "road", "m": "far_road"},
    "game_apply_settings": SIDE_I,
    "turn_retreat_city": {"i": "road"},
    "turn_set_move_order": ARMY_I,
    "sort_move_order": ENTRY_I,
    "victory_technical_points": SIDE_K,
    "hall_of_fame_place": {"i": "place"},
    "hall_of_fame_insert": {"j": "lower_place"},
    "hall_of_fame_name$": {"i": "position"},
    # ui/
    "menu_army_move": {"i": "road"},
    "menu_army_select": {"i": "candidate"},
    "menu_army_cancel": {"j": "listed_army", "i": "candidate"},
    "menu_army_retreat": {"k": "road"},
    "menu_supply": ARMY_I,
    "battle_cannon_sound": {"k": "shot"},
    "menu_city_fortify": {"i": "candidate"},
    "menu_load_game": {"k": "slot"},
    "menu_save_game": {"k": "row"},
    "help_topic_of": {"k": "topic"},
    "help_topic_lines": {"i": "line_no"},
    "help_draw_page": {"i": "line_no"},
    "show_title": {"k": "letter"},
    "menu_scenario": {"k": "scenario"},
    "menu_bubble_sort": ROW_I,
    "menu_set_cities": ENTRY_I,
    "menu_has_value": ROW_I,
    "draw_menu": ROW_I,
    "menu_letter_row": {"k": "row"},
    "menu_measure_width": ROW_I,
    "menu_victory_conditions": {"i": "rule"},
    "report_armies": {"i": "army", "k": "ship"},
    "report_cities": CITY_I,
    "report_intelligence": {"k": "army"},
    "report_force_summary": {"k": "city", "j": "army"},
    "check_map_links": {"n": "route"},
    "paint_fill": {"m": "image", "i": "queue_index", "k": "corner"},
    "paint_block_is_border": {"m": "image"},
    "paint_block_part": {"m": "image", "k": "corner"},
    "draw_train_box": SIDE_I,
    "draw_top_bar": SIDE_I,
    "turn_date_and_supply": {"i": "army", "k": "side"},
    "turn_resolve": {"i": "side", "j": "entry"},
    # tests/rules_test.bas
    "testmenurowlimit": CITY_I,
    "testeventmercenariesneedanarmyslot": ARMY_I,
    "mercenaries_for_test": ARMY_I,
    "testarmylistcombinecities": ARMY_I,
    "testconfiglayoutmatchesconfigwrite": {"k": "item"},
    "testcommandernoneleft": ARMY_I,
    "testcommanderskipsthearmyonthetrain": ARMY_I,
    "testarmyfreeleadertakesafreeslot": {"i": "leader"},
    "testhalloffameplaceandinsert": {"i": "place"},
    "testcityroadcount": {"k": "road"},
    "testcityfixreturnrouteslistseach": {"k": "road"},
    "testsavegamekeepsvictoryrulesandevents": {"i": "rule"},
    "testvictoryrulemetbycities": {"j": "rule"},
    "testvictoryenemywipedout": {"j": "rule"},
    "testvictorytimeupinalateryear": {"j": "rule"},
    "testvictoryratioandshareatthelimit": {"j": "rule"},
    "testvarystartironcladsbyside": {"k": "side", "i": "position"},
}


def global_names():
    """Keys of every shared variable, CONST, SUB and FUNCTION in the program and its tests."""
    names = set()
    for f in rl.FILES:
        for line in (rv.ROOT / f).read_bytes().decode("latin-1").split("\n"):
            toks = rv.tokens(line)
            if len(toks) < 2:
                continue
            head = toks[0][2].lower()
            if head in ("sub", "function", "const"):
                names.add(rv.key_of(toks[1][2]).rstrip("$&!#"))
            elif head in ("dim", "redim", "common") and any(t[2].lower() == "shared" for t in toks[:3]):
                names.update(rv.key_of(n).rstrip("$&!#") for n in rv.header_names(toks[1:]))
    return names


def main():
    taken = global_names()
    clashes = sorted(
        (sub, new)
        for sub, table in LOCALS.items()
        for new in table.values()
        if new in taken
    )
    for sub, new in clashes:
        print(f"PROBLEM {sub}: {new} is a shared variable, CONST, SUB or FUNCTION")
    if clashes and len(sys.argv) > 1 and sys.argv[1] == "apply":
        print("refusing to apply")
        return 1
    rl.LOCALS = {name.lower(): table for name, table in LOCALS.items()}
    return rl.main()


if __name__ == "__main__":
    sys.exit(main())
