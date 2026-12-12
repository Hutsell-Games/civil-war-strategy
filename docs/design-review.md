# Design review, 2026-12-11

A review of the game as a game designer would see it: what the player is told, who is favored, and
how combat answers the player's choices. Claude wrote it on 2026-12-11, at the user's request. The
readings of the author's intent are Claude's, drawn from the author's own words. They are not the
author's rulings, and nothing here is decided. The open items are in [../TODO.md](../TODO.md).

What was read: the rules layer (`rules\battle.bm`, `rules\turn.bm`, `rules\victory.bm`,
`rules\city.bm`, `rules\army\recruit.bm`), `ai\army.bm`, `scenarios\standard`,
`scenarios\EVENTS.DAT` and `scenarios\TUNING.DAT`. Each finding was then checked against the DOS game
on the branch `canonical-source`: `CWSTRAT.BAS`, `CWSTRAT2.BAS`, the manual `CWS.DOC`, the online
help `CWSDOC.COM` and the release notes `README.1ST`. The navy and the railroad were only skimmed.
Nobody played a game for this review.

**All four findings are in the DOS game.** None comes from the port. The standard map's
`CITIES.GRD` and `CWS.INI` are the same as the DOS files, byte for byte.

## The author's design

Section 10.2 of `CWS.DOC`, "Game Concept", states the design:

> Combat revolves around the power of defensive (particularly fortified) positions, and cutting
> lines of retreat to isolate and capture armies. The Confederates must move quickly early in the
> game before superior Union resources overwhelm them. Likewise, the Union must press to victory
> (normally taking the Rebel capital) before time expires and the Rebels earn a victory by default
> as the European powers recognize them.
>
> The game is intended first and foremost to be fun, and is basically a 2 player game. The
> computer AI ability is limited, and results may be quite a historical.

## 1. Victory points do not decide the winner

**What the code does.** The first side to meet an end condition wins (`check_victory_conditions`,
`ui\victory.bm`). When time runs out, the Rebels win whatever the points are (`victory_winner`,
`rules\victory.bm`). The points only make the Hall of Fame score. The DOS game's `SUB victor`
(`CWSTRAT2.BAS:1760`) does the same.

**The author's intent: points are a high score.**
- `CWS.DOC` section 1.1: "The object of the game is to accumulate as many victory points as
  possible." The Hall of Fame keeps 5 scores for each side.
- The points fall by a fifth each turn (`points_kept`), on purpose. Section 1.4: "the score will
  not instantly track the performance on battlefield, but rather will 'lag' slightly." A side's
  points settle near 1.5 times its income plus cities, about 500. So a battle won (1 point) or an
  army destroyed (25) fades within a few turns.
- The Rebel win at the time limit is on purpose: European recognition, in the quote above.
- Five of the 17 events only change points: `[emancipation]`, `[reelection]`, `[bonus 1864]`,
  `[bonus 1865]` and `[stanton]`. They change the score, not who wins.

**Where the author's documents disagree with his code.** These are in the DOS game too.
- The online help says: "The side that gets the most VICTORY POINTS before any END OF GAME
  CONDITIONS are reached wins." It is in `CWSDOC.COM`, and the port's `docs\CWSDOC.TXT` keeps it.
- `CWS.DOC` section 1.4 promises 100 points to the side that ends the game. The code gives them
  only when the enemy is wiped out (`CWSTRAT2.BAS:1868`; `victory_points_bonus` in the port).
- Section 1.4 says a capital is worth 50 more points. Taking one moves 100 points
  (`capital_capture_points`), and the capital's income is 100.

**Conclusion.** As a score game the design holds together. What is wrong is the help and the
manual. Making the points decide the winner would change the author's design, not fix it.

## 2. The South is richer, and Balance is not the same for both sides

**What the code does.**
- **The standard map makes the Confederacy richer.** The Rebels start with 23 cities worth 241 and
  the Union with 11 worth 190. With 100 for each capital, that is about 341 against 290 a month.
  The Union starts with more troops (980 against 715, in hundreds) and more cash (300 against 50).
- **The Union's bonus is paid only when the computer plays the Union.** `set_union_advantage`
  (`rules\setup.bm`) works out 120 times Balance, 360 at Even, which more than doubles the
  Union's income. Playing the Union against the computer at Even, neither side gets a bonus.
- **The two-player bonus is worked out and never paid.** `union_bonus_two_players` (50 times
  Balance, 150 at Even) is set, but `turn_collect_income` (`rules\turn.bm`) adds the bonus only
  when the computer plays the Union. In DOS: `unionplus` (`CWSTRAT.BAS:722`) sets
  `usadv = 50 * difficult` for two players, and the income line (`CWSTRAT.BAS:158`) pays `usadv`
  only when `player = 1 AND side = 2`.
- **In a two-player game Balance can help only the Rebels.** The month is worked out with the
  Union as the current side (`turn_next_player`; in DOS `newmonth:` sets `side = 1`).
  `balance_help` helps a Union army only while the Rebels are the current side, so it never does
  then. Union++ changes nothing in a two-player game, and Rebel++ gives Rebel armies the battle
  bonus. The DOS battle code (`CWSTRAT.BAS:842`, `:880`) tests `side` the same way.
- **The time limit is a Rebel win**, as finding 1 says.

**The author's intent: the Union is the richer side, and the game is mainly for two players.**
- "Superior Union resources" is his premise, and he calls the game "basically a 2 player game".
  In a two-player game on the standard map the Rebels earn more.
- A two-player bonus that is worked out and never paid looks like a mechanism left unfinished.
  This is Claude's reading.
- The alternate map supports it. `README.1ST`, version 1.54: "Altmap scenario modified to improve
  game balance." On that map the Union's cities are worth 265 and the Rebels' 245, and the time
  limit is October 1865. So the author made the Union richer on the map he tuned last, and not on
  the standard one.
- That the manual's Balance runs "from Rebel++ (large Rebel advantage) all the way to Union++
  (large Union advantage)" (section 6.7) suggests Union++ was meant to do something in a
  two-player game too.

**Conclusion.** The computer playing both sides wins 80 of 100 games for the Rebels (`TODO.md`).
That goes against the author's stated premise. Autoplay on the alternate map shows whether his own
rebalance worked; autoplay with the two-player bonus paid shows whether it closes the gap.

## 3. Combat is a cliff, and forts make cities nearly untakable

**What the code does.** The chance that the attacker wins, worked out from the steps of
`battle_strengths` and the roll of `battle_fight` (the formula is in `TODO.md`, "Battle odds that
match the roll"). The defender has 300 (30,000 troops), both leaders are rated 5, both armies have
experience 1, and Realism is off.

| Attacker : defender | Strengths | Shown odds | Attacker wins | Fort of 1 | Fort of 2 |
|---|---|---|---|---|---|
| 0.5 : 1 | 2 v 9 | 18% | 2% | 0% | 0% |
| 1 : 1 | 5 v 7 | 42% | 13% | 2% | 1% |
| 1.5 : 1 | 6 v 7 | 46% | 22% | 3% | 1% |
| 2 : 1 | 8 v 7 | 53% | 77% | 4% | 2% |
| 3 : 1 | 11 v 6 | 65% | 95% | 23% | 4% |
| 4 : 1 | 16 v 6 | 73% | 98% | 92% | 15% |

- Strengths are small whole numbers, 1 to 20. So the chance moves in steps: from 22% to 77%
  between 1.5 to 1 and 2 to 1.
- A fort costs 200, less than a month's income. It turns an attack at 3 to 1 from 95% into 23%.
- A leader's rating adds 0.3 a point. At 100,000 troops a side, against a defender's leader
  rated 5, an attacking leader rated 9 wins 10%, one rated 5 wins 8% and one rated 1 wins 6%.
- In an even fight with no fort, a defender without supply wins 21% instead of 87%.

All of this is in DOS. `CWSTRAT.BAS` begins with `DEFINT A-Z`, so its strengths are whole numbers.
The roll (`grapple:`), the defense formula (`CWSTRAT.BAS:849`), the fort's multiplier (`:884`) and
the fort's cost of 200 (`:289`) are the port's.

**The author's intent is split.**
- **Strong defense and strong forts are intended.** See the quote above, and Realism's note in
  section 6.13: "history makes it very clear that the defensive posture was extremely powerful in
  the war."
- **The steep curve is probably not.** The battle screen shows odds of `a / (a + d)`, and section
  7.3 says they "should provide a good indicator of who is likely to win the battle." So the
  author expected a gentle curve: 42% at even sizes, where the roll gives 13%. This is Claude's
  reading.
- The manual's table of adjustments for outmanned armies (section 7.3) differs a little from the
  code for the defender. The table says the defender loses 2 at 2:1 to 3:1; the code multiplies
  by .8. The table gives the defender +2 from 2:1 up; the code from 1.5:1.
- **Modest leaders are intended.** A leader's rating also sets how soon his army moves
  (`turn_set_move_order`) and how far Drill can raise its experience. Section 5.4 lowers the
  leader of a Join "to account for the increased difficulty of commanding the larger forces."
- **Supply and cutting off armies are intended, and shown.** An army without supply has an "S" on
  its flag (`draw_army_flag`, `draw\icons.bm`), and section 7.3 says such an army fights at half
  strength.

**Conclusion.** Keep forts strong. Whether the curve should follow the odds the author showed is
a decision. The smaller step is to show the true odds on the battle screen (`TODO.md`).

## 4. The computer misjudges attacks

**What the code does.** `ai_odds!` (`ai\army.bm`) weighs an attack by the ratio of sizes divided by
the fort's factor. It leaves out the leaders, the defender's supply, the size adjustments and the
steps of the curve. It can take an attack at 2 to 1 on a fort of 1 for even odds, where the
attacker wins 4%. In DOS (`CWSTRAT2.BAS:350`) it is the same, and a fort of 2 counted as none
(fixed as G25 in `rule-changes.md`). Leaders count only on a roll of 1 in 10, when the computer's
aggression is 0.

**The author's intent.** He says "the computer AI ability is limited". The gap is probably not
meant: his odds on the battle screen overrate the weaker side in the same way, so he seems to
have thought the curve was gentle.

**Conclusion.** The computer could weigh an attack by the same chance the battle rolls, from
`battle_strengths`. The battle screen's odds could show that chance too, so the game has one
measure of a battle's odds.

## Checked and found sound

- **The Troops menu's cities.** `army_recruit_cities` walks the cities in order and stops when its
  list is full, which could favor the cities early in the list. At the Union's start, each of its
  11 cities is offered in 20% to 25% of months, by a simulation of 200,000 months. The lean is
  small.

## Suggested order

1. Make the help (`docs\CWSDOC.TXT`) and the manual (`docs\CWS.DOC`) say what the code does:
   the end conditions decide the winner, the points are the score, and the 100 points are for
   wiping out the enemy. No recorded screen changes except the help's.
2. Autoplay on the alternate map, then on the standard map with the two-player bonus paid. These
   are runs of the machine; they decide whether 3 is needed.
3. Decide the curve: show the true odds, or make the roll follow the shown odds while forts stay
   strong.
4. Let the computer use the battle's real chance.

Items 3 and 4 change how the game plays: each needs a row in `rule-changes.md` and the scripts
recorded again.
