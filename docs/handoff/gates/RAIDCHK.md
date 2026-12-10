# RAIDCHK: can a sensible first-time placement survive the first raid? (designer 3A; measured, nothing tuned)

Base: port-campaign-b @ 086db3f74 (four-wedge shipped). Tool: `tools/raidchk/` (`raidchk.gd` / `.tscn` one run, `run_all.py` the
runner, `table.py` the table). Headless; no rule, content, config or test touched. Raw runs: `D:/rc_tmp/raidchk/out2` (a, b), `out3` (c, d).

## Answer

**Yes.** With what the player already holds plus the cheap shop (weapons 3-4 credits, devices 2-5), a careful placement holds the
first raid with the HQ untouched on every start measured (HQ 20 -> 20, no campaign over). The audit's B4 loss is real but it is the
state nobody should be left in: the planner deals weapons **undocked** (an undocked weapon does not fire) and the starting guns are
too weak to matter, so "default pieces only" kills nothing and the campaign ends (jump start: HQ 20 -> 0). What decides it is not a
number in the raid but whether the player (1) docks every weapon, (2) trades the starting pistols up in the shop, (3) puts the
devices down. Nothing in the first raid needs tuning to be survivable; it needs the planner to lead the player to those three steps
(M8 in ALPHA_AUDIT) or deal the pieces docked.

## Cases (the rule I used for each)

- **a, nothing placed.** The raid as dealt, no purchase, nothing docked or placed (this is the audit's B4 state; the planner puts the
  operatives on their beacons only).
- **b, the dealt pieces on the first legal cell.** Every held weapon on the first legal socket (lowest cell id), every device in hand
  on the first legal cell, no purchase. A player who clicks the first thing offered.
- **c, sensible (a careful first-timer, no search).** Per planning step: (1) buy: each operative's weapon is traded up to the dearest
  shop weapon that costs more than what it holds, a free slot takes the dearest shop weapon, and attack / slow / block devices on offer
  are bought, all while 40 % of the raid credits stay unspent; (2) dock every held weapon on the street cell with the most paths through
  it among its operative's sockets, nearest the beacon first; (3) road devices (mine, barricade, tar, shock) on the busiest legal road
  cell nearest the safehouse, beside-the-road devices (beacon, sentry, lure, mast) on the legal cell nearest the docked weapons. Talent
  offers: take the first. Same rule again before each later round and stop.
- **d, best I can find.** c, then a greedy search per stop: every shop weapon swapped into every fielded operative and docked on its best
  socket, every device on offer on its best cell, every docked weapon and placed device moved to every legal cell, accepting any move that
  improves "fewer leaked, then more killed, then core" on a copy that plays the stop out (3 passes). It is a local search, not an optimum.

Start states: the `raid_incoming` jump start (seed 2, Heat 25; the jump pilot with fights passed by `dev:win`) and the first raid of a real
campaign on seeds 1 and 3. Seeds 2 and 7 never reach a raid in a real campaign with the flow-driver pilot (it loses a street fight: Heat 26 /
29, result lost, with four-wedge and with `takeover`), so for seed 7 the jump pilot is used (same state as `raid_incoming`, seed 7); seed 2 is
the shipped jump start. Both jump pilots ran with the fight seam flipped to `takeover` in the tool's process (see Bugs).

## Table (HQ damage = 1 per leaked unit at the HQ stop, HQ integrity 20)

| start | case | site stop: leaked / killed of units | HQ stop: leaked / killed of units | HQ damage | HQ integrity | sites lost | campaign over |
|---|---|---|---|---|---|---|---|
| raid_incoming jump (seed 2) | a | 7 / 0 of 29 (core 0) | 28 / 0 of 21 (core 0) | 20 | 20 -> 0 | A1 | YES (HQ overrun) |
| raid_incoming jump (seed 2) | b | 6 / 1 of 29 (core 0) | 27 / 0 of 21 (core 0) | 20 | 20 -> 0 | A1 | YES (HQ overrun) |
| raid_incoming jump (seed 2) | c | 0 / 27 of 29 (core 8) | not reached (site stop held) | 0 | 20 -> 20 | none | no |
| raid_incoming jump (seed 2) | d | 0 / 29 of 29 (core 8) | not reached (site stop held) | 0 | 20 -> 20 | none | no |
| seed 1 (real campaign) | a | 18 / 0 of 29 (core 0) | 17 / 0 of 11 (core 0) | 17 | 20 -> 3 | B1 | no |
| seed 1 (real campaign) | b | 18 / 0 of 29 (core 0) | 18 / 1 of 11 (core 0) | 18 | 20 -> 2 | B1 | no |
| seed 1 (real campaign) | c | 18 / 0 of 29 (core 0) | 0 / 22 of 11 (core 8) | 0 | 20 -> 20 | B1 | no |
| seed 1 (real campaign) | d | 13 / 1 of 29 (core 0) | 0 / 28 of 11 (core 8) | 0 | 20 -> 20 | B1 | no |
| seed 3 (real campaign) | a | 8 / 0 of 29 (core 0) | 16 / 0 of 21 (core 0) | 16 | 20 -> 4 | B1 | no |
| seed 3 (real campaign) | b | 7 / 1 of 29 (core 0) | 12 / 4 of 21 (core 0) | 12 | 20 -> 8 | B1 | no |
| seed 3 (real campaign) | c | 15 / 3 of 29 (core 0) | 0 / 23 of 11 (core 8) | 0 | 20 -> 20 | B1 | no |
| seed 3 (real campaign) | d | 0 / 29 of 29 (core 8) | not reached (site stop held) | 0 | 20 -> 20 | none | no |
| seed 7 (jump pilot) | a | 6 / 2 of 29 (core 0) | 16 / 0 of 21 (core 0) | 16 | 20 -> 4 | A1 | no |
| seed 7 (jump pilot) | b | 11 / 18 of 29 (core 0) | 11 / 0 of 0 (core 0) | 11 | 20 -> 9 | A1 | no |
| seed 7 (jump pilot) | c | 0 / 29 of 29 (core 8) | not reached (site stop held) | 0 | 20 -> 20 | none | no |
| seed 7 (jump pilot) | d | 0 / 29 of 29 (core 8) | not reached (site stop held) | 0 | 20 -> 20 | none | no |

Reading it: "core 0" = the stop was lost (the site falls, the raid walks on to the HQ stop); "core 8" = the stop was held. a and b lose
the site every time and take 11-20 HQ damage; the jump start (a, b) is the only one that ends the campaign (the site stop's leaked units
walk on and count again at the HQ stop: 28 leaked at a stop that sent 21). c and d never touch the HQ. On seeds 1 and 3 even d / c lose
the site stop B1 once (seed 1 under d too: 13 leaked), so a first raid can still cost the site, never the run.

## What the player holds at the first raid, and what it sends

| | jump (seed 2) | seed 1 | seed 3 | seed 7 (jump) |
|---|---|---|---|---|
| Heat / raid | 25 / Raid 1 | 32 / Raid 1 | 31 / Raid 1 | 25 / Raid 1 |
| route stops | A1 (claimed), HQ | B1 (claimed), HQ | B1, HQ | A1, HQ |
| crew | 1 SAPPER at A1 (fights) | 1 SAPPER at HQ (sits out the site stop) | 1 FIXER at HQ (sits out) | 1 SAPPER at A1 |
| fighters in the raid | SAPPER + 2 bot GUNNERs | 2 bot GUNNERs | 2 bot GUNNERs | SAPPER + 2 bots |
| weapons held | BULWARK, 2 PISTOL | 2 PISTOL | 2 PISTOL | CROSS, 2 PISTOL |
| weapon slots per operative | 1 | 1 | 1 | 1 |
| devices in hand | MINE, 2 BEACON | 2 BEACON | 2 BEACON | MINE, BARRICADE, 2 BEACON |
| raid credits (carried in) | 11 | 87 (80 at home) | 101 (90 at home) | 7 |
| shop (price) | SLICK 4, BOUNTYG 4, THERM 4, SMG 3, PULSE 4 | LANEG 3, THERM 4, TESLA 4, SHOTGUN 4, DRONES 4 | SMG 3, BULWARK 4, SONIC 4, TESLA 4, BLADE 4 | COIL 4, SMG 3, BOUNTYG 4, RAIL 4, CROSS 4 |
| device shop (price) | BEACON 5, MAST 3 | DRONE 3, MINE 3 | SENTRY 3, SHOCK 3 | SHOCK 3, LURE 3 |
| turret assets | none | 2 | none | none |
| docked at the start | nothing | nothing | nothing | nothing |

The raid sends 29 units in 3 waves (8, 10, 11) at the site stop (kind H or B, "Easy", unit hp about 74 after Heat scaling -7 to -9 %), then
11-21 more at the HQ stop. Core is 8 and each breaching unit costs 4, so two breaches lose a stop; units reach the core by tick 2-4. A
starting PISTOL is 2 shots of 1 damage: against 74 hp that is no defense, which is why a and b kill 0-2 of 29.

## Which lever bites most (numbers)

1. **What the player holds and has docked: biggest.** Same raid, same HQ, same credits: a 0 kills / HQ -16 to -20; c 27-29 kills / HQ 0. The
   swing is entirely placement and a 3-4 credit weapon trade-up per operative (c's only purchases; seeds 1 and 3 carry 87-101 credits and
   spend about a tenth). An earlier c without the trade-up (only free slots; none exist at level 1) killed 0-3 and cost HQ 11-13 on seeds 1
   and 3, so docking alone is not enough: the pistols must be replaced.
2. **HQ damage per leak and integrity: decides whether a bad first raid is fatal.** HQ damage is 1 per leaked unit at the HQ stop
   (`route_hq_dmg` 1, `route_hq_per_unit` 1, `hq_raid_cap_pct` 100 = no per-raid cap), HQ is 20. a / b leak 11-28 there: the HQ is 20 -> 2..9
   on seeds 1, 3, 7 and 20 -> 0 (campaign over) only on the jump start, where 28 leaked in total. Fewer than 20 leaks leaves a run alive; the
   jump start is the single case past the line, by 8.
3. **What the raid sends: not the lever.** 29 + 11..21 units is beaten by c with 8 credits of purchases. The count would matter only to a
   player who does nothing (a / b), where it is already far past what any starting kit can stop.
4. **Carry-over of leaks is a hidden multiplier.** Units that leak at the site stop are charged again at the HQ stop (jump a: 7 leaked at A1,
   then 28 "leaked" at an HQ stop that sent 21; seed 7 b: 11 leaked, then HQ damage 11 from 0 new units). That is what turns a lost site
   into a lost campaign on the jump start. If the designer wants the first raid not to be able to end the run, this is the one number to
   look at, not the wave size.

## Looks like a bug / for the designer (not changed)

- **Jump start cannot run under four-wedge.** `BJumpDriver.next_move` reads `c.fight.outcome`; with four-wedge the street fight is `ss.fw`
  and `c.fight` is Nil, so `--jump=raid_incoming` (and every jump state that passes a fight) hits "Invalid access to property 'outcome' on
  a base object of type Nil" (b_jump_driver.gd:125; `dev:win` / `dev:lose` also read `c.fight`). Common rules say a change that breaks a jump
  start fixes the driver in the same commit; FWB32 did not. This tool flips the seam to `takeover` in its own process to reach the state.
- **Why `b_capture` never reached `14_raid_board`.** `Driver.next_move` (tests/helpers/b_flow_driver.gd) has no branch for the
  brief or the raid screen and returns "" there, so the capture loop breaks right after `13_brief_route`. I could not tell from the files whether
  an earlier driver handled it; it is not four-wedge specific. Not run windowed (headless only).
- The planner deals weapons undocked and the operatives' own SAPPER / FIXER sits at HQ during a site raid on B1 (seeds 1, 3): two
  level-1 bot GUNNERs with a pistol each fight the site. Both are by rule (stationing, bots fill empty places), but they are what makes the
  first site stop unwinnable for c on seeds 1 and 3.
- A level-1 operative has 1 weapon slot, so the trade-up is a replace; the unbought pistol goes to the inventory.
- Placed pieces: I spot-checked the plan lines (docked cells and devices as asked) and saw no piece dropped; not audited exhaustively.
- Seeds 2 and 7 do not reach a first raid in a real campaign with the flow pilot (it loses a street fight first). That is pilot skill, not a
  rule finding.

## Reproduce

`python tools/raidchk/run_all.py <out_dir> jump,1,3,jump7 abcd` (one Godot at a time, about 1-2 min per run), then
`python tools/raidchk/table.py <ab.jsonl> <cd.jsonl>`. Env for one run: `RC_SEED` (`jump`, `jumpN`, N), `RC_CASE` (a, b, c, d), `RC_FIGHT=takeover`,
`RC_DEBUG=1` (per-round plan lines).
