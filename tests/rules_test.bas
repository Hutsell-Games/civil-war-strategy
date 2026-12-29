' Unit tests of the game's rules that draw nothing.
' Run from the repo's folder:  qb64rust test tests/rules_test.bas
'
' Each test runs in a program of its own, so every shared array starts at
' zero. A test sets the few values the SUB reads, calls it and checks what
' the code gives today. These tests record behavior; they do not judge it.
' The Union's armies are 1 to 20, the Rebels' 21 to 40. Side 1 is the Union.

IMPORT Numbers FROM "../rules/numbers.bm"
IMPORT at_least, at_most, kept_between, cycle_next FROM Numbers
IMPORT Text FROM "../io/text.bm"
IMPORT text_take_item, text_read_line, text_key_value, text_line_error, text_trim FROM Text
IMPORT text_unquote, text_is_number, text_last_space, text_replace FROM Text

'$INCLUDE: '../cws.bi'

' ------------------------------------------------------------------ starfin
' The first and last army of a side.

SUB TestStarfinGivesEachSidesArmies
    star = side_first_army(1): fin = side_last_army(1)
    CALL AssertEqualInt(1, star, "the Union's first")
    CALL AssertEqualInt(20, fin, "the Union's last")
    star = side_first_army(2): fin = side_last_army(2)
    CALL AssertEqualInt(21, star, "the Rebels' first")
    CALL AssertEqualInt(40, fin, "the Rebels' last")
END SUB

' --------------------------------------------------------- bub2 and bubble
' bub2 sorts brray. bubble sorts the menu's texts and keeps array beside them.

SUB TestBub2SortsBrray
    move_order_key(1) = 30: move_order_key(2) = 10: move_order_key(3) = 20: move_order_key(4) = 5
    CALL sort_move_order(3)
    CALL AssertEqualInt(10, move_order_key(1), "first")
    CALL AssertEqualInt(20, move_order_key(2), "second")
    CALL AssertEqualInt(30, move_order_key(3), "third")
    CALL AssertEqualInt(5, move_order_key(4), "past the limit: left alone")
END SUB

SUB TestBubbleSortsTextsAndKeepsArrayBeside
    menu_text$(1) = "Richmond": menu_value(1) = 25
    menu_text$(2) = "Atlanta": menu_value(2) = 31
    menu_text$(3) = "Memphis": menu_value(3) = 17
    CALL menu_bubble_sort(3)
    CALL AssertEqualStr("Atlanta", menu_text$(1), "first")
    CALL AssertEqualInt(31, menu_value(1), "its city")
    CALL AssertEqualStr("Memphis", menu_text$(2), "second")
    CALL AssertEqualStr("Richmond", menu_text$(3), "third")
    CALL AssertEqualInt(25, menu_value(3), "its city")
END SUB

' -------------------------------------------------------------------- roman
' The name of a general the game makes up: the side and the army's number
' in Roman numerals. It leaves the army's number as it was.

SUB TestRomanNamesUnionArmies
    t = 1: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union I", a$, "1")
    t = 3: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union III", a$, "3")
    t = 4: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union IV", a$, "4")
    t = 5: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union V", a$, "5")
    t = 8: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union VIII", a$, "8")
    t = 9: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union IX", a$, "9")
    t = 10: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union X", a$, "10")
    t = 14: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union XIV", a$, "14")
    t = 20: CALL army_generate_name(t, a$): CALL AssertEqualStr("Union XX", a$, "20")
END SUB

SUB TestRomanNamesRebelArmiesFromOne
    t = 21: CALL army_generate_name(t, a$): CALL AssertEqualStr("Rebel I", a$, "21")
    t = 36: CALL army_generate_name(t, a$): CALL AssertEqualStr("Rebel XVI", a$, "36")
    t = 40: CALL army_generate_name(t, a$): CALL AssertEqualStr("Rebel XX", a$, "40")
END SUB

SUB TestRomanLeavesItsTarget
    t = 36: CALL army_generate_name(t, a$)
    CALL AssertEqualInt(36, t, "36 comes back as 36")
END SUB

' ------------------------------------------------------------------- occupy
' occupied(x) is the first army in city x, or 0.

SUB TestOccupyFindsTheFirstArmyInACity
    army_city(3) = 7: army_city(5) = 7: army_city(22) = 9
    CALL city_update_occupier(7): CALL AssertEqualInt(3, city_army(7), "two armies: the first")
    CALL city_update_occupier(9): CALL AssertEqualInt(22, city_army(9), "a Rebel army")
    city_army(8) = 4
    CALL city_update_occupier(8): CALL AssertEqualInt(0, city_army(8), "no army: set back to 0")
END SUB

SUB TestOccupierWithoutTheArmyLeaving
    army_city(3) = 7: army_city(5) = 7
    CALL city_update_occupier_without(7, 3): CALL AssertEqualInt(5, city_army(7), "army 3 leaves: army 5")
    CALL AssertEqualInt(7, army_city(3), "army 3 is still in the city until it arrives")
    CALL city_update_occupier_without(7, 5): CALL AssertEqualInt(3, city_army(7), "army 5 leaves: army 3")
    army_city(5) = 0
    CALL city_update_occupier_without(7, 3): CALL AssertEqualInt(0, city_army(7), "the only army leaves: 0")
END SUB

' Some SUBs set city_army to the army that arrives; city_update_occupier takes the first army in
' the city. In a city of two armies they disagree. This pins today's behavior until the rule is
' chosen (item 8 of docs\dry-review.md).
SUB TestCityArmyArrivalAndOccupierDisagree
    army_city(3) = 7
    CALL turn_retreat_to(5, 7)
    CALL AssertEqualInt(5, city_army(7), "army 5 retreats into army 3's city: army 5")
    CALL city_update_occupier(7)
    CALL AssertEqualInt(3, city_army(7), "worked out again: back to army 3")
    CALL army_combine_finish(7, 5, 1)
    CALL AssertEqualInt(5, city_army(7), "a Join whose best leader is army 5: army 5")
    CALL city_update_occupier(7)
    CALL AssertEqualInt(3, city_army(7), "worked out again: army 3")
END SUB

' ---------------------------------------------------------------- city_take
' A side takes a city: its value in victory points, more for a capital.

SUB TestCityTakeCountsTheCitysValue
    city_value(7) = 15: city_fort(7) = 2: side_capital(2) = 25
    CALL city_take(7, 1, FALSE)
    CALL AssertEqualInt(1, city_owner(7), "the Union holds it")
    CALL AssertEqualInt(15, side_victory_points(1), "its value")
    CALL AssertEqualInt(2, city_fort(7), "weaken_fort 0: the fort stands")
    CALL city_take(7, 2, TRUE)
    CALL AssertEqualInt(1, city_fort(7), "weaken_fort 1: a level less")
    CALL AssertEqualInt(25, side_capital(2), "not a capital")
END SUB

SUB TestCityTakeOfTheCapital
    city_value(25) = 20: side_capital(2) = 25: side_victory_points(2) = 300
    CALL city_take(25, 1, FALSE)
    CALL AssertEqualInt(120, side_victory_points(1), "its value and 100")
    CALL AssertEqualInt(200, side_victory_points(2), "100 from the Rebels")
    CALL AssertEqualInt(0, side_capital(2), "the Rebels have no capital")
END SUB

SUB TestCityTakeOfTheCapitalStopsAtZero
    city_value(25) = 20: side_capital(2) = 25: side_victory_points(2) = 30
    CALL city_take(25, 1, FALSE)
    CALL AssertEqualInt(0, side_victory_points(2), "30 less 100 stops at 0 at once (G71)")
END SUB

SUB TestSideCityStepWrapsBothWays
    city_owner(3) = 1: city_owner(38) = 1: city_owner(10) = 2
    CALL AssertEqualInt(38, side_city_step(3, 1, 1, MAX_CITIES), "forward: 38, past the Rebels' 10")
    CALL AssertEqualInt(3, side_city_step(38, 1, 1, MAX_CITIES), "forward past 40 to 3")
    CALL AssertEqualInt(38, side_city_step(3, 1, -1, MAX_CITIES), "back past 1 to 38")
    CALL AssertEqualInt(10, side_city_step(10, 2, 1, MAX_CITIES), "a side with one city comes back to it")
    CALL AssertEqualInt(0, side_city_step(4, 1, 1, 33), "33 steps from 4 reach 37, not 38")
END SUB

' The first city with the letter, or the side's next one. The search from city 1 reaches 40,
' the city just before it (U19).
SUB TestSideCityByLetter
    city_name$(1) = "Albany": city_name$(5) = "Boston": city_name$(9) = "Bangor"
    city_owner(1) = 2: city_owner(5) = 1: city_owner(9) = 1
    CALL AssertEqualInt(5, side_city_by_letter("B", 1, 9), "the first B, held")
    CALL AssertEqualInt(5, side_city_by_letter("A", 1, 9), "Albany is the Rebels': on to 5")
    CALL AssertEqualInt(9, side_city_by_letter("Z", 1, 9), "no Z: stay")
    city_owner(5) = 0: city_owner(9) = 0: city_owner(40) = 1
    CALL AssertEqualInt(40, side_city_by_letter("A", 1, 7), "only 40 held: reached")
    city_owner(40) = 0
    CALL AssertEqualInt(7, side_city_by_letter("A", 1, 7), "none held: stay")
END SUB

' --------------------------------------------------- city_fix_return_routes
' City 1 has roads to 2 and 3. City 2 has a road back; city 3 has none but a
' free slot; city 4 has a road to 5, whose six slots are full.

SUB TestCityFixReturnRoutesListsEach
    DIM added(240) AS INTEGER: DIM from_city(240) AS INTEGER: DIM to_city(240) AS INTEGER
    city_road(1, 1) = 2: city_road(1, 2) = 3
    city_road(2, 1) = 1: city_road(3, 1) = 6: city_road(6, 1) = 3
    city_road(4, 1) = 5
    FOR road = 1 TO 6: city_road(5, road) = 10 + road: city_road(10 + road, 1) = 5: NEXT road
    CALL city_fix_return_routes(count, added(), from_city(), to_city())
    CALL AssertEqualInt(2, count, "two roads without a way back")
    CALL AssertEqualInt(TRUE, added(1), "the first is added")
    CALL AssertEqualInt(3, from_city(1), "from city 3")
    CALL AssertEqualInt(1, to_city(1), "to city 1")
    CALL AssertEqualInt(1, city_road(3, 2), "in city 3's second slot")
    CALL AssertEqualInt(FALSE, added(2), "the second has no free slot")
    CALL AssertEqualInt(5, from_city(2), "city 5")
    CALL AssertEqualInt(4, to_city(2), "has no road to city 4")
END SUB

' A 0 between roads, as a hand-made CITIES.GRD may have, is closed up; the order stays.
SUB TestCityCloseRoadGapsKeepsTheOrder
    city_road(7, 1) = 0: city_road(7, 2) = 12: city_road(7, 3) = 0
    city_road(7, 4) = 3: city_road(7, 5) = 0: city_road(7, 6) = 9
    CALL city_close_road_gaps(7)
    CALL AssertEqualInt(12, city_road(7, 1), "first road")
    CALL AssertEqualInt(3, city_road(7, 2), "second road")
    CALL AssertEqualInt(9, city_road(7, 3), "third road")
    CALL AssertEqualInt(0, city_road(7, 4), "then 0")
    CALL AssertEqualInt(0, city_road(7, 6), "to the end")
    city_road(8, 1) = 4: city_road(8, 2) = 5
    CALL city_close_road_gaps(8)
    CALL AssertEqualInt(4, city_road(8, 1), "a list without a gap stays")
    CALL AssertEqualInt(5, city_road(8, 2), "as it was")
    CALL AssertEqualInt(0, city_road(8, 3), "and ends at its first 0")
END SUB

' The number of a city's roads: its list up to the first 0, and all six when it is full. A
' road after a gap is not counted, so the loops over a city's roads need packed lists
' (city_close_road_gaps).
SUB TestCityRoadCount
    CALL AssertEqualInt(0, city_road_count(7), "no road")
    city_road(7, 1) = 12: city_road(7, 2) = 3
    CALL AssertEqualInt(2, city_road_count(7), "two roads")
    FOR road = 1 TO MAX_ROADS: city_road(8, road) = 10 + road: NEXT road
    CALL AssertEqualInt(MAX_ROADS, city_road_count(8), "a full list")
    city_road(9, 1) = 4: city_road(9, 3) = 5
    CALL AssertEqualInt(1, city_road_count(9), "a gap ends the list")
END SUB

' ------------------------------------------------------------------- cutoff
' a counts the cities linked to target that who holds; 0 means cut off.

SUB TestCutoffCountsFriendlyNeighbors
    city_road(5, 1) = 2: city_road(5, 2) = 3: city_road(5, 3) = 4
    city_owner(2) = 1: city_owner(3) = 2: city_owner(4) = 1
    a = city_friendly_neighbors(1, 5): CALL AssertEqualInt(2, a, "the Union holds two neighbors")
    a = city_friendly_neighbors(2, 5): CALL AssertEqualInt(1, a, "the Rebels hold one")
    city_owner(3) = 0
    a = city_friendly_neighbors(2, 5): CALL AssertEqualInt(0, a, "cut off")
END SUB

SUB TestCityIsCutOffAndArmySupplyCutOff
    city_road(5, 1) = 2: city_road(5, 2) = 3
    city_owner(2) = 1: city_owner(3) = 0
    a = city_is_cut_off(1, 5): CALL AssertEqualInt(0, a, "the Union holds a neighbor")
    a = city_is_cut_off(2, 5): CALL AssertEqualInt(-1, a, "the Rebels hold none")
    army_city(21) = 5: army_city(1) = 5
    opt_realism = 0
    a = army_supply_cut_off(21): CALL AssertEqualInt(0, a, "without Realism, never cut off")
    opt_realism = REALISM_ON
    a = army_supply_cut_off(21): CALL AssertEqualInt(-1, a, "with Realism, the Rebels' army is")
    a = army_supply_cut_off(1): CALL AssertEqualInt(0, a, "and the Union's is not")
END SUB

' ------------------------------------------------------------- computer's
' The computer plays the side that is not current_side, in a one-player game only.

SUB TestSideAndArmyIsComputers
    opt_players = PLAYERS_ONE: current_side = SIDE_UNION
    a = side_is_computers(SIDE_REBEL): CALL AssertEqualInt(-1, a, "one player: the other side")
    a = side_is_computers(SIDE_UNION): CALL AssertEqualInt(0, a, "not the player's")
    a = army_is_computers(21): CALL AssertEqualInt(-1, a, "a Rebel army")
    a = army_is_computers(1): CALL AssertEqualInt(0, a, "a Union army")
    current_side = SIDE_REBEL
    a = army_is_computers(1): CALL AssertEqualInt(-1, a, "the player is the Rebels")
    opt_players = PLAYERS_TWO
    a = army_is_computers(1): CALL AssertEqualInt(0, a, "two players: no side is the computer's")
    a = army_is_computers(21): CALL AssertEqualInt(0, a, "either way")
END SUB

' ------------------------------------------------------- take and remove
' An army takes another's supplies up to MAX_SUPPLY; a removed army leaves an empty slot.

SUB TestArmyTakeSuppliesAndRemove
    army_supply(3) = 3: army_supply(4) = 4
    CALL army_take_supplies(3, 4)
    CALL AssertEqualInt(7, army_supply(3), "the sum")
    CALL AssertEqualInt(4, army_supply(4), "the other keeps its own")
    army_supply(3) = MAX_SUPPLY - 1
    CALL army_take_supplies(3, 4)
    CALL AssertEqualInt(MAX_SUPPLY, army_supply(3), "capped")
    army_city(4) = 9: army_size(4) = 50: army_name$(4) = "Grant": army_order(4) = 12
    CALL army_remove(4)
    CALL AssertEqualInt(0, army_city(4), "no city")
    CALL AssertEqualInt(0, army_size(4), "no troops")
    CALL AssertEqualInt(0, army_supply(4), "no supplies")
    CALL AssertEqualInt(ORDER_NONE, army_order(4), "no order")
    CALL AssertEqualStr("", army_name$(4), "no name")
END SUB

' ------------------------------------------------------------ traincapacity
' Without realism the capacity is the side's own. With it, the capacity
' grows with the cities held, between half and twice the side's own. The
' cities are counted from 11 when the player is the Union and from 23 when
' the player is the Rebels, whichever side who is.

SUB TestTraincapacityWithoutRealism
    train_capacity(1) = 600: train_capacity(2) = 300: opt_realism = 0
    limit = railroad_capacity(1): CALL AssertEqualInt(600, limit, "the Union")
    limit = railroad_capacity(2): CALL AssertEqualInt(300, limit, "the Rebels")
END SUB

SUB TestTraincapacityWithRealism
    train_capacity(1) = 600: opt_realism = 1: current_side = 1
    side_city_count(1) = 14: limit = railroad_capacity(1): CALL AssertEqualInt(615, limit, "14 cities")
    side_city_count(1) = 11: limit = railroad_capacity(1): CALL AssertEqualInt(600, limit, "11 cities")
    side_city_count(1) = 5: limit = railroad_capacity(1): CALL AssertEqualInt(570, limit, "5 cities")
    train_capacity(1) = 20
    side_city_count(1) = 0: limit = railroad_capacity(1): CALL AssertEqualInt(10, limit, "never less than half")
    side_city_count(1) = 40: limit = railroad_capacity(1): CALL AssertEqualInt(40, limit, "never more than twice")
END SUB

SUB TestRailroadCapacityCountsBySide
    train_capacity(1) = 600: opt_realism = 1: side_city_count(1) = 23
    current_side = 2
    limit = railroad_capacity(1): CALL AssertEqualInt(660, limit, "the Union's 12 cities above 11, whoever plays")
END SUB

' --------------------------------------------------------------------- void
' The strength the player's side has around city a: the armies in the
' cities linked to it, and a tenth of those one city further.

SUB TestVoidAddsNearbyArmies
    current_side = 1
    city_road(1, 1) = 2: city_owner(2) = 1: city_army(2) = 4: army_size(4) = 50
    city_road(2, 1) = 3: city_owner(3) = 1: city_army(3) = 6: army_size(6) = 40
    city_road(2, 2) = 1
    y = city_nearby_enemy_strength(1)
    CALL AssertEqualInt(54, y, "50 beside and a tenth of 40 further")
END SUB

SUB TestVoidIsZeroWithNoArmyNear
    current_side = 1
    city_road(1, 1) = 2: city_owner(2) = 2: city_army(2) = 24: army_size(24) = 50
    y = city_nearby_enemy_strength(1)
    CALL AssertEqualInt(0, y, "the enemy's army does not count")
END SUB

' ----------------------------------------------------------------- barnacle
' A fleet loses its last ship.

SUB TestBarnacleRemovesTheLastShip
    fleet_size(1) = 3: fleet_ships$(1) = "WIW": fleet_city(1) = 30
    CALL navy_remove_ship(1)
    CALL AssertEqualInt(2, fleet_size(1), "two ships left")
    CALL AssertEqualStr("WI", fleet_ships$(1), "the last one gone")
    CALL AssertEqualInt(30, fleet_city(1), "still there")
END SUB

SUB TestBarnacleEndsAFleetOfOne
    fleet_size(2) = 1: fleet_ships$(2) = "I": fleet_city(2) = 27
    CALL navy_remove_ship(2)
    CALL AssertEqualInt(0, fleet_size(2), "no ships")
    CALL AssertEqualStr("", fleet_ships$(2), "no fleet")
    CALL AssertEqualInt(0, fleet_city(2), "nowhere")
END SUB

' ------------------------------------------------------------------- normal
' A draw around mean with the variance given. It sums 12 RNDs and takes off
' 5.5, though the sum averages 6, so the draws center on mean + SQR(variance) / 2.

SUB TestNormalDrawsHigh
    RANDOMIZE 1
    total& = 0
    FOR i = 1 TO 2000
        total& = total& + normal_random_number(100, 100)
    NEXT i
    avg! = total& / 2000
    CALL AssertTrue(avg! > 103 AND avg! < 107, "the average of 2000 draws is near 105, not 100:" + STR$(avg!))
END SUB

SUB TestNormalWithNoVarianceIsTheMean
    CALL AssertEqualInt(70, normal_random_number(70, 0), "variance 0")
END SUB

' ------------------------------------------------------------- text_replace$

SUB TestTextReplaceEveryPlace
    t$ = "{city} and {city}"
    CALL AssertEqualStr("Atlanta and Atlanta", text_replace$(t$, "{city}", "Atlanta"), "both places")
    CALL AssertEqualStr("{city} and {city}", t$, "the text passed in is unchanged")
    CALL AssertEqualStr("a{a}b", text_replace$("ab", "a", "a{a}"), "the new text is not searched again")
    CALL AssertEqualStr("none here", text_replace$("none here", "{side}", "Union"), "nothing to replace")
END SUB

' ------------------------------------------------------------ text_key_value

SUB TestTextKeyValueSplitsAtTheFirstEquals
    k$ = "old": v$ = "old"
    CALL AssertTrue(text_key_value(" Cost_Fort" + CHR$(9) + "= a = b ", k$, v$), "a line with =")
    CALL AssertEqualStr("cost_fort", k$, "the key is trimmed and in lower case")
    CALL AssertEqualStr("a = b", v$, "the value is trimmed and keeps its case and later = signs")
    CALL AssertTrue(NOT text_key_value("no equals here", k$, v$), "a line without =")
    CALL AssertEqualStr("cost_fort", k$, "the key is left alone")
    CALL AssertEqualStr("a = b", v$, "the value is left alone")
    CALL AssertEqualStr("f.dat, line 3: why", text_line_error$("f.dat", 3, "why"), "the error's wording")
END SUB

' ------------------------------------------------------------------- battle
' The rules of a land battle, which calculate_battle shows. The numbers are
' those of the scenario: attack loss 11, defend loss 9, strength cap 20.
' Sizes are in hundreds of troops.

SUB TestBattleStrengthsStepByStep
    DIM attack_steps(7) AS INTEGER: DIM defend_steps(8) AS INTEGER
    rule_strength_cap = 20: current_side = 1: opt_difficulty = 3
    army_size(1) = 120: army_leader_rating(1) = 5: army_experience(1) = 3: army_supply(1) = 2
    army_size(21) = 80: army_leader_rating(21) = 6: army_experience(21) = 8: army_supply(21) = 0
    army_city(21) = 5: city_fort(5) = 1
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(1, attack_steps(1), "attack base: 1.2 rounds to 1")
    CALL AssertEqualInt(3, attack_steps(2), "with leader and experience: 1 + 1.5 + .9")
    CALL AssertEqualInt(3, attack_steps(4), "outmanned: 120 against 80 changes nothing")
    CALL AssertEqualInt(3, attack_steps(7), "the attack")
    CALL AssertEqualInt(2, defend_steps(1), "defense: .013 * 80 + 1")
    CALL AssertEqualInt(6, defend_steps(2), "with leader and experience: 2 + 1.8 + 2.4")
    CALL AssertEqualInt(3, defend_steps(5), "no supply halves it")
    CALL AssertEqualInt(6, defend_steps(7), "a fort doubles it")
    CALL AssertEqualInt(6, defend_steps(8), "the defense")
END SUB

SUB TestBattleCountsAnEmptyArmyAsOne
    DIM attack_steps(7) AS INTEGER: DIM defend_steps(8) AS INTEGER
    rule_strength_cap = 20: opt_difficulty = 3: army_size(21) = 50
    CALL battle_armies_ready(1, 21)
    CALL AssertEqualInt(1, army_size(1), "an attacker of 0 troops becomes 100")
    CALL AssertEqualInt(50, army_size(21), "a defender of 5,000 is unchanged")
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(1, attack_steps(4), "outmanned 1 to 50: 1")
    CALL AssertEqualInt(20, defend_steps(4), "50 to 1: the cap")
END SUB

' Each ratio of an attacker's troops to the defender's, exactly at its knob's default, and then
' with the knob moved past it. A leader of 9 adds 2.7 when it counts.
SUB TestBattleAttackRatiosAtTheirKnobs
    DIM attack_steps(7) AS INTEGER: DIM defend_steps(8) AS INTEGER
    rule_strength_cap = 20: current_side = 1: opt_difficulty = 3
    army_supply(1) = 5: army_supply(21) = 5: army_size(21) = 100
    army_size(1) = 20: army_leader_rating(1) = 9
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(0, attack_steps(2), "20 against 100, a fifth: the leader does not count")
    badly_outnumbered_ratio# = .1
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(3, attack_steps(2), "badly_outnumbered_ratio .1: it does")
    CALL tuning_defaults()
    army_size(1) = 50
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(1, attack_steps(4), "50 against 100, a half: 3, 2 less")
    outnumbered_ratio# = .4
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(3, attack_steps(4), "outnumbered_ratio .4: no less")
    CALL tuning_defaults()
    army_size(1) = 300: army_leader_rating(1) = 0
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(3, attack_steps(4), "300 against 100, 3 times: no more")
    attack_outnumbering_ratio# = 2.5
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(5, attack_steps(4), "attack_outnumbering_ratio 2.5: 2 more")
    CALL tuning_defaults()
    army_size(1) = 1000
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(12, attack_steps(4), "1000 against 100, 10 times: 10 and 2 more, below the cap")
    overwhelming_ratio# = 9.5
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(20, attack_steps(4), "overwhelming_ratio 9.5: the cap")
END SUB

' The same for a defender's troops to the attacker's.
SUB TestBattleDefendRatiosAtTheirKnobs
    DIM attack_steps(7) AS INTEGER: DIM defend_steps(8) AS INTEGER
    rule_strength_cap = 20: current_side = 1: opt_difficulty = 3
    army_supply(1) = 5: army_supply(21) = 5: army_size(1) = 100
    army_size(21) = 20: army_leader_rating(21) = 9
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(1, defend_steps(2), "20 against 100, a fifth: .013 * 20 + 1, the leader does not count")
    badly_outnumbered_ratio# = .1
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(4, defend_steps(2), "badly_outnumbered_ratio .1: it does")
    CALL tuning_defaults()
    army_size(21) = 50
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(5, defend_steps(4), "50 against 100, a half: 2 and the leader's 2.7, kept whole")
    outnumbered_ratio# = .6
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(4, defend_steps(4), "outnumbered_ratio .6: eight tenths")
    CALL tuning_defaults()
    army_size(21) = 150: army_leader_rating(21) = 0
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(3, defend_steps(4), "150 against 100, 1.5 times: .013 * 150 + 1, no more")
    defend_outnumbering_ratio# = 1.4
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(5, defend_steps(4), "defend_outnumbering_ratio 1.4: 2 more")
END SUB

' A defender with less than a fifth of the attacker's troops has half its strength; with less
' than half, eight tenths.
SUB TestBattleOutnumberedDefender
    DIM attack_steps(7) AS INTEGER: DIM defend_steps(8) AS INTEGER
    rule_strength_cap = 20: opt_difficulty = 3
    army_size(21) = 538: army_size(1) = 3000
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(8, defend_steps(3), "defense: .013 * 538 + 1")
    CALL AssertEqualInt(4, defend_steps(4), "538 against 3000, under a fifth: halved")
    army_size(1) = 1800
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(6, defend_steps(4), "538 against 1800, under a half: 6.4")
END SUB

' With a cap of 2, each step that may pass the cap is brought back to it. The defense's base
' has no cap of its own.
SUB TestBattleStrengthsStopAtTheCap
    DIM attack_steps(7) AS INTEGER: DIM defend_steps(8) AS INTEGER
    rule_strength_cap = 2: current_side = 1: opt_difficulty = 3
    army_size(1) = 180: army_leader_rating(1) = 9: army_experience(1) = 10: army_supply(1) = 5
    army_size(21) = 100: army_supply(21) = 5
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(2, attack_steps(1), "attack base: 1.8 rounds to 2")
    CALL AssertEqualInt(2, attack_steps(2), "leader and experience: 7.7 and 1 more, back to the cap")
    CALL AssertEqualInt(2, attack_steps(7), "the attack")
    army_size(1) = 100: army_leader_rating(1) = 0: army_experience(1) = 0
    army_size(21) = 180: army_leader_rating(21) = 9: army_experience(21) = 10
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(3, defend_steps(1), "defense base: .013 * 180 + 1, not capped")
    CALL AssertEqualInt(2, defend_steps(2), "leader and experience: 8.7 and 1 more, back to the cap")
    CALL AssertEqualInt(2, defend_steps(4), "outnumbering by 1.8: 2 more, back to the cap")
    CALL AssertEqualInt(2, defend_steps(8), "the defense")
    current_side = 2: opt_difficulty = 5
    army_size(1) = 180: army_size(21) = 100: army_leader_rating(21) = 0: army_experience(21) = 0
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(6, attack_steps(6), "the Union computer's balance help: 2 + 2 * 2")
    CALL AssertEqualInt(2, attack_steps(7), "the attack, back to the cap")
END SUB

SUB TestBattleFightTakesSupplyFromTheArmies
    RANDOMIZE 1
    army_supply(1) = 2: army_supply(2) = 1: army_supply(21) = 3: army_supply(22) = 0
    CALL battle_fight(3, 6, 21, 22, winner, loser, rounds)
    CALL AssertEqualInt(2, army_supply(1), "not army 1")
    CALL AssertEqualInt(1, army_supply(2), "nor army 2")
    CALL AssertEqualInt(2, army_supply(21), "the attacker loses a day")
    CALL AssertEqualInt(0, army_supply(22), "the defender has none to lose")
    CALL AssertTrue(winner = 21 OR winner = 22, "a winner of the two:" + STR$(winner))
    CALL AssertEqualInt(21 + 22 - winner, loser, "the other one loses")
    CALL AssertTrue(rounds >= 1, "at least one round:" + STR$(rounds))
END SUB

SUB TestBattleFightWithSeedOne
    RANDOMIZE 1
    CALL battle_fight(3, 6, 1, 21, winner, loser, rounds)
    CALL AssertEqualInt(21, winner, "the winner with seed 1: the defender")
    CALL AssertEqualInt(1, loser, "the attacker loses")
    CALL AssertEqualInt(1, rounds, "one round with seed 1")
END SUB

SUB TestBattleSizeRateFallsForLargeArmies
    army_size(4) = 300
    CALL AssertEqualSingle(.5, battle_size_rate!(.5, 4), "30,000 troops: the whole rate")
    army_size(4) = 301
    CALL AssertEqualSingle(.9 * .5, battle_size_rate!(.5, 4), "more: nine tenths")
    army_size(4) = 800
    CALL AssertEqualSingle(.9 * .5, battle_size_rate!(.5, 4), "80,000 troops: still nine tenths")
    army_size(4) = 801
    CALL AssertEqualSingle(.8 * .5, battle_size_rate!(.5, 4), "more: four fifths")
END SUB

' A loss rate that the tuning knobs push below 0 or above 1 is kept inside, so that
' normal_random_number never takes the square root of a negative variance.
SUB TestBattleRateBounded
    CALL AssertEqualSingle(.165, battle_rate_bounded!(.165), "a rate inside stays")
    CALL AssertEqualSingle(0, battle_rate_bounded!(-.03), "below 0: 0")
    CALL AssertEqualSingle(1, battle_rate_bounded!(1.5), "above 1: 1")
END SUB

' defender_wins_loss at 10 gives the attacker a loss rate of 1.1. The battle is fought without
' an error, and each army keeps at least 100 troops.
SUB TestBattleLossesWithARateAboveOne
    RANDOMIZE 1
    rule_attack_loss = 11: rule_defend_loss = 9: defender_wins_loss# = 10
    army_size(1) = 120: army_size(21) = 80: army_city(21) = 5: city_fort(5) = 0
    CALL battle_losses(1, 21, 21, killa, killd)
    defender_wins_loss# = 1.5
    CALL AssertTrue(killa >= 1 AND killa <= 119, "the attacker's losses")
    CALL AssertTrue(killd >= 1 AND killd <= 79, "the defender's losses")
END SUB

' loss_own_share and loss_other_share take at most 1. At 1 each, with the largest armies and
' defender_wins_loss at 10, the attacker's shared losses are 1,513 and the defender's about
' 1,630, cut to 1,599; at 10 each the defender's were about 150,000, past an INTEGER.
SUB TestBattleLossesAtTheLargestShares
    CALL tuning_set("loss_own_share", 10, why$)
    CALL AssertEqualStr("loss_own_share must be from 0 to 1", why$, "10 is refused")
    CALL tuning_set("loss_own_share", 1, why$)
    CALL AssertEqualStr("", why$, "1 is taken")
    CALL tuning_set("loss_other_share", 1, why$)
    CALL AssertEqualStr("", why$, "1 is taken")
    RANDOMIZE 1
    rule_attack_loss = 11: rule_defend_loss = 9: defender_wins_loss# = 10
    army_size(1) = 1600: army_size(21) = 1600: army_city(21) = 5: city_fort(5) = 0
    CALL battle_losses(1, 21, 21, killa, killd)
    CALL AssertEqualInt(1513, killa, "the attacker's losses")
    CALL AssertEqualInt(1599, killd, "the defender's losses: all but 100 troops")
END SUB

SUB TestBattleLossesWithSeedOne
    RANDOMIZE 1
    rule_attack_loss = 11: rule_defend_loss = 9
    army_size(1) = 120: army_size(21) = 80: army_city(21) = 5: city_fort(5) = 1
    CALL battle_losses(1, 21, 1, killa, killd)
    CALL AssertEqualInt(8, killa, "the attacker's losses")
    CALL AssertEqualInt(9, killd, "the defender's losses")
    CALL AssertEqualInt(120, army_size(1), "not taken yet")
END SUB

SUB TestBattleCasualtiesBySide
    army_size(3) = 120: army_size(21) = 80
    CALL battle_apply_losses(3, 21, 3, 10, 20)
    CALL AssertEqualInt(110, army_size(3), "the attacker loses 10")
    CALL AssertEqualInt(60, army_size(21), "the defender loses 20")
    CALL AssertEqualInt(10, side_casualties&(1), "Union army 3's losses count for the Union")
    CALL AssertEqualInt(20, side_casualties&(2), "and the Rebels' for the Rebels")
    CALL AssertEqualInt(1, side_battles_won(1), "a battle won for the Union")
    CALL AssertEqualInt(1, side_victory_points(1), "and a victory point")
    CALL AssertEqualInt(10, all_casualties&(1), "the losses count in all games too")
    CALL AssertEqualInt(20, all_casualties&(2), "both sides'")
    CALL AssertEqualInt(1, all_battles_won&(1), "and so does the battle won")
END SUB

' A new game starts its battle totals from none and keeps those of all games.
SUB TestGameResetClearsTheGamesBattleTotals
    side_battles_won(1) = 4: side_casualties&(2) = 70
    all_battles_won&(1) = 9: all_casualties&(2) = 300
    CALL game_reset()
    CALL AssertEqualInt(0, side_battles_won(1), "the game's battles won")
    CALL AssertEqualInt(0, side_casualties&(2), "the game's losses")
    CALL AssertEqualInt(9, all_battles_won&(1), "all games' battles won stay")
    CALL AssertEqualInt(300, all_casualties&(2), "and their losses")
END SUB

SUB TestBattleLeavesTheDefenderOne
    army_size(1) = 120: army_size(21) = 15
    CALL battle_apply_losses(1, 21, 1, 5, 20)
    CALL AssertEqualInt(1, army_size(21), "not below 100 troops")
    CALL AssertEqualInt(5, side_casualties&(1), "army 1's losses count for the Union")
END SUB

SUB TestBattleOddsText
    CALL AssertEqualStr("33%", battle_odds_text$(3, 6), "3 against 6: 33.3 rounds down")
    CALL AssertEqualStr("1%", battle_odds_text$(1, 200), "under 1 shows 1")
END SUB

' The star marks the attacker, whether it wins or loses.
SUB TestBattleHistoryLine
    army_name$(1) = "Grant": army_size(1) = 150
    army_name$(21) = "Polk": army_size(21) = 90: army_city(21) = 5: city_name$(5) = "Memphis"
    CALL AssertEqualStr("Memphis: *Grant (1200/15000)  defeats Polk (3000/9000)", battle_history_line$(1, 21, 1, 21, 12, 30), "the attacker wins")
    CALL AssertEqualStr("Memphis: Polk (3000/9000) defeats *Grant (1200/15000) ", battle_history_line$(1, 21, 21, 1, 12, 30), "the defender wins")
END SUB

' ---------------------------------------------------------------- commander
' The next general of a side that has no army: one from the list of names,
' or a made-up one when the list is used up.

SUB TestCommanderTakesTheFirstFreeName
    leader_name$(1) = "Grant": army_city(1) = 5
    leader_name$(2) = "Pope"
    leader_name$(3) = "Meade"
    CALL army_pick_commander(1, empty)
    CALL AssertEqualInt(2, empty, "Grant has an army; Pope is next")
END SUB

SUB TestCommanderMakesUpANameAfterTheList
    RANDOMIZE 1
    CALL army_pick_commander(2, empty)
    CALL AssertEqualInt(21, empty, "the Rebels' first army")
    CALL AssertEqualStr("Rebel I", leader_name$(21), "its made-up name")
    CALL AssertTrue(leader_rating(21) >= 1 AND leader_rating(21) <= 9, "a rating from 1 to 9:" + STR$(leader_rating(21)))
END SUB

SUB TestCommanderNoneLeft
    FOR army = 1 TO 20: army_city(army) = 5: NEXT army
    CALL army_pick_commander(1, empty)
    CALL AssertEqualInt(0, empty, "every Union army has a city")
END SUB

' The army on the train has no city but keeps its slot (G48).
SUB TestCommanderSkipsTheArmyOnTheTrain
    leader_name$(1) = "Pope": army_city(1) = 5
    leader_name$(2) = "Meade": train_army(1) = 2
    leader_name$(3) = "Hooker"
    CALL army_pick_commander(1, empty)
    CALL AssertEqualInt(3, empty, "Meade's army rides the train; Hooker is next")
    FOR army = 1 TO 20: army_city(army) = 5: NEXT army
    army_city(2) = 0
    CALL army_pick_commander(1, empty)
    CALL AssertEqualInt(0, empty, "no slot is free when the only army without a city is on the train")
END SUB

' -------------------------------------------------------- combining armies
' Army 0 gathers the armies of a city; the best leader's army takes them over.

SUB TestArmyCombineTakesTheBestLeader
    DIM status AS CombineStatus
    army_city(1) = 5: army_size(1) = 100: army_leader_rating(1) = 4: army_experience(1) = 2: army_supply(1) = 3: army_name$(1) = "Grant"
    army_city(2) = 5: army_size(2) = 50: army_leader_rating(2) = 7: army_experience(2) = 5: army_supply(2) = 9: army_name$(2) = "Sherman"
    army_city(3) = 5: army_size(3) = 40: army_order(3) = 12
    CALL army_combine_start(5)
    best_leaders_army = 0
    CALL army_combine_add(1, 5, best_leaders_army, status)
    CALL AssertEqualStr(ENUMNAME$(CombineStatus.Joined), ENUMNAME$(status), "army 1 joins")
    CALL AssertEqualInt(1, best_leaders_army, "Grant leads so far")
    CALL army_combine_absorb(1, best_leaders_army)
    CALL AssertEqualStr("", leader_name$(1), "so he is not on the list")
    CALL AssertEqualInt(0, army_city(1), "army 1's slot is empty")
    CALL army_combine_add(2, 5, best_leaders_army, status)
    CALL AssertEqualStr(ENUMNAME$(CombineStatus.Joined), ENUMNAME$(status), "army 2 joins")
    CALL AssertEqualInt(2, best_leaders_army, "Sherman is the better leader")
    CALL AssertEqualStr("Grant", leader_name$(1), "Grant goes back to the list")
    CALL AssertEqualInt(4, leader_rating(1), "with his rating")
    CALL army_combine_absorb(2, best_leaders_army)
    CALL AssertEqualStr("", leader_name$(2), "Sherman takes command: not on the list")
    CALL army_combine_add(3, 5, best_leaders_army, status)
    CALL AssertEqualStr(ENUMNAME$(CombineStatus.Skipped), ENUMNAME$(status), "army 3 has an order: it does not join")
    CALL army_combine_finish(5, 2, 2)
    CALL AssertEqualInt(150, army_size(2), "the troops of both")
    CALL AssertEqualInt(3, army_experience(2), "experience by share of troops: 2/3 of 2 and 1/3 of 5")
    CALL AssertEqualInt(10, army_supply(2), "3 + 9, at most 10")
    CALL AssertEqualStr("Sherman", army_name$(2), "under Sherman")
    CALL AssertEqualInt(ORDER_BUSY, army_order(2), "two joined: no order this turn")
    CALL AssertEqualInt(2, city_army(5), "it holds the city")
END SUB

' Armies whose leaders all have a rating of 0 (Relieve with a leader of 1) still join, under
' the first. The original put them in army 0, and they were lost (G35).
SUB TestArmyCombineLeadersOfRatingZero
    DIM status AS CombineStatus
    army_city(1) = 5: army_size(1) = 100: army_name$(1) = "Pope"
    army_city(2) = 5: army_size(2) = 50: army_name$(2) = "Banks"
    CALL army_combine_start(5)
    best_leaders_army = 0
    CALL army_combine_add(1, 5, best_leaders_army, status)
    CALL army_combine_absorb(1, best_leaders_army)
    CALL army_combine_add(2, 5, best_leaders_army, status)
    CALL army_combine_absorb(2, best_leaders_army)
    CALL AssertEqualInt(1, best_leaders_army, "the first army takes command")
    CALL army_combine_finish(5, best_leaders_army, 2)
    CALL AssertEqualInt(150, army_size(1), "the troops of both")
    CALL AssertEqualStr("Pope", army_name$(1), "under Pope")
    CALL AssertEqualInt(1, city_army(5), "it holds the city")
    CALL AssertEqualStr("Banks", leader_name$(2), "Banks goes back to the list")
    CALL AssertEqualInt(1, leader_rating(2), "with a rating of 1, the lowest a leader has")
END SUB

SUB TestArmyCombineRefusesTooLarge
    DIM status AS CombineStatus
    army_city(1) = 5: army_size(1) = 1200
    army_city(2) = 5: army_size(2) = 100
    CALL army_combine_start(5)
    CALL army_combine_add(1, 5, best_leaders_army, status)
    CALL army_combine_add(2, 5, best_leaders_army, status)
    CALL AssertEqualStr(ENUMNAME$(CombineStatus.TooLarge), ENUMNAME$(status), "130,000 troops: too large")
    CALL AssertEqualInt(1200, army_size(0), "army 0 has army 1's troops only")
END SUB

' ------------------------------------------------- raising and supplying
' The Balance setting's extra troops go to the computer's side when the setting favors it.
SUB TestArmyRecruitBonus
    current_side = SIDE_UNION: opt_difficulty = 1: opt_realism = REALISM_OFF
    army_size(21) = 100: army_city(21) = 0: army_size(1) = 100: army_city(1) = 0
    CALL army_add_recruits(SIDE_REBEL, 21, isolated)
    CALL AssertEqualInt(155, army_size(21), "the computer's Rebels: 4,500 and 1,000 more")
    CALL army_add_recruits(SIDE_UNION, 1, isolated)
    CALL AssertEqualInt(145, army_size(1), "the player's Union: 4,500 only")
    current_side = SIDE_REBEL: opt_difficulty = 5: army_size(1) = 100
    CALL army_add_recruits(SIDE_UNION, 1, isolated)
    CALL AssertEqualInt(155, army_size(1), "the computer's Union at Balance 5: 1,000 more")
    opt_difficulty = DIFFICULTY_EVEN: army_size(21) = 100
    CALL army_add_recruits(SIDE_REBEL, 21, isolated)
    CALL AssertEqualInt(145, army_size(21), "an even Balance: none")
END SUB

SUB TestArmyRaiseGetsTheRecruitBonus
    RANDOMIZE 1
    current_side = SIDE_UNION: opt_difficulty = 2: opt_realism = REALISM_OFF
    leader_name$(22) = "Hood": city_owner(9) = SIDE_REBEL: city_road(9, 1) = 10: city_owner(10) = SIDE_REBEL
    CALL army_raise(SIDE_REBEL, 22, 9)
    CALL AssertEqualInt(75, army_size(22), "7,000 and 500 more")
END SUB

SUB TestArmyRaiseSetsUpANewArmy
    RANDOMIZE 1
    leader_name$(3) = "Pope": leader_rating(3) = 5: side_cash(1) = 500
    CALL army_raise(1, 3, 7)
    CALL AssertEqualStr("Pope", army_name$(3), "the leader on the list")
    CALL AssertEqualStr("", leader_name$(3), "is off the list")
    CALL AssertEqualInt(5, army_leader_rating(3), "with his rating")
    CALL AssertEqualInt(1, army_experience(3), "a Union army starts at 1")
    CALL AssertEqualInt(23, army_size(3), "7,000 troops, a third of them in a city cut off")
    CALL AssertTrue(army_supply(3) >= 5 AND army_supply(3) <= 10, "supplies from 5 to 10:" + STR$(army_supply(3)))
    CALL AssertEqualInt(7, army_city(3), "in city 7")
    CALL AssertEqualInt(3, city_army(7), "which it holds")
    CALL AssertEqualInt(400, side_cash(1), "for 100")
    CALL AssertEqualInt(ORDER_BUSY, army_order(3), "no order this turn")
END SUB

SUB TestArmyBuySupplyUpToTheLevel
    DIM result AS SupplyResult
    army_city(1) = 5: army_size(1) = 100: army_supply(1) = 1: side_cash(1) = 1000
    CALL army_buy_supply(1, result)
    CALL AssertEqualStr(ENUMNAME$(SupplyResult.Bought), ENUMNAME$(result), "bought")
    CALL AssertEqualInt(5, army_supply(1), "up to the resupply level")
    CALL AssertEqualInt(960, side_cash(1), "4 days for 10,000 troops cost 40")
    side_cash(1) = 2: army_supply(1) = 1
    CALL army_buy_supply(1, result)
    CALL AssertEqualStr(ENUMNAME$(SupplyResult.NoCash), ENUMNAME$(result), "not enough cash")
    CALL AssertEqualInt(1, army_supply(1), "nothing bought")
END SUB

' Supply on the Commands menu: shown only when the cash buys a day of supplies for an army
' that the Supply menu lists.
SUB TestSideCanSupply
    army_city(1) = 5: army_size(1) = 100: army_supply(1) = 1: side_cash(1) = 1000
    CALL AssertEqualInt(4, army_supply_days(1), "up to the resupply level")
    CALL AssertTrue(side_can_supply(1), "an army short of supplies, and the cash")
    side_cash(1) = 2
    CALL AssertEqualInt(0, army_supply_days(1), "2 buys a fifth of a day for 10,000 troops")
    CALL AssertTrue(NOT side_can_supply(1), "not a day of supplies")
    CALL AssertTrue(side_needs_supply(1), "though the army is short of them")
    side_cash(1) = 1000: army_supply(1) = 2
    CALL AssertTrue(NOT side_needs_supply(1), "2 days are not short")
    CALL AssertTrue(NOT side_can_supply(1), "no army to supply")
    army_supply(1) = 1: opt_realism = REALISM_ON
    CALL AssertTrue(NOT side_needs_supply(1), "city 5 is cut off under Realism")
    CALL AssertTrue(NOT side_can_supply(1), "so is its army")
END SUB

' A large treasury and a small army: 5,000 buys 50,000 days for 100 troops, more than an
' INTEGER holds. The days are capped at the resupply level first. Before G29 they wrapped to
' -15,536, and nothing was bought.
SUB TestArmySupplyDaysDoesNotOverflow
    DIM result AS SupplyResult
    army_city(1) = 5: army_size(1) = 1: army_supply(1) = 0: side_cash(1) = 5000
    CALL AssertEqualInt(5, army_supply_days(1), "up to the resupply level")
    CALL AssertTrue(side_can_supply(1), "so Supply shows")
    CALL army_buy_supply(1, result)
    CALL AssertEqualStr(ENUMNAME$(SupplyResult.Bought), ENUMNAME$(result), "bought")
    CALL AssertEqualInt(5, army_supply(1), "5 days")
    CALL AssertEqualInt(5000, side_cash(1), "they cost .5, and 4,999.5 rounds to the even 5,000")
END SUB

' The days are rounded down: cash for 0.6 of a day buys none, and for 2.6 days buys 2. The
' original rounded to the nearest day and set the cash it overdrew to 0 (G56).
SUB TestArmySupplyDaysRoundDown
    DIM result AS SupplyResult
    army_city(1) = 5: army_size(1) = 100: army_supply(1) = 1: side_cash(1) = 6
    CALL AssertEqualInt(0, army_supply_days(1), "6 buys 0.6 of a day for 10,000 troops")
    CALL AssertTrue(NOT side_can_supply(1), "so Supply does not show")
    CALL army_buy_supply(1, result)
    CALL AssertEqualStr(ENUMNAME$(SupplyResult.NoCash), ENUMNAME$(result), "not enough cash")
    CALL AssertEqualInt(1, army_supply(1), "nothing bought")
    CALL AssertEqualInt(6, side_cash(1), "and nothing paid")
    side_cash(1) = 26
    CALL army_buy_supply(1, result)
    CALL AssertEqualStr(ENUMNAME$(SupplyResult.Bought), ENUMNAME$(result), "bought")
    CALL AssertEqualInt(3, army_supply(1), "2 days")
    CALL AssertEqualInt(6, side_cash(1), "for 20")
END SUB

SUB TestArmyBuySupplyCutOff
    DIM result AS SupplyResult
    opt_realism = REALISM_ON
    army_city(1) = 5: army_size(1) = 100: army_supply(1) = 1: side_cash(1) = 1000
    CALL army_buy_supply(1, result)
    CALL AssertEqualStr(ENUMNAME$(SupplyResult.CutOff), ENUMNAME$(result), "city 5 has no road to a Union city")
    CALL AssertEqualInt(1000, side_cash(1), "nothing paid")
END SUB

SUB TestArmyAddRecruits
    opt_difficulty = 3: current_side = 1
    army_city(4) = 7: army_size(4) = 100: side_cash(1) = 300
    CALL army_add_recruits(1, 4, isolated)
    CALL AssertEqualInt(145, army_size(4), "4,500 more troops")
    CALL AssertEqualInt(200, side_cash(1), "for 100")
    CALL AssertEqualInt(FALSE, isolated, "not isolated without the Realism setting")
END SUB

' An army has at most 125,000 troops (max_army_size, as for a Join). The original had no limit,
' and an army past 32,767 wrapped to a negative size (G46).
SUB TestArmyAddRecruitsStopsAtTheLimit
    opt_difficulty = 3: current_side = 1
    army_city(4) = 7: army_size(4) = 1240: side_cash(1) = 300
    CALL AssertTrue(NOT army_is_full(4), "124,000 troops: not full")
    CALL army_add_recruits(1, 4, isolated)
    CALL AssertEqualInt(1250, army_size(4), "4,500 more would be 128,500: 125,000")
    CALL AssertTrue(army_is_full(4), "full")
END SUB

SUB TestArmyAddRecruitsWithRealismCutOff
    opt_realism = REALISM_ON: opt_difficulty = 3: current_side = 1
    city_value(7) = 20: army_city(4) = 7: army_size(4) = 100: side_cash(1) = 300
    CALL army_add_recruits(1, 4, isolated)
    CALL AssertEqualInt(120, army_size(4), "(2 * 20 + 20) \ 3 more: city 7 has no road to a Union city")
    CALL AssertEqualInt(TRUE, isolated, "isolated")
END SUB

' recruit_troops: the troops a city gives under the Realism setting.
SUB TestRecruitTroopsByCityValue
    city_value(7) = 20: city_value(8) = 20: city_road(7, 1) = 8: city_owner(8) = 1
    CALL AssertEqualInt(93, recruit_troops(1, 7, FALSE), "a new army: 3 * 20 + 33")
    CALL AssertEqualInt(60, recruit_troops(1, 7, TRUE), "added troops: 2 * 20 + 20")
    CALL AssertEqualInt(31, recruit_troops(2, 7, FALSE), "a third, cut off from the Rebels' cities")
    CALL AssertEqualInt(20, recruit_troops(2, 7, TRUE), "a third of 60")
    CALL AssertEqualInt(70, recruits_cut_off(1, 7, 70), "not cut off: all of it")
    CALL AssertEqualInt(23, recruits_cut_off(2, 7, 70), "cut off: 70 \ 3")
END SUB

' ---------------------------------------------------------------------- mxw
' The width of a menu: its longest entry, or its title and one more.

SUB TestMxwIsTheLongestEntry
    menu_text$(0) = "Main": menu_text$(1) = "Troops": menu_text$(2) = "Railroad": menu_text$(3) = "END TURN": menu_item_count = 3
    wide = menu_measure_width
    CALL AssertEqualInt(8, wide, "Railroad")
    menu_text$(0) = "VGA CIVILWAR STRATEGY"
    wide = menu_measure_width
    CALL AssertEqualInt(22, wide, "the title and one more")
END SUB

' ---------------------------------------------------- menu_select's parts

SUB TestMenuStartRow
    menu_item_count = 5
    CALL AssertEqualInt(3, menu_start_row(3), "a row of the menu")
    CALL AssertEqualInt(5, menu_start_row(5), "the last row")
    CALL AssertEqualInt(1, menu_start_row(0), "row 0: row 1")
    CALL AssertEqualInt(1, menu_start_row(6), "past the last row: row 1")
    CALL AssertEqualInt(1, menu_start_row(-1), "below the first row: row 1")
END SUB

SUB TestMenuLetterRow
    menu_text$(1) = "Side": menu_text$(2) = " sound": menu_text$(3) = "Graphics": menu_item_count = 3
    CALL AssertEqualInt(1, menu_letter_row("s"), "the first row with S, in either case")
    CALL AssertEqualInt(3, menu_letter_row("G"), "Graphics")
    CALL AssertEqualInt(0, menu_letter_row("x"), "no row starts with X")
END SUB

SUB TestMenuPlace
    menu_item_count = 4
    CALL menu_place(10)
    CALL AssertEqualInt(35, menu_col, "centered across")
    CALL AssertEqualInt(9, menu_row, "about the middle")
    menu_col = 68: menu_row = 24
    CALL menu_place(10)
    CALL AssertEqualInt(68, menu_col, "a column set stays")
    CALL AssertEqualInt(22, menu_row, "moved up off the bottom")
END SUB

' ------------------------------------------- army_detach and army_drill

SUB TestDetachTakesThreeTenths
    army_size(21) = 100: army_supply(21) = 10: army_experience(21) = 4: army_city(21) = 25
    leader_name$(22) = "Jackson": leader_rating(22) = 9: army_order(22) = 7
    CALL army_detach(21, 25, 22)
    CALL AssertEqualInt(30, army_size(22), "the new army's troops")
    CALL AssertEqualInt(70, army_size(21), "the old army's troops")
    CALL AssertEqualInt(3, army_supply(22), "the new army's supplies")
    CALL AssertEqualInt(7, army_supply(21), "the old army's supplies")
    CALL AssertEqualInt(25, army_city(22), "in the same city")
    CALL AssertEqualInt(4, army_experience(22), "the old army's experience")
    CALL AssertEqualInt(9, army_leader_rating(22), "the slot's leader")
    CALL AssertEqualStr("Jackson", army_name$(22), "named for the leader")
    CALL AssertEqualStr("", leader_name$(22), "the name is taken from the list")
    CALL AssertEqualInt(0, army_order(22), "no order")
END SUB

' Drill and Detach: one rule for the player and the computer.
SUB TestArmyCanDrillAndDetach
    army_experience(3) = 5: army_leader_rating(3) = 7
    CALL AssertTrue(army_can_drill(3), "below 6 and below the leader")
    army_experience(3) = 6
    CALL AssertTrue(NOT army_can_drill(3), "6 is the most drill gives")
    army_experience(3) = 4: army_leader_rating(3) = 4
    CALL AssertTrue(NOT army_can_drill(3), "not past the leader's rating")
    CALL AssertTrue(side_can_detach(SIDE_REBEL), "the Rebels detach")
    CALL AssertTrue(NOT side_can_detach(SIDE_UNION), "the Union does not")
    army_size(3) = min_detach_size
    CALL AssertTrue(army_can_detach(3), "the smallest army that detaches")
    army_size(3) = min_detach_size - 1
    CALL AssertTrue(NOT army_can_detach(3), "too small to detach")
END SUB

' Army Drill is "-" unless an army with no order can still drill.
SUB TestSideCanDrill
    CALL AssertTrue(NOT side_can_drill(SIDE_UNION), "no army")
    army_size(3) = 100: army_city(3) = 4: army_experience(3) = 6: army_leader_rating(3) = 9
    CALL AssertTrue(NOT side_can_drill(SIDE_UNION), "drilled to the most")
    army_experience(3) = 2
    CALL AssertTrue(side_can_drill(SIDE_UNION), "an army drill can improve")
    army_order(3) = ORDER_BUSY
    CALL AssertTrue(NOT side_can_drill(SIDE_UNION), "it has acted this month")
    army_order(3) = ORDER_NONE
    CALL AssertTrue(NOT side_can_drill(SIDE_REBEL), "the other side's army")
END SUB

' A side's strength counts the army on its train, which holds no city while it rides.
SUB TestSideStrengthCountsTheTrain
    army_size(2) = 107: army_city(2) = 4: army_size(3) = 50: army_city(3) = 0
    CALL AssertEqualInt(11, side_strength(SIDE_UNION), "a tenth of 107, rounded")
    train_army(SIDE_UNION) = 3
    CALL AssertTrue(army_in_field(3), "the army on the train")
    CALL AssertEqualInt(16, side_strength(SIDE_UNION), "and its troops")
    CALL AssertTrue(NOT army_in_field(0), "slot 0 is no army")
    CALL AssertEqualInt(157, side_field_troops(SIDE_UNION), "victory counts the train too")
END SUB

' A leader taken from the list, and one put back on it.
SUB TestArmyAppointAndFreeLeader
    leader_name$(5) = "Grant": leader_rating(5) = 8
    CALL army_appoint(3, 5)
    CALL AssertEqualStr("Grant", army_name$(3), "the army takes the leader's name")
    CALL AssertEqualInt(8, army_leader_rating(3), "and his rating")
    CALL AssertEqualStr("", leader_name$(5), "he leaves the free leaders")
    CALL army_free_leader(3)
    CALL AssertEqualStr("Grant", leader_name$(3), "freed into the army's own slot")
    CALL AssertEqualInt(8, leader_rating(3), "with his rating")
END SUB

' A leader freed when the army's slot already holds a free leader takes the side's first free
' slot. The original wrote over the leader there (G36).
SUB TestArmyFreeLeaderTakesAFreeSlot
    leader_name$(1) = "McDowell": leader_name$(3) = "Banks": leader_rating(3) = 3
    army_name$(3) = "Fremont": army_leader_rating(3) = 2
    CALL army_free_leader(3)
    CALL AssertEqualStr("Fremont", leader_name$(2), "Fremont is in the first Union slot without a free leader")
    CALL AssertEqualInt(2, leader_rating(2), "with his own rating")
    CALL AssertEqualStr("Banks", leader_name$(3), "Banks stays")
    CALL AssertEqualInt(3, leader_rating(3), "with his")
    FOR leader = 1 TO 20: leader_name$(leader) = "Leader": NEXT leader
    CALL army_free_leader(3)
    FOR leader = 1 TO 20
        CALL AssertEqualStr("Leader", leader_name$(leader), "every Union slot holds a free leader: he is not kept, and no one is written over: slot" + STR$(leader))
    NEXT leader
END SUB

SUB TestDrillAddsALevelAndBusiesTheArmy
    army_experience(3) = 2
    CALL army_drill(3)
    CALL AssertEqualInt(3, army_experience(3), "one more level")
    CALL AssertEqualInt(ORDER_BUSY, army_order(3), "busy for the month")
END SUB

' ------------------------------- set_union_advantage and turn_collect_income

SUB TestUnionAdvantageFollowsTheBalance
    opt_difficulty = 3
    CALL set_union_advantage()
    CALL AssertEqualInt(360, union_income_bonus, "one player")
    opt_realism = REALISM_ON
    CALL set_union_advantage()
    CALL AssertEqualInt(252, union_income_bonus, "seven tenths with realism on")
    opt_realism = 0: opt_players = PLAYERS_TWO
    CALL set_union_advantage()
    CALL AssertEqualInt(150, union_income_bonus, "two players")
END SUB

' The Balance setting helps only the computer's side, and only when it favors that side.
SUB TestBalanceHelpGoesToTheComputer
    current_side = SIDE_UNION: opt_difficulty = 1
    CALL AssertEqualInt(2, balance_help(SIDE_REBEL), "Rebel ++ against the Union player")
    CALL AssertEqualInt(0, balance_help(SIDE_UNION), "never the player's side")
    opt_difficulty = 2
    CALL AssertEqualInt(1, balance_help(SIDE_REBEL), "Rebel +")
    opt_difficulty = DIFFICULTY_EVEN
    CALL AssertEqualInt(0, balance_help(SIDE_REBEL), "Balanced")
    opt_difficulty = 5
    CALL AssertEqualInt(0, balance_help(SIDE_REBEL), "Union ++ does not help the Rebels")
    CALL AssertEqualInt(0, balance_help(SIDE_UNION), "nor the Union player")
    current_side = SIDE_REBEL
    CALL AssertEqualInt(2, balance_help(SIDE_UNION), "Union ++ against the Rebel player")
    opt_difficulty = 4
    CALL AssertEqualInt(1, balance_help(SIDE_UNION), "Union +")
END SUB

SUB TestIncomeIsCitiesCapitalAndRaids
    city_owner(1) = 1: city_value(1) = 10
    city_owner(2) = 2: city_value(2) = 20
    side_capital(1) = 5
    side_cash(2) = MAX_CASH + 1
    raiding_side = 1: raid_loss = 5
    army_order(3) = 7
    CALL turn_collect_income()
    CALL AssertEqualInt(7, army_order(3), "the orders are left as they are")
    CALL AssertEqualInt(110, side_income(1), "a city and the capital")
    CALL AssertEqualInt(110, side_cash(1), "the Union's cash")
    CALL AssertEqualInt(20, side_income(2), "a city and no capital")
    CALL AssertEqualInt(MAX_CASH + 20 - 5, side_cash(2), "capped, then income less the raid")
    CALL AssertEqualInt(1, side_city_count(1), "the Union's cities")
    CALL AssertEqualInt(1, side_city_count(2), "the Rebels' cities")
    CALL AssertEqualInt(130, total_income, "both incomes")
END SUB

SUB TestClearOrders
    army_order(3) = 7: army_order(4) = ORDER_BUSY
    CALL turn_clear_orders()
    CALL AssertEqualInt(ORDER_NONE, army_order(3), "a move order is cleared")
    CALL AssertEqualInt(ORDER_NONE, army_order(4), "a busy army is free")
END SUB

' Troops is closed when it was closed for the month, or when the side cannot pay for a recruit.
SUB TestTroopsClosed
    current_side = 1: cost_recruit = 100: side_cash(1) = 100: turn_recruit_count = 0
    CALL AssertTrue(NOT turn_troops_closed, "open with the money for a recruit")
    side_cash(1) = 99
    CALL AssertTrue(turn_troops_closed, "closed without the money")
    side_cash(1) = 100: turn_recruit_count = RECRUIT_CLOSED
    CALL AssertTrue(turn_troops_closed, "closed for the month")
END SUB

' ------------------------- turn_set_move_order and turn_update_victory_points

SUB TestMoveOrderPutsNoSuppliesLast
    army_city(5) = 3: army_order(5) = 4: army_size(5) = 100
    army_order(7) = ORDER_BUSY
    CALL turn_set_move_order()
    CALL AssertEqualInt(905, move_order_key(1), "army 5, out of supplies, is the only one that moves")
    CALL AssertEqualInt(MOVE_KEY_NONE, move_order_key(2), "the others do not move")
    CALL AssertEqualInt(ORDER_BUSY, army_order(7), "a busy army is left as it is")
END SUB

SUB TestFreeActedArmies
    army_order(5) = 4: army_order(6) = ORDER_DONE: army_order(7) = ORDER_BUSY
    CALL turn_free_acted_armies()
    CALL AssertEqualInt(4, army_order(5), "an army with a move keeps it")
    CALL AssertEqualInt(ORDER_NONE, army_order(6), "an army that moved is free again")
    CALL AssertEqualInt(ORDER_NONE, army_order(7), "a busy army is free again")
END SUB

SUB TestVictoryPointsKeepEightTenths
    side_victory_points(1) = 100: side_income(1) = 50: side_city_count(1) = 30
    side_victory_points(2) = 10: side_income(2) = 0: side_city_count(2) = 40
    CALL turn_update_victory_points(SIDE_UNION)
    CALL turn_update_victory_points(SIDE_REBEL)
    CALL AssertEqualInt(154, side_victory_points(1), "80, 24 for income and cities, 50 for 30 cities")
    CALL AssertEqualInt(170, side_victory_points(2), "8, 12 for income and cities, 50 for 30 cities and 100 for 35")
END SUB

SUB TestVictoryPointsStopAtZero
    side_victory_points(1) = -50: side_victory_points(2) = -50
    side_city_count(1) = 5: side_city_count(2) = 20
    current_side = SIDE_REBEL
    CALL turn_update_victory_points(SIDE_UNION)
    CALL turn_update_victory_points(SIDE_REBEL)
    CALL AssertEqualInt(0, side_victory_points(1), "the Union's -38 stops at 0")
    CALL AssertEqualInt(0, side_victory_points(2), "the Rebels' -40 and 6 for their cities stops at 0 too")
    CALL AssertTrue(ai_strength_ratio! = 0, "the points leave the strength ratio as it is")
END SUB

SUB TestComputerShortOfCities
    side_city_count(1) = 5: side_city_count(2) = 5
    current_side = SIDE_REBEL
    CALL turn_boost_computer_short_of_cities(SIDE_UNION)
    CALL AssertTrue(ai_strength_ratio! = .7, "the Union holds 5 cities: the Rebel computer gains .7")
    CALL turn_boost_computer_short_of_cities(SIDE_REBEL)
    CALL AssertTrue(ai_strength_ratio! = .7, "the player's side gains nothing")
    side_city_count(1) = 11
    CALL turn_boost_computer_short_of_cities(SIDE_UNION)
    CALL AssertTrue(ai_strength_ratio! = .7, "11 cities is not fewer than 11")
END SUB

' ---------------------------------------- side_armies_in_cities and ai_has_armies_enough

SUB TestSideArmiesInCities
    army_city(1) = 5: army_size(1) = 100
    army_city(21) = 25: army_size(21) = 100
    army_city(22) = 26: army_size(22) = 100
    CALL AssertEqualInt(1, side_armies_in_cities(SIDE_UNION), "one Union army")
    CALL AssertEqualInt(2, side_armies_in_cities(SIDE_REBEL), "two Rebel armies")
    army_size(23) = 100: train_army(SIDE_REBEL) = 23
    CALL AssertEqualInt(2, side_armies_in_cities(SIDE_REBEL), "the army on the train is not counted")
    train_army(SIDE_REBEL) = 0
END SUB

' Three Rebel armies of 100 against one Union army. With no random spread, the computer has
' armies enough when the armies it counts are more than the limit.
SUB TestAiHasArmiesEnough
    army_city(1) = 5: army_size(1) = 100
    army_city(21) = 25: army_size(21) = 100
    army_city(22) = 26: army_size(22) = 100
    army_city(23) = 27: army_size(23) = 100
    ai_armies_base = 0: ai_armies_per_side = 0: ai_armies_spread = 0: current_side = SIDE_UNION
    CALL AssertEqualInt(TRUE, ai_has_armies_enough(SIDE_REBEL), "3 armies, more than 0")
    army_size(1) = 400
    CALL AssertEqualInt(TRUE, ai_has_armies_enough(SIDE_REBEL), "the Union has more troops: 1 counts")
    army_size(1) = 700
    CALL AssertEqualInt(FALSE, ai_has_armies_enough(SIDE_REBEL), "more than twice the troops: none counts")
    CALL AssertEqualInt(3, side_armies_in_cities(SIDE_REBEL), "all 3 armies are still in cities")
    army_size(1) = 100: ai_armies_per_side = 1: current_side = SIDE_REBEL
    CALL AssertEqualInt(TRUE, ai_has_armies_enough(SIDE_REBEL), "3 against a limit of 2")
    ai_armies_per_side = 2
    CALL AssertEqualInt(FALSE, ai_has_armies_enough(SIDE_REBEL), "3 against a limit of 4")
END SUB

' ----------------------------------------------------- railroad_route_count

SUB TestRouteCountsTwoStepsOfTrack
    city_road(1, 1) = 2: city_road(1, 2) = 3
    city_road(2, 1) = 1: city_road(2, 2) = 4
    city_owner(2) = 1: city_owner(3) = 2: city_owner(4) = 1
    CALL AssertEqualInt(2, railroad_route_count(1, 1), "city 2, and city 4 beyond it; not the way back")
    CALL AssertEqualInt(0, railroad_route_count(2, 4), "a city with no road")
    city_owner(4) = 2
    CALL AssertEqualInt(1, railroad_route_count(1, 1), "city 2 only: the track is blocked")
END SUB

' ---------------------------------------------- railroad_board and _unload
' An army takes the train from city 7 to city 12; army 5 stays in city 7.

SUB TestRailroadBoardPutsTheArmyOnTheTrain
    army_city(3) = 7: army_city(5) = 7: city_army(7) = 3
    CALL railroad_board(1, 3, 12)
    CALL AssertEqualInt(3, train_army(1), "the army aboard")
    CALL AssertEqualInt(7, train_city(1), "the train is in city 7")
    CALL AssertEqualInt(7, train_from_city(1), "and sets out from there")
    CALL AssertEqualInt(0, army_city(3), "the army is in no city")
    CALL AssertEqualInt(12, army_order(3), "it is bound for city 12")
    CALL AssertEqualInt(5, city_army(7), "army 5 now holds city 7")
END SUB

SUB TestRailroadUnloadPutsTheArmyInItsCity
    army_city(5) = 7: city_army(7) = 3
    train_army(1) = 3: train_city(1) = 7: train_from_city(1) = 7: army_order(3) = 12
    CALL railroad_unload(1)
    CALL AssertEqualInt(0, train_army(1), "the train is empty")
    CALL AssertEqualInt(12, train_city(1), "in city 12")
    CALL AssertEqualInt(12, army_city(3), "the army is in city 12")
    CALL AssertEqualInt(ORDER_BUSY, army_order(3), "and can take no order this turn")
    CALL AssertEqualInt(5, city_army(7), "army 5 holds city 7")
END SUB

' ------------------------------------------- ai_navy_first_action and menu_navy_items

SUB TestAiNavyChangesItsOrder
    DIM action AS NavyOrder
    action = NavyOrder.Attack
    CALL ai_navy_first_action(1, action)
    CALL AssertEqualStr(ENUMNAME$(NavyOrder.Build), ENUMNAME$(action), "no fleet: build")
    fleet_city(1) = 5: action = NavyOrder.Attack
    CALL ai_navy_first_action(1, action)
    CALL AssertEqualStr(ENUMNAME$(NavyOrder.Attack), ENUMNAME$(action), "a fleet in port: the order stands")
    raiding_side = 2: raid_loss = 3
    CALL ai_navy_first_action(1, action)
    CALL AssertEqualStr(ENUMNAME$(NavyOrder.Raid), ENUMNAME$(action), "the Rebels' raiders sank commerce: raid back")
    fleet_pursuit = TRUE
    CALL ai_navy_first_action(1, action)
    CALL AssertEqualStr(ENUMNAME$(NavyOrder.Sail), ENUMNAME$(action), "the enemy's fleet is to be pursued: sail")
END SUB

SUB TestNavyMenuOffersWhatTheFleetCanDo
    DIM start_row AS INTEGER
    CALL menu_navy_items(1, start_row)
    CALL AssertEqualInt(3, start_row, "no Build and no Attack: the menu starts on Sail")
    CALL AssertEqualStr("-", menu_text$(1), "no money: no Build")
    CALL AssertEqualStr("-", menu_text$(3), "no fleet: no Sail")
    CALL AssertEqualStr("-", menu_text$(4), "no fleet: no Raid")
    CALL AssertEqualInt(4, menu_item_count, "four entries")
    fleet_city(1) = 5: fleet_size(1) = 2
    CALL menu_navy_items(1, start_row)
    CALL AssertEqualStr("Sail", menu_text$(3), "a fleet may sail")
    CALL AssertEqualStr("Raid", menu_text$(4), "and raid")
    CALL AssertEqualStr("-", menu_text$(2), "off a neutral city: no Attack")
    CALL AssertEqualInt(5, menu_item_count, "off a neutral city with two ships: five entries")
    CALL AssertEqualStr("Invasion", menu_text$(5), "the fifth")
END SUB

' ------------------------------------------------------- the navy's rules

SUB TestNavyAddShipPutsIroncladsFirst
    fleet_ships$(1) = "WW": fleet_size(1) = 2: side_cash(1) = 500
    CALL navy_add_ship(1, "I", 100)
    CALL AssertEqualStr("IWW", fleet_ships$(1), "an ironclad goes first")
    CALL AssertEqualInt(3, fleet_size(1), "three ships")
    CALL AssertEqualInt(400, side_cash(1), "paid now")
    CALL navy_add_ship(1, "W", 100)
    CALL AssertEqualStr("IWWW", fleet_ships$(1), "a wooden ship goes last")
    side_cash(2) = 500
    CALL navy_add_ship(2, "W", 100)
    CALL AssertEqualInt(500, side_cash(2), "a new fleet pays later")
END SUB

SUB TestNavyFoundAndCancelANewFleet
    side_cash(2) = 500: fleet_ships$(2) = "W": fleet_size(2) = 1
    CALL navy_found_fleet(2, 9, 100)
    CALL AssertEqualInt(9, fleet_city(2), "in port 9")
    CALL AssertEqualInt(400, side_cash(2), "paid")
    CALL navy_cancel_new_fleet(1)
    CALL AssertEqualInt(0, fleet_size(1), "no ship")
    CALL AssertEqualStr("", fleet_ships$(1), "none")
END SUB

' A fleet of no ships loses its port too, as when the computer's first Union ship is not built
' at city 30. A fleet with ships keeps its port. Before 2026-11-26 the map's drawing cleared it.
SUB TestNavyDropEmptyFleet
    fleet_city(SIDE_UNION) = AI_UNION_FLEET_CITY: fleet_size(SIDE_UNION) = 0
    fleet_city(SIDE_REBEL) = 24: fleet_ships$(SIDE_REBEL) = "W": fleet_size(SIDE_REBEL) = 1
    CALL navy_drop_empty_fleet(SIDE_UNION)
    CALL navy_drop_empty_fleet(SIDE_REBEL)
    CALL AssertEqualInt(0, fleet_city(SIDE_UNION), "no ships: no port")
    CALL AssertEqualInt(24, fleet_city(SIDE_REBEL), "ships: the port stays")
    CALL AssertEqualInt(1, fleet_size(SIDE_REBEL), "and its ship")
END SUB

SUB TestNavyBombardArmy
    RANDOMIZE 1
    fleet_size(1) = 4: army_size(21) = 100: army_supply(21) = 5
    CALL navy_bombard_army(1, 21, killd)
    CALL AssertTrue(killd >= 2 AND killd <= 4, "2% to 4% of the troops:" + STR$(killd))
    CALL AssertEqualInt(100 - killd, army_size(21), "taken from the army")
    CALL AssertEqualInt(2, army_supply(21), "3 days of supply lost")
END SUB

' The branches that hang on a random draw: each test tries seeds until the
' draw goes its way, then checks that branch exactly.

SUB TestNavyShoreBatteryDamagesFort
    FOR s = 1 TO 100
        RANDOMIZE s
        fleet_ships$(1) = "W": fleet_size(1) = 1: fleet_city(1) = 5: city_fort(5) = 2
        CALL navy_shore_battery(1, 5, damaged)
        IF damaged THEN EXIT FOR
    NEXT s
    CALL AssertEqualInt(TRUE, damaged, "a seed where the fleet hits the fort")
    CALL AssertEqualInt(1, city_fort(5), "the fort loses a level")
    CALL AssertEqualInt(1, fleet_size(1), "the ship is safe")
    CALL AssertEqualInt(5, fleet_city(1), "the fleet stays")
END SUB

SUB TestNavyShoreBatterySinksShip
    FOR s = 1 TO 100
        RANDOMIZE s
        fleet_ships$(1) = "WI": fleet_size(1) = 2: fleet_city(1) = 5: city_fort(5) = 2
        CALL navy_shore_battery(1, 5, damaged)
        IF NOT damaged THEN EXIT FOR
    NEXT s
    CALL AssertEqualInt(FALSE, damaged, "a seed where the battery hits")
    CALL AssertEqualInt(2, city_fort(5), "the fort stands")
    CALL AssertEqualInt(1, fleet_size(1), "a ship is sunk")
    CALL AssertEqualStr("W", fleet_ships$(1), "the last of the list")
END SUB

SUB TestNavyShotIroncladBeatsWood
    fleet_ships$(1) = "I": fleet_ships$(2) = "W"
    RANDOMIZE 1
    iron = 0: FOR k = 1 TO 200: iron = iron - navy_shot_hits(1): NEXT k
    RANDOMIZE 1
    wood = 0: FOR k = 1 TO 200: wood = wood - navy_shot_hits(2): NEXT k
    CALL AssertTrue(iron > wood, "the same draws: the ironclad hits more often:" + STR$(iron) + STR$(wood))
    fleet_ships$(2) = "I"
    RANDOMIZE 1
    even = 0: FOR k = 1 TO 200: even = even - navy_shot_hits(2): NEXT k
    CALL AssertTrue(even > wood AND even < iron, "two ironclads: in between:" + STR$(even))
END SUB

SUB TestNavyRaidRoundLosesAShip
    FOR s = 1 TO 100
        RANDOMIZE s
        raiding_side = 1: fleet_size(1) = 1: fleet_ships$(1) = "W": fleet_city(1) = FLEET_AT_SEA: raid_loss = 7
        CALL navy_raid_round(raider, sank)
        IF NOT sank THEN EXIT FOR
    NEXT s
    CALL AssertEqualInt(FALSE, sank, "a seed where the raiders lose")
    CALL AssertEqualInt(1, raider, "the Union raided")
    CALL AssertEqualInt(0, raid_loss, "they sank nothing")
    CALL AssertEqualInt(0, fleet_size(1), "their last ship is gone")
    CALL AssertEqualInt(0, raiding_side, "nobody raids now")
END SUB

' The player's raiders lose their last ship: the computer no longer pursues them (G51).
' Another side's loss leaves the pursuit as it was.
SUB TestNavyRaidRoundLastShipEndsThePursuit
    FOR s = 1 TO 100
        RANDOMIZE USING s
        current_side = 1: fleet_pursuit = TRUE
        raiding_side = 1: fleet_size(1) = 1: fleet_ships$(1) = "W": fleet_city(1) = FLEET_AT_SEA
        CALL navy_raid_round(raider, sank)
        IF NOT sank THEN EXIT FOR
    NEXT s
    CALL AssertEqualInt(FALSE, sank, "a seed where the raiders lose")
    CALL AssertEqualInt(FALSE, fleet_pursuit, "the player's raiders are gone: no pursuit")
    RANDOMIZE USING s
    current_side = 2: fleet_pursuit = TRUE
    raiding_side = 1: fleet_size(1) = 1: fleet_ships$(1) = "W": fleet_city(1) = FLEET_AT_SEA
    CALL navy_raid_round(raider, sank)
    CALL AssertEqualInt(FALSE, sank, "the same seed")
    CALL AssertEqualInt(TRUE, fleet_pursuit, "the computer's raiders lost: the pursuit stays")
END SUB

SUB TestNavyFleetLostToTheBattery
    current_side = 1: fleet_pursuit = TRUE: fleet_city(1) = 5
    CALL navy_fleet_lost(1)
    CALL AssertEqualInt(0, fleet_city(1), "no fleet")
    CALL AssertEqualInt(5, side_victory_points(2), "5 points for the Rebels")
    CALL AssertEqualInt(FALSE, fleet_pursuit, "no pursuit")
END SUB

SUB TestNavyBlastCapitalAndNeutral
    DIM result AS BombardResult
    fleet_size(1) = 20: side_capital(2) = 25: fleet_city(1) = 25: city_owner(25) = 2
    CALL navy_blast(1, result)
    CALL AssertEqualStr(ENUMNAME$(BombardResult.CapitalHolds), ENUMNAME$(result), "the capital stays loyal")
    CALL AssertEqualInt(2, city_owner(25), "still the Rebels'")
    fleet_city(1) = 7: city_owner(7) = 2: city_value(7) = 10
    CALL navy_blast(1, result)
    CALL AssertEqualStr(ENUMNAME$(BombardResult.TurnsNeutral), ENUMNAME$(result), "20 ships: the city always gives in")
    CALL AssertEqualInt(0, city_owner(7), "neutral")
    CALL AssertEqualInt(10, side_victory_points(1), "its value for the Union")
END SUB

SUB TestNavyLandedArmy
    side_cash(1) = 200: army_size(5) = 70
    CALL navy_landed(1, 5)
    CALL AssertEqualInt(35, army_size(5), "3,500 troops")
    CALL AssertEqualInt(300, side_cash(1), "the 100 given back")
END SUB

SUB TestNavyRaidingSide
    fleet_city(2) = FLEET_AT_SEA: fleet_city(1) = 5: raiding_side = 1
    CALL navy_note_raiding_side()
    CALL AssertEqualInt(2, raiding_side, "the Rebels' fleet is at sea")
    CALL navy_go_raiding(1)
    CALL AssertEqualInt(FLEET_AT_SEA, fleet_city(1), "the Union's fleet goes to sea")
    CALL AssertEqualInt(1, raiding_side, "and raids")
END SUB

SUB TestNavyRaidRound
    raiding_side = 1: fleet_size(1) = 0
    CALL navy_raid_round(raider, sank)
    CALL AssertEqualInt(0, raider, "no ships: no raid")
    CALL AssertEqualInt(0, raiding_side, "nobody raids")
    raiding_side = 1: fleet_size(1) = 10: side_income(2) = 100: current_side = 1
    CALL navy_raid_round(raider, sank)
    CALL AssertEqualInt(TRUE, sank, "10 ships always sink commerce")
    CALL AssertEqualInt(30, raid_loss, "at most 30% of the income")
    CALL AssertEqualInt(TRUE, fleet_pursuit, "the other fleet will pursue")
END SUB

SUB TestNavyShipHits
    fleet_ships$(1) = "WI": fleet_ships$(2) = "IW"
    CALL AssertEqualInt(20, navy_ship_hits(1), "the last ship is an ironclad")
    CALL AssertEqualInt(10, navy_ship_hits(2), "the last ship is wooden")
END SUB

SUB TestNavyClearFleet
    fleet_ships$(2) = "IW": fleet_size(2) = 2: fleet_city(2) = 27
    CALL navy_clear_fleet(2)
    CALL AssertEqualStr("", fleet_ships$(2), "no ships")
    CALL AssertEqualInt(0, fleet_size(2), "none counted")
    CALL AssertEqualInt(0, fleet_city(2), "no port")
END SUB

' Build, Attack and Raid: one rule for the Ships menu, the player's actions and the computer.
SUB TestNavyCanBuildAttackRaid
    side_cash(1) = cost_ship: fleet_city(1) = 0: fleet_size(1) = 0
    CALL AssertTrue(navy_can_build(1), "no fleet yet, the money for a ship")
    side_cash(1) = cost_ship - 1
    CALL AssertTrue(NOT navy_can_build(1), "not the money")
    side_cash(1) = 500: fleet_city(1) = 30: fleet_size(1) = 3: city_owner(30) = 1: city_port_type(30) = PORT_SEA
    CALL AssertTrue(navy_can_build(1), "in a sea port of its own")
    city_port_type(30) = PORT_RIVER
    CALL AssertTrue(NOT navy_can_build(1), "not in a river port, for the computer too")
    city_port_type(30) = PORT_SEA: city_owner(30) = 2
    CALL AssertTrue(NOT navy_can_build(1), "not off the enemy's port")
    CALL AssertTrue(navy_can_attack(1), "but it can bombard it")
    city_owner(30) = SIDE_NONE
    CALL AssertTrue(NOT navy_can_attack(1), "not a neutral city")
    city_owner(30) = 1: fleet_size(1) = MAX_FLEET_SHIPS
    CALL AssertTrue(NOT navy_can_build(1), "a full fleet")
    fleet_city(1) = FLEET_AT_SEA
    CALL AssertTrue(NOT navy_can_build(1), "not at sea")
    CALL AssertTrue(NOT navy_can_attack(1), "nor bombard")
    raiding_side = 1
    CALL AssertTrue(NOT navy_can_raid(1), "raiding already")
    raiding_side = 0
    CALL AssertTrue(navy_can_raid(1), "a fleet with ships can raid")
    fleet_size(1) = 0
    CALL AssertTrue(NOT navy_can_raid(1), "not without ships")
END SUB

' A ship's letter in fleet_ships$, and its price.
SUB TestShipKinds
    CALL AssertEqualStr("W", SHIP_WOODEN$, "the letter of a wooden ship")
    CALL AssertEqualStr("I", SHIP_IRONCLAD$, "the letter of an ironclad")
    CALL AssertEqualInt(cost_ship, ship_cost(SHIP_WOODEN$), "a wooden ship")
    CALL AssertEqualInt(2 * cost_ship, ship_cost(SHIP_IRONCLAD$), "an ironclad costs two")
END SUB

SUB TestNavyFleetDefeated
    current_side = 1: fleet_city(2) = 5: fleet_ships$(2) = "W"
    CALL navy_fleet_defeated(2)
    CALL AssertEqualInt(0, fleet_city(2), "the Rebels' fleet is gone")
    CALL AssertEqualInt(10, side_victory_points(1), "10 points for the winner")
    CALL AssertEqualInt(0, side_victory_points(2), "none for the loser")
    CALL AssertEqualInt(TRUE, fleet_pursuit, "the Union, whose turn it is, won: pursuit")
    CALL navy_fleet_defeated(1)
    CALL AssertEqualInt(FALSE, fleet_pursuit, "the Union lost: no pursuit")
END SUB

SUB TestNavyRetreatPort
    city_owner(3) = 1: city_port_type(3) = PORT_SEA: fleet_city(1) = 3
    city_owner(8) = 1: city_port_type(8) = PORT_SEA
    CALL navy_retreat(1, target)
    CALL AssertEqualInt(8, target, "the one other sea port")
    CALL AssertEqualInt(8, fleet_city(1), "the fleet is there")
    CALL AssertTrue(navy_has_retreat_port(1), "a port to retreat to")
    city_owner(8) = 2: fleet_city(1) = 3
    CALL AssertTrue(NOT navy_has_retreat_port(1), "no other sea port")
    CALL navy_retreat(1, target)
    CALL AssertEqualInt(0, target, "none left")
    CALL AssertEqualInt(3, fleet_city(1), "the fleet stays where it is (G44)")
END SUB

' ------------------------------------------------------ the computer's choices
' The player is the Union (current_side 1), the computer the Rebels.

SUB TestAiFortifyPickOutnumbered
    current_side = 1: opt_ai_aggression = 0: ai_strength_ratio! = 0
    army_city(21) = 5: army_size(21) = 50: city_army(5) = 21
    city_road(5, 1) = 6: city_owner(6) = 1: city_army(6) = 1: army_size(1) = 100
    CALL AssertEqualInt(5, ai_fortify_pick(2), "10,000 of the player's troops next to 5,000")
    opt_ai_aggression = 3
    CALL AssertEqualInt(0, ai_fortify_pick(2), "an aggressive computer does not fortify")
END SUB

SUB TestAiArmyOrderAndWinter
    RANDOMIZE 1
    current_side = 1: turn_month = 3
    army_city(21) = 5: army_size(21) = 100: army_supply(21) = 5: city_army(5) = 21
    city_road(5, 1) = 6: city_value(6) = 10
    CALL ai_army_order(2, 21, ordered)
    CALL AssertEqualInt(TRUE, ordered, "an order")
    CALL AssertEqualInt(6, army_order(21), "to the neutral city next to it")
    army_order(21) = ORDER_NONE: turn_month = 1
    CALL ai_army_order(2, 21, ordered)
    CALL AssertEqualInt(FALSE, ordered, "no winter campaigns: none in January")
    CALL AssertEqualInt(ORDER_NONE, army_order(21), "left where it is")
    army_city(22) = 0
    CALL ai_army_order(2, 22, ordered)
    CALL AssertEqualInt(FALSE, ordered, "an army without a city has none")
END SUB

SUB TestAiStayWeight
    CALL AssertEqualInt(200, ai_stay_weight(10), "the enemy near, the computer no stronger")
    CALL AssertEqualInt(0, ai_stay_weight(0), "no enemy near")
    ai_strength_ratio! = 2.5
    CALL AssertEqualInt(20, ai_stay_weight(10), "more than twice the player's strength")
    ai_strength_ratio! = 4
    CALL AssertEqualInt(5, ai_stay_weight(10), "more than three times")
    ai_strength_ratio! = 0: opt_ai_aggression = 2
    CALL AssertEqualInt(100, ai_stay_weight(10), "half for an aggressive computer")
END SUB

SUB TestAiMoveStrength
    army_city(21) = 1: army_size(21) = 500
    city_road(1, 1) = 2: city_army(2) = 1: army_size(1) = 100
    city_road(1, 2) = 3
    CALL AssertEqualInt(4, ai_move_strength(21), "50,000 troops less 10,000 beside it, in hundredths")
    opt_ai_aggression = 2
    CALL AssertEqualInt(44, ai_move_strength(21), "and 20 for each level of aggression")
END SUB

SUB TestAiCityTargeted
    army_city(21) = 5: army_order(21) = 7
    army_city(1) = 3: army_order(1) = 8
    CALL AssertTrue(ai_city_targeted(2, 7), "army 21 marches to city 7")
    CALL AssertTrue(NOT ai_city_targeted(2, 8), "only the Union's army marches to city 8")
    army_city(21) = 0
    CALL AssertTrue(NOT ai_city_targeted(2, 7), "an army that is gone has no order")
END SUB

SUB TestAiAttackScore
    RANDOMIZE 1
    army_city(21) = 5: army_size(21) = 10: army_supply(21) = 5
    army_city(1) = 6: army_size(1) = 500: city_army(6) = 1
    CALL AssertEqualInt(-9999, ai_attack_score(21, 1, 6, 100), "1,000 troops against 50,000: never")
    army_size(21) = 500: army_size(1) = 100: opt_ai_aggression = 1
    score = ai_attack_score(21, 1, 6, 100)
    CALL AssertTrue(score >= 300 AND score <= 350, "five to one: 100, half the 400 more, and up to 50:" + STR$(score))
END SUB

SUB TestAiBeyondScore
    side_capital(1) = 20
    city_road(5, 1) = 6: city_value(6) = 4: city_fort(6) = 1
    city_road(5, 2) = 7: city_owner(7) = 1: city_value(7) = 2
    CALL AssertEqualInt(22, ai_beyond_score(21, 0, 5, 1), "a neutral city of 4 with a fort, and the enemy's of 2")
    army_size(21) = 50: army_size(1) = 100
    CALL AssertEqualInt(20, ai_beyond_score(21, 1, 5, 1), "2 less: the army in city 5 is twice its size")
    side_capital(1) = 7
    CALL AssertEqualInt(70, ai_beyond_score(21, 1, 5, 1), "city 7 is the enemy's capital: 50 more")
    side_capital(1) = 0
    CALL AssertEqualInt(20, ai_beyond_score(21, 1, 5, 1), "the enemy lost its capital (0): no city gets the 50")
END SUB

SUB TestAiOdds
    army_size(21) = 300: army_size(1) = 100
    CALL AssertEqualSingle(3, ai_odds!(21, 1, 1), "300 against 100, no fort")
    CALL AssertEqualSingle(1, ai_odds!(21, 1, 3), "a fort of 2 triples the defender")
    army_size(1) = 0
    CALL AssertEqualSingle(5, ai_odds!(21, 1, 3), "an occupant with no troops: 5")
END SUB

' A fort multiplies the defender by the fort plus 1. Aggression 1 adds .5 to the odds.
SUB TestAiAttackScoreCountsAFortOfTwo
    army_city(21) = 5: army_size(21) = 200: army_supply(21) = 5: opt_ai_aggression = 1
    army_city(1) = 6: army_size(1) = 100: city_army(6) = 1
    city_fort(6) = 2
    CALL AssertEqualInt(95, ai_attack_score(21, 1, 6, 100), "a fort of 2: odds 2/3, 5 less")
    city_fort(6) = 1
    CALL AssertEqualInt(110, ai_attack_score(21, 1, 6, 100), "a fort of 1: odds 1, 10 more")
END SUB

' Below aggression 3, an army under 40 does not attack at odds under .8: its score is 0, and
' odds of .6 plus aggression's .5 take 5 more. Each knob moved past the army lets it attack.
SUB TestAiAttackScoreOfACautiousComputer
    army_city(21) = 5: army_size(21) = 30: army_supply(21) = 5: opt_ai_aggression = 1
    army_city(1) = 6: army_size(1) = 50: city_army(6) = 1
    CALL AssertEqualInt(-5, ai_attack_score(21, 1, 6, 100), "30 against 50 at aggression 1")
    army_size(21) = 40: army_size(1) = 67
    CALL AssertEqualInt(95, ai_attack_score(21, 1, 6, 100), "an army of 40 is not held back")
    army_size(21) = 30: army_size(1) = 50
    ai_cautious_aggression = 1
    CALL AssertEqualInt(95, ai_attack_score(21, 1, 6, 100), "ai_cautious_aggression 1")
    CALL tuning_defaults()
    ai_cautious_army_size = 30
    CALL AssertEqualInt(95, ai_attack_score(21, 1, 6, 100), "ai_cautious_army_size 30")
    CALL tuning_defaults()
    ai_cautious_odds# = .5
    CALL AssertEqualInt(95, ai_attack_score(21, 1, 6, 100), "ai_cautious_odds .5")
END SUB

' A cautious computer, on a roll above .9, weighs leader against leader and experience
' against experience. The seed is the first whose first number is above .9.
SUB TestAiAttackScoreWeighsExperience
    army_city(21) = 5: army_size(21) = 100: army_supply(21) = 5
    army_leader_rating(21) = 5: army_experience(21) = 6
    army_city(1) = 6: army_size(1) = 100: city_army(6) = 1
    army_leader_rating(1) = 5: army_experience(1) = 2
    FOR seed = 1 TO 100
        RANDOMIZE USING seed
        IF RND > .9 THEN EXIT FOR
    NEXT seed
    RANDOMIZE USING seed
    CALL AssertEqualInt(135, ai_attack_score(21, 1, 6, 100), "10 times 4 more experience, and odds 1: 5 less")
END SUB

' The Union's computer without a fleet stops fortifying on an even chance, only when its
' cash is below 222. The seed is the first whose first number is above .5.
SUB TestAiFortifyStopsByItsCash
    FOR seed = 1 TO 100
        RANDOMIZE USING seed
        IF RND > .5 THEN EXIT FOR
    NEXT seed
    side_cash(1) = 100
    RANDOMIZE USING seed
    CALL AssertTrue(ai_fortify_stops(1), "100 in cash: it stops")
    side_cash(1) = 500
    RANDOMIZE USING seed
    CALL AssertTrue(NOT ai_fortify_stops(1), "500 in cash: it goes on")
    fleet_size(1) = 1: side_cash(1) = 100
    RANDOMIZE USING seed
    CALL AssertTrue(NOT ai_fortify_stops(1), "with a fleet it goes on")
    fleet_size(1) = 0
    RANDOMIZE USING seed
    CALL AssertTrue(NOT ai_fortify_stops(2), "the Rebels never stop here")
END SUB

' The Rebels' army 21 in city 1, with track to cities 2 and 3. A Union army is in city 5,
' next to city 3.
SUB TestAiRailroadArmyAndCity
    current_side = 1
    city_owner(1) = 2: city_owner(2) = 2: city_owner(3) = 2: city_owner(5) = 1
    city_road(1, 1) = 2
    city_road(2, 1) = 1: city_road(2, 2) = 3
    city_road(3, 1) = 2: city_road(3, 2) = 5
    army_city(21) = 1: army_size(21) = 100: city_army(1) = 21
    army_city(1) = 5: army_size(1) = 50: city_army(5) = 1
    city_y(1) = 50: city_y(2) = 30: city_y(3) = 10: city_y(5) = 5
    CALL AssertEqualInt(21, ai_railroad_army(2), "no enemy near it, and two cities by rail")
    CALL AssertEqualInt(3, ai_railroad_city(2, 21), "of cities 2 and 3, near the enemy and to the north, the last")
    city_road(1, 2) = 6: city_owner(6) = 1: city_army(6) = 2: army_city(2) = 6: army_size(2) = 400
    CALL AssertEqualInt(0, ai_railroad_army(2), "40,000 of the enemy's troops next to it: it stays")
END SUB

SUB TestArmyRecruitCitiesKeptForTheMonth
    DIM cities(MAX_CITIES) AS INTEGER: DIM count AS INTEGER
    current_side = 1: turn_recruit_count = 2
    turn_recruit_city(1) = 7: turn_recruit_city(2) = 3
    city_name$(7) = "Boston": city_name$(3) = "Albany"
    CALL army_recruit_cities(1, cities(), count)
    CALL AssertEqualInt(2, count, "the month's two cities")
    CALL AssertEqualInt(3, cities(1), "sorted: Albany, city 3")
    CALL AssertEqualInt(7, cities(2), "then Boston")
END SUB

' A side that holds no city has none to recruit in. For the player, Troops closes for the
' month, so opening it again does not draw again (G58). The computer's draw closes nothing.
SUB TestArmyRecruitCitiesNoneHeld
    DIM cities(MAX_CITIES) AS INTEGER: DIM count AS INTEGER
    current_side = 1: turn_recruit_count = 0
    CALL army_recruit_cities(2, cities(), count)
    CALL AssertEqualInt(0, count, "the computer: no city")
    CALL AssertEqualInt(0, turn_recruit_count, "the player's Troops stays open")
    CALL army_recruit_cities(1, cities(), count)
    CALL AssertEqualInt(0, count, "no city")
    CALL AssertEqualInt(RECRUIT_CLOSED, turn_recruit_count, "Troops is closed for the month")
END SUB

' The Rebels' capital, city 2, is empty and the enemy is next to it: the train takes army 21
' there, whatever city the loop chose.
SUB TestAiRailroadCityToTheCapital
    current_side = 1: victory_rule(VICTORY_CAPITAL) = 1: side_capital(2) = 2
    city_owner(1) = 2: city_owner(2) = 2: city_owner(3) = 2: city_owner(5) = 1
    city_road(1, 1) = 2: city_road(1, 2) = 3
    city_road(2, 1) = 1: city_road(2, 2) = 5
    city_road(3, 1) = 1
    army_city(21) = 1: army_size(21) = 100: city_army(1) = 21
    army_city(1) = 5: army_size(1) = 50: city_army(5) = 1
    city_y(1) = 50: city_y(2) = 60: city_y(3) = 10: city_y(5) = 70
    CALL AssertEqualInt(2, ai_railroad_city(2, 21), "the empty capital, with the enemy next to it")
END SUB

' City 4, at the end of the Rebels' line, has one piece of their track out of it: the road to
' city 1, where army 21 waits. A Union army is next to it, in city 5. The computer's train goes
' there at the default of ai_rail_destination_routes, 1, as in the original, and not at 2.
SUB TestAiRailroadCityNeedsItsRoutes
    current_side = 1
    city_owner(1) = 2: city_owner(4) = 2: city_owner(5) = 1
    city_road(1, 1) = 4
    city_road(4, 1) = 1: city_road(4, 2) = 5
    city_road(5, 1) = 4
    army_city(21) = 1: army_size(21) = 100: city_army(1) = 21
    army_city(1) = 5: army_size(1) = 50: city_army(5) = 1
    city_y(1) = 50: city_y(4) = 10: city_y(5) = 5
    CALL AssertEqualInt(1, railroad_route_count(2, 4), "one piece of track: the road to city 1")
    CALL AssertEqualInt(4, ai_railroad_city(2, 21), "at least 1: city 4")
    ai_rail_destination_routes = 2
    CALL AssertEqualInt(0, ai_railroad_city(2, 21), "at least 2: no city")
END SUB

' Army 21 waits in city 1, which has one piece of the Rebels' track out of it: the road to city
' 4, a dead end. No enemy is near. At the default of ai_rail_departure_routes, 2, as in the
' original, the computer sends no army by train; at 1 it sends army 21.
SUB TestAiRailroadArmyNeedsItsRoutes
    current_side = 1
    city_owner(1) = 2: city_owner(4) = 2
    city_road(1, 1) = 4
    city_road(4, 1) = 1
    army_city(21) = 1: army_size(21) = 100: city_army(1) = 21
    CALL AssertEqualInt(1, railroad_route_count(2, 1), "one piece of track: the road to city 4")
    CALL AssertEqualInt(0, ai_railroad_army(2), "at least 2: no army")
    ai_rail_departure_routes = 1
    CALL AssertEqualInt(21, ai_railroad_army(2), "at least 1: army 21")
END SUB

SUB TestAiRecruitPickSmallArmy
    DIM cities(MAX_CITIES) AS INTEGER
    cities(1) = 7: cities(2) = 3
    city_army(3) = 4: army_size(4) = 100: side_cash(2) = 500
    CALL AssertEqualInt(3, ai_recruit_pick(2, cities(), 2), "the city with an army under 15,500 troops")
END SUB

' A city with no army is not a small army, whatever army 0 holds after a Join. The original read
' army 0's size for it, so after a Join of 15,500 or more it picked the empty city (G38).
SUB TestAiRecruitPickIgnoresArmyZero
    DIM cities(MAX_CITIES) AS INTEGER
    cities(1) = 3: cities(2) = 7
    city_army(3) = 4: army_size(4) = 100: side_cash(2) = 500
    army_size(0) = 600
    CALL AssertEqualInt(3, ai_recruit_pick(2, cities(), 2), "the small army's city, not the empty one")
END SUB

' A list of cities is sorted by name, and the menu shows the names with the cities' numbers.
SUB TestCityListSortAndMenu
    DIM cities(MAX_CITIES) AS INTEGER
    city_name$(4) = "Richmond": city_name$(9) = "Atlanta": city_name$(2) = "Mobile"
    cities(1) = 4: cities(2) = 9: cities(3) = 2
    CALL city_list_sort(cities(), 3)
    CALL AssertEqualInt(9, cities(1), "Atlanta")
    CALL AssertEqualInt(2, cities(2), "Mobile")
    CALL AssertEqualInt(4, cities(3), "Richmond")
    CALL menu_set_cities(cities(), 3)
    CALL AssertEqualInt(3, menu_item_count, "three rows")
    CALL AssertEqualStr("Mobile", menu_text$(2), "the second row's name")
    CALL AssertEqualInt(2, menu_value(2), "and its city")
END SUB

SUB TestMenuHasValue
    menu_item_count = 0
    CALL AssertTrue(NOT menu_has_value(33), "an empty menu holds nothing")
    CALL menu_add_row("Richmond", 33)
    CALL menu_add_row("Mobile", 2)
    CALL AssertTrue(menu_has_value(33), "the first row's city")
    CALL AssertTrue(menu_has_value(2), "the last row's city")
    CALL AssertTrue(NOT menu_has_value(9), "a city of no row")
    menu_item_count = 1
    CALL AssertTrue(NOT menu_has_value(2), "a row past the menu's end does not count")
END SUB

' A menu holds MENU_MAX_ROWS rows; a city or a row past them is left out.
SUB TestMenuRowLimit
    DIM cities(MAX_CITIES) AS INTEGER
    DIM city AS INTEGER
    FOR city = 1 TO MAX_CITIES
        cities(city) = city
        city_name$(city) = "City" + STR$(city)
    NEXT city
    CALL menu_set_cities(cities(), MAX_CITIES)
    CALL AssertEqualInt(MENU_MAX_ROWS, menu_item_count, "40 cities: the first 21 rows")
    CALL AssertEqualInt(MENU_MAX_ROWS, menu_value(MENU_MAX_ROWS), "the last row's city")
    CALL menu_add_row("Richmond", 33)
    CALL AssertEqualInt(MENU_MAX_ROWS, menu_item_count, "a full menu takes no row")
    CALL AssertTrue(NOT menu_has_value(33), "and has not the city")
END SUB

' ------------------------------------------------------ the special events
' The events are rows of the table read from scenarios\EVENTS.DAT. event_find gives the row
' of a name. script_dice$ gives event_roll its draws, as CWS_DICE does under a script: the
' chance of an event, the side, then the draws of the side's events in the file's order.
' The Balance setting 5, difficulty 3 and 1863 give a chance of .135; a draw of 0 passes it.
' A second draw of 0 gives the South's events, one of .9 the Union's.

' Reads the game's events table, and sets what most tests of event_roll start from.
' A test's program moves to its own folder when it starts; _STARTDIR$ is this file's folder.
SUB events_for_test
    side_name$(1) = "Union": side_name$(2) = "Rebel"
    CALL load_events(_STARTDIR$ + "/../scenarios/EVENTS.DAT")
    opt_event_balance = 5: opt_difficulty = 3: current_side = 2: turn_year = 1863
END SUB

SUB TestLoadEventsReadsTheTable
    CALL events_for_test()
    CALL AssertEqualStr("", event_file_error$, "the whole file was read")
    CALL AssertEqualInt(18, event_count, "an announcement, nine events for the South and eight for the Union")
    CALL AssertEqualStr("SPECIAL EVENT...", event_banner$, "the banner")
    CALL AssertEqualInt(4, chance_count, "the chance has four factors")
    CALL AssertEqualStr(ENUMNAME$(ChanceKind.Year), ENUMNAME$(chance_kind(2)), "the second: the years")
    CALL AssertEqualInt(1860, chance_value#(2), "since 1860")
    CALL AssertEqualInt(TRUE, chance_has_most, "the chance has a cap")
    row = event_find("ironclads")
    CALL AssertEqualInt(TRUE, event_before(row), "an announcement")
    CALL AssertEqualInt(SIDE_NONE, event_favors(row), "that favors no side")
    row = event_find("riots")
    CALL AssertEqualInt(SIDE_REBEL, event_favors(row), "the side by its name")
    CALL AssertEqualInt(FALSE, event_before(row), "an event of the roll")
    CALL AssertEqualStr(ENUMNAME$(EventEffect.CityNeutral), ENUMNAME$(event_effect(row)), "an effect without a number")
    CALL AssertEqualStr(" Riots have broken out in {city}", event_text$(row, 0), "quotes keep the space at the start")
    CALL AssertEqualStr("{city} is now NEUTRAL !", event_outcome$(row), "the outcome")
    row = event_find("mercenaries")
    CALL AssertEqualInt(2, event_text_count(row), "two texts")
    CALL AssertEqualInt(2, event_if_count(row), "two conditions")
    CALL AssertEqualStr(ENUMNAME$(ConditionSubject.Cities), ENUMNAME$(condition_subject(event_if_first(row) + 1)), "the second: the cities")
    CALL AssertEqualStr(ENUMNAME$(ConditionRelation.AtLeast), ENUMNAME$(condition_relation(event_if_first(row) + 1)), "at least")
    CALL AssertEqualInt(30, condition_value!(event_if_first(row) + 1), "30")
    row = event_find("uprising")
    CALL AssertEqualInt(event_find("furloughs"), event_instead(row), "instead names an event further down")
    CALL AssertEqualInt(2, event_instead_count(row), "with two conditions")
    CALL AssertEqualInt(FALSE, event_listed(event_find("furloughs")), "which is not in the list")
    row = event_find("emancipation")
    CALL AssertEqualInt(100, event_amount!(row, 0), "the effect's first number")
    CALL AssertEqualInt(-100, event_amount!(row, 1), "and its second")
    CALL AssertEqualStr(ENUMNAME$(EventRedraw.Map), ENUMNAME$(event_redraw(row)), "the map is drawn again")
    CALL AssertEqualInt(event_find("stanton"), event_then(event_find("rifles")), "then names an event")
END SUB

' The ironclads' announcement repeats the rule's date (IRONCLAD_YEAR, IRONCLAD_MONTH of
' cws.bi), which the navy uses. The two must agree.
SUB TestEventIroncladsMatchTheRule
    CALL events_for_test()
    row = event_find("ironclads")
    first = event_if_first(row)
    CALL AssertEqualInt(3, event_if_count(row), "the Realism setting, the year and the month")
    CALL AssertEqualStr(ENUMNAME$(ConditionSubject.Year), ENUMNAME$(condition_subject(first + 1)), "the year")
    CALL AssertEqualInt(IRONCLAD_YEAR, condition_value!(first + 1), "is IRONCLAD_YEAR")
    CALL AssertEqualStr(ENUMNAME$(ConditionSubject.Month), ENUMNAME$(condition_subject(first + 2)), "the month")
    CALL AssertEqualStr(ENUMNAME$(ConditionRelation.Below), ENUMNAME$(condition_relation(first + 2)), "below")
    CALL AssertEqualInt(IRONCLAD_MONTH, condition_value!(first + 2), "IRONCLAD_MONTH")
END SUB

' The chance line gives the same number as the line it replaced, bit for bit, for every year
' of the war and every weight.
SUB TestEventChanceAsBefore
    CALL events_for_test()
    FOR turn_year = 1861 TO 1870
        FOR w = 1 TO 5
            old! = .005 * (turn_year - 1860) * w * w: IF old! > .9 THEN old! = .9
            CALL AssertEqualSingle(old!, event_chance!(w), "the year" + STR$(turn_year) + ", weight" + STR$(w))
        NEXT w
    NEXT turn_year
END SUB

' Writes an events file of the test's own and reads it. The lines are parted by "|".
SUB events_from_text (lines$)
    rest$ = lines$
    f = FREEFILE: OPEN TestTempDir$ + "events.dat" FOR OUTPUT AS #f
    DO WHILE rest$ <> ""
        cut = INSTR(rest$, "|")
        IF cut = 0 THEN PRINT #f, rest$: rest$ = "" ELSE PRINT #f, LEFT$(rest$, cut - 1): rest$ = MID$(rest$, cut + 1)
    LOOP
    CLOSE #f
    side_name$(1) = "Union": side_name$(2) = "Rebel"
    CALL load_events(TestTempDir$ + "events.dat")
END SUB

' The reason of event_file_error$, without the file and the line.
FUNCTION events_why$
    events_why$ = MID$(event_file_error$, INSTR(event_file_error$, ": ") + 2)
END FUNCTION

SUB TestLoadEventsNamesTheLineItCannotRead
    CALL events_from_text("; a comment|[rain]|favors = 2|effect = rain 3|text = never read")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, line 4: unknown effect: rain", event_file_error$, "an effect that is not known")
    CALL AssertEqualInt(SIDE_REBEL, event_favors(1), "favors takes a number too")
    CALL AssertEqualInt(0, event_text_count(1), "the reading stops at the line")
    CALL events_from_text("[rain]|favors = France")
    CALL AssertEqualStr("favors needs a side's name, 1 or 2", events_why$, "a side that is not known")
    CALL events_from_text("[rain]|favors = 1x")
    CALL AssertEqualStr("favors needs a side's name, 1 or 2", events_why$, "a number with more after it")
    CALL events_from_text("[rain]|favors = 1|for = Spain")
    CALL AssertEqualStr("for needs a side's name, 1 or 2", events_why$, "for")
    CALL events_from_text("[rain]|when = later")
    CALL AssertEqualStr("when needs before or roll", events_why$, "when")
    CALL events_from_text("[rain]|listed = false")
    CALL AssertEqualStr("listed needs yes or no", events_why$, "listed")
    CALL events_from_text("[rain]|favors = Union|if = year 1864")
    CALL AssertEqualStr("cannot read the condition: year 1864", events_why$, "a condition without its comparison")
    CALL events_from_text("[rain]|favors = Union|if = day is 4")
    CALL AssertEqualStr("cannot read the condition: day is 4", events_why$, "a subject that is not known")
    CALL events_from_text("[rain]|favors = Union|if = year near 1864")
    CALL AssertEqualStr("cannot read the condition: year near 1864", events_why$, "a comparison that is not known")
    CALL events_from_text("[rain]|favors = Union|if = roll above x")
    CALL AssertEqualStr("cannot read the condition: roll above x", events_why$, "a number that is not a number")
    CALL events_from_text("[rain]|favors = Union|if = roll above .5.5")
    CALL AssertEqualStr("cannot read the condition: roll above .5.5", events_why$, "two points")
    CALL events_from_text("[rain]|favors = Union|instead = snow")
    CALL AssertEqualStr("instead needs an event, the word if and a condition", events_why$, "instead without a condition")
    CALL events_from_text("[rain]|favors = Union|redraw = sky")
    CALL AssertEqualStr("redraw needs fleets or map", events_why$, "redraw")
    CALL events_from_text("[rain]|favors = Union|weather = wet")
    CALL AssertEqualStr("unknown line: weather", events_why$, "a line that is not known")
    CALL events_from_text("[rain]|favors = Union|text = a|text = b|text = c|text = d|text = e")
    CALL AssertEqualStr("too many texts", events_why$, "five texts")
    CALL events_from_text("[rain]|a line")
    CALL AssertEqualStr("the line has no =", events_why$, "no =")
    CALL events_from_text("favors = Union")
    CALL AssertEqualStr("the line belongs to no event: favors", events_why$, "a line before the first event")
    CALL events_from_text("[rain")
    CALL AssertEqualStr("a name in brackets needs its ]", events_why$, "a bracket left open")
    CALL events_from_text("[rain]|favors = 1|[rain]")
    CALL AssertEqualStr("a second event named rain", events_why$, "a name twice")
    CALL events_from_text("[rain]|favors = 1|favors = 2")
    CALL AssertEqualStr("a second favors line", events_why$, "a line twice")
    CALL events_from_text("[rain]|if = once|effect = cash 1|if = roll above .5")
    CALL AssertEqualStr("a second if line", events_why$, "if twice")
    CALL events_from_text("[events]|banner = a|[events]")
    CALL AssertEqualStr("a second [events]", events_why$, "[events] twice")
    CALL events_from_text("[events]|banner = a|banner = b")
    CALL AssertEqualStr("a second banner line", events_why$, "banner twice")
    CALL events_from_text("[events]|motto = none")
    CALL AssertEqualStr("unknown line in [events]: motto", events_why$, "a line of [events] that is not known")
END SUB

' Each effect takes the numbers it needs, no more and no fewer.
SUB TestLoadEventsCountsTheEffectsNumbers
    CALL events_from_text("[rain]|effect = cash")
    CALL AssertEqualStr("cash needs 1 number", events_why$, "cash without its amount")
    CALL events_from_text("[rain]|effect = cash 1.2.3")
    CALL AssertEqualStr("unknown effect: cash 1.2.3", events_why$, "an amount that is not a number")
    CALL events_from_text("[rain]|effect = points")
    CALL AssertEqualStr("points needs 1 or 2 numbers", events_why$, "points")
    CALL events_from_text("[rain]|effect = armies grow 1.1")
    CALL AssertEqualStr("armies grow needs 2 numbers", events_why$, "armies grow")
    CALL events_from_text("[rain]|effect = city neutral 3")
    CALL AssertEqualStr("city neutral needs no number", events_why$, "city neutral")
    CALL events_from_text("[rain]|effect = points 1 2 3")
    CALL AssertEqualStr("too many numbers in the effect", events_why$, "three numbers")
END SUB

SUB TestLoadEventsReadsTheChance
    CALL events_from_text("[events]|banner = b|chance = .05 x (difficulty - 3), plus .1")
    CALL AssertEqualStr("", event_file_error$, "read")
    opt_difficulty = 5
    CALL AssertEqualSingle(.05 * (5 - 3) + .1, event_chance!(1), "as Wars of Napoleon works it out")
    CALL events_from_text("[events]|banner = b|chance = year x difficulty x 2")
    turn_year = 3: opt_difficulty = 4
    CALL AssertEqualSingle(24, event_chance!(1), "the year and the difficulty alone")
    CALL events_from_text("[events]|banner = b|chance = .05 x luck")
    CALL AssertEqualStr("cannot read the chance: luck", events_why$, "a factor that is not known")
    CALL events_from_text("[events]|banner = b|chance = (year - x)")
    CALL AssertEqualStr("cannot read the chance: (year - x)", events_why$, "a year less a word")
    CALL events_from_text("[events]|banner = b|chance = (weight - 1)")
    CALL AssertEqualStr("cannot read the chance: (weight - 1)", events_why$, "only the year and the difficulty take a number off")
    CALL events_from_text("[events]|banner = b|chance = .1, minus 2")
    CALL AssertEqualStr("cannot read the chance: minus 2", events_why$, "a part after the factors that is not known")
    CALL events_from_text("[events]|banner = b|chance = .1, at most y")
    CALL AssertEqualStr("cannot read the chance: at most y", events_why$, "a cap that is not a number")
    CALL events_from_text("[events]|banner = b|chance = 1 x 1 x 1 x 1 x 1 x 1 x 1")
    CALL AssertEqualStr("too many factors in the chance", events_why$, "seven factors")
END SUB

' Tabs around a line, a name in brackets, a key or a value count as spaces.
SUB TestLoadEventsTakesTabs
    t$ = CHR$(9)
    CALL events_from_text("[events]|banner" + t$ + "=" + t$ + "b|chance = .1|" + t$ + "[" + t$ + "rain" + t$ + "]" + t$ + "|" + t$ + "favors" + t$ + "=" + t$ + "2" + t$)
    CALL AssertEqualStr("", event_file_error$, "read")
    CALL AssertEqualStr("b", event_banner$, "the banner, with tabs around the =")
    CALL AssertEqualStr("rain", event_name$(1), "the name in brackets")
    CALL AssertEqualInt(SIDE_REBEL, event_favors(1), "favors, with tabs around it")
END SUB

' Tabs around the parts of a value count as spaces: the conditions, the chance's factors and
' its parts after them, and the event an instead line names.
SUB TestLoadEventsTakesTabsInsideAValue
    t$ = CHR$(9)
    CALL events_from_text("[events]|banner = b|chance = .1" + t$ + " x " + t$ + "(year - " + t$ + "1860)," + t$ + "at most .9|[rain]|favors = 2|if = roll at most .1," + t$ + "cities at least 30|instead = snow" + t$ + " if roll above .5|[snow]|favors = 2")
    CALL AssertEqualStr("", event_file_error$, "read")
    CALL AssertEqualInt(2, chance_count, "the chance's two factors")
    CALL AssertEqualInt(1860, chance_value#(2), "a tab inside the brackets")
    CALL AssertEqualInt(TRUE, chance_has_most, "the cap after a comma and a tab")
    CALL AssertEqualInt(2, event_if_count(1), "the two conditions")
    CALL AssertEqualStr(ENUMNAME$(ConditionSubject.Cities), ENUMNAME$(condition_subject(event_if_first(1) + 1)), "the condition after a comma and a tab")
    CALL AssertEqualInt(2, event_instead(1), "the event named instead, snow, with a tab after it")
END SUB

' A file saved as "UTF-8 with BOM" reads, with a comment or a name in brackets on its first line.
SUB TestLoadEventsTakesAByteOrderMark
    bom$ = CHR$(239) + CHR$(187) + CHR$(191)
    CALL events_from_text(bom$ + "; a comment|[events]|banner = b|chance = .1")
    CALL AssertEqualStr("", event_file_error$, "a comment after the mark")
    CALL events_from_text(bom$ + "[events]|banner = b|chance = .1")
    CALL AssertEqualStr("", event_file_error$, "[events] after the mark")
    CALL AssertEqualStr("b", event_banner$, "and the lines after it")
END SUB

SUB TestLoadEventsChecksNamesAtTheEnd
    CALL events_from_text("[rain]|text = wet")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, [rain]: has no favors line", event_file_error$, "favors is needed")
    CALL events_from_text("[rain]|when = before|effect = cash 1")
    CALL AssertEqualStr("has an effect but no side: it needs a favors or a for line", events_why$, "an announcement with an effect")
    CALL events_from_text("[rain]|favors = Union|then = snow")
    CALL AssertEqualStr("names an event that is not there: snow", events_why$, "then")
    CALL events_from_text("[rain]|favors = Union|instead = hail if roll above .5")
    CALL AssertEqualStr("names an event that is not there: hail", events_why$, "instead")
    CALL events_from_text("[events]|chance = .1|[rain]|favors = 1")
    CALL AssertEqualStr(TestTempDir$ + "events.dat: [events] needs a banner line", event_file_error$, "the banner")
    CALL events_from_text("[events]|banner = a")
    CALL AssertEqualStr("[events] needs a chance line", events_why$, "the chance")
END SUB

' An announcement that favors no side may need none: no "cities" condition, and no effect of
' an event it names. Before these checks the game stopped in play, or gave cash to side 0.
SUB TestLoadEventsAnnouncementNeedsNoSide
    CALL events_from_text("[news]|when = before|text = news|then = prize|[prize]|favors = 1|listed = no|effect = points 5|text = prize")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, [news]: has no side for the effect of prize: it needs a favors line", event_file_error$, "then")
    CALL events_from_text("[news]|when = before|text = news|instead = prize if year above 1|[prize]|favors = 1|listed = no|effect = cash 5|text = prize")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, [news]: has no side for the effect of prize: it needs a favors line", event_file_error$, "instead")
    CALL events_from_text("[news]|when = before|if = cities at least 5|text = news")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, [news]: has a cities condition but no side: it needs a favors line", event_file_error$, "cities in the if line")
    CALL events_from_text("[news]|when = before|text = news|instead = more if cities at least 5|[more]|favors = 1|listed = no|text = more")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, [news]: has a cities condition but no side: it needs a favors line", event_file_error$, "cities in the instead line")
    CALL events_from_text("[news]|when = before|text = news|instead = more if year above 1|[more]|favors = 1|listed = no|text = more|then = prize|[prize]|favors = 1|listed = no|effect = points 5|text = prize")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, [news]: has no side for the effect of prize: it needs a favors line", event_file_error$, "the then of the event taken instead")
    CALL events_from_text("[events]|banner = b|chance = 1|[news]|when = before|text = news|then = gift|instead = more if year above 1|[gift]|favors = 1|for = 2|listed = no|effect = cash 5|text = gift|[more]|favors = 1|listed = no|text = more")
    CALL AssertEqualStr("", event_file_error$, "a for line gives the side, and an event without an effect needs none")
    CALL events_from_text("[events]|banner = b|chance = 1|[news]|when = before|favors = 2|if = cities at least 5|text = news|then = prize|[prize]|favors = 1|listed = no|effect = points 5|text = prize")
    CALL AssertEqualStr("", event_file_error$, "an announcement that favors a side may have them all")
END SUB

SUB TestLoadEventsThenNeedsAText
    CALL events_from_text("[rain]|favors = 1|text = wet|then = snow|[snow]|favors = 1|listed = no|effect = cash 1")
    CALL AssertEqualStr(TestTempDir$ + "events.dat, [rain]: then names an event without a text: snow", event_file_error$, "its text would be shown empty")
END SUB

SUB TestLoadEventsWithoutTheFile
    CALL load_events(TestTempDir$ + "none.dat")
    CALL AssertEqualStr(TestTempDir$ + "none.dat: the file is not there", event_file_error$, "no file")
    CALL AssertEqualInt(0, event_count, "and no event")
END SUB

' The last check that fails is the one given; the names are looked up.
SUB TestEventRowProblemGivesTheLast
    event_count = 2: event_name$(2) = "snow": event_text_count(2) = 1
    event_before(1) = FALSE: event_favors(1) = SIDE_NONE: event_for(1) = SIDE_NONE: event_effect(1) = EventEffect.None
    CALL AssertEqualStr("has no favors line", event_row_problem$(1, "", ""), "no favors")
    CALL AssertEqualStr("names an event that is not there: hail", event_row_problem$(1, "hail", ""), "the name wins")
    event_favors(1) = SIDE_UNION
    CALL AssertEqualStr("", event_row_problem$(1, "snow", "snow"), "right")
    CALL AssertEqualInt(2, event_instead(1), "instead found")
    CALL AssertEqualInt(2, event_then(1), "then found")
END SUB

SUB TestEventGeneralProblem
    CALL AssertEqualStr("", event_general_problem$(TRUE, TRUE), "both lines")
    CALL AssertEqualStr("[events] needs a banner line", event_general_problem$(FALSE, TRUE), "no banner")
    CALL AssertEqualStr("[events] needs a chance line", event_general_problem$(FALSE, FALSE), "neither: the chance, checked last")
END SUB

SUB TestLoadEventsStopsAtTheLimits
    many$ = ""
    FOR i = 1 TO MAX_EVENTS + 1: many$ = many$ + "[e" + LTRIM$(STR$(i)) + "]|": NEXT i
    CALL events_from_text(many$)
    CALL AssertEqualStr("too many events", events_why$, "41 events")
    many$ = "[rain]|favors = Union|"
    FOR i = 1 TO 13: many$ = many$ + "[r" + LTRIM$(STR$(i)) + "]|favors = 1|if = once, once, once, once, once, once, once, once, once, once|": NEXT i
    CALL events_from_text(many$)
    CALL AssertEqualStr("too many conditions", events_why$, "130 conditions")
END SUB

' A file of the test's own: the code knows no event by name. The chance is that of Wars of
' Napoleon. A third text is picked by a draw above two thirds, and every comparison is used.
SUB TestEventsOfAnotherWar
    CALL events_from_text("[events]|banner = b|chance = .05 x (difficulty - 3), plus .1|[tribute]|favors = 1|when = roll|listed = yes|if = month below 3, cities at most 4, year at least 1805|effect = cash 10|text = a|text = b|text = paid|[calm]|favors = 1|effect = points 1|text = calm")
    CALL AssertEqualStr("", event_file_error$, "read")
    opt_event_balance = 5: opt_difficulty = 3: current_side = 2: turn_year = 1863: turn_month = 2
    side_city_count(1) = 4
    script_dice$ = "0.1,.9,.7"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("tribute"), event, "a draw of .1 passes the chance of .1, and side 1's first event holds")
    CALL AssertEqualInt(2, variant, "a draw above two thirds: the third text")
    CALL AssertEqualInt(30, side_cash(1), "its cash")
    turn_month = 3: script_dice$ = "0,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("calm"), event, "March: the next event")
    script_dice$ = ".11"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(EVENT_NONE, event, "a draw of .11 fails the chance")
END SUB

' An event favors one side and its effect is for the other, as Wars of Napoleon's Hapsburgs
' give France cash.
SUB TestEventForAnotherSide
    CALL events_from_text("[events]|banner = b|chance = 1|[gold]|favors = 2|for = 1|effect = cash 100|text = gold")
    CALL AssertEqualStr("", event_file_error$, "read")
    opt_event_balance = 5: opt_difficulty = 3: current_side = 2
    script_dice$ = "0,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("gold"), event, "the event of side 2")
    CALL AssertEqualInt(300, side_cash(1), "the cash goes to side 1")
    CALL AssertEqualInt(0, side_cash(2), "not to side 2")
END SUB

' Points an event takes away stop at 0 at once (G71).
SUB TestEventPointsStopAtZero
    event_effect(1) = EventEffect.Points: event_amount!(1, 0) = 10: event_amount!(1, 1) = -100
    side_victory_points(1) = 40: side_victory_points(2) = 5
    CALL event_apply(1, 2, 1)
    CALL AssertEqualInt(15, side_victory_points(2), "the good side gains 10")
    CALL AssertEqualInt(0, side_victory_points(1), "40 less 100 stops at 0")
    event_effect(1) = EventEffect.EnemyPointsTimes: event_amount!(1, 0) = -1
    side_victory_points(1) = 40
    CALL event_apply(1, 2, 1)
    CALL AssertEqualInt(0, side_victory_points(1), "40 times -1 stops at 0")
END SUB

' An announcement comes before the roll, also with random events off. One that favors a side
' can carry out an effect, as Wars of Napoleon's Trafalgar does. A silent one lets the next
' come.
SUB TestEventAnnouncements
    CALL events_from_text("[events]|banner = b|chance = 1|[quiet]|when = before|favors = 2|effect = points 5|[trafalgar]|when = before|favors = 2|if = year is 1805, month is 11, roll above .2|effect = points 40|text = Nelson|[later]|favors = 1|effect = cash 1|text = later")
    CALL AssertEqualStr("", event_file_error$, "read")
    opt_event_balance = 0: turn_year = 1805: turn_month = 11
    script_dice$ = ".5"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("trafalgar"), event, "the announcement, with random events off")
    CALL AssertEqualInt(0, who, "good for no side")
    CALL AssertEqualInt(45, side_victory_points(2), "the silent one first, then Trafalgar")
    script_dice$ = ".1"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(EVENT_NONE, event, "the roll of .1 fails, and random events are off")
    CALL AssertEqualInt(50, side_victory_points(2), "the silent one again")
END SUB

' "instead" takes the other event only when its effect can be carried out: ships need a fleet.
SUB TestEventInsteadNeedsItsEffect
    CALL events_from_text("[events]|banner = b|chance = 1|[calm]|favors = 1|effect = points 1|text = calm|instead = ships if roll above .5|[ships]|favors = 1|listed = no|effect = ships 2|text = ships")
    CALL AssertEqualStr("", event_file_error$, "read")
    opt_event_balance = 5: opt_difficulty = 3: current_side = 2
    script_dice$ = "0,.9,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("calm"), event, "no fleet: no ships, so the event stays")
    fleet_city(1) = 4: fleet_size(1) = 1: fleet_ships$(1) = "W"
    script_dice$ = "0,.9,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("ships"), event, "with a fleet: the ships instead")
    CALL AssertEqualInt(7, fleet_size(1), "two for each point of plus")
END SUB

SUB TestEventIroncladsComeFirst
    CALL events_for_test()
    opt_realism = REALISM_ON: turn_year = IRONCLAD_YEAR: turn_month = 1: opt_event_balance = 0
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("ironclads"), event, "January 1862 with the Realism setting, even with random events off")
    turn_month = IRONCLAD_MONTH
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(EVENT_NONE, event, "not from March")
END SUB

SUB TestEventNoneWithoutBalance
    CALL events_for_test()
    opt_event_balance = 0
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(EVENT_NONE, event, "the Balance setting 0: no events")
END SUB

SUB TestEventLoanForTheSouth
    CALL events_for_test()
    side_city_count(2) = 15
    script_dice$ = "0,0,0,.5,.5,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("loan"), event, "no riot, no ships, no mercenaries: a loan")
    CALL AssertEqualInt(SIDE_REBEL, who, "the side the event is good for: the South")
    CALL AssertEqualInt(300, side_cash(2), "100 for each point of plus")
END SUB

SUB TestEventCottonForTheSouth
    CALL events_for_test()
    side_city_count(2) = 15
    script_dice$ = "0,0,0,.5,.5,.4,.4"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("cotton"), event, "the loan's draw fails and the cotton's passes")
    CALL AssertEqualInt(300, side_cash(2), "100 for each point of plus")
END SUB

SUB TestEventEnglishShipsJoinFleetInPort
    CALL events_for_test()
    fleet_size(2) = 3: fleet_ships$(2) = "WWW": fleet_city(2) = 12
    script_dice$ = "0,0,0,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("english ships"), event, "no riot, and the draw for ships passes")
    CALL AssertEqualInt(9, fleet_size(2), "two ships for each point of plus")
    CALL AssertEqualStr("WWWWWWWWW", fleet_ships$(2), "all wooden")
    CALL AssertEqualInt(12, fleet_city(2), "the fleet stays in its port")
END SUB

' A Rebel fleet at sea takes England's ships in a port, and raids no more (G52).
SUB TestEventEnglishShipsEndTheRaid
    CALL events_for_test()
    city_owner(8) = 2: city_port_type(8) = PORT_SEA
    fleet_size(2) = 3: fleet_ships$(2) = "WWW": fleet_city(2) = FLEET_AT_SEA: raiding_side = 2
    script_dice$ = "0,0,0,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("english ships"), event, "no riot, and the draw for ships passes")
    CALL AssertEqualInt(8, fleet_city(2), "the fleet is in port 8")
    CALL AssertEqualInt(SIDE_NONE, raiding_side, "and no longer raids")
END SUB

' Without a fleet in port the ships go to the Rebels' first sea port that the Union's fleet
' is not in. Without such a port the event does not happen and the list goes on.
SUB TestEventEnglishShipsNeedAPort
    CALL events_for_test()
    city_owner(8) = 2: city_port_type(8) = PORT_SEA: city_owner(9) = 2: city_port_type(9) = PORT_SEA
    fleet_city(1) = 8
    script_dice$ = "0,0,0,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("english ships"), event, "a new fleet")
    CALL AssertEqualInt(9, fleet_city(2), "in port 9: the Union's fleet is in port 8")
    CALL AssertEqualInt(6, fleet_size(2), "of six ships")
    city_owner(8) = 1: city_owner(9) = 1: fleet_size(2) = 0: fleet_ships$(2) = "": fleet_city(2) = 0
    script_dice$ = "0,0,0,0,.5,.9,.9,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("uprising"), event, "no port: no ships, and the last event of the list comes")
    CALL AssertEqualInt(0, fleet_size(2), "no ships")
END SUB

' The mercenaries form a new army in the capital under the next commander.
SUB TestEventMercenariesFormAnArmy
    CALL events_for_test()
    CALL mercenaries_for_test()
    side_city_count(2) = 30
    script_dice$ = "0,0,0,.5,0,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("mercenaries"), event, "30 cities: mercenaries")
    CALL AssertEqualInt(1, variant, "British")
    CALL AssertEqualInt(22, event_army, "the next commander's slot")
    CALL AssertEqualInt(25, army_city(22), "in the capital")
    CALL AssertEqualInt(22, city_army(25), "the capital holds it")
    CALL AssertEqualInt(300, army_size(22), "of the mercenaries")
    CALL AssertEqualInt(MAX_EXPERIENCE, army_experience(22), "with the best experience")
    CALL AssertEqualInt(ORDER_BUSY, army_order(22), "it has acted this month")
    CALL AssertEqualStr("Longstreet", army_name$(22), "the commander's name")
    CALL AssertEqualStr("", leader_name$(22), "who leaves the free leaders")
    CALL AssertEqualStr("British mercenaries join Longstreet's army", event_message$(event_text$(event, variant)), "the text names it")
    army_size(22) = 0: army_city(22) = 0: city_army(25) = 0
END SUB

' With an army in the capital, the mercenaries join it.
SUB TestEventMercenariesJoinTheCapitalsArmy
    CALL events_for_test()
    CALL mercenaries_for_test()
    army_size(23) = 100: army_city(23) = 25: city_army(25) = 23: army_name$(23) = "Hood"
    side_city_count(2) = 30
    script_dice$ = "0,0,0,.5,0,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(23, event_army, "the army in the capital")
    CALL AssertEqualInt(400, army_size(23), "gains them")
    CALL AssertEqualStr("Longstreet", leader_name$(22), "no commander is used")
    army_size(23) = 0: army_city(23) = 0: city_army(25) = 0
END SUB

' With no capital the mercenaries cannot land: the event is skipped, no commander is used,
' and the next event of the list comes.
SUB TestEventMercenariesNeedTheCapital
    CALL events_for_test()
    CALL mercenaries_for_test()
    side_capital(2) = 0
    side_city_count(2) = 30
    script_dice$ = "0,0,0,.5,0,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("loan"), event, "no capital: the loan comes instead")
    CALL AssertEqualInt(0, event_army, "no army reinforced")
    CALL AssertEqualStr("Longstreet", leader_name$(22), "the commander stays free")
    CALL AssertEqualInt(0, army_size(22), "and has no army")
    CALL AssertEqualInt(0, army_size(0), "no troops go to army 0")
END SUB

' With the capital empty and every army slot of the side in use, the event is skipped too.
SUB TestEventMercenariesNeedAnArmySlot
    CALL events_for_test()
    CALL mercenaries_for_test()
    FOR army = 21 TO 40: army_size(army) = 10: army_city(army) = 1: NEXT army
    side_city_count(2) = 30
    script_dice$ = "0,0,0,.5,0,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("loan"), event, "no slot: the loan comes instead")
    CALL AssertEqualInt(0, city_army(25), "no army in the capital")
END SUB

' The Rebels with no army, the capital 25 empty, and Longstreet the first free leader.
SUB mercenaries_for_test
    DIM army AS INTEGER
    FOR army = 21 TO 40: army_city(army) = 0: army_size(army) = 0: leader_name$(army) = "": NEXT army
    leader_name$(22) = "Longstreet": leader_rating(22) = 7
    side_capital(2) = 25: city_army(25) = 0
END SUB

' The South's last event. From June 1864 the furloughs take its place.
SUB TestEventUprisingAndFurloughs
    CALL events_for_test()
    army_size(1) = 100: army_size(21) = 100
    script_dice$ = "0,0,0,.5,.5,.9,.9,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("uprising"), event, "every draw fails: the uprising")
    CALL AssertEqualInt(1, variant, "its second text")
    CALL AssertEqualInt(90, army_size(1), "the Union's armies lose a tenth")
    CALL AssertEqualInt(100, army_size(21), "the Rebels' none")
    turn_year = 1864: turn_month = 6: army_size(1) = 100
    script_dice$ = "0,0,0,.5,.5,.9,.9,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("furloughs"), event, "June 1864: the furloughs instead")
    CALL AssertEqualInt(0, variant, "its only text")
    CALL AssertEqualInt(80, army_size(1), "a fifth")
END SUB

' Two events without a text: the Rebels' points in January 1864 and 1865. The list goes on.
SUB TestEventBonusInJanuary
    CALL events_for_test()
    turn_year = 1864: turn_month = 1: side_city_count(2) = 15
    script_dice$ = "0,0,0,.5,.5,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(50, side_victory_points(2), "50 points in January 1864")
    CALL AssertEqualInt(event_find("loan"), event, "and an event after it")
    turn_year = 1865
    script_dice$ = "0,0,0,.5,.5,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(150, side_victory_points(2), "100 more in January 1865")
END SUB

' The South's riot is in a city the Union took. Without the Realism setting no city riots,
' and the event is still the month's.
SUB TestEventRiotsForTheSouth
    CALL events_for_test()
    opt_realism = REALISM_ON: turn_month = 5: side_city_count(1) = 5
    city_first_owner(7) = 2: city_owner(7) = 1: city_name$(7) = "Atlanta"
    script_dice$ = "0,0,.95,.15"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("riots"), event, "a draw above .9")
    CALL AssertEqualInt(7, event_city, "the draw .15 picks city 7")
    CALL AssertEqualInt(SIDE_NONE, city_owner(7), "it turns neutral")
    CALL AssertEqualStr(" Riots have broken out in Atlanta", event_message$(event_text$(event, 0)), "the text names the city")
    CALL AssertEqualStr("Atlanta is now NEUTRAL !", event_message$(event_outcome$(event)), "and so does the outcome")
    opt_realism = REALISM_OFF
    script_dice$ = "0,0,.95"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("riots"), event, "the riot")
    CALL AssertEqualInt(0, event_city, "in no city")
END SUB

SUB TestEventShipworks
    CALL events_for_test()
    fleet_size(1) = 2: fleet_ships$(1) = "WI": fleet_city(1) = 5
    script_dice$ = "0,.9,0,.5"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("shipworks"), event, "the Union has a fleet, and the draw passes")
    CALL AssertEqualInt(SIDE_UNION, who, "the side the event is good for: the Union")
    CALL AssertEqualInt(5, fleet_size(1), "a ship for each point of plus")
    CALL AssertEqualStr("WIWWW", fleet_ships$(1), "wooden")
    CALL AssertEqualInt(5, fleet_city(1), "the fleet stays where it is")
END SUB

' A draw above .95 after the shipworks' own: a riot in a Rebel city takes their place.
SUB TestEventRiotsInsteadOfShipworks
    CALL events_for_test()
    fleet_size(1) = 2: fleet_ships$(1) = "WW": fleet_city(1) = 5
    script_dice$ = "0,.9,0,.99"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("riots"), event, "the riot instead")
    CALL AssertEqualInt(2, fleet_size(1), "no ships")
    fleet_city(1) = 0
    script_dice$ = "0,.9,0,.99"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("volunteers"), event, "without a fleet: no shipworks and no riot, and .99 is the volunteers' draw")
END SUB

' Each of the Union's first five armies that has troops grows on a draw above .5.
SUB TestEventVolunteers
    CALL events_for_test()
    army_size(1) = 100: army_size(2) = 100: army_size(6) = 100
    script_dice$ = "0,.9,.5,.7,.6,.4,.6,.6,.6"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("volunteers"), event, "a draw of .7 or more")
    CALL AssertEqualInt(113, army_size(1), "a tenth more, and one for each point of plus")
    CALL AssertEqualInt(100, army_size(2), "its draw failed")
    CALL AssertEqualInt(0, army_size(3), "an army without troops stays so")
    CALL AssertEqualInt(100, army_size(6), "the sixth army is not looked at")
END SUB

SUB TestEventEmancipation
    CALL events_for_test()
    side_victory_points(1) = 200: side_victory_points(2) = 200
    script_dice$ = "0,.9,.5,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("emancipation"), event, "the Proclamation, once, after 1862")
    CALL AssertEqualInt(300, side_victory_points(1), "100 points for the Union")
    CALL AssertEqualInt(100, side_victory_points(2), "100 from the Rebels")
    CALL AssertEqualInt(TRUE, event_done(event), "not again")
    script_dice$ = "0,.9,.5,0,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("donations"), event, "the next time another event comes")
    CALL AssertEqualInt(300, side_cash(1), "100 for each point of plus")
END SUB

SUB TestEventReelection
    CALL events_for_test()
    turn_year = 1864: turn_month = 11: event_done(event_find("emancipation")) = TRUE
    side_victory_points(2) = 200
    script_dice$ = "0,.9,.5,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("reelection"), event, "November 1864")
    CALL AssertEqualInt(100, side_victory_points(2), "the Rebels lose half their points")
    ' The alternate map's months are even: its turn is December (G69).
    turn_month = 12: event_done(event_find("reelection")) = FALSE
    script_dice$ = "0,.9,.5,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("reelection"), event, "December 1864, on the alternate map")
END SUB

SUB TestEventDeserters
    CALL events_for_test()
    event_done(event_find("emancipation")) = TRUE
    army_size(1) = 100: army_size(21) = 100
    script_dice$ = "0,.9,.5,0,0,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("deserters"), event, "no donations, and the next draw passes")
    CALL AssertEqualInt(92, army_size(21), "the Rebels' armies lose 8 in 100")
    CALL AssertEqualInt(100, army_size(1), "the Union's none")
END SUB

' The rifles are followed by Stanton's prediction: its points and its text.
SUB TestEventRiflesThenStanton
    CALL events_for_test()
    event_done(event_find("emancipation")) = TRUE
    army_experience(1) = 5: army_experience(2) = 9: army_experience(21) = 5
    script_dice$ = "0,.9,.5,0,0,0,.9"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("rifles"), event, "the last draw passes")
    CALL AssertEqualInt(7, army_experience(1), "two more")
    CALL AssertEqualInt(9, army_experience(2), "not past the best experience")
    CALL AssertEqualInt(5, army_experience(21), "the Rebels' stay")
    CALL AssertEqualInt(10, side_victory_points(1), "Stanton's ten points")
    script_dice$ = "0,.9,.5,0,0,0,0"
    CALL event_roll(event, variant, who)
    CALL AssertEqualInt(event_find("stanton"), event, "every draw fails: Stanton alone")
    CALL AssertEqualInt(20, side_victory_points(1), "ten more")
END SUB

SUB TestEventRiotCity
    opt_realism = REALISM_ON: side_city_count(1) = 5
    city_first_owner(7) = 2: city_owner(7) = 1
    script_dice_now$ = ".15"
    CALL event_riot_city(1, city)
    CALL AssertEqualInt(7, city, "the draw .15 picks city 7, which the Union took")
    CALL AssertEqualInt(SIDE_NONE, city_owner(7), "it turns neutral")
END SUB

' ------------------------------------------------------------------ victory

SUB TestSideFieldTroopsCountsArmiesInField
    army_city(1) = 5: army_size(1) = 100: army_size(2) = 70
    army_city(21) = 9: army_size(21) = 60
    CALL AssertEqualInt(100, side_field_troops(SIDE_UNION), "the Union's army in a city; not army 2, which has none")
    CALL AssertEqualInt(60, side_field_troops(SIDE_REBEL), "the Rebels'")
END SUB

SUB TestVictoryRuleMetByCities
    victory_rule(VICTORY_CITIES) = 24: side_city_count(1) = 24
    CALL victory_rule_met(1, 100, 60, rule)
    CALL AssertEqualInt(3, rule, "24 cities: the cities rule")
    CALL victory_rule_met(2, 60, 100, rule)
    CALL AssertEqualInt(0, rule, "the Rebels have met none")
END SUB

' The scenario file gives the cities rule in percent of the 40 cities.
SUB TestVictoryCitiesOfPercent
    CALL AssertEqualInt(24, victory_cities_of_percent(60), "60 percent is 24 cities")
    CALL AssertEqualInt(24, victory_cities_of_percent(61), "61 percent rounds to 24")
    CALL AssertEqualInt(26, victory_cities_of_percent(64), "64 percent rounds up to 26")
END SUB

' The menu and the victory screen print the percent: 25 cities, after playing on, is 62.5.
SUB TestVictoryCitiesPercent
    CALL AssertEqualStr(" 60", STR$(victory_percent_of_cities#(24)), "24 cities is 60 percent")
    CALL AssertEqualStr(" 62.5", STR$(victory_percent_of_cities#(25)), "25 cities is 62.5 percent")
END SUB

SUB TestVictoryEnemyWipedOut
    side_victory_points(1) = 50
    CALL victory_rule_met(1, 100, 0, rule)
    CALL AssertEqualInt(7, rule, "the Rebels have no troops in the field")
    CALL AssertEqualInt(50, side_victory_points(1), "the check gives no points: victory_won does")
END SUB

SUB TestVictoryTimeNear
    victory_rule(VICTORY_YEAR) = 1865: victory_rule(VICTORY_MONTH) = 3
    turn_year = 1865: turn_month = 1
    CALL AssertEqualInt(TRUE, victory_time_near, "January 1865, the limit March 1865")
    turn_month = 3
    CALL AssertEqualInt(FALSE, victory_time_near, "March: the time is up, not near")
    turn_year = 1866: turn_month = 1
    CALL AssertEqualInt(FALSE, victory_time_near, "January 1866 is past the limit, not before it")
END SUB

SUB TestVictoryTimeUpInALaterYear
    victory_rule(VICTORY_YEAR) = 1865: victory_rule(VICTORY_MONTH) = 12
    turn_year = 1865: turn_month = 11
    CALL victory_rule_met(SIDE_UNION, 100, 60, rule)
    CALL AssertEqualInt(0, rule, "November 1865, the limit December 1865: not yet")
    turn_year = 1866: turn_month = 1
    CALL victory_rule_met(SIDE_UNION, 100, 60, rule)
    CALL AssertEqualInt(VICTORY_YEAR, rule, "January 1866 is past a December limit (G70)")
    victory_rule(VICTORY_YEAR) = -1865
    CALL victory_rule_met(SIDE_UNION, 100, 60, rule)
    CALL AssertEqualInt(0, rule, "the time limit turned off")
END SUB

SUB TestVictoryNearRules
    victory_rule(VICTORY_CITIES) = 20: side_city_count(1) = 18
    CALL AssertEqualInt(TRUE, victory_near_cities(1), "18 of 20 cities: nine tenths")
    CALL victory_rule_met(1, 100, 60, rule)
    CALL AssertEqualInt(0, rule, "18 of 20 warns but does not meet the rule")
    side_city_count(1) = 17
    CALL AssertEqualInt(FALSE, victory_near_cities(1), "17: not yet")
    victory_rule(VICTORY_CITIES) = -20: side_city_count(1) = 20
    CALL AssertEqualInt(FALSE, victory_near_cities(1), "the cities rule turned off: no warning")
    CALL victory_rule_met(1, 100, 60, rule)
    CALL AssertEqualInt(0, rule, "the cities rule turned off: not met")
    victory_rule(VICTORY_FORCE_RATIO) = 3
    CALL AssertEqualInt(TRUE, victory_near_force(280, 100), "2.8 to 1 against 3")
    CALL AssertEqualInt(FALSE, victory_near_force(100, 280), "the Rebels are outnumbered")
    CALL AssertEqualInt(FALSE, victory_near_force(280, 0), "no Rebel troops: no ratio")
END SUB

' The ratio and the income share exactly at a rule's limit: the ratio rule asks for more than
' the limit, the income rule for at least it.
SUB TestVictoryRatioAndShareAtTheLimit
    victory_rule(VICTORY_FORCE_RATIO) = 3
    side_income(1) = 50: side_income(2) = 50
    CALL victory_rule_met(1, 300, 100, rule)
    CALL AssertEqualInt(0, rule, "3 to 1 is not more than 3")
    CALL victory_rule_met(1, 301, 100, rule)
    CALL AssertEqualInt(VICTORY_FORCE_RATIO, rule, "3.01 to 1 is")
    CALL victory_rule_met(2, 301, 100, rule)
    CALL AssertEqualInt(VICTORY_FORCE_RATIO, rule, "the Rebels' ratio is theirs over the Union's")
    CALL AssertEqualInt(FALSE, victory_near_force(270, 100), "2.7 to 1 is not more than .9 of 3")
    CALL AssertEqualInt(TRUE, victory_near_force(271, 100), "2.71 to 1 is")
    victory_rule(VICTORY_FORCE_RATIO) = 0
    victory_rule(VICTORY_INCOME) = 60
    side_income(1) = 60: side_income(2) = 40
    CALL victory_rule_met(1, 100, 100, rule)
    CALL AssertEqualInt(VICTORY_INCOME, rule, "60 of 100 meets 60 percent")
    side_income(1) = 59: side_income(2) = 41
    CALL victory_rule_met(1, 100, 100, rule)
    CALL AssertEqualInt(0, rule, "59 of 100 does not")
    side_income(1) = 54: side_income(2) = 46
    CALL AssertEqualInt(TRUE, victory_near_income(1), "54 of 100 is nine tenths of 60 percent")
    side_income(1) = 53: side_income(2) = 47
    CALL AssertEqualInt(FALSE, victory_near_income(1), "53 is not")
END SUB

SUB TestVictoryPlayOn
    victory_rule(VICTORY_CITIES) = 24: victory_rule(VICTORY_CAPITAL) = 1
    CALL victory_play_on(VICTORY_CITIES)
    CALL AssertEqualInt(25, victory_rule(VICTORY_CITIES), "one city more")
    CALL victory_play_on(VICTORY_CAPITAL)
    CALL AssertEqualInt(0, victory_rule(VICTORY_CAPITAL), "the capital rule is off")
END SUB

SUB TestVictoryWonAndTechnical
    side_victory_points(2) = 100
    CALL victory_won(2, 7)
    CALL AssertEqualInt(500, side_victory_points(2), "300 and 100 more for wiping out the enemy")
    CALL AssertEqualInt(2, victory_side, "marked for the battle summary")
    CALL AssertEqualInt(TRUE, game_over, "the game is over")
    side_victory_points(1) = 100
    CALL victory_technical_points()
    CALL AssertEqualInt(70, side_victory_points(1), "seven tenths")
    CALL AssertEqualInt(350, side_victory_points(2), "for both sides")
END SUB

' When time runs out the Rebels win, though the Union is tested first. The original marked the
' Union as the winner (G39).
SUB TestVictoryWinner
    CALL AssertEqualInt(SIDE_REBEL, victory_winner(SIDE_UNION, VICTORY_YEAR), "time: the Rebels")
    CALL AssertEqualInt(SIDE_UNION, victory_winner(SIDE_UNION, VICTORY_CITIES), "cities: the side that met it")
    CALL AssertEqualInt(SIDE_REBEL, victory_winner(SIDE_REBEL, VICTORY_CAPITAL), "the capital: the side that met it")
END SUB

SUB TestHallOfFamePlaceAndInsert
    DIM hall_name$(2, HALL_OF_FAME_PLACES): DIM hall_score(2, HALL_OF_FAME_PLACES)
    FOR place = 1 TO HALL_OF_FAME_PLACES: hall_name$(1, place) = "N" + LTRIM$(STR$(place)): hall_score(1, place) = 600 - 100 * place: NEXT place
    side_victory_points(1) = 350
    CALL AssertEqualInt(3, hall_of_fame_place(1, hall_score()), "350 reaches the third, 300")
    CALL hall_of_fame_insert(1, 3, "Grant", hall_name$(), hall_score())
    CALL AssertEqualStr("Grant", hall_name$(1, 3), "in third place")
    CALL AssertEqualInt(350, hall_score(1, 3), "with the score")
    CALL AssertEqualStr("N3", hall_name$(1, 4), "the old third moves down")
    CALL AssertEqualStr("N4", hall_name$(1, 5), "and the old fourth; the fifth drops out")
    side_victory_points(1) = 50
    CALL AssertEqualInt(0, hall_of_fame_place(1, hall_score()), "50 reaches none")
END SUB

' hall_of_fame_name$ drops quotes, which WRITE # does not escape, and keeps 12 characters, the
' width of the table's name column.
SUB TestHallOfFameName
    CALL AssertEqualStr("Grant", hall_of_fame_name$("Grant"), "a short name as typed")
    CALL AssertEqualStr("Ulysses S. G", hall_of_fame_name$("Ulysses S. Grant"), "cut to 12")
    CALL AssertEqualStr("Bobs", hall_of_fame_name$("Bob" + CHR$(34) + "s"), "without the quote")
    CALL AssertEqualStr("", hall_of_fame_name$(CHR$(34)), "only a quote: nothing, so it is asked again")
END SUB

' hall_of_fame_load leaves the entries empty when HISCORE.CWS is missing, and those past the
' end of a short file.
SUB TestHallOfFameLoadMissingOrShortFile
    DIM hall_name$(2, HALL_OF_FAME_PLACES): DIM hall_score(2, HALL_OF_FAME_PLACES)
    CHDIR TestTempDir$
    IF _FILEEXISTS(HALL_OF_FAME_FILE) THEN KILL HALL_OF_FAME_FILE
    CALL hall_of_fame_load(hall_name$(), hall_score())
    CALL AssertEqualStr("", hall_name$(SIDE_REBEL, 5), "no file: empty")
    CALL AssertEqualInt(0, hall_score(SIDE_REBEL, 5), "no file: no score")
    f = FREEFILE: OPEN HALL_OF_FAME_FILE FOR OUTPUT AS #f
    WRITE #f, "Grant", 350: WRITE #f, "Sherman", 300
    CLOSE #f
    CALL hall_of_fame_load(hall_name$(), hall_score())
    CALL AssertEqualStr("Sherman", hall_name$(SIDE_UNION, 2), "the file's entries")
    CALL AssertEqualInt(300, hall_score(SIDE_UNION, 2), "with their scores")
    CALL AssertEqualStr("", hall_name$(SIDE_UNION, 3), "past the end: empty")
    CALL AssertEqualStr("", hall_name$(SIDE_REBEL, 1), "the Rebels too")
    KILL HALL_OF_FAME_FILE
END SUB

' ------------------------------------------------------- the month's moves

SUB TestTurnAdvanceMonth
    turn_month = 11: turn_year = 1861
    CALL turn_advance_month()
    CALL AssertEqualInt(1, turn_month, "November to January")
    CALL AssertEqualInt(1862, turn_year, "of the next year")
    CALL turn_advance_month()
    CALL AssertEqualInt(3, turn_month, "then March")
END SUB

SUB TestTurnAdvanceMonthFromDecember
    turn_month = 12: turn_year = 1861
    CALL turn_advance_month()
    CALL AssertEqualInt(2, turn_month, "December to February: two months, as every turn (G69)")
    CALL AssertEqualInt(1862, turn_year, "of the next year")
END SUB

SUB TestTurnArmySupplyInWinter
    turn_month = 1: army_city(1) = 5: army_size(1) = 100: army_supply(1) = 2: side_cash(1) = 100
    CALL turn_army_supply(1, blockaded, starved)
    CALL AssertEqualInt(80, side_cash(1), "a day of supply for 10,000 troops costs 20")
    CALL AssertEqualInt(2, army_supply(1), "bought one, used one away from a sea port in winter")
    CALL AssertEqualInt(FALSE, blockaded, "not blockaded")
    CALL AssertEqualInt(FALSE, starved, "not starved")
END SUB

SUB TestTurnArmySupplyBlockaded
    turn_month = 8: army_city(21) = 9: city_port_type(9) = PORT_SEA: fleet_city(1) = 9
    army_size(21) = 40: army_supply(21) = 1
    CALL turn_army_supply(21, blockaded, starved)
    CALL AssertEqualInt(TRUE, blockaded, "the Union's fleet is in port 9")
    CALL AssertEqualInt(TRUE, starved, "the day it had is gone")
    CALL AssertEqualInt(0, army_supply(21), "no supplies")
    CALL AssertEqualInt(40, army_size(21), "an army of 50 or fewer keeps its troops")
END SUB

SUB TestTurnStrengthRatio
    current_side = 1: army_size(1) = 100: army_size(21) = 50: army_city(1) = 3: army_city(21) = 7
    CALL turn_strength_ratio()
    CALL AssertTrue(ai_strength_ratio! = .5, "the computer's 5,000 against the player's 10,000:" + STR$(ai_strength_ratio!))
    current_side = 2
    CALL turn_strength_ratio()
    CALL AssertTrue(ai_strength_ratio! = 2, "the Rebels' turn: the Union's over theirs:" + STR$(ai_strength_ratio!))
    army_city(21) = 0
    CALL turn_strength_ratio()
    CALL AssertTrue(ai_strength_ratio! = 1, "the current side has no strength: 1")
END SUB

' The army report's Enemy Forces: the troops of the armies that hold a city, whatever the
' computer's strength ratio. An army on a train or an empty slot does not count.
SUB TestSideTroops
    army_size(21) = 50: army_city(21) = 7
    army_size(22) = 120: army_city(22) = 9
    army_size(23) = 80: train_army(SIDE_REBEL) = 23
    army_size(24) = 30
    army_size(1) = 100: army_city(1) = 3
    ai_strength_ratio! = 2.7
    CALL AssertEqualInt(170, side_troops(SIDE_REBEL), "two armies in cities, in hundreds")
    CALL AssertEqualInt(100, side_troops(SIDE_UNION), "the other side's")
END SUB

SUB TestTurnArmyMarches
    army_supply(1) = 2
    CALL turn_army_marches(1, starved)
    CALL AssertEqualInt(1, army_supply(1), "a day used")
    CALL AssertEqualInt(FALSE, starved, "it had one")
    army_supply(1) = 0
    CALL turn_army_marches(1, starved)
    CALL AssertEqualInt(0, army_supply(1), "not below 0")
    CALL AssertEqualInt(TRUE, starved, "it had none")
END SUB

SUB TestTurnBattleExperience
    army_experience(3) = 4: army_experience(4) = MAX_EXPERIENCE
    CALL turn_battle_experience(3)
    CALL AssertEqualInt(5, army_experience(3), "a level more")
    CALL turn_battle_experience(4)
    CALL AssertEqualInt(MAX_EXPERIENCE, army_experience(4), "not past the top")
END SUB

SUB TestTurnWithdrawAndHalt
    army_order(2) = 5
    CALL turn_withdraw(2)
    CALL AssertEqualInt(5, army_city(2), "back in the city it came from")
    CALL AssertEqualInt(2, city_army(5), "which it holds")
    CALL AssertEqualInt(ORDER_DONE, army_order(2), "done for the month")
    army_leader_rating(21) = 11: army_order(21) = 7
    CALL turn_defender_halts(21, halted, old_order)
    CALL AssertEqualInt(FALSE, halted, "a leader rated 11 always keeps his order")
    CALL AssertEqualInt(7, army_order(21), "kept")
    RANDOMIZE 1
    army_leader_rating(22) = 0: army_order(22) = 8
    CALL turn_defender_halts(22, halted, old_order)
    CALL AssertEqualInt(TRUE, halted, "a leader rated 0 loses it")
    CALL AssertEqualInt(8, old_order, "the order it had")
    CALL AssertEqualInt(ORDER_DONE, army_order(22), "lost")
END SUB

SUB TestTurnRetreatCity
    city_road(1, 1) = 2: city_road(1, 2) = 3: city_road(1, 3) = 4
    city_owner(2) = 2: city_value(2) = 5
    city_owner(3) = 2: city_value(3) = 9: city_army(3) = 30
    city_owner(4) = 1: city_value(4) = 20
    CALL AssertEqualInt(2, turn_retreat_city(1, 1), "the richer city 3 has an army")
    city_army(3) = 0
    CALL AssertEqualInt(3, turn_retreat_city(1, 1), "now city 3, the richest of the Rebels'")
    CALL AssertEqualInt(4, turn_retreat_city(1, 2), "a Union defender goes to the Union's city")
    city_owner(4) = 2
    CALL AssertEqualInt(0, turn_retreat_city(1, 2), "no Union city next to it")
    CALL turn_retreat_to(25, 3)
    CALL AssertEqualInt(3, army_city(25), "in city 3")
    CALL AssertEqualInt(25, city_army(3), "which it holds")
    CALL AssertEqualInt(ORDER_DONE, army_order(25), "done for the month")
END SUB

SUB TestArmyClearLeavesTheNames
    army_city(3) = 5: army_size(3) = 80: army_leader_rating(3) = 4: army_experience(3) = 6
    army_order(3) = 7: army_supply(3) = 2: army_name$(3) = "Grant": leader_name$(3) = "Meade"
    CALL army_clear(3)
    CALL AssertEqualInt(0, army_city(3), "no city")
    CALL AssertEqualInt(0, army_size(3), "no troops")
    CALL AssertEqualInt(0, army_leader_rating(3), "no leader rating")
    CALL AssertEqualInt(0, army_experience(3), "no experience")
    CALL AssertEqualInt(ORDER_NONE, army_order(3), "no order")
    CALL AssertEqualInt(0, army_supply(3), "no supplies")
    CALL AssertEqualStr("Grant", army_name$(3), "the army's name is the caller's")
    CALL AssertEqualStr("Meade", leader_name$(3), "and so is the free leader's")
END SUB

SUB TestTurnArmyLost
    army_city(21) = 5: army_size(21) = 80: army_name$(21) = "Lee": army_supply(21) = 6: army_supply(1) = 4
    CALL turn_army_lost(21, 1)
    CALL AssertEqualInt(0, army_city(21), "the slot is cleared")
    CALL AssertEqualStr("", army_name$(21), "and its name")
    CALL AssertEqualInt(25, side_victory_points(1), "25 points for the side of the army that won")
    CALL AssertEqualInt(0, side_victory_points(2), "none for the loser's")
    CALL AssertEqualInt(10, army_supply(1), "the winner takes its supplies")
    CALL AssertEqualInt(0, army_supply(21), "which it has no more")
    army_supply(1) = 9: army_city(22) = 6: army_supply(22) = 4
    CALL turn_army_lost(22, 1)
    CALL AssertEqualInt(MAX_SUPPLY, army_supply(1), "up to the most an army holds")
END SUB

' A free leader in the lost army's slot stays free (G53).
SUB TestTurnArmyLostKeepsTheFreeLeader
    army_city(21) = 5: army_size(21) = 80: army_name$(21) = "Hood": leader_name$(21) = "Johnston"
    CALL turn_army_lost(21, 1)
    CALL AssertEqualStr("Johnston", leader_name$(21), "the relieved leader is still on the list")
END SUB

SUB TestTurnOccupyAndForage
    CALL turn_occupy(2, 7)
    CALL AssertEqualInt(7, army_city(2), "in city 7")
    CALL AssertEqualInt(2, city_army(7), "which it holds")
    CALL AssertEqualInt(ORDER_DONE, army_order(2), "done for the month")
    city_fort(7) = 2
    CALL turn_raze_fort(7)
    CALL AssertEqualInt(0, city_fort(7), "razed")
    RANDOMIZE 1
    army_supply(2) = 1
    CALL turn_army_forages(2)
    CALL AssertTrue(army_supply(2) >= 2, "at least a day more:" + STR$(army_supply(2)))
    army_supply(2) = MAX_SUPPLY
    CALL turn_army_forages(2)
    CALL AssertEqualInt(MAX_SUPPLY, army_supply(2), "not past the top")
END SUB

' ------------------------------------------ the Utility menu's settings
' The option_ SUBs of rules/setup.bm, and victory_toggle_rule.

' The Union's Troops list of the month goes with the swap: the Rebels, who hold neither city,
' are offered none of them (G64).
SUB TestOptionSwapSideDropsTheTroopsList
    DIM cities(MAX_CITIES) AS INTEGER
    opt_players = PLAYERS_ONE: current_side = SIDE_UNION
    city_owner(5) = SIDE_UNION: city_owner(6) = SIDE_UNION
    city_name$(5) = "Alpha": city_name$(6) = "Beta"
    turn_recruit_count = 2: turn_recruit_city(1) = 5: turn_recruit_city(2) = 6
    CALL option_swap_side()
    CALL AssertEqualInt(0, turn_recruit_count, "the list is gone")
    CALL army_recruit_cities(current_side, cities(), count)
    CALL AssertEqualInt(0, count, "the Rebels hold no city, so they are offered none")
    turn_recruit_count = RECRUIT_CLOSED
    CALL option_swap_side()
    CALL AssertEqualInt(0, turn_recruit_count, "Troops closed for one side is open for the other")
END SUB

SUB TestOptionSwapSide
    current_side = SIDE_UNION: opt_event_balance = 5
    CALL option_swap_side()
    CALL AssertEqualInt(SIDE_REBEL, current_side, "the Rebels")
    CALL AssertEqualInt(3, opt_event_balance, "events favor the Union")
    CALL option_swap_side()
    CALL AssertEqualInt(SIDE_UNION, current_side, "the Union again")
    CALL AssertEqualInt(7, opt_event_balance, "events favor the Rebels")
    opt_event_balance = 0
    CALL option_swap_side()
    CALL AssertEqualInt(SIDE_REBEL, current_side, "the Rebels again")
    CALL AssertEqualInt(0, opt_event_balance, "events that are off stay off (G59)")
END SUB

' Vary Start reloads the scenario, then may move the Rebel capital to Montgomery (city 25).
' A Rebel fleet it keeps is put at New Orleans (city 27). The tests run in an empty folder,
' so they write a small scenario there (WriteVaryScenario).
SUB TestVaryStartMovesRebelCapital
    CALL WriteVaryScenario()
    FOR s = 1 TO 100
        RANDOMIZE s
        CALL vary_start_conditions()
        IF side_capital(SIDE_REBEL) <> 2 AND fleet_size(SIDE_REBEL) > 0 THEN EXIT FOR
    NEXT s
    CALL AssertEqualInt(25, side_capital(SIDE_REBEL), "a seed where the capital moves: Montgomery")
    CALL AssertEqualInt(27, fleet_city(SIDE_REBEL), "the Rebel fleet at New Orleans")
END SUB

' A small scenario in an empty folder, for Vary Start: no armies, one ship a side, capitals at
' cities 1 and 2, 40 cities of no side and no roads, and the settings file.
SUB WriteVaryScenario
    CHDIR TestTempDir$
    MKDIR "scenarios": MKDIR "scenarios/test"
    scenario_folder$(0) = "test"
    f = FREEFILE: OPEN "scenarios/test/CWSLEAD.DAT" FOR OUTPUT AS #f
    FOR i = 1 TO MAX_LEADERS: WRITE #f, "Leader", 5: NEXT i
    CLOSE #f
    f = FREEFILE: OPEN "scenarios/test/CWS.INI" FOR OUTPUT AS #f
    WRITE #f, "NEUTRAL", "Union", "Rebel"
    FOR i = 1 TO MONTHS_PER_YEAR: WRITE #f, "Month": NEXT i
    PRINT #f, "3,1861,3,1865,80,80,1,3"
    PRINT #f, "0": PRINT #f, "0"
    PRINT #f, "300,50,11,9,20"
    WRITE #f, "W", 5, "W", 6
    PRINT #f, "1,2"
    PRINT #f, "0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0"
    CLOSE #f
    f = FREEFILE: OPEN "scenarios/test/CITIES.GRD" FOR OUTPUT AS #f
    FOR i = 1 TO MAX_CITIES: WRITE #f, i, 0, 0, "City", 0, 1, 0, 0, 0, 0, 0, 0, 0, 0: NEXT i
    CLOSE #f
    f = FREEFILE: OPEN "CWS.CFG" FOR OUTPUT AS #f
    PRINT #f, "1,3,0,3,1,1,5,100,100,0,0,0,0,0,0,0,3"
    CLOSE #f
END SUB

' Vary Start starts the game again, but keeps the settings and the victory rules the player
' set: it no longer reads cws.cfg or the scenario's rules back (G40). Under the Realism setting
' a game of 1861 has no ironclads, as a new game (G43).
SUB TestVaryStartKeepsSettingsAndRules
    CALL WriteVaryScenario()
    victory_rule(VICTORY_CITIES) = -32: opt_event_balance = 0: opt_realism = REALISM_ON
    opt_difficulty = 3: current_side = SIDE_UNION: opt_players = PLAYERS_ONE
    army_city(8) = 4: army_size(8) = 100: city_army(4) = 8
    FOR s = 1 TO 20
        RANDOMIZE s
        CALL vary_start_conditions()
        CALL AssertEqualInt(0, INSTR(fleet_ships$(1) + fleet_ships$(2), SHIP_IRONCLAD$), "no ironclads in 1861")
    NEXT s
    CALL AssertEqualInt(-32, victory_rule(VICTORY_CITIES), "the cities rule as the player set it")
    CALL AssertEqualInt(0, opt_event_balance, "the random events as the player set them")
    CALL AssertEqualInt(REALISM_ON, opt_realism, "Realism, not cws.cfg's")
    CALL AssertEqualInt(0, army_size(8), "an army raised before Vary Start is gone")
    CALL AssertEqualInt(0, city_army(4), "and its city is empty")
    CALL AssertEqualInt(TRUE, vary_start_open, "Vary Start may be used again")
END SUB

' A Rebel fleet of no ships is no fleet (G41).
SUB TestVaryStartRebelFleetOfNoShips
    CALL WriteVaryScenario()
    FOR s = 1 TO 200
        RANDOMIZE s
        CALL vary_start_conditions()
        IF fleet_size(SIDE_REBEL) = 0 THEN EXIT FOR
    NEXT s
    CALL AssertEqualInt(0, fleet_size(SIDE_REBEL), "a seed with no Rebel ships")
    CALL AssertEqualInt(0, fleet_city(SIDE_REBEL), "no fleet")
    CALL AssertTrue(NOT fleet_exists(SIDE_REBEL), "fleet_exists agrees")
END SUB

' Vary Start's ironclads by the fleet's own side: more than half of the Union's ships, about a
' tenth of the Rebels'. The original used the player's side for both fleets (G42).
SUB TestVaryStartIroncladsBySide
    DIM ships(SIDE_REBEL), ironclads(SIDE_REBEL)
    CALL WriteVaryScenario()
    current_side = SIDE_REBEL: opt_realism = REALISM_OFF
    FOR s = 1 TO 100
        RANDOMIZE s
        CALL vary_start_conditions()
        FOR side = SIDE_UNION TO SIDE_REBEL
            ships(side) = ships(side) + LEN(fleet_ships$(side))
            FOR position = 1 TO LEN(fleet_ships$(side))
                IF MID$(fleet_ships$(side), position, 1) = SHIP_IRONCLAD$ THEN ironclads(side) = ironclads(side) + 1
            NEXT position
        NEXT side
    NEXT s
    CALL AssertTrue(ironclads(1) > .45 * ships(1), "the Union's:" + STR$(ironclads(1)) + " of" + STR$(ships(1)))
    CALL AssertTrue(ironclads(2) < .2 * ships(2), "the Rebels':" + STR$(ironclads(2)) + " of" + STR$(ships(2)))
END SUB

' Vary Start is offered until the first End Turn of a new game, and not in a loaded game.
SUB TestVaryStartOpenUntilTheFirstEndTurn
    CALL game_reset()
    CALL AssertEqualInt(TRUE, vary_start_open, "a new game")
    CALL turn_next_player(month_over)
    CALL AssertEqualInt(FALSE, vary_start_open, "after End Turn")
END SUB

' The Cancel menu's names: a name of more than 10 characters loses its first word.
SUB TestCancelShortName
    CALL AssertEqualStr("Rebel II", cancel_short_name$("Rebel II"), "8 characters: as it is")
    CALL AssertEqualStr("Rebel III", cancel_short_name$("Rebel III"), "and not the same as Rebel II")
    CALL AssertEqualStr("E. Johnston", cancel_short_name$("Joseph E. Johnston"), "the first word goes")
END SUB

' Changing the number of players works out the Union's extra income again (G54).
SUB TestOptionTogglePlayersSetsTheUnionBonus
    opt_difficulty = 3: opt_realism = REALISM_OFF: opt_players = PLAYERS_TWO
    CALL set_union_advantage()
    CALL AssertEqualInt(150, union_income_bonus, "two players: 50 a step")
    CALL option_toggle_players()
    CALL AssertEqualInt(360, union_income_bonus, "one player: 120 a step")
    CALL option_toggle_players()
    CALL AssertEqualInt(150, union_income_bonus, "two again")
END SUB

SUB TestOptionSwitches
    opt_players = PLAYERS_ONE
    CALL option_toggle_players(): CALL AssertEqualInt(PLAYERS_TWO, opt_players, "two players")
    CALL option_toggle_players(): CALL AssertEqualInt(PLAYERS_ONE, opt_players, "one again")
    CALL option_toggle_alt_colors(): CALL AssertEqualInt(1, opt_alt_colors, "the other colors")
    CALL option_toggle_alt_colors(): CALL AssertEqualInt(0, opt_alt_colors, "the usual colors")
    CALL option_toggle_winter_campaigns(): CALL AssertEqualInt(1, opt_winter_campaigns, "January campaigns on")
    CALL option_toggle_winter_campaigns(): CALL AssertEqualInt(0, opt_winter_campaigns, "and off")
    CALL option_toggle_history(): CALL AssertEqualInt(1, opt_history, "history on")
    CALL option_toggle_history(): CALL AssertEqualInt(0, opt_history, "and off")
    CALL option_set_sound(SOUND_MUSIC): CALL AssertEqualInt(SOUND_MUSIC, opt_sound, "music")
    CALL option_set_sound(SOUND_OFF): CALL AssertEqualInt(SOUND_OFF, opt_sound, "quiet")
END SUB

SUB TestOptionCyclesStartAgain
    opt_graphics = GRAPHICS_NAMES
    CALL option_next_graphics(): CALL AssertEqualInt(GRAPHICS_FULL, opt_graphics, "the next level")
    CALL option_next_graphics(): CALL AssertEqualInt(GRAPHICS_OFF, opt_graphics, "after the last, the first")
    opt_ai_aggression = 4
    CALL option_next_aggression(): CALL AssertEqualInt(5, opt_ai_aggression, "the next level")
    CALL option_next_aggression(): CALL AssertEqualInt(0, opt_ai_aggression, "after 5, 0")
END SUB

' ------------------------------------------------------------------ numbers
' A value held within limits, and the next value of a range.

SUB TestNumbersHoldAValueWithinLimits
    CALL AssertEqualInt(1, at_least(-3, 1), "below the lowest")
    CALL AssertEqualInt(4, at_least(4, 1), "above it, kept")
    CALL AssertEqualInt(9, at_most(12, 9), "above the highest")
    CALL AssertEqualInt(9, at_most(9, 9), "at it, kept")
    CALL AssertEqualInt(0, kept_between(-1, 0, 5), "below")
    CALL AssertEqualInt(5, kept_between(7, 0, 5), "above")
    CALL AssertEqualInt(3, kept_between(3, 0, 5), "within")
    CALL AssertEqualInt(4, kept_between(9, 4, 2), "lowest above highest: lowest")
    CALL AssertEqualInt(4, kept_between(0, 4, 2), "lowest above highest, from below: lowest")
    CALL AssertEqualInt(3, cycle_next(2, 0, 3), "the next")
    CALL AssertEqualInt(0, cycle_next(3, 0, 3), "after the highest, the lowest")
END SUB

SUB TestOptionDisplaySpeed
    CALL option_set_display_speed(2)
    CALL AssertTrue(opt_pause! = 2, "Normal is 2 seconds:" + STR$(opt_pause!))
    CALL option_set_display_speed(4)
    CALL AssertTrue(opt_pause! = 8, "Very Slow is 8 seconds:" + STR$(opt_pause!))
    CALL AssertEqualInt(4, option_display_row, "the menu starts on Very Slow")
    CALL option_set_display_speed(2)
    CALL AssertEqualInt(2, option_display_row, "the menu starts on Normal")
END SUB

' A row the Display menu does not have changes nothing, as Esc does.
SUB TestOptionDisplaySpeedIgnoresOtherRows
    CALL option_set_display_speed(3)
    CALL option_set_display_speed(DISPLAY_SPEED_ROWS + 1)
    CALL AssertTrue(opt_pause! = SPEED_SLOW, "the row past Very Slow")
    CALL option_set_display_speed(MENU_ESCAPED)
    CALL AssertTrue(opt_pause! = SPEED_SLOW, "Esc")
END SUB

SUB TestOptionSetBalance
    opt_players = PLAYERS_ONE
    CALL option_set_balance(4)
    CALL AssertEqualInt(4, opt_difficulty, "the level")
    CALL AssertEqualInt(480, union_income_bonus, "the Union's extra income follows it")
END SUB

' The Balance as the player's side sees it: the Rebels see it as set, the Union with 1 and 5
' traded.
SUB TestBalanceSeenByPlayer
    opt_difficulty = 4
    current_side = SIDE_REBEL
    CALL AssertEqualInt(4, balance_seen_by_player, "the Rebels")
    current_side = SIDE_UNION
    CALL AssertEqualInt(2, balance_seen_by_player, "the Union")
    opt_difficulty = DIFFICULTY_LOWEST
    CALL AssertEqualInt(DIFFICULTY_HIGHEST, balance_seen_by_player, "the Union at the lowest")
END SUB

SUB TestOptionSetEventBalance
    CALL option_set_event_balance(2): CALL AssertEqualInt(3, opt_event_balance, "favor the Union")
    CALL option_set_event_balance(3): CALL AssertEqualInt(5, opt_event_balance, "neutral")
    CALL option_set_event_balance(4): CALL AssertEqualInt(7, opt_event_balance, "favor the Rebels")
    CALL option_set_event_balance(MENU_ESCAPED): CALL AssertEqualInt(7, opt_event_balance, "Esc changes nothing")
    CALL option_set_event_balance(1): CALL AssertEqualInt(0, opt_event_balance, "off")
    DIM row AS INTEGER
    FOR row = 1 TO 4
        CALL option_set_event_balance(row)
        CALL AssertEqualInt(row, option_event_balance_row, "the menu starts on the row picked")
    NEXT row
END SUB

' Realism on and off both work the Union's extra income out again; the original did it only
' for on.
SUB TestOptionToggleRealism
    opt_players = PLAYERS_ONE: opt_difficulty = 3
    CALL option_toggle_realism()
    CALL AssertEqualInt(REALISM_ON, opt_realism, "on")
    CALL AssertEqualInt(252, union_income_bonus, "seven tenths of 360")
    CALL option_toggle_realism()
    CALL AssertEqualInt(REALISM_OFF, opt_realism, "off")
    CALL AssertEqualInt(360, union_income_bonus, "all of it again")
END SUB

SUB TestVictoryToggleRule
    victory_rule(VICTORY_CITIES) = 16
    CALL victory_toggle_rule(VICTORY_CITIES)
    CALL AssertEqualInt(-16, victory_rule(VICTORY_CITIES), "off: the number as a negative")
    CALL victory_toggle_rule(VICTORY_CITIES)
    CALL AssertEqualInt(16, victory_rule(VICTORY_CITIES), "on again")
END SUB

' ------------------------------------------- the Commands menu's rules

SUB TestArmySetOrder
    CALL army_set_order(3, 17)
    CALL AssertEqualInt(17, army_order(3), "a city to march to")
    CALL army_set_order(3, ORDER_NONE)
    CALL AssertEqualInt(ORDER_NONE, army_order(3), "cancelled")
    CALL turn_set_moves_done(TRUE): CALL AssertEqualInt(TRUE, turn_moves_done, "no army left to move")
    CALL turn_set_moves_done(FALSE): CALL AssertEqualInt(FALSE, turn_moves_done, "open again")
END SUB

SUB TestCityBuildFort
    side_cash(SIDE_REBEL) = 450: city_fort(25) = 1
    CALL city_build_fort(SIDE_REBEL, 25)
    CALL AssertEqualInt(2, city_fort(25), "a level more")
    CALL AssertEqualInt(450 - cost_fort, side_cash(SIDE_REBEL), "paid for")
END SUB

SUB TestCapitalMove
    side_cash(SIDE_REBEL) = 700: side_capital(SIDE_REBEL) = 33: side_victory_points(SIDE_UNION) = 10
    CALL capital_move_pay(SIDE_REBEL)
    CALL AssertEqualInt(700 - cost_move_capital, side_cash(SIDE_REBEL), "paid")
    CALL AssertEqualInt(60, side_victory_points(SIDE_UNION), "50 points to the other side")
    CALL AssertEqualInt(33, side_capital(SIDE_REBEL), "the capital has not moved yet")
    CALL capital_move_to(SIDE_REBEL, 25)
    CALL AssertEqualInt(25, side_capital(SIDE_REBEL), "moved")
END SUB

' Fortify and Capital: what the Commands menu and the computer ask before they act.
SUB TestFortAndCapitalAffordable
    side_cash(SIDE_REBEL) = cost_fort: side_capital(SIDE_REBEL) = 33
    CALL AssertTrue(fort_affordable(SIDE_REBEL), "the price of a fort")
    CALL AssertTrue(NOT capital_can_move(SIDE_REBEL), "not the price of a move")
    side_cash(SIDE_REBEL) = cost_move_capital
    CALL AssertTrue(capital_can_move(SIDE_REBEL), "the price, and a capital")
    side_capital(SIDE_REBEL) = 0
    CALL AssertTrue(NOT capital_can_move(SIDE_REBEL), "no capital left to move")
    side_cash(SIDE_REBEL) = cost_fort - 1
    CALL AssertTrue(NOT fort_affordable(SIDE_REBEL), "short of a fort")
END SUB

' Winter stops a move into a city not the side's in January and February, for the player and
' the computer alike. Before 2026-11-13 the computer's stopped in January only.
SUB TestWinterStopsMove
    opt_winter_campaigns = 0: city_owner(6) = SIDE_NONE: city_owner(7) = SIDE_REBEL
    turn_month = 1
    CALL AssertTrue(winter_stops_move(SIDE_REBEL, 6), "January, a neutral city")
    CALL AssertTrue(NOT winter_stops_move(SIDE_REBEL, 7), "a city of its own")
    turn_month = 2
    CALL AssertTrue(winter_stops_move(SIDE_REBEL, 6), "February too")
    turn_month = 3
    CALL AssertTrue(NOT winter_stops_move(SIDE_REBEL, 6), "March")
    turn_month = 1: opt_winter_campaigns = 1
    CALL AssertTrue(NOT winter_stops_move(SIDE_REBEL, 6), "January Campaigns allowed")
END SUB

' Relieve: the old leader goes back to his army's slot among the free leaders, with his own
' rating. The army takes the new leader with a point less than his rating and loses a level
' of experience.
SUB TestArmyRelieveLeader
    army_name$(3) = "Fremont": army_leader_rating(3) = 2: army_experience(3) = 4
    leader_name$(7) = "Grant": leader_rating(7) = 9: leader_rating(3) = 6
    CALL army_free_leader(3)
    CALL AssertEqualStr("Fremont", leader_name$(3), "free again, in the army's slot")
    CALL AssertEqualInt(2, leader_rating(3), "his own rating, not the slot's 6")
    CALL army_take_leader(3, 7)
    CALL AssertEqualStr("Grant", army_name$(3), "the new leader")
    CALL AssertEqualStr("", leader_name$(7), "no longer free")
    CALL AssertEqualInt(8, army_leader_rating(3), "a point less than his rating")
    CALL AssertEqualInt(3, army_experience(3), "a level of experience lost")
    CALL AssertEqualInt(ORDER_BUSY, army_order(3), "busy for the month")
END SUB

' The rating comes from the new leader's slot, and neither number goes below 0.
SUB TestArmyTakeLeaderAtZero
    army_name$(3) = "Fremont": leader_name$(7) = "Banks"
    CALL army_take_leader(3, 7)
    CALL AssertEqualInt(0, army_leader_rating(3), "a rating of 0 stays 0")
    CALL AssertEqualInt(0, army_experience(3), "no experience stays none")
END SUB

' The cities where armies can combine: a city of the side with two armies or more that have
' troops and no order.
SUB TestArmyListCombineCities
    DIM cities(MAX_CITIES) AS INTEGER: DIM count AS INTEGER
    DIM army AS INTEGER
    FOR army = 1 TO 9
        army_size(army) = 100
    NEXT army
    city_name$(7) = "Paducah": city_owner(7) = SIDE_UNION: city_army(7) = 1
    army_city(1) = 7: army_city(2) = 7
    city_name$(3) = "Cairo": city_owner(3) = SIDE_UNION: city_army(3) = 4
    army_city(4) = 3: army_city(5) = 3: army_order(5) = 9
    city_name$(9) = "Boston": city_owner(9) = SIDE_UNION: city_army(9) = 6: army_city(6) = 9
    CALL army_list_combine_cities(SIDE_UNION, cities(), count)
    CALL AssertEqualInt(1, count, "one city: not the one whose second army has an order, nor the one with one army")
    CALL AssertEqualInt(7, cities(1), "Paducah")
    CALL army_list_combine_cities(SIDE_REBEL, cities(), count)
    CALL AssertEqualInt(0, count, "none for the other side")
END SUB

' The army that holds the city has acted, and one other army is free: that one would join
' alone, so the city is not listed. The original listed it (G57). A third free army, or one
' without troops, decides it.
SUB TestArmyListCombineCitiesHolderHasActed
    DIM cities(MAX_CITIES) AS INTEGER: DIM count AS INTEGER
    city_name$(7) = "Paducah": city_owner(7) = SIDE_UNION: city_army(7) = 1
    army_city(1) = 7: army_size(1) = 100: army_order(1) = ORDER_DONE
    army_city(2) = 7: army_size(2) = 100
    army_city(3) = 7
    CALL army_list_combine_cities(SIDE_UNION, cities(), count)
    CALL AssertEqualInt(0, count, "one free army with troops: nothing to combine")
    army_size(3) = 50
    CALL army_list_combine_cities(SIDE_UNION, cities(), count)
    CALL AssertEqualInt(1, count, "two free armies: Paducah")
    CALL AssertEqualInt(7, cities(1), "Paducah")
END SUB

' An army may join in its own city when it has no order and has troops. Join lists a city and
' takes its armies by this one test.
SUB TestArmyMayJoin
    army_city(1) = 7: army_size(1) = 100
    CALL AssertTrue(army_may_join(1, 7), "in the city, no order, troops")
    CALL AssertTrue(NOT army_may_join(1, 8), "another city")
    army_order(1) = ORDER_BUSY
    CALL AssertTrue(NOT army_may_join(1, 7), "it has acted this month")
    army_order(1) = 9
    CALL AssertTrue(NOT army_may_join(1, 7), "it has a move")
    army_order(1) = ORDER_NONE: army_size(1) = 0
    CALL AssertTrue(NOT army_may_join(1, 7), "no troops")
END SUB

' An army is idle when it holds a city and has no order.
SUB TestArmyIsIdle
    CALL AssertTrue(NOT army_is_idle(1), "an empty slot")
    army_city(1) = 7
    CALL AssertTrue(army_is_idle(1), "in a city, no order")
    army_order(1) = 9
    CALL AssertTrue(NOT army_is_idle(1), "it has a move")
    army_order(1) = ORDER_DONE
    CALL AssertTrue(NOT army_is_idle(1), "it has acted this month")
END SUB

' The computer razes a fort it takes without a battle under realism, in the map's lower part.
SUB TestAiRazesFort
    city_y(5) = 151: city_y(6) = 150
    opt_realism = REALISM_OFF
    CALL AssertEqualInt(FALSE, ai_razes_fort(5), "not without realism")
    opt_realism = REALISM_ON
    CALL AssertEqualInt(TRUE, ai_razes_fort(5), "with realism, below line 150")
    CALL AssertEqualInt(FALSE, ai_razes_fort(6), "not at line 150 or above")
END SUB

' ------------------------------------------ the army and fleet state, by name
' Each gives -1 or 0, as the comparison it stands for, so AND and OR work on it as before.

SUB TestArmyStateByName
    army_city(1) = 0: army_order(1) = ORDER_NONE
    CALL AssertEqualInt(0, army_in_city(1), "an empty slot")
    army_city(1) = 7
    CALL AssertEqualInt(-1, army_in_city(1), "an army in city 7")
    CALL AssertEqualInt(0, army_has_move(1), "ORDER_NONE is no move")
    CALL AssertEqualInt(0, army_has_acted(1), "ORDER_NONE has not acted")
    army_order(1) = 12
    CALL AssertEqualInt(-1, army_has_move(1), "an order to city 12")
    CALL AssertEqualInt(0, army_has_acted(1), "a move to make has not acted")
    army_order(1) = ORDER_BUSY
    CALL AssertEqualInt(0, army_has_move(1), "ORDER_BUSY is no move")
    CALL AssertEqualInt(-1, army_has_acted(1), "ORDER_BUSY has acted")
    army_order(1) = ORDER_DONE
    CALL AssertEqualInt(-1, army_has_acted(1), "ORDER_DONE has acted")
END SUB

SUB TestFleetStateByName
    fleet_city(SIDE_UNION) = 0
    CALL AssertEqualInt(0, fleet_exists(SIDE_UNION), "no fleet")
    CALL AssertEqualInt(0, fleet_is_at_sea(SIDE_UNION), "no fleet is not at sea")
    fleet_city(SIDE_UNION) = 30
    CALL AssertEqualInt(-1, fleet_exists(SIDE_UNION), "a fleet off city 30")
    CALL AssertEqualInt(0, fleet_is_at_sea(SIDE_UNION), "off a city is not at sea")
    fleet_city(SIDE_UNION) = FLEET_AT_SEA
    CALL AssertEqualInt(-1, fleet_exists(SIDE_UNION), "a fleet at sea exists")
    CALL AssertEqualInt(-1, fleet_is_at_sea(SIDE_UNION), "raiding")
    CALL AssertEqualInt(0, fleet_exists(SIDE_REBEL), "the other side's is apart")
END SUB

SUB TestFleetsMeet
    fleet_city(SIDE_UNION) = 30: fleet_city(SIDE_REBEL) = 28
    CALL AssertEqualInt(0, fleets_meet, "off two cities")
    fleet_city(SIDE_REBEL) = 30
    CALL AssertEqualInt(-1, fleets_meet, "off one city")
    fleet_city(SIDE_UNION) = FLEET_AT_SEA
    CALL AssertEqualInt(0, fleets_meet, "one at sea, one off a city")
    fleet_city(SIDE_REBEL) = FLEET_AT_SEA
    CALL AssertEqualInt(-1, fleets_meet, "both at sea")
END SUB

' --------------------------------------- the fleets' small rules (phase 9)

SUB TestNavyMarkSideAndCountShips
    CALL navy_mark_side(SIDE_REBEL)
    CALL AssertEqualInt(SIDE_REBEL, city_owner(0), "city 0, no port, is the side's")
    fleet_ships$(SIDE_UNION) = "IWW": fleet_size(SIDE_UNION) = 7
    CALL navy_count_ships(SIDE_UNION)
    CALL AssertEqualInt(3, fleet_size(SIDE_UNION), "counted from the list of ships")
    CALL turn_set_navy_done(TRUE)
    CALL AssertEqualInt(TRUE, turn_navy_done, "the fleet has acted")
END SUB

SUB TestNavyHasIronclads
    opt_realism = REALISM_OFF: turn_year = 1861: turn_month = 5
    CALL AssertEqualInt(TRUE, navy_has_ironclads, "without realism: always")
    opt_realism = REALISM_ON
    CALL AssertEqualInt(FALSE, navy_has_ironclads, "with realism: not in 1861")
    turn_year = IRONCLAD_YEAR: turn_month = 1
    CALL AssertEqualInt(FALSE, navy_has_ironclads, "nor in January 1862")
    turn_month = IRONCLAD_MONTH
    CALL AssertEqualInt(TRUE, navy_has_ironclads, "from March 1862")
    turn_year = 1863: turn_month = 1
    CALL AssertEqualInt(TRUE, navy_has_ironclads, "and in every later year")
END SUB

' The ports for a new fleet are the side's sea ports without the one the enemy's fleet lies
' off. The ports to sail to are all sea ports but the fleet's own.
SUB TestNavyListsOfPorts
    DIM cities(MAX_CITIES) AS INTEGER: DIM count AS INTEGER
    city_name$(5) = "Boston": city_port_type(5) = PORT_SEA: city_owner(5) = SIDE_UNION
    city_name$(8) = "Norfolk": city_port_type(8) = PORT_SEA: city_owner(8) = SIDE_UNION
    city_name$(9) = "Mobile": city_port_type(9) = PORT_SEA: city_owner(9) = SIDE_REBEL
    city_name$(11) = "Memphis": city_port_type(11) = PORT_RIVER: city_owner(11) = SIDE_UNION
    fleet_city(SIDE_REBEL) = 8
    CALL navy_list_shipyards(SIDE_UNION, cities(), count)
    CALL AssertEqualInt(1, count, "one shipyard: not the enemy's port, the blockaded port or the river port")
    CALL AssertEqualInt(5, cities(1), "Boston")
    fleet_city(SIDE_UNION) = 5
    CALL navy_list_ports(SIDE_UNION, cities(), count)
    CALL AssertEqualInt(2, count, "two ports to sail to: every sea port but the fleet's own")
    CALL AssertEqualInt(8, cities(1), "Norfolk")
    CALL AssertEqualInt(9, cities(2), "Mobile, the enemy's")
END SUB

SUB TestNavyShipyardAndRetreatPortPredicates
    city_port_type(5) = PORT_SEA: city_owner(5) = SIDE_UNION
    city_port_type(8) = PORT_SEA: city_owner(8) = SIDE_UNION
    city_port_type(9) = PORT_SEA: city_owner(9) = SIDE_REBEL
    city_port_type(11) = PORT_RIVER: city_owner(11) = SIDE_UNION
    fleet_city(SIDE_REBEL) = 8: fleet_city(SIDE_UNION) = 5
    a = navy_is_shipyard(SIDE_UNION, 5): CALL AssertEqualInt(-1, a, "the Union's own sea port")
    a = navy_is_shipyard(SIDE_UNION, 8): CALL AssertEqualInt(0, a, "the enemy's fleet lies off it")
    a = navy_is_shipyard(SIDE_UNION, 9): CALL AssertEqualInt(0, a, "the enemy's port")
    a = navy_is_shipyard(SIDE_UNION, 11): CALL AssertEqualInt(0, a, "a river port")
    a = navy_is_retreat_port(SIDE_UNION, 5): CALL AssertEqualInt(0, a, "the fleet is in it")
    a = navy_is_retreat_port(SIDE_UNION, 8): CALL AssertEqualInt(-1, a, "another sea port of its own")
    a = navy_is_retreat_port(SIDE_UNION, 9): CALL AssertEqualInt(0, a, "not the enemy's")
    a = navy_is_retreat_port(SIDE_UNION, 11): CALL AssertEqualInt(0, a, "nor a river port")
END SUB

' A fleet of two ships or more, in port off a neutral city, can land an army; the Rebels'
' only without the Realism setting.
SUB TestNavyCanInvade
    city_owner(6) = SIDE_NONE: fleet_city(SIDE_UNION) = 6: fleet_size(SIDE_UNION) = 2
    CALL AssertEqualInt(-1, navy_can_invade(SIDE_UNION), "two ships off a neutral city")
    fleet_size(SIDE_UNION) = 1
    CALL AssertEqualInt(0, navy_can_invade(SIDE_UNION), "not with one ship")
    fleet_size(SIDE_UNION) = 2: city_owner(6) = SIDE_REBEL
    CALL AssertEqualInt(0, navy_can_invade(SIDE_UNION), "not off a city with an owner")
    fleet_city(SIDE_UNION) = FLEET_AT_SEA
    CALL AssertEqualInt(0, navy_can_invade(SIDE_UNION), "not at sea")
    city_owner(6) = SIDE_NONE: fleet_city(SIDE_REBEL) = 6: fleet_size(SIDE_REBEL) = 2
    opt_realism = REALISM_ON
    CALL AssertEqualInt(0, navy_can_invade(SIDE_REBEL), "the Rebels not under Realism")
    opt_realism = REALISM_OFF
    CALL AssertEqualInt(-1, navy_can_invade(SIDE_REBEL), "the Rebels without it")
END SUB

' Off an enemy city with an army, on a roll above .5, the computer's fleet sails on and does
' not bombard the army. The seed is the first whose first number is above .5.
SUB TestAiNavyAttackSailsFromAnArmy
    DIM action AS NavyOrder
    fleet_city(2) = 5: fleet_size(2) = 2: fleet_ships$(2) = STRING$(2, SHIP_WOODEN$)
    city_owner(5) = 1: city_army(5) = 3: army_city(3) = 5: army_size(3) = 50
    FOR seed = 1 TO 100
        RANDOMIZE USING seed
        IF RND > .5 THEN EXIT FOR
    NEXT seed
    RANDOMIZE USING seed
    action = NavyOrder.Attack: again = FALSE
    CALL ai_navy_attack(2, action, again)
    CALL AssertEqualStr(ENUMNAME$(NavyOrder.Sail), ENUMNAME$(action), "the order is Sail")
    CALL AssertEqualInt(TRUE, again, "the fleet goes on to sail")
    CALL AssertEqualInt(50, army_size(3), "the army is not bombarded")
END SUB

' The Rebel computer weighs an invasion by the enemy near the city its own fleet lies off.
' The Union's fleet at sea, city 99, stopped the game before (G50).
SUB TestAiNavyAdjustInvadesByItsOwnCity
    DIM action AS NavyOrder
    current_side = SIDE_UNION: opt_realism = REALISM_OFF
    fleet_city(SIDE_REBEL) = 6: fleet_size(SIDE_REBEL) = 2: fleet_ships$(SIDE_REBEL) = "WW"
    fleet_city(SIDE_UNION) = FLEET_AT_SEA: fleet_size(SIDE_UNION) = 1: fleet_ships$(SIDE_UNION) = "W"
    action = NavyOrder.Sail: quit = FALSE
    CALL ai_navy_adjust(SIDE_REBEL, action, quit)
    CALL AssertEqualStr(ENUMNAME$(NavyOrder.Invade), ENUMNAME$(action), "no enemy near city 6: it invades")
    city_road(6, 1) = 7: city_owner(7) = SIDE_UNION: city_army(7) = 1: army_city(1) = 7: army_size(1) = 900
    action = NavyOrder.Sail
    CALL ai_navy_adjust(SIDE_REBEL, action, quit)
    CALL AssertEqualStr(ENUMNAME$(NavyOrder.Sail), ENUMNAME$(action), "90,000 Union troops beside city 6: it does not")
END SUB

' ------------------- the tuning files (io/tuning_file.bm, io/tuning_knobs.bm)

' The knobs start at the game's own numbers, and the shipped TUNING.DAT keeps them all.
' tests/test_tuning.py checks that the shipped file names every knob.
SUB TestTuningShippedFileKeepsTheDefaults
    CALL AssertEqualInt(200, cost_fort, "a default, set when the program starts")
    CALL AssertTrue(defense_per_size# = .013, "a fraction's default")
    CALL AssertEqualStr("", tuning_changes$, "every knob starts at its default")
    CALL tuning_read(_STARTDIR$ + "/../scenarios/TUNING.DAT")
    CALL AssertEqualStr("", tuning_error$, "the shipped file reads")
    CALL AssertEqualStr("", tuning_changes$, "and leaves every knob at its default")
END SUB

' A file sets the knobs it names, with a comment after a value, on top of the knobs as they
' are. tuning_changes$ lists them, and tuning_apply_list sets them again from that list.
SUB TestTuningFileSetsItsKnobs
    CHDIR TestTempDir$
    f = FREEFILE: OPEN "t.dat" FOR OUTPUT AS #f
    PRINT #f, "; a comment": PRINT #f, "cost_fort = 150   ; cheaper forts": PRINT #f, ""
    PRINT #f, "UNION_BONUS_PER_BALANCE=90": PRINT #f, "defense_per_size = .02"
    CLOSE #f
    CALL tuning_read("t.dat")
    CALL AssertEqualStr("", tuning_error$, "read")
    CALL AssertEqualInt(150, cost_fort, "set, with a comment after it")
    CALL AssertEqualInt(90, union_bonus_per_balance, "a name in capitals, no spaces")
    CALL AssertTrue(defense_per_size# = .02, "a fraction")
    CALL AssertEqualInt(100, cost_ship, "not named: the default")
    CALL AssertEqualStr("cost_fort=150;union_bonus_per_balance=90;defense_per_size=.02;", tuning_changes$, "the changes")
    f = FREEFILE: OPEN "more.dat" FOR OUTPUT AS #f: PRINT #f, "cost_ship = 80": CLOSE #f
    CALL tuning_read("more.dat")
    CALL AssertEqualInt(80, cost_ship, "a second file counts on top")
    CALL AssertEqualInt(150, cost_fort, "and keeps what the first set")
    CALL tuning_read("none.dat")
    CALL AssertEqualStr("", tuning_error$, "no file is no error")
    list$ = tuning_changes$
    CALL tuning_defaults()
    CALL AssertEqualInt(200, cost_fort, "back at the defaults")
    CALL tuning_apply_list(list$ + "gone_knob=5;")
    CALL AssertEqualStr(list$, tuning_changes$, "the list sets them again; a knob that is gone is passed over")
END SUB

' A name the game does not know, a value that is not a number or is outside the knob's range,
' and a fraction for a whole number each stop the reading.
SUB TestTuningFileRefusesBadLines
    CHDIR TestTempDir$
    f = FREEFILE: OPEN "bad.dat" FOR OUTPUT AS #f: PRINT #f, "cost_fort = 150": PRINT #f, "fort_cost = 9": CLOSE #f
    CALL tuning_read("bad.dat")
    CALL AssertEqualStr("bad.dat, line 2: unknown knob: fort_cost", tuning_error$, "an unknown name")
    f = FREEFILE: OPEN "bad.dat" FOR OUTPUT AS #f: PRINT #f, "cost_fort = cheap": CLOSE #f
    CALL tuning_read("bad.dat")
    CALL AssertEqualStr("bad.dat, line 1: cost_fort needs a number", tuning_error$, "not a number")
    f = FREEFILE: OPEN "bad.dat" FOR OUTPUT AS #f: PRINT #f, "cost_fort = -5": CLOSE #f
    CALL tuning_read("bad.dat")
    CALL AssertEqualStr("bad.dat, line 1: cost_fort must be from 0 to 19999", tuning_error$, "below its least")
    f = FREEFILE: OPEN "bad.dat" FOR OUTPUT AS #f: PRINT #f, "cost_fort = 1.5": CLOSE #f
    CALL tuning_read("bad.dat")
    CALL AssertEqualStr("bad.dat, line 1: cost_fort needs a whole number", tuning_error$, "a fraction")
    CALL AssertEqualInt(150, cost_fort, "a refused value leaves the knob as the first file set it")
    f = FREEFILE: OPEN "bad.dat" FOR OUTPUT AS #f: PRINT #f, "; a comment": PRINT #f, "cost_fort 150 ; = in the comment": CLOSE #f
    CALL tuning_read("bad.dat")
    CALL AssertEqualStr("bad.dat, line 2: the line has no =", tuning_error$, "an = only in the comment does not count")
END SUB

' Tabs around a name, a value or a comment count as spaces.
SUB TestTuningFileTakesTabs
    CHDIR TestTempDir$
    CALL tuning_defaults()
    tuning_error$ = ""
    f = FREEFILE: OPEN "tabs.dat" FOR OUTPUT AS #f
    PRINT #f, CHR$(9) + "cost_fort" + CHR$(9) + "=" + CHR$(9) + "150" + CHR$(9) + "; cheaper forts"
    PRINT #f, CHR$(9) + "; a comment after a tab"
    CLOSE #f
    CALL tuning_read("tabs.dat")
    CALL AssertEqualStr("", tuning_error$, "read")
    CALL AssertEqualInt(150, cost_fort, "set, with tabs around the name and the value")
END SUB

' A file saved as "UTF-8 with BOM" reads, with a comment or a knob on its first line.
SUB TestTuningFileTakesAByteOrderMark
    CHDIR TestTempDir$
    CALL tuning_defaults()
    tuning_error$ = ""
    f = FREEFILE: OPEN "bom.dat" FOR OUTPUT AS #f
    PRINT #f, CHR$(239) + CHR$(187) + CHR$(191) + "; a comment": PRINT #f, "cost_fort = 150"
    CLOSE #f
    CALL tuning_read("bom.dat")
    CALL AssertEqualStr("", tuning_error$, "a comment after the mark")
    CALL AssertEqualInt(150, cost_fort, "and the lines after it")
    f = FREEFILE: OPEN "bom.dat" FOR OUTPUT AS #f
    PRINT #f, CHR$(239) + CHR$(187) + CHR$(191) + "cost_ship = 80"
    CLOSE #f
    CALL tuning_read("bom.dat")
    CALL AssertEqualStr("", tuning_error$, "a knob after the mark")
    CALL AssertEqualInt(80, cost_ship, "the knob is set")
END SUB

' A new game reads scenarios/TUNING.DAT and then the scenario's own, on top.
SUB TestTuningOfAScenario
    CHDIR TestTempDir$
    MKDIR "scenarios": MKDIR "scenarios/test"
    scenario_folder$(0) = "test"
    f = FREEFILE: OPEN "scenarios/TUNING.DAT" FOR OUTPUT AS #f: PRINT #f, "cost_fort = 150": PRINT #f, "cost_ship = 80": CLOSE #f
    f = FREEFILE: OPEN "scenarios/test/TUNING.DAT" FOR OUTPUT AS #f: PRINT #f, "cost_fort = 300": CLOSE #f
    cost_recruit = 5
    CALL load_tuning()
    CALL AssertEqualStr("", tuning_error$, "read")
    CALL AssertEqualInt(100, cost_recruit, "a knob no file names goes back to its default")
    CALL AssertEqualInt(80, cost_ship, "from scenarios/TUNING.DAT")
    CALL AssertEqualInt(300, cost_fort, "the scenario's file counts on top")
END SUB

' Writes themes/THEMES.LST with two themes, "first" and "second", and the THEME.DAT of the second
' as text$, its lines parted by "|". The list is read again by the next load_theme. The default
' font, graphics/TERMINUS.TTF, and the second theme's MINE.TTF are empty files: the reader checks
' only that a font is there.
SUB WriteTestThemes (text$)
    CHDIR TestTempDir$
    IF NOT _DIREXISTS("themes") THEN MKDIR "themes"
    IF NOT _DIREXISTS("themes/first") THEN MKDIR "themes/first"
    IF NOT _DIREXISTS("themes/second") THEN MKDIR "themes/second"
    IF NOT _DIREXISTS("graphics") THEN MKDIR "graphics"
    f = FREEFILE: OPEN "graphics/TERMINUS.TTF" FOR OUTPUT AS #f: CLOSE #f
    f = FREEFILE: OPEN "themes/second/MINE.TTF" FOR OUTPUT AS #f: CLOSE #f
    f = FREEFILE: OPEN "themes/THEMES.LST" FOR OUTPUT AS #f
    WRITE #f, "first", "First": WRITE #f, "second", "Second"
    CLOSE #f
    rest$ = text$
    f = FREEFILE: OPEN "themes/second/THEME.DAT" FOR OUTPUT AS #f
    DO WHILE rest$ <> ""
        PRINT #f, text_take_item$(rest$, "|")
    LOOP
    CLOSE #f
    theme_count = 0
END SUB

' A theme's file sets its values on top of the defaults; a comment and spaces do not count, and a
' theme with no file has the defaults.
SUB TestThemeReadSetsItsValues
    CALL WriteTestThemes("; a comment|  city_names = STROKES ; the capitals||font = MINE.TTF")
    opt_theme$ = "second"
    CALL load_theme()
    CALL AssertEqualStr("", theme_error$, "read")
    CALL AssertEqualInt(2, theme_now, "the theme CWS.CFG names")
    CALL AssertEqualInt(THEME_CITY_NAMES_STROKES, theme_city_names, "a word, whatever its case")
    CALL AssertEqualStr("MINE.TTF", theme_font$, "a file's name keeps its case")
    CALL AssertEqualStr("themes/second/MINE.TTF", theme_file$(theme_font$), "a file of the theme's folder")
    CALL AssertTrue(theme_change(1), "the first theme has no file")
    CALL AssertEqualInt(THEME_CITY_NAMES_PRINTED, theme_city_names, "so it has the defaults")
    CALL AssertEqualStr("TERMINUS.TTF", theme_font$, "the font too")
END SUB

' CWS.CFG's theme is looked up in the list whatever its case; a theme the list does not hold, and
' a CWS.CFG from before themes, give the list's first theme.
SUB TestLoadThemeFallsBackToTheFirst
    CALL WriteTestThemes("")
    opt_theme$ = "SECOND": CALL load_theme()
    CALL AssertEqualInt(2, theme_now, "whatever its case")
    opt_theme$ = "gone": CALL load_theme()
    CALL AssertEqualStr("", theme_error$, "not an error")
    CALL AssertEqualInt(1, theme_now, "a theme that is gone")
    opt_theme$ = "": CALL load_theme()
    CALL AssertEqualInt(1, theme_now, "no theme named")
    CALL AssertEqualInt(2, theme_count, "the two themes of the list")
    CALL AssertEqualStr("Second", theme_title$(2), "with their names")
END SUB

' Without themes/THEMES.LST, or with one that names no theme, the game cannot start.
SUB TestThemeListMissingOrEmpty
    CHDIR TestTempDir$
    CALL load_theme()
    CALL AssertEqualStr("The list of themes themes/THEMES.LST is missing.", theme_error$, "missing")
    MKDIR "themes"
    f = FREEFILE: OPEN "themes/THEMES.LST" FOR OUTPUT AS #f: PRINT #f, "": CLOSE #f
    CALL load_theme()
    CALL AssertEqualStr("The list of themes themes/THEMES.LST names no theme.", theme_error$, "empty")
END SUB

' A line of THEMES.LST is a folder and a name, each in quotes or not; blank lines do not count.
SUB TestThemeListReadsEachLine
    CHDIR TestTempDir$
    MKDIR "themes"
    f = FREEFILE: OPEN "themes/THEMES.LST" FOR OUTPUT AS #f
    PRINT #f, CHR$(34) + "modern" + CHR$(34) + ", " + CHR$(34) + "Modern" + CHR$(34)
    PRINT #f, ""
    PRINT #f, "  plain ,  Plain Look  "
    CLOSE #f
    CALL load_theme_list()
    CALL AssertEqualInt(2, theme_count, "two themes")
    CALL AssertEqualStr("modern", theme_folder$(1), "a folder in quotes")
    CALL AssertEqualStr("Modern", theme_title$(1), "a name in quotes")
    CALL AssertEqualStr("plain", theme_folder$(2), "a folder without")
    CALL AssertEqualStr("Plain Look", theme_title$(2), "a name without")
END SUB

' A line the reader cannot take names the file and the line and says why.
SUB TestThemeReadErrors
    CALL WriteTestThemes("font = MINE.TTF|colour_land = 2")
    opt_theme$ = "second": CALL load_theme()
    CALL AssertEqualStr("themes/second/THEME.DAT, line 2: unknown name: colour_land", theme_error$, "an unknown name")
    CALL WriteTestThemes("city_names strokes")
    CALL load_theme()
    CALL AssertEqualStr("themes/second/THEME.DAT, line 1: the line has no =", theme_error$, "no =")
    CALL WriteTestThemes("city_names =")
    CALL load_theme()
    CALL AssertEqualStr("themes/second/THEME.DAT, line 1: city_names needs a value", theme_error$, "no value")
    CALL WriteTestThemes("city_names = round")
    CALL load_theme()
    CALL AssertEqualStr("themes/second/THEME.DAT, line 1: city_names must be one of: printed, strokes", theme_error$, "not one of the words")
    CALL WriteTestThemes("font = fonts/MINE.TTF")
    CALL load_theme()
    CALL AssertEqualStr("themes/second/THEME.DAT, line 1: font names a file in the theme's folder or in graphics/, without a folder", theme_error$, "a folder")
END SUB

' A font file is looked for in the theme's folder, then in graphics/; one in neither is an error.
SUB TestThemeFontIsLookedForInTwoFolders
    CALL WriteTestThemes("font = NONE.TTF")
    opt_theme$ = "second": CALL load_theme()
    CALL AssertEqualStr("The font NONE.TTF of the theme second is in neither themes/second/ nor graphics/.", theme_error$, "in neither")
    CALL WriteTestThemes("font = MINE.TTF")
    CALL load_theme()
    CALL AssertEqualStr("themes/second/MINE.TTF", theme_font_file$, "in the theme's folder")
    CALL WriteTestThemes("")
    CALL load_theme()
    CALL AssertEqualStr("graphics/TERMINUS.TTF", theme_font_file$, "else in graphics/")
END SUB

' A picture in the theme's folder takes the place of the one of the same name in graphics/.
SUB TestGraphicFileTakesTheThemesOwn
    CALL WriteTestThemes("")
    f = FREEFILE: OPEN "themes/second/MTN.PNG" FOR OUTPUT AS #f: CLOSE #f
    opt_theme$ = "second": CALL load_theme()
    CALL AssertEqualStr("themes/second/MTN.PNG", graphic_file$("MTN.PNG"), "the theme's own")
    CALL AssertEqualStr("graphics/FACE1.PNG", graphic_file$("FACE1.PNG"), "one it does not have")
    CALL AssertTrue(theme_change(1), "the first theme")
    CALL AssertEqualStr("graphics/MTN.PNG", graphic_file$("MTN.PNG"), "has none of its own")
END SUB

' A theme whose file cannot be read is not used: the theme in use stays, with its values.
SUB TestThemeChangeKeepsTheThemeOnAnError
    CALL WriteTestThemes("city_names = strokes|font = a/b")
    opt_theme$ = "first": CALL load_theme()
    CALL AssertTrue(NOT theme_change(2), "refused")
    CALL AssertEqualInt(1, theme_now, "the first theme stays")
    CALL AssertEqualInt(THEME_CITY_NAMES_PRINTED, theme_city_names, "with its values, not those read before the error")
    CALL AssertEqualStr("themes/second/THEME.DAT, line 2: font names a file in the theme's folder or in graphics/, without a folder", theme_error$, "and why")
END SUB

' A color is a number from 0 to 15 or a color's name, whatever its case.
SUB TestThemeColor
    why$ = ""
    CALL AssertEqualInt(10, theme_color("x", "10", why$), "a number")
    CALL AssertEqualInt(10, theme_color("x", "Light Green", why$), "a name")
    CALL AssertEqualInt(8, theme_color("x", "dark gray", why$), "a name of two words")
    CALL AssertEqualInt(0, theme_color("x", "black", why$), "black")
    CALL AssertEqualStr("", why$, "all of them colors")
    n = theme_color("x", "16", why$)
    CALL AssertEqualStr("x must be a color: a number from 0 to 15, or a color's name", why$, "16")
    why$ = "": n = theme_color("x", "2.5", why$)
    CALL AssertTrue(why$ <> "", "a fraction")
    why$ = "": n = theme_color("x", "light  green", why$)
    CALL AssertTrue(why$ <> "", "two spaces")
    FOR n = 0 TO 15
        why$ = ""
        CALL AssertEqualInt(n, theme_color("x", theme_color_name$(n), why$), "each color's name: " + theme_color_name$(n))
    NEXT n
END SUB

' A red, green and blue is six hexadecimal digits, whatever their case.
SUB TestThemeRgb
    why$ = ""
    CALL AssertTrue(theme_rgb&("x", "ff8000", why$) = &HFF8000&, "orange")
    CALL AssertTrue(theme_rgb&("x", "FFFFFF", why$) = &HFFFFFF&, "white, in capitals")
    CALL AssertTrue(theme_rgb&("x", "000000", why$) = 0, "black")
    CALL AssertEqualStr("", why$, "all of them colors")
    c& = theme_rgb&("x", "blue", why$)
    CALL AssertEqualStr("x must be six hexadecimal digits of red, green and blue, as ff8000", why$, "a name")
    why$ = "": c& = theme_rgb&("x", "fff", why$)
    CALL AssertTrue(why$ <> "", "three digits")
    why$ = "": c& = theme_rgb&("x", "00g000", why$)
    CALL AssertTrue(why$ <> "", "a g")
END SUB

' A theme that sets one color of the palette changes that color only, and the screen takes the
' palette: an image of SCREEN 12 gets the theme's 16 colors.
SUB TestThemePaletteSetsOneColor
    DIM image AS LONG
    CALL WriteTestThemes("palette_2 = 004000")
    opt_theme$ = "second"
    CALL load_theme()
    CALL AssertEqualStr("", theme_error$, "read")
    CALL AssertTrue(theme_palette_2& = &H004000&, "the green it sets")
    CALL AssertTrue(theme_palette_1& = &H0000AA&, "blue as in SCREEN 12")
    CALL AssertTrue(theme_palette_15& = &HFFFFFF&, "white as in SCREEN 12")
    image = _NEWIMAGE(64, 48, 12)
    CALL theme_apply_palette(image)
    CALL AssertTrue(_PALETTECOLOR(2, image) = &HFF004000~&, "the image's green")
    CALL AssertTrue(_PALETTECOLOR(6, image) = &HFFAA5500~&, "the image's brown")
    _FREEIMAGE image
    CALL WriteTestThemes("palette_1 = blue")
    CALL load_theme()
    CALL AssertTrue(INSTR(theme_error$, "palette_1 must be six hexadecimal digits") > 0, "a name is refused")
    CALL AssertTrue(theme_palette_1& = &H0000AA&, "and the palette stays SCREEN 12's")
END SUB

' A theme's roles reach the code that colors with them: a side's color by name, a panel by number;
' a role out of range refuses the theme.
SUB TestThemeRolesColorTheSides
    CALL WriteTestThemes("union = light green|rebel_panel = 4")
    opt_theme$ = "second"
    CALL load_theme()
    CALL AssertEqualStr("", theme_error$, "read")
    CALL AssertEqualInt(COLOR_LIGHT_GREEN, side_color_of(SIDE_UNION), "the Union's color, by name")
    CALL AssertEqualInt(COLOR_GRAY, side_color_of(SIDE_REBEL), "the Rebels' color as in modern")
    CALL AssertEqualInt(COLOR_RED, side_panel_color(SIDE_REBEL), "the Rebels' panel, by number")
    CALL AssertEqualInt(COLOR_BLUE, side_panel_color(SIDE_UNION), "the Union's panel as in modern")
    CALL WriteTestThemes("menu_pick = 16")
    CALL load_theme()
    CALL AssertTrue(INSTR(theme_error$, "menu_pick must be a color") > 0, "16 is refused")
    CALL AssertEqualInt(COLOR_CYAN, theme_menu_pick, "and the role keeps modern's color")
END SUB

' The Union computer's bonus comes from its knobs.
SUB TestUnionBonusFromItsKnobs
    opt_difficulty = 4: opt_players = 1: opt_realism = 0
    union_bonus_per_balance = 100
    CALL set_union_advantage()
    CALL AssertEqualInt(400, union_income_bonus, "100 per step of Balance")
    opt_realism = 1: union_bonus_realism_share# = .5
    CALL set_union_advantage()
    CALL AssertEqualInt(200, union_income_bonus, "half kept with Realism")
END SUB

' The rules between knobs are checked when all the files are read, and the ranges keep the game's
' INTEGER arithmetic from wrapping.
SUB TestTuningRulesBetweenKnobs
    CALL AssertEqualStr("", tuning_relations$, "the defaults keep every rule")
    huge_army_size = 200
    CALL AssertEqualStr("huge_army_size must be above large_army_size", tuning_relations$, "an order broken")
    CALL tuning_defaults()
    new_army_supply_spread = 6
    CALL AssertEqualStr("new_army_supply, new_army_supply_spread and union_new_army_supply may add up to 10 at most", tuning_relations$, "a sum too large")
    CALL tuning_defaults()
    min_detach_size = 2: detach_share# = .99
    CALL AssertEqualStr("min_detach_size times 1 minus detach_share must be 1 or more", tuning_relations$, "an army of 2 at .99 would keep no troops")
    CALL tuning_defaults()
    CHDIR TestTempDir$
    f = FREEFILE: OPEN "big.dat" FOR OUTPUT AS #f: PRINT #f, "cost_ship = 6000": CLOSE #f
    CALL tuning_read("big.dat")
    CALL AssertEqualStr("big.dat, line 1: cost_ship must be from 0 to 5000", tuning_error$, "a ship's price is kept from overflowing an ironclad's")
END SUB

' With Realism, a defender's strength is at most defense_most_realism.
SUB TestBattleRealismDefenseCap
    DIM attack_steps(7) AS INTEGER: DIM defend_steps(8) AS INTEGER
    rule_strength_cap = 30: current_side = 1: opt_difficulty = 3: opt_realism = 1
    army_size(1) = 1000: army_size(21) = 1000: army_supply(1) = 5: army_supply(21) = 5
    CALL battle_strengths(1, 21, attack_steps(), defend_steps())
    CALL AssertEqualInt(20, defend_steps(1), ".02 * 1000 + 2 is 22: at most 20")
END SUB

' CWS.CFG's Realism is made off or on: below off is off, and above on is on (G60).
SUB TestConfigReadClampsRealism
    CHDIR TestTempDir$
    opt_realism = -1
    CALL config_write(SIDE_UNION)
    CALL config_read(side)
    CALL AssertEqualInt(REALISM_OFF, opt_realism, "-1 is off")
    opt_realism = 2
    CALL config_write(SIDE_UNION)
    CALL config_read(side)
    CALL AssertEqualInt(REALISM_ON, opt_realism, "2 is on")
    opt_realism = REALISM_ON
    CALL config_write(SIDE_UNION)
    CALL config_read(side)
    CALL AssertEqualInt(REALISM_ON, opt_realism, "on stays")
END SUB

' CWS.CFG's History is off or on. Any value but 0 is on: some places asked for 1 and others
' for more than 0, so 2 was on for some and off for others.
SUB TestConfigReadClampsHistory
    CHDIR TestTempDir$
    opt_history = 2
    CALL config_write(SIDE_UNION)
    CALL config_read(side)
    CALL AssertEqualInt(HISTORY_ON, opt_history, "2 is on")
    opt_history = -1
    CALL config_write(SIDE_UNION)
    CALL config_read(side)
    CALL AssertEqualInt(HISTORY_ON, opt_history, "-1 is on")
    opt_history = HISTORY_OFF
    CALL config_write(SIDE_UNION)
    CALL config_read(side)
    CALL AssertEqualInt(HISTORY_OFF, opt_history, "off stays")
END SUB

' CWS.CFG's settings are made values the game sets: a scale is held to its ends, and a
' choice the menus do not offer becomes the default (G62). The values the menus offer stay.
SUB TestConfigReadMakesSettingsValid
    CHDIR TestTempDir$
    opt_graphics = -1: opt_sound = -1: opt_difficulty = 0: opt_players = 0: opt_pause! = 0
    opt_event_balance = 1: train_capacity(SIDE_UNION) = -5: train_capacity(SIDE_REBEL) = -5
    opt_winter_campaigns = -1: opt_ai_aggression = -1
    CALL config_write(SIDE_NONE)
    CALL config_read(side)
    CALL AssertEqualInt(SIDE_UNION, side, "no side: the Union")
    CALL AssertEqualInt(GRAPHICS_OFF, opt_graphics, "Graphics below 0: off")
    CALL AssertEqualInt(SOUND_OFF, opt_sound, "Sound below 0: off")
    CALL AssertEqualInt(DIFFICULTY_LOWEST, opt_difficulty, "Balance below 1: 1")
    CALL AssertEqualInt(PLAYERS_ONE, opt_players, "0 players: one")
    CALL AssertTrue(opt_pause! = SPEED_NORMAL, "a speed below 1: Normal")
    CALL AssertEqualInt(EVENTS_NEUTRAL, opt_event_balance, "events at 1: neutral")
    CALL AssertEqualInt(0, train_capacity(SIDE_UNION), "the Union's railroad: at least 0")
    CALL AssertEqualInt(0, train_capacity(SIDE_REBEL), "the Rebels' railroad: at least 0")
    CALL AssertEqualInt(1, opt_winter_campaigns, "January campaigns at -1: allowed")
    CALL AssertEqualInt(AGGRESSION_LOWEST, opt_ai_aggression, "Aggression below 0: 0")

    opt_graphics = 9: opt_sound = 9: opt_difficulty = 9: opt_players = 3: opt_pause! = 5
    opt_event_balance = 9: opt_winter_campaigns = 2: opt_ai_aggression = 9
    CALL config_write(3)
    CALL config_read(side)
    CALL AssertEqualInt(SIDE_UNION, side, "side 3: the Union")
    CALL AssertEqualInt(GRAPHICS_FULL, opt_graphics, "Graphics above 3: full")
    CALL AssertEqualInt(SOUND_MUSIC, opt_sound, "Sound above 2: music")
    CALL AssertEqualInt(DIFFICULTY_HIGHEST, opt_difficulty, "Balance above 5: 5")
    CALL AssertEqualInt(PLAYERS_ONE, opt_players, "3 players: one")
    CALL AssertTrue(opt_pause! = SPEED_NORMAL, "a speed no menu row gives: Normal")
    CALL AssertEqualInt(EVENTS_NEUTRAL, opt_event_balance, "events at 9: neutral")
    CALL AssertEqualInt(1, opt_winter_campaigns, "January campaigns at 2: allowed")
    CALL AssertEqualInt(AGGRESSION_HIGHEST, opt_ai_aggression, "Aggression above 5: 5")

    opt_graphics = GRAPHICS_NAMES: opt_sound = SOUND_EFFECTS: opt_difficulty = 4: opt_players = PLAYERS_TWO
    opt_pause! = 8: opt_event_balance = 0: train_capacity(SIDE_UNION) = 600: train_capacity(SIDE_REBEL) = 300
    opt_winter_campaigns = 0: opt_ai_aggression = 3
    CALL config_write(SIDE_REBEL)
    CALL config_read(side)
    CALL AssertEqualInt(SIDE_REBEL, side, "the Rebels stay")
    CALL AssertEqualInt(GRAPHICS_NAMES, opt_graphics, "Graphics stays")
    CALL AssertEqualInt(SOUND_EFFECTS, opt_sound, "Sound stays")
    CALL AssertEqualInt(4, opt_difficulty, "Balance stays")
    CALL AssertEqualInt(PLAYERS_TWO, opt_players, "two players stay")
    CALL AssertTrue(opt_pause! = 8, "Very Slow stays")
    CALL AssertEqualInt(0, opt_event_balance, "events off stay off")
    CALL AssertEqualInt(600, train_capacity(SIDE_UNION), "the Union's railroad stays")
    CALL AssertEqualInt(300, train_capacity(SIDE_REBEL), "the Rebels' railroad stays")
    CALL AssertEqualInt(0, opt_winter_campaigns, "no January campaigns stays")
    CALL AssertEqualInt(3, opt_ai_aggression, "Aggression stays")
END SUB

' Every value the Utility menus set comes back from CWS.CFG as it was, and on the same menu row.
' A menu that offered a new value without config_read's knowing it would fail here.
SUB TestConfigReadKeepsWhatTheMenusSet
    DIM row AS INTEGER
    DIM pause_set!
    DIM value AS INTEGER
    CHDIR TestTempDir$
    FOR row = 1 TO DISPLAY_SPEED_ROWS
        CALL option_set_display_speed(row)
        pause_set! = opt_pause!
        CALL config_write(SIDE_UNION)
        CALL config_read(side)
        CALL AssertTrue(opt_pause! = pause_set!, "the display speed of row" + STR$(row) + ":" + STR$(opt_pause!))
        CALL AssertEqualInt(row, option_display_row, "the display speed's row")
    NEXT row
    FOR row = 1 TO EVENT_BALANCE_ROWS
        CALL option_set_event_balance(row)
        value = opt_event_balance
        CALL config_write(SIDE_UNION)
        CALL config_read(side)
        CALL AssertEqualInt(value, opt_event_balance, "the events of row" + STR$(row))
        CALL AssertEqualInt(row, option_event_balance_row, "the events' row")
    NEXT row
    FOR row = DIFFICULTY_LOWEST TO DIFFICULTY_HIGHEST
        CALL option_set_balance(row)
        CALL config_write(SIDE_UNION)
        CALL config_read(side)
        CALL AssertEqualInt(row, opt_difficulty, "Balance")
    NEXT row
    opt_ai_aggression = AGGRESSION_HIGHEST
    FOR row = AGGRESSION_LOWEST TO AGGRESSION_HIGHEST
        CALL option_next_aggression()
        value = opt_ai_aggression
        CALL config_write(SIDE_UNION)
        CALL config_read(side)
        CALL AssertEqualInt(value, opt_ai_aggression, "Aggression")
    NEXT row
    CALL AssertEqualInt(AGGRESSION_HIGHEST, opt_ai_aggression, "a step for each level ends on the highest again")
END SUB

' config_write writes CONFIG_FIELDS fields, and the battle totals of all games from field
' CONFIG_TOTALS_FIELD on, where config_write_totals puts them.
SUB TestConfigLayoutMatchesConfigWrite
    DIM field$(CONFIG_FIELDS)
    DIM item AS INTEGER
    DIM f AS INTEGER
    CHDIR TestTempDir$
    all_battles_won&(SIDE_UNION) = 11: all_battles_won&(SIDE_REBEL) = 22
    all_casualties&(SIDE_UNION) = 33: all_casualties&(SIDE_REBEL) = 44
    opt_theme$ = "original"
    opt_autosave = FALSE
    CALL config_write(SIDE_UNION)
    f = FREEFILE
    OPEN SETTINGS_FILE FOR INPUT AS #f
    FOR item = 1 TO CONFIG_FIELDS
        INPUT #f, field$(item)
    NEXT item
    CALL AssertTrue(EOF(f), "no field after the last")
    CLOSE #f
    CALL AssertEqualStr("11", field$(CONFIG_TOTALS_FIELD), "the Union's battles won")
    CALL AssertEqualStr("22", field$(CONFIG_TOTALS_FIELD + 1), "the Rebels'")
    CALL AssertEqualStr("33", field$(CONFIG_TOTALS_FIELD + 2), "the Union's losses")
    CALL AssertEqualStr("44", field$(CONFIG_TOTALS_FIELD + 3), "the Rebels'")
    CALL AssertEqualStr("original", field$(CONFIG_THEME_FIELD), "the theme")
    CALL AssertEqualStr("0", field$(CONFIG_AUTOSAVE_FIELD), "Autosave off")
END SUB

' CWS.CFG keeps Autosave after the theme's field. A file without the field has Autosave on, the
' default. Autosave in the Files menu writes the field at once; a file without a theme gets an
' empty one before it. Save and New Game keep it while it is off.
SUB TestConfigKeepsAutosave
    CHDIR TestTempDir$
    opt_theme$ = "": opt_autosave = TRUE
    CALL config_write(SIDE_UNION)
    f = FREEFILE: OPEN SETTINGS_FILE FOR INPUT AS #f: LINE INPUT #f, text$: CLOSE #f
    opt_autosave = FALSE: CALL config_read(side)
    CALL AssertEqualInt(TRUE, opt_autosave, "a file without the field has it on")
    opt_autosave = FALSE: CALL config_write_autosave()
    f = FREEFILE: OPEN SETTINGS_FILE FOR INPUT AS #f: LINE INPUT #f, after$: CLOSE #f
    CALL AssertEqualStr(text$ + "," + CHR$(34) + CHR$(34) + ",0", after$, "the menu adds it after an empty theme")
    opt_autosave = TRUE: CALL config_read(side)
    CALL AssertEqualInt(FALSE, opt_autosave, "and it is read")
    CALL AssertEqualStr("", opt_theme$, "with no theme")
    opt_theme$ = "modern": CALL config_write_theme()
    opt_autosave = TRUE: CALL config_read(side)
    CALL AssertEqualInt(FALSE, opt_autosave, "the Theme menu keeps it")
    CALL AssertEqualStr("modern", opt_theme$, "beside the theme")
    CALL config_write(SIDE_REBEL)
    opt_autosave = TRUE: CALL config_read(side)
    CALL AssertEqualInt(FALSE, opt_autosave, "Save and New Game keep it")
    opt_autosave = TRUE: CALL config_write_autosave()
    opt_autosave = FALSE: CALL config_read(side)
    CALL AssertEqualInt(TRUE, opt_autosave, "turned on again")
END SUB

' CWS.CFG keeps the theme's folder as its last field, in quotes, once a theme is named. Without
' one, and with Autosave on, it has the 17 fields of a file from before themes, and that file
' gives no theme.
SUB TestConfigKeepsTheTheme
    CHDIR TestTempDir$
    opt_autosave = TRUE
    opt_theme$ = ""
    CALL config_write(SIDE_UNION)
    f = FREEFILE: OPEN SETTINGS_FILE FOR INPUT AS #f: LINE INPUT #f, text$: CLOSE #f
    CALL AssertEqualStr("1,", LEFT$(text$, 2), "a file of 17 fields")
    CALL AssertTrue(RIGHT$(text$, 1) <> CHR$(34), "with no theme")
    opt_theme$ = "kept": CALL config_read(side)
    CALL AssertEqualStr("", opt_theme$, "a file from before themes gives none")
    opt_theme$ = "original": CALL config_write_theme()
    f = FREEFILE: OPEN SETTINGS_FILE FOR INPUT AS #f: LINE INPUT #f, after$: CLOSE #f
    CALL AssertEqualStr(text$ + "," + CHR$(34) + "original" + CHR$(34), after$, "the Theme menu adds it to the file as it was")
    opt_theme$ = "": CALL config_read(side)
    CALL AssertEqualStr("original", opt_theme$, "and it is read")
    all_battles_won&(SIDE_UNION) = 9
    CALL config_write_totals()
    opt_theme$ = "": CALL config_read(side)
    CALL AssertEqualStr("original", opt_theme$, "the battle totals keep it")
    CALL AssertTrue(all_battles_won&(SIDE_UNION) = 9, "with the totals")
    opt_theme$ = "modern": CALL config_write(SIDE_REBEL)
    opt_theme$ = "": CALL config_read(side)
    CALL AssertEqualStr("modern", opt_theme$, "Save and New Game write it")
    CALL AssertEqualInt(SIDE_REBEL, side, "with the settings")
END SUB

' The game's files take their numbers from FREEFILE, so a file held open as #1 or #2 does not
' stop them. A fixed number would stop the program with "File already open".
SUB TestFilesOpenWhileOthersAreOpen
    DIM hall_name$(2, HALL_OF_FAME_PLACES): DIM hall_score(2, HALL_OF_FAME_PLACES)
    DIM side AS INTEGER
    CHDIR TestTempDir$
    OPEN "held1.txt" FOR OUTPUT AS #1
    OPEN "held2.txt" FOR OUTPUT AS #2
    all_battles_won&(SIDE_UNION) = 7
    CALL config_write(SIDE_REBEL)
    all_battles_won&(SIDE_UNION) = 0
    CALL config_read(side)
    CALL AssertEqualInt(SIDE_REBEL, side, "cws.cfg written and read")
    CALL AssertTrue(all_battles_won&(SIDE_UNION) = 7, "with its totals")
    hall_name$(SIDE_UNION, 1) = "Grant": hall_score(SIDE_UNION, 1) = 350
    CALL hall_of_fame_save(hall_name$(), hall_score())
    hall_name$(SIDE_UNION, 1) = ""
    CALL hall_of_fame_load(hall_name$(), hall_score())
    CALL AssertEqualStr("Grant", hall_name$(SIDE_UNION, 1), "the Hall of Fame written and read")
    IF _FILEEXISTS(HISTORY_FILE) THEN KILL HISTORY_FILE
    CALL history_start()
    CALL AssertTrue(_FILEEXISTS(HISTORY_FILE), "the history file started")
    CLOSE #1, #2
    KILL "held1.txt": KILL "held2.txt": KILL HALL_OF_FAME_FILE: KILL HISTORY_FILE
END SUB

' Each side loses at most a number of times the other's losses. With both knobs at 1, the side
' that would lose more loses as much as the other.
SUB TestBattleLossCaps
    RANDOMIZE 1
    attacker_loss_most_times = 1: defender_loss_most_times = 1
    army_size(1) = 500: army_size(21) = 500: army_city(21) = 5
    rule_attack_loss = 50: rule_defend_loss = 1
    CALL battle_losses(1, 21, 1, killa, killd)
    CALL AssertTrue(killa > 1, "the attacker loses some:" + STR$(killa))
    CALL AssertEqualInt(killd, killa, "the attacker's losses cut to the defender's")
    rule_attack_loss = 1: rule_defend_loss = 50
    CALL battle_losses(1, 21, 1, killa, killd)
    CALL AssertTrue(killd > 1, "the defender loses some:" + STR$(killd))
    CALL AssertEqualInt(killa, killd, "the defender's losses cut to the attacker's")
END SUB

' An army without supply scores an attack ai_no_supply_penalty lower.
SUB TestAiAttackScoreWithoutSupply
    army_city(21) = 5: army_size(21) = 200: army_supply(21) = 0: opt_ai_aggression = 1
    army_city(1) = 6: army_size(1) = 100: city_army(6) = 1: city_fort(6) = 1
    CALL AssertEqualInt(10, ai_attack_score(21, 1, 6, 100), "110 with supply, 100 less without")
END SUB

' A saved game holds the knobs that are off their defaults, and loading it sets them again. A
' save with every knob at its default has "" for them, and loading it sets the defaults.
SUB TestSaveGameKeepsTheTuning
    CHDIR TestTempDir$
    cost_fort = 150: detach_share# = .4
    CALL config_write(1)
    CALL SaveTestGame(3)
    CALL tuning_defaults(): cost_ship = 80
    CALL LoadTestGame(3)
    CALL AssertEqualStr("cost_fort=150;detach_share=.4;", tuning_changes$, "the saved knobs, and no other")
    CALL tuning_defaults()
    CALL save_game(4)
    cost_fort = 150
    CALL load_game(4, problem$)
    CALL AssertEqualStr("", tuning_changes$, "a save at the defaults sets the defaults")
END SUB

' ------------------------------------------------- saved games (io/files.bm)

SUB TestTurnResetCommands
    turn_recruit_count = -1: turn_moves_done = TRUE: turn_navy_done = TRUE
    CALL turn_reset_commands()
    CALL AssertEqualInt(0, turn_recruit_count, "Troops open")
    CALL AssertEqualInt(FALSE, turn_moves_done, "Moves open")
    CALL AssertEqualInt(FALSE, turn_navy_done, "Ships open")
END SUB

' Before each main menu: Ships is closed when the side has no fleet and under 100 in cash.
' In a two-player game with no side set, the Union plays.
SUB TestTurnCheckCommands
    current_side = SIDE_UNION: opt_players = PLAYERS_ONE
    side_cash(SIDE_UNION) = cost_ship - 1: fleet_city(SIDE_UNION) = 30
    CALL turn_check_commands()
    CALL AssertEqualInt(FALSE, turn_navy_done, "a fleet: Ships stays open")
    fleet_city(SIDE_UNION) = 0: side_cash(SIDE_UNION) = cost_ship
    CALL turn_check_commands()
    CALL AssertEqualInt(FALSE, turn_navy_done, "no fleet, the price of a ship: open")
    side_cash(SIDE_UNION) = cost_ship - 1
    CALL turn_check_commands()
    CALL AssertEqualInt(TRUE, turn_navy_done, "no fleet and too little cash: closed")
    current_side = SIDE_NONE: opt_players = PLAYERS_TWO
    CALL turn_check_commands()
    CALL AssertEqualInt(SIDE_UNION, current_side, "two players and no side: the Union")
    CALL turn_close_recruiting()
    CALL AssertEqualInt(-1, turn_recruit_count, "Troops closed")
END SUB

' After a turn ends: with one player the month is played. With two, the Rebels' turn follows
' the Union's, and the month is played after the Rebels'.
SUB TestTurnNextPlayer
    opt_players = PLAYERS_ONE: current_side = SIDE_REBEL
    CALL turn_next_player(over)
    CALL AssertEqualInt(TRUE, over, "one player: the month is played")
    CALL AssertEqualInt(SIDE_REBEL, current_side, "and the player keeps the side")
    opt_players = PLAYERS_TWO: current_side = SIDE_UNION
    CALL turn_next_player(over)
    CALL AssertEqualInt(FALSE, over, "two players, after the Union: no month yet")
    CALL AssertEqualInt(SIDE_REBEL, current_side, "the Rebels' turn")
    CALL turn_next_player(over)
    CALL AssertEqualInt(TRUE, over, "after the Rebels: the month is played")
    CALL AssertEqualInt(SIDE_UNION, current_side, "then the Union again")
END SUB

SUB TestGameReset
    game_over = TRUE: turn_recruit_count = -1: saves_exist = FALSE: event_done(3) = TRUE: union_income_bonus = 252
    army_size(7) = 90: army_city(7) = 12: army_order(7) = 5: army_leader_rating(7) = 4: army_name$(7) = "Banks"
    fleet_size(SIDE_REBEL) = 3: fleet_city(SIDE_REBEL) = 27: train_army(SIDE_UNION) = 7: train_city(SIDE_UNION) = 30
    side_victory_points(SIDE_UNION) = 400: victory_rule(VICTORY_MONTH) = 3
    turn_moves_done = TRUE: turn_navy_done = TRUE
    raiding_side = SIDE_REBEL: raid_loss = 40: fleet_pursuit = TRUE
    CALL game_reset()
    CALL AssertEqualInt(FALSE, game_over, "the game is on")
    CALL AssertEqualInt(0, turn_recruit_count, "Troops open")
    CALL AssertEqualInt(FALSE, turn_moves_done, "Moves open")
    CALL AssertEqualInt(FALSE, turn_navy_done, "Ships open")
    CALL AssertEqualInt(SIDE_NONE, raiding_side, "no side raids")
    CALL AssertEqualInt(0, raid_loss, "no income lost to raiders")
    CALL AssertEqualInt(FALSE, fleet_pursuit, "no fleet pursues")
    CALL AssertEqualInt(TRUE, saves_exist, "Load open")
    CALL AssertEqualInt(FALSE, event_done(3), "no event has happened yet")
    CALL AssertEqualInt(0, union_income_bonus, "no extra income yet")
    CALL AssertEqualInt(0, army_size(7) + army_city(7) + army_order(7) + army_leader_rating(7), "no army")
    CALL AssertEqualStr("", army_name$(7), "nor its name")
    CALL AssertEqualInt(0, fleet_size(SIDE_REBEL) + fleet_city(SIDE_REBEL), "no fleet")
    CALL AssertEqualInt(0, train_army(SIDE_UNION) + train_city(SIDE_UNION), "no train")
    CALL AssertEqualInt(0, side_victory_points(SIDE_UNION), "no points")
    CALL AssertEqualInt(1, victory_rule(VICTORY_MONTH), "the time limit's month is January until the scenario sets it")
END SUB

' A raid of the game before takes nothing from the new game's first income (G30).
SUB TestNewGameTakesNoRaidFromIncome
    raiding_side = SIDE_REBEL: raid_loss = 40
    CALL game_reset()
    city_owner(1) = SIDE_UNION: city_value(1) = 10: side_capital(SIDE_UNION) = 5
    CALL turn_collect_income()
    CALL AssertEqualInt(110, side_cash(SIDE_UNION), "the city and the capital, with nothing lost to raiders")
END SUB

' The settings as a new game takes them. The Union player on Rebel ++ (1) gives the Rebels
' 500; cash becomes income, and up to 50 comes on top.
SUB TestGameApplySettingsUnion
    RANDOMIZE 1
    opt_realism = REALISM_ON: turn_year = 1861: fleet_ships$(SIDE_UNION) = "WIIW"
    opt_players = PLAYERS_ONE: current_side = SIDE_UNION: opt_pause! = 2: opt_difficulty = 1
    side_cash(SIDE_UNION) = 300: side_cash(SIDE_REBEL) = 50: opt_event_balance = 5
    CALL game_apply_settings()
    CALL AssertEqualStr("WWWW", fleet_ships$(SIDE_UNION), "no ironclads before 1862 under realism")
    CALL AssertEqualInt(SIDE_UNION, current_side, "the Union player stays the Union")
    CALL AssertEqualInt(7, opt_event_balance, "events favor the Rebels")
    CALL AssertEqualInt(300, side_income(SIDE_UNION), "the Union's income is its cash")
    CALL AssertEqualInt(550, side_income(SIDE_REBEL), "the Rebels' cash and income with 500 for Rebel ++")
    CALL AssertTrue(side_cash(SIDE_UNION) >= 300 AND side_cash(SIDE_UNION) <= 350, "up to 50 more:" + STR$(side_cash(SIDE_UNION)))
END SUB

' The Rebel player on Union ++ (5) gives the Union 500. Ironclads stay without realism.
SUB TestGameApplySettingsRebel
    RANDOMIZE 1
    opt_realism = REALISM_OFF: turn_year = 1861: fleet_ships$(SIDE_UNION) = "WI"
    opt_players = PLAYERS_ONE: current_side = SIDE_REBEL: opt_pause! = 8: opt_difficulty = 5
    side_cash(SIDE_UNION) = 300: side_cash(SIDE_REBEL) = 50: opt_event_balance = 5
    CALL game_apply_settings()
    CALL AssertEqualStr("WI", fleet_ships$(SIDE_UNION), "ironclads stay")
    CALL AssertEqualInt(3, opt_event_balance, "events favor the Union")
    CALL AssertEqualInt(800, side_income(SIDE_UNION), "the Union's cash and income with 500 for Union ++")
    CALL AssertEqualInt(50, side_income(SIDE_REBEL), "the Rebels' income")
    opt_players = PLAYERS_TWO
    CALL game_apply_settings()
    CALL AssertEqualInt(SIDE_UNION, current_side, "two players: the Union starts")
    opt_event_balance = 0
    CALL game_apply_settings()
    CALL AssertEqualInt(0, opt_event_balance, "events that are off stay off (G59)")
END SUB

' A game saved in a slot and loaded again, in a folder of the test's own. save_game also
' writes the settings (cws.cfg), and load_game reads them.
SUB TestSaveGameAndLoadItAgain
    CHDIR TestTempDir$
    turn_month = 7: turn_year = 1863: union_income_bonus = 252: current_side = SIDE_REBEL
    army_name$(22) = "Jackson": army_size(22) = 180: army_leader_rating(22) = 9: army_city(22) = 12
    army_experience(22) = 3: army_supply(22) = 4: army_order(22) = 11
    leader_name$(22) = "Jackson": leader_name$(23) = "Pemberton"
    city_army(12) = 22: city_owner(12) = SIDE_REBEL: city_fort(12) = 1
    side_cash(SIDE_REBEL) = 345: side_capital(SIDE_REBEL) = 33: side_victory_points(SIDE_UNION) = 77
    fleet_ships$(SIDE_UNION) = "WWI": fleet_city(SIDE_UNION) = 30
    train_army(SIDE_REBEL) = 22: train_city(SIDE_REBEL) = 25
    opt_difficulty = 4: opt_history = 1
    CALL SaveTestGame(3)
    CALL AssertEqualInt(-1, _FILEEXISTS("cws3.sav"), "the slot's file")

    turn_month = 0: turn_year = 0: union_income_bonus = 0: current_side = SIDE_UNION
    army_name$(22) = "": army_size(22) = 0: army_leader_rating(22) = 0: army_city(22) = 0
    army_experience(22) = 0: army_supply(22) = 0: army_order(22) = 0
    city_army(12) = 0: city_owner(12) = 0: city_fort(12) = 0
    side_cash(SIDE_REBEL) = 0: side_capital(SIDE_REBEL) = 0: side_victory_points(SIDE_UNION) = 0
    fleet_ships$(SIDE_UNION) = "": fleet_city(SIDE_UNION) = 0: fleet_size(SIDE_UNION) = 0
    train_army(SIDE_REBEL) = 0: train_city(SIDE_REBEL) = 0
    opt_difficulty = 0: opt_history = 0
    CALL LoadTestGame(3)
    CALL AssertEqualInt(7, turn_month, "the month")
    CALL AssertEqualInt(1863, turn_year, "the year")
    CALL AssertEqualInt(252, union_income_bonus, "the Union's extra income")
    CALL AssertEqualInt(SIDE_REBEL, current_side, "the side that plays")
    CALL AssertEqualStr("Jackson", army_name$(22), "an army's name")
    CALL AssertEqualInt(180, army_size(22), "its size")
    CALL AssertEqualInt(9, army_leader_rating(22), "its leader's rating")
    CALL AssertEqualInt(12, army_city(22), "its city")
    CALL AssertEqualInt(3, army_experience(22), "its experience")
    CALL AssertEqualInt(4, army_supply(22), "its supplies")
    CALL AssertEqualInt(11, army_order(22), "its order")
    CALL AssertEqualStr("", leader_name$(22), "its leader is no longer free")
    CALL AssertEqualStr("Pemberton", leader_name$(23), "a leader without an army stays free")
    CALL AssertEqualInt(22, city_army(12), "a city's army")
    CALL AssertEqualInt(SIDE_REBEL, city_owner(12), "its owner")
    CALL AssertEqualInt(1, city_fort(12), "its fort")
    CALL AssertEqualInt(345, side_cash(SIDE_REBEL), "a side's cash")
    CALL AssertEqualInt(33, side_capital(SIDE_REBEL), "its capital")
    CALL AssertEqualInt(77, side_victory_points(SIDE_UNION), "victory points")
    CALL AssertEqualStr("WWI", fleet_ships$(SIDE_UNION), "a fleet's ships")
    CALL AssertEqualInt(3, fleet_size(SIDE_UNION), "their count, from the ships")
    CALL AssertEqualInt(30, fleet_city(SIDE_UNION), "its port")
    CALL AssertEqualInt(22, train_army(SIDE_REBEL), "the army on the train")
    CALL AssertEqualInt(25, train_city(SIDE_REBEL), "where it goes")
    CALL AssertEqualInt(4, opt_difficulty, "a setting, from cws.cfg")
    CALL AssertEqualInt(1, opt_history, "another")
END SUB

' The raid on commerce is not saved. After a load nothing of the game played before is left. As
' in the DOS game, a fleet saved at sea does not raid until a fleet moves.
' A load keeps nothing of the raid of the game before, and a fleet saved at sea raids at once
' (G31).
SUB TestLoadGameClearsTheRaid
    CHDIR TestTempDir$
    fleet_ships$(SIDE_UNION) = "": fleet_city(SIDE_UNION) = 0
    fleet_ships$(SIDE_REBEL) = "WW": fleet_city(SIDE_REBEL) = FLEET_AT_SEA
    CALL SaveTestGame(3)
    raiding_side = SIDE_UNION: raid_loss = 40: fleet_pursuit = TRUE
    CALL LoadTestGame(3)
    CALL AssertEqualInt(SIDE_REBEL, raiding_side, "the Rebel fleet saved at sea raids")
    CALL AssertEqualInt(0, raid_loss, "no loss from the game before")
    CALL AssertEqualInt(FALSE, fleet_pursuit, "no pursuit from the game before")
    fleet_city(SIDE_REBEL) = 24
    CALL save_game(3)
    raiding_side = SIDE_UNION
    CALL load_game(3, problem$)
    CALL AssertEqualInt(SIDE_NONE, raiding_side, "no side raids with both fleets in port")
END SUB

' The load tests run in an empty folder, and load_game reads the scenario's leaders. This writes
' the scenario's CWSLEAD.DAT there, with the leaders as they are now.
SUB WriteTestLeaders
    folder$ = SCNDIR + scenario_folder$(scenario_now)
    IF NOT _DIREXISTS(SCNDIR) THEN MKDIR SCNDIR
    IF NOT _DIREXISTS(folder$) THEN MKDIR folder$
    f = FREEFILE: OPEN scenario_file$("CWSLEAD.DAT") FOR OUTPUT AS #f
    FOR i = 1 TO MAX_LEADERS: WRITE #f, leader_name$(i), leader_rating(i): NEXT i
    CLOSE #f
END SUB

' Saves the game in a slot, with the leaders as they are now (WriteTestLeaders), so that
' LoadTestGame can load it in the test's folder.
SUB SaveTestGame (slot)
    CALL WriteTestLeaders()
    CALL save_game(slot)
END SUB

' Loads the game of a slot, and checks that it was loaded.
SUB LoadTestGame (slot)
    CALL load_game(slot, problem$)
    CALL AssertEqualStr("", problem$, "loaded")
END SUB

' A leader whom the game before the load used up is free again after it, when the saved game
' has no army of his. The scenario is the same, so load_game reads no other scenario (G33).
SUB TestLoadGameFreesTheScenariosLeaders
    CHDIR TestTempDir$
    leader_name$(21) = "Lee": leader_rating(21) = 9
    leader_name$(22) = "Jackson": leader_rating(22) = 7
    army_name$(21) = "Lee": army_size(21) = 100: army_leader_rating(21) = 9: army_city(21) = 12
    city_army(12) = 21
    CALL SaveTestGame(3)
    leader_name$(21) = "": leader_name$(22) = "": leader_rating(22) = 0
    CALL LoadTestGame(3)
    CALL AssertEqualStr("Jackson", leader_name$(22), "used up before the load, free again")
    CALL AssertEqualInt(7, leader_rating(22), "with his rating")
    CALL AssertEqualStr("", leader_name$(21), "Lee commands an army of the saved game")
END SUB

' A saved game with Lee's army on the train, loaded in a session that has no train in memory.
SUB SaveAndLoadWithATrain
    CHDIR TestTempDir$
    leader_name$(21) = "Lee": leader_rating(21) = 9
    army_name$(21) = "Lee": army_size(21) = 100: army_leader_rating(21) = 9: army_city(21) = 12
    city_army(12) = 21: city_owner(12) = SIDE_REBEL: city_owner(13) = SIDE_REBEL
    CALL railroad_board(SIDE_REBEL, 21, 13)
    CALL SaveTestGame(3)
    train_from_city(SIDE_REBEL) = 0
    CALL LoadTestGame(3)
    CALL AssertEqualInt(21, train_army(SIDE_REBEL), "Lee's army rides the train")
END SUB

' The leader of the army on the train commands it, so he is not free after the load (R4).
SUB TestLoadGameKeepsTheTrainsLeader
    CALL SaveAndLoadWithATrain()
    CALL AssertEqualStr("", leader_name$(21), "Lee is not among the free leaders")
END SUB

' The train of a loaded game left from the city it waits beside. Its arrival makes no army the
' occupier of city 0 (G63).
SUB TestLoadGameKeepsTheTrainsCity
    CALL SaveAndLoadWithATrain()
    CALL AssertEqualInt(12, train_from_city(SIDE_REBEL), "the train left city 12")
    CALL railroad_unload(SIDE_REBEL)
    CALL AssertEqualInt(13, army_city(21), "the army got off in city 13")
    CALL AssertEqualInt(0, city_army(0), "city 0 holds no army")
END SUB

' The screen names where the side to move sends its train. In a two-player game it does not
' name where the other side's is going, unless the knob train_destination_hidden is 0 (G68).
SUB TestTrainDestinationShown
    DIM players AS INTEGER
    players = opt_players
    current_side = SIDE_REBEL
    train_destination_hidden = 1
    opt_players = PLAYERS_TWO
    CALL AssertEqualInt(TRUE, train_destination_shown(SIDE_REBEL), "the side to move sees its own")
    CALL AssertEqualInt(FALSE, train_destination_shown(SIDE_UNION), "the other side's is hidden")
    train_destination_hidden = 0
    CALL AssertEqualInt(TRUE, train_destination_shown(SIDE_UNION), "the knob at 0 shows it, as the original did")
    train_destination_hidden = 1
    opt_players = PLAYERS_ONE
    CALL AssertEqualInt(TRUE, train_destination_shown(SIDE_UNION), "one player: the computer's is shown")
    opt_players = players
END SUB

' The computer's strength ratio of the game before is not kept by a new game or a load. It is 0,
' as in a game started from the title (G32).
SUB TestNewGameAndLoadClearTheStrengthRatio
    ai_strength_ratio! = 2.5
    CALL game_reset()
    CALL AssertTrue(ai_strength_ratio! = 0, "a new game")
    CHDIR TestTempDir$
    CALL SaveTestGame(3)
    ai_strength_ratio! = 2.5
    CALL LoadTestGame(3)
    CALL AssertTrue(ai_strength_ratio! = 0, "a load")
END SUB

' The total income of the army report is the saved game's after a load, not the game's played
' before (U20).
SUB TestLoadGameSetsTheTotalIncome
    CHDIR TestTempDir$
    side_income(SIDE_UNION) = 410: side_income(SIDE_REBEL) = 290
    CALL SaveTestGame(3)
    total_income = 1234
    CALL LoadTestGame(3)
    CALL AssertEqualInt(700, total_income, "both saved incomes")
END SUB

' A saved game keeps the victory rules, as switched off (negative) and as raised by playing on,
' and the events that have happened, by name. An event done in this session but not in the
' saved game is not done after the load.
SUB TestSaveGameKeepsVictoryRulesAndEvents
    CHDIR TestTempDir$
    event_count = 3: event_name$(1) = "emancipation": event_name$(2) = "riots": event_name$(3) = "reelection"
    event_done(1) = TRUE: event_done(3) = TRUE
    victory_rule(1) = 3: victory_rule(2) = 1865: victory_rule(3) = 34: victory_rule(4) = -60
    victory_rule(5) = 0: victory_rule(6) = 4
    CALL SaveTestGame(3)
    event_done(1) = FALSE: event_done(2) = TRUE: event_done(3) = FALSE
    FOR rule = 1 TO 6: victory_rule(rule) = 99: NEXT rule
    CALL LoadTestGame(3)
    CALL AssertEqualInt(TRUE, event_done(1), "the Emancipation Proclamation has happened")
    CALL AssertEqualInt(FALSE, event_done(2), "riots done since, not in the saved game")
    CALL AssertEqualInt(TRUE, event_done(3), "the reelection has happened")
    CALL AssertEqualInt(3, victory_rule(1), "the month")
    CALL AssertEqualInt(1865, victory_rule(2), "the year")
    CALL AssertEqualInt(34, victory_rule(3), "the cities, raised by playing on")
    CALL AssertEqualInt(-60, victory_rule(4), "the income, switched off")
    CALL AssertEqualInt(0, victory_rule(5), "the capital, off after playing on")
    CALL AssertEqualInt(4, victory_rule(6), "the force ratio")
END SUB

' The events are saved by name: a saved event loads into its row when EVENTS.DAT has moved
' it, and a name that EVENTS.DAT no longer has is passed over.
SUB TestSaveGameFindsEventsByName
    CHDIR TestTempDir$
    event_count = 2: event_name$(1) = "emancipation": event_name$(2) = "riots"
    event_done(1) = TRUE: event_done(2) = TRUE
    CALL SaveTestGame(3)
    event_count = 2: event_name$(1) = "riots": event_name$(2) = "reelection"
    event_done(1) = FALSE: event_done(2) = FALSE
    CALL LoadTestGame(3)
    CALL AssertEqualInt(TRUE, event_done(1), "riots, now row 1")
    CALL AssertEqualInt(FALSE, event_done(2), "the reelection was not saved")
END SUB

' A game saved before saves held the victory rules and the events ends after the sides'
' lines: 86 lines in all. It loads with the victory rules as they are, and no event done.
SUB TestSaveGameWithoutVictoryRulesLoads
    CHDIR TestTempDir$
    event_count = 1: event_name$(1) = "emancipation": event_done(1) = 1
    victory_rule(3) = 32: turn_year = 1863
    CALL SaveTestGame(3)
    f = FREEFILE: OPEN "cws3.sav" FOR INPUT AS #f
    g = FREEFILE: OPEN "cws4.sav" FOR OUTPUT AS #g
    FOR i = 1 TO 86: LINE INPUT #f, text$: PRINT #g, text$: NEXT i
    CLOSE #f, #g
    victory_rule(3) = 30: turn_year = 0
    CALL LoadTestGame(4)
    CALL AssertEqualInt(1863, turn_year, "the year")
    CALL AssertEqualInt(30, victory_rule(3), "the victory rules stay as they were")
    CALL AssertEqualInt(FALSE, event_done(1), "no event done")
END SUB

' A saved game holds its own battle totals. Those of all games are in cws.cfg, and a load keeps
' those of the game played, which cws.cfg may not have yet.
SUB TestSaveGameKeepsTheBattleTotals
    CHDIR TestTempDir$
    side_battles_won(1) = 3: side_battles_won(2) = 5: side_casualties&(1) = 410: side_casualties&(2) = 620
    all_battles_won&(1) = 30: all_battles_won&(2) = 50: all_casualties&(1) = 4100: all_casualties&(2) = 6200
    CALL SaveTestGame(3)
    side_battles_won(1) = 0: side_battles_won(2) = 0: side_casualties&(1) = 0: side_casualties&(2) = 0
    all_battles_won&(1) = 31: all_casualties&(2) = 6250
    CALL LoadTestGame(3)
    CALL AssertEqualInt(3, side_battles_won(1), "the game's battles won by the Union")
    CALL AssertEqualInt(5, side_battles_won(2), "by the Rebels")
    CALL AssertEqualInt(410, side_casualties&(1), "the game's Union losses")
    CALL AssertEqualInt(620, side_casualties&(2), "the Rebels'")
    CALL AssertEqualInt(31, all_battles_won&(1), "all games': a battle since the save, not cws.cfg's 30")
    CALL AssertEqualInt(6250, all_casualties&(2), "and the losses since")
    CALL config_read(side)
    CALL AssertEqualInt(30, all_battles_won&(1), "cws.cfg holds all games' totals of the save")
    CALL AssertEqualInt(50, all_battles_won&(2), "the Rebels'")
    CALL AssertEqualInt(4100, all_casualties&(1), "the Union's losses")
    CALL AssertEqualInt(6200, all_casualties&(2), "the Rebels'")
END SUB

' The game's end and Quit write the battle totals of all games to cws.cfg and leave its settings
' as they are there, not as the game played has them.
SUB TestConfigWriteTotalsKeepsTheSettings
    CHDIR TestTempDir$
    opt_players = 1: opt_pause! = 3: opt_ai_aggression = 3
    all_battles_won&(1) = 1: all_casualties&(2) = 2
    CALL config_write(1)
    opt_players = 2: opt_pause! = 8: opt_ai_aggression = 5
    all_battles_won&(1) = 40000: all_battles_won&(2) = 7: all_casualties&(1) = 90000: all_casualties&(2) = 345
    CALL config_write_totals()
    all_battles_won&(1) = 0: all_battles_won&(2) = 0: all_casualties&(1) = 0: all_casualties&(2) = 0
    CALL config_read(side)
    CALL AssertEqualInt(1, side, "the side, from cws.cfg")
    CALL AssertEqualInt(1, opt_players, "the players, from cws.cfg")
    CALL AssertTrue(opt_pause! = 3, "the display speed, from cws.cfg")
    CALL AssertEqualInt(3, opt_ai_aggression, "the aggression, the last field")
    CALL AssertTrue(all_battles_won&(1) = 40000, "the Union's battles won in all games, past an INTEGER")
    CALL AssertEqualInt(7, all_battles_won&(2), "the Rebels'")
    CALL AssertTrue(all_casualties&(1) = 90000, "the Union's losses, a LONG")
    CALL AssertTrue(all_casualties&(2) = 345, "the Rebels'")
END SUB

' A game saved before saves held its battle totals ends with the tuning knobs. Its game
' starts again from none.
SUB TestSaveGameWithoutBattleTotalsLoads
    CHDIR TestTempDir$
    cost_fort = 150
    side_battles_won(1) = 3: side_casualties&(2) = 620
    CALL SaveTestGame(3)
    line_count = 0
    f = FREEFILE: OPEN "cws3.sav" FOR INPUT AS #f
    DO WHILE NOT EOF(f): LINE INPUT #f, text$: line_count = line_count + 1: LOOP
    CLOSE #f
    f = FREEFILE: OPEN "cws3.sav" FOR INPUT AS #f
    g = FREEFILE: OPEN "cws4.sav" FOR OUTPUT AS #g
    FOR i = 1 TO line_count - 1: LINE INPUT #f, text$: PRINT #g, text$: NEXT i
    CLOSE #f, #g
    cost_fort = 0
    CALL LoadTestGame(4)
    CALL AssertEqualStr("cost_fort=150;", tuning_changes$, "the knobs, the old file's last line")
    CALL AssertEqualInt(0, side_battles_won(1), "no battle won in the game")
    CALL AssertEqualInt(0, side_casualties&(2), "no loss")
END SUB

' A new game on another scenario counts only that scenario's cities, as the program does
' when the player picks another map after Start NEW Game.
SUB TestGameNewCountsOnlyItsScenariosCities
    CHDIR _STARTDIR$ + "/.."
    scenario_now = 0
    CALL game_new()
    CALL AssertEqualInt(11, side_city_count(SIDE_UNION), "the standard map: 11 Union cities")
    scenario_now = 2
    CALL game_new()
    CALL AssertEqualStr("alternate", scenario_folder$(scenario_now), "the alternate map")
    CALL AssertEqualInt(10, side_city_count(SIDE_UNION), "10 Union cities, not 21")
    union_cities = side_city_count(SIDE_UNION): rebel_cities = side_city_count(SIDE_REBEL)
    scenario_now = 1
    CALL game_new()
    scenario_now = 2
    CALL game_new()
    CALL AssertEqualInt(union_cities, side_city_count(SIDE_UNION), "the same after switching back and again")
    CALL AssertEqualInt(rebel_cities, side_city_count(SIDE_REBEL), "for both sides")
END SUB

' A saved game's first line is its scenario's folder. Loaded on that scenario, it reads the
' scenario's files no second time.
SUB TestSaveGameNamesItsScenario
    CHDIR TestTempDir$
    scenario_count = 2: scenario_folder$(1) = "standard": scenario_folder$(2) = "alternate": scenario_now = 2
    turn_month = 9
    CALL SaveTestGame(3)
    f = FREEFILE: OPEN "cws3.sav" FOR INPUT AS #f: LINE INPUT #f, text$: CLOSE #f
    CALL AssertEqualStr(CHR$(34) + "alternate" + CHR$(34), text$, "the first line")
    turn_month = 0
    CALL LoadTestGame(3)
    CALL AssertEqualInt(9, turn_month, "the month, after the scenario's line")
    CALL AssertEqualInt(2, scenario_now, "still the same scenario")
END SUB

' A game saved before saves named their scenario has no such line. It loads as the first
' scenario of the list.
SUB TestSaveGameWithoutAScenarioLoads
    CHDIR TestTempDir$
    scenario_count = 1: scenario_folder$(1) = "standard": scenario_now = 1
    turn_month = 9: turn_year = 1864
    CALL SaveTestGame(3)
    ' The same file without its first line, as the game wrote it before.
    f = FREEFILE: OPEN "cws3.sav" FOR INPUT AS #f: LINE INPUT #f, text$
    g = FREEFILE: OPEN "cws4.sav" FOR OUTPUT AS #g
    DO WHILE NOT EOF(f): LINE INPUT #f, text$: PRINT #g, text$: LOOP
    CLOSE #f, #g
    turn_month = 0: turn_year = 0
    CALL LoadTestGame(4)
    CALL AssertEqualInt(9, turn_month, "the month")
    CALL AssertEqualInt(1864, turn_year, "the year")
    CALL AssertEqualInt(1, scenario_now, "the first scenario")
END SUB

' A saved game of a scenario that is not in the list is not loaded, and the game is unchanged.
SUB TestSaveGameOfAnUnknownScenario
    CHDIR TestTempDir$
    scenario_count = 1: scenario_folder$(1) = "standard": scenario_now = 1
    f = FREEFILE: OPEN "cws5.sav" FOR OUTPUT AS #f
    PRINT #f, CHR$(34) + "nowhere" + CHR$(34): PRINT #f, "3,1861,252,1"
    CLOSE #f
    turn_month = 7
    CALL load_game(5, problem$)
    CALL AssertEqualStr("cws5.sav is a game of the scenario " + CHR$(34) + "nowhere" + CHR$(34) + ", which is not in SCENARIOS.LST", problem$, "why")
    CALL AssertEqualInt(7, turn_month, "nothing read")
    CALL AssertEqualInt(1, scenario_now, "the scenario stays")
END SUB

' saves_exist is 0 when no saved game is on the disk, and 1 again once a game is saved.
SUB TestSavedGamesCheck
    CHDIR TestTempDir$
    saves_exist = TRUE
    CALL saved_games_check()
    CALL AssertEqualInt(FALSE, saves_exist, "no saved game")
    CALL save_game(1)
    CALL saved_games_check()
    CALL AssertEqualInt(TRUE, saves_exist, "set after a save")
END SUB

' any_saved_game looks at the nine slots only: another .sav file is not a saved game.
SUB TestAnySavedGameLooksAtTheSlots
    CHDIR TestTempDir$
    CALL AssertEqualInt(0, any_saved_game, "no saved game")
    f = FREEFILE: OPEN "other.sav" FOR OUTPUT AS #f: PRINT #f, "x": CLOSE #f
    CALL AssertEqualInt(0, any_saved_game, "a .sav file that is not a slot")
    f = FREEFILE: OPEN "cws9.sav" FOR OUTPUT AS #f: PRINT #f, "x": CLOSE #f
    CALL AssertEqualInt(-1, any_saved_game, "the last slot")
END SUB

SUB TestSideAndCityColors
    CALL AssertEqualInt(COLOR_LIGHT_BLUE, side_color_of(SIDE_UNION), "the Union")
    CALL AssertEqualInt(COLOR_GRAY, side_color_of(SIDE_REBEL), "the Rebels")
    CALL AssertEqualInt(COLOR_LIGHT_BLUE, side_bright_color(SIDE_UNION), "the Union's bright color")
    CALL AssertEqualInt(COLOR_WHITE, side_bright_color(SIDE_REBEL), "the Rebels' bright color")
    CALL AssertEqualInt(COLOR_BLUE, side_panel_color(SIDE_UNION), "the Union's panel")
    CALL AssertEqualInt(COLOR_GRAY, side_panel_color(SIDE_REBEL), "the Rebels' panel")
    city_owner(5) = SIDE_UNION
    CALL AssertEqualInt(COLOR_LIGHT_BLUE, city_dot_color(5), "a Union city")
    city_owner(5) = SIDE_REBEL
    CALL AssertEqualInt(COLOR_GRAY, city_dot_color(5), "a Rebel city")
    city_owner(5) = SIDE_NONE
    CALL AssertEqualInt(COLOR_LIGHT_RED, city_dot_color(5), "a neutral city")
END SUB

SUB TestSaveFileNameOfEachSlot
    CALL AssertEqualStr("cws1.sav", save_file_name$(1), "the first slot")
    CALL AssertEqualStr("cws9.sav", save_file_name$(9), "the last slot")
    CALL AssertEqualStr("autosave.sav", save_file_name$(AUTOSAVE_SLOT), "Autosave's slot")
END SUB

' Autosave's file counts as a saved game, so Load and Resume Saved Game offer it.
SUB TestAnySavedGameSeesTheAutosave
    CHDIR TestTempDir$
    CALL AssertEqualInt(0, any_saved_game, "no saved game")
    f = FREEFILE: OPEN AUTOSAVE_FILE FOR OUTPUT AS #f: PRINT #f, "x": CLOSE #f
    CALL AssertEqualInt(-1, any_saved_game, "Autosave's file")
END SUB

' Autosave (save_game_file) writes its file and leaves CWS.CFG as it is, so that a two-player
' game's autosave after the Union's turn does not make the Rebels its side. Save writes both.
SUB TestAutosaveLeavesTheSettings
    CHDIR TestTempDir$
    scenario_count = 1: scenario_folder$(1) = "standard": scenario_now = 1
    opt_theme$ = "": opt_autosave = TRUE
    CALL config_write(SIDE_UNION)
    f = FREEFILE: OPEN SETTINGS_FILE FOR INPUT AS #f: LINE INPUT #f, text$: CLOSE #f
    current_side = SIDE_REBEL
    CALL WriteTestLeaders()
    CALL save_game_file(AUTOSAVE_SLOT)
    CALL AssertTrue(_FILEEXISTS(AUTOSAVE_FILE), "the autosave is written")
    f = FREEFILE: OPEN SETTINGS_FILE FOR INPUT AS #f: LINE INPUT #f, after$: CLOSE #f
    CALL AssertEqualStr(text$, after$, "CWS.CFG is as it was")
    CALL save_game(1)
    f = FREEFILE: OPEN SETTINGS_FILE FOR INPUT AS #f: LINE INPUT #f, after$: CLOSE #f
    CALL AssertEqualStr("2,", LEFT$(after$, 2), "Save writes the side")
END SUB

' ------------------------------------------------------- SCRIPT.BM

SUB TestScriptdateIsFixedUnderAScript
    CALL AssertEqualStr(DATE$, script_date$, "not scripted: today")
    scripted = TRUE
    CALL AssertEqualStr("01-01-2000", script_date$, "scripted")
END SUB

SUB TestScriptrndTakesANumberOrR
    script_dice_now$ = ".25,r"
    CALL AssertEqualSingle(.25, script_rnd!, "a number")
    x! = script_rnd!
    CALL AssertTrue(x! >= 0 AND x! < 1, "r: a real RND")
    CALL AssertEqualStr("", script_dice_now$, "the group is used up")
END SUB

' history_start keeps the last game's history as oldhist.ory, replacing an older one, and
' starts cws.his again.
SUB TestHistoryStartKeepsTheLastHistory
    CHDIR TestTempDir$
    f = FREEFILE: OPEN "cws.his" FOR OUTPUT AS #f: PRINT #f, "history": CLOSE #f
    f = FREEFILE: OPEN "oldhist.ory" FOR OUTPUT AS #f: PRINT #f, "an older and longer one": CLOSE #f
    CALL history_start()
    f = FREEFILE: OPEN "oldhist.ory" FOR INPUT AS #f: LINE INPUT #f, a$: lines = 1
    DO WHILE NOT EOF(f): LINE INPUT #f, b$: lines = lines + 1: LOOP
    CLOSE #f
    CALL AssertEqualStr("history", a$, "the last history")
    CALL AssertEqualInt(1, lines, "nothing left of the older one")
    f = FREEFILE: OPEN "cws.his" FOR INPUT AS #f: LINE INPUT #f, a$: CLOSE #f
    CALL AssertTrue(INSTR(a$, "HISTORY OF GAME BEGUN") > 0, "a new history")
    KILL "oldhist.ory"
    CALL history_start()
    CALL AssertTrue(_FILEEXISTS("oldhist.ory"), "with no older one to replace")
END SUB

' ------------------------------------------------- the tunes (game/tunes.bm)
' tune_note_end% cuts a tune into pieces of one note each, so that a key can stop it.

SUB TestTuneNoteEndCutsAfterEachNote
    t$ = "T90MFMNo1c4f8f8f4."
    CALL AssertEqualInt(11, tune_note_end%(t$, 1), "the commands and the first note")
    CALL AssertEqualInt(13, tune_note_end%(t$, 12), "the next note")
    CALL AssertEqualInt(18, tune_note_end%(t$, 16), "the last note runs to the end")
    t$ = "g8a8b-8o2d8"
    CALL AssertEqualInt(7, tune_note_end%(t$, 5), "a flat")
    CALL AssertEqualInt(11, tune_note_end%(t$, 8), "an octave goes with the note after it")
    t$ = "f#8MLg16a16MSb4"
    CALL AssertEqualInt(3, tune_note_end%(t$, 1), "a sharp, and a mode goes with the note after it")
    CALL AssertEqualInt(8, tune_note_end%(t$, 4), "the B, F or N of a mode is not a note")
    CALL AssertEqualInt(15, tune_note_end%(t$, 12), "MS and B4")
    t$ = "P2N36d2 o1e8"
    CALL AssertEqualInt(2, tune_note_end%(t$, 1), "a pause is a note")
    CALL AssertEqualInt(5, tune_note_end%(t$, 3), "so is N")
    CALL AssertEqualInt(8, tune_note_end%(t$, 6), "a space stays with the note before it")
END SUB

'$INCLUDE: '../rules/army.bm'
'$INCLUDE: '../rules/army/combine.bm'
'$INCLUDE: '../rules/army/leaders.bm'
'$INCLUDE: '../rules/army/recruit.bm'
'$INCLUDE: '../rules/army/supply.bm'
'$INCLUDE: '../rules/city.bm'
'$INCLUDE: '../rules/battle.bm'
'$INCLUDE: '../rules/navy.bm'
'$INCLUDE: '../rules/railroad.bm'
'$INCLUDE: '../rules/setup.bm'
'$INCLUDE: '../rules/events.bm'
'$INCLUDE: '../rules/turn.bm'
'$INCLUDE: '../rules/victory.bm'
'$INCLUDE: '../ai/forces.bm'
'$INCLUDE: '../ai/army.bm'
'$INCLUDE: '../ai/navy.bm'
'$INCLUDE: '../ai/railroad.bm'
'$INCLUDE: '../commands/army.bm'
'$INCLUDE: '../commands/city.bm'
'$INCLUDE: '../commands/navy.bm'
'$INCLUDE: '../commands/railroad.bm'
'$INCLUDE: '../ui/menu.bm'
'$INCLUDE: '../ui/main_menu.bm'
'$INCLUDE: '../ui/orders.bm'
'$INCLUDE: '../ui/city.bm'
'$INCLUDE: '../ui/railroad.bm'
'$INCLUDE: '../ui/files.bm'
'$INCLUDE: '../ui/options.bm'
'$INCLUDE: '../ui/reports.bm'
'$INCLUDE: '../ui/screen.bm'
'$INCLUDE: '../ui/messages.bm'
'$INCLUDE: '../ui/battle.bm'
'$INCLUDE: '../ui/army.bm'
'$INCLUDE: '../ui/navy.bm'
'$INCLUDE: '../ui/turn.bm'
'$INCLUDE: '../ui/ai.bm'
'$INCLUDE: '../ui/events.bm'
'$INCLUDE: '../ui/victory.bm'
'$INCLUDE: '../ui/help.bm'
'$INCLUDE: '../draw/map.bm'
'$INCLUDE: '../draw/icons.bm'
'$INCLUDE: '../draw/ships.bm'
'$INCLUDE: '../draw/pictures.bm'
'$INCLUDE: '../game/victory_screens.bm'
'$INCLUDE: '../game/tunes.bm'
'$INCLUDE: '../game/colors.bm'
'$INCLUDE: '../io/files.bm'
'$INCLUDE: '../io/events_file.bm'
'$INCLUDE: '../io/tuning_file.bm'
'$INCLUDE: '../io/tuning_knobs.bm'
'$INCLUDE: '../io/theme_file.bm'
'$INCLUDE: '../io/theme_values.bm'
'$INCLUDE: '../io/script.bm'
