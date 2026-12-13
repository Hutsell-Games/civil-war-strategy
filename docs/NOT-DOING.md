# Not doing

Changes that were considered, often built, and then turned down. Read this before proposing a
cleanup, so that one already refused is not built again. Each entry says what the change was,
why it was not done, who decided, and where the details are.

An entry stays here while the reason holds. If the code it is about changes so that the reason
no longer holds, say so to the user rather than doing the change.

The rule behind most of these: **no churn that is not an improvement** (user, 2026-11-30). A
change that makes the code shorter, or removes a copy, is turned down when it reads no clearer.

## One function for the victory rules and their warnings

Item 2 of `docs\dry-review.md` (2026-12-01). Built and reverted on 2026-12-02 (user,
2026-12-02: "revert it").

- **The change.** `victory_near_cities`, `victory_near_income` and `victory_near_force`
  (`rules\victory.bm`) repeat the tests of `victory_rule_met` at nine tenths of the limit. One
  `victory_rule_reached(side, own_troops, enemy_troops, rule, near)` held all of them.
- **Why not.** The rounding at the limits meant the income test still had to be written twice,
  with `.01` and `.009` as literals. The result was 9 lines longer: a `SELECT CASE` and a
  TRUE/FALSE flag joined three tests that share only the check that a rule is on. Each copy
  was one line, about 30 lines from the other.
- **What was kept.** The two test cases it added to `TestVictoryNearRules`: 18 of 20 cities
  warns but does not meet the rule, and a rule turned off gives no warning and is not met.
- **The rounding**, for anyone who tries again: passing the share as a number changes results
  at the limits. A SINGLE share makes 2.7 to 1 count as more than .9 of 3. In DOUBLE, `.9 *
  .01` is not `.009`, and 82 incomes at a limit warned differently. A `.01` kept in a DOUBLE
  variable is not the literal `.01` in the comparison, which changed 10 incomes at the rule's
  limit. Details: `docs\archived\devnotes-completed.md`, "DRY review of 2026-12-01: completed
  items", item 2.

## Loops over the two halves of a screen or a pair of checks

Built and reverted on 2026-12-01 (user, 2026-12-01: "revert all"). Items 18 and 19 of the
simplification review of 2026-11-30, in `docs\archived\devnotes-completed.md`.

- **The changes.** One loop over the sides for the naval fight's two rows
  (`navy_combat_draw`, `commands\navy.bm`), `draw_battle_losses`'s two halves as one SUB
  called twice, `report_cities`'s two side lines as a loop, and `config_read`'s two
  `train_capacity` checks as a loop.
- **Why not.** Each saved a few lines or none. Each loop needed an `IF` or a new variable for
  what differs between the halves, and read no clearer than the two plain blocks.

## One loop for the player's and the computer's fleet orders

Item 10 of `docs\code-smells-review.md` (2026-11-29), its first two bullets. Not built (user,
2026-12-03: "put it in not doing").

- **The change.** One loop for `menu_navy_commands` (`ui\navy.bm`) and `ai_navy_carry_out`
  (`ai\navy.bm`), and one SUB each for the sail pair (`menu_navy_sail`, `ai_navy_sail`) and the
  raid pair (`menu_navy_raid`, `ai_navy_raid`).
- **Why not.** The loops choose the action in different ways. The player's shows a menu of
  `SHIPS_*`. The computer's runs `ai_navy_adjust` before each action, which can change the
  `NavyOrder` or quit. QB64 has no function pointers, so one loop needs an `IF` in each of its
  five branches. The pairs already share their work (`navy_list_ports`, `navy_sail_to`,
  `navy_start_raid`, `fleets_meet`, `navy_finish_move`). What is left differs on purpose: the
  menu or `ai_pick_port`, `menu_navy_combat` or `navy_combat_auto`, and `turn_set_navy_done`.
  A merge also risks the order of the RND draws.
- **`again` differs on purpose.** For the player, `again` only shows the Ships menu again. For
  the computer it runs the loop again with no one to stop it, so `ai_navy_sail` and
  `ai_navy_raid` set it only while the side has ships. Matching them would risk an endless loop
  on the computer's turn, or change the player's menu.

## Shorter forms that read worse

Built and reverted on 2026-11-30 (user, 2026-11-30: no churn that is not an improvement).
Items 7, 8 and 13 of the simplification review of 2026-11-30.

- `battle_strengths` capping in the assignment: lines of 169 characters, where "add, then
  cap" on two lines reads as well.
- `navy_has_ironclads` as a `NOT` of a compound test.
- `ai_railroad_orders` and `draw_train` without their `SELECT CASE`, whose labels name the
  states.

## The computer's enemy as a parameter

Built and reverted (user, 2026-11-14). `docs\archived\devnotes-completed.md`, "Dropped".

- **The change.** `ai_evaluate_move`, `ai_railroad_city`, `city_nearby_enemy_strength`,
  `ai_raise_forces` and `ai_fleet_orders` would take the enemy's side as a parameter instead of
  reading `current_side`.
- **Why not.** The computer's side is always `other_side(current_side)`, so nothing in play
  changes. It added a parameter to all 10 calls of `city_nearby_enemy_strength` for no need the
  game has.

## Deleting a game's autosave when the game ends

Proposed in the code review of 2026-12-11 (finding 1); not done (user, 2026-12-11: "put into
not doing").

- **The change.** When a game ends, delete `autosave.sav` (in `victory_won` or `end_game`), so
  that the title's Resume Saved Game, which comes right after the Hall of Fame, no longer offers
  the game's last turn.
- **Why not.** Keeping it is the design of autosave (user, 2026-12-10; `docs\devnotes.md`, U44):
  a game that has ended keeps its autosave until the next game begins. Loading it and ending
  the game again counts its battles twice and may enter the Hall of Fame again, as a manual
  save always could.
