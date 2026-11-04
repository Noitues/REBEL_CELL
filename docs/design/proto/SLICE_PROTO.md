# Slice prototype P2: build the tower from slice cards (designer 2026-11-03)

A separate prototype from P1 (`tools/proto_combat`, `COMBAT_PROTO.md`); the designer playtests both. Launch:
`godot --path . res://tools/proto_slice/proto_slice.tscn` (after `--`: `--seed=N`, `--no-words`, `--fight=easy|hard`).
**Two fights** (PROTO2d): every number of fight 1 lives in `tools/proto_slice/fight_easy.tres`, of fight 2 in
`fight_hard.tres`; the **Fight** button under the seed switches between them on the same seed. The solver log is
`SLICE_PROTO_TUNING.md`. **Fight 1** is the **first, easy fight for a new operator**: a beginner wins it comfortably,
good play visibly loses less. **Fight 2** (below) is the harder one, where most turns are a trade.

## The one puzzle
The tower starts **empty**. Your cards are **slices** you install into its six sockets. Where you put guns and shields
is the puzzle, and like any deckbuilder you may not draw the shields on the turn you need them.

**PROTO2b (2026-11-03 night): guns are the investment, shields the plug.** Testers found the GUN "a worse shield"
(every turn was "a card on each red -3"). Now a GUN shoots **every** drone in its sector, and the waves keep to **four
lanes** that shift by one sector per wave. A GUN set in front of a drone still on OUTER shoots it twice before it lands
and kills it, then keeps that lane clear for as long as the lane lasts, and is never hit; set in front of a fresh INNER
drone it still breaks. A SHIELD plugs this turn's hit. Each turn: plug the hits now, or eat one and invest in a gun.

## Board
- **Tower** in the center, **6 sockets**, all empty at the start. Socket n always faces sector n: **the tower never
  rotates**. Sector numbers 0-5 sit on the tower's rim (0 at the top, clockwise).
- **Two rings** of 6 sectors around it: **INNER** (hits the tower at the end of this turn) and **OUTER**.
- **Slices:** **GUN, 1 HP** (orange, a barrel on a square hub) and **SHIELD, 2 HP** (blue, a plate). White dots on a
  slice are its HP **as it will stand after this END TURN** (a hollow dot is HP lost, before or by this END TURN's hit;
  the hit's "-1" box says a hit lands; the tooltip gives "SHIELD 2->1"). An installed slice stays
  until it is destroyed or replaced. On a card the same white dots sit on the slice picture, labeled HP; the yellow
  circle is the energy cost.
- **Enemies:** one kind, the **Drone**: 2 HP, a letter (A, B, C...) for the whole fight. Drones walk straight in (they
  never change sector).
- **Lanes:** each wave uses 4 of the 6 sectors; the next wave keeps 3 of them and opens 1 new one. The next wave's
  sectors are the bright markers on the board's edge.
- **HP:** 72 (an empty socket costs 5). At 0 the fight is lost. Survive every wave to win.

## Turn
1. Draw to 4 cards and gain 2 energy (unspent energy is lost; unplayed cards are discarded; the deck reshuffles when
   empty). The deck is **4 GUN + 4 SHIELD**.
2. **Install** slices: each card costs 1 energy and goes into any socket. Installing on a filled socket **replaces**
   the slice there with a fresh one. Every install shows its result on the board at once; **Undo** takes back any
   install this turn. With a card picked, hovering a socket draws the board as it would stand after that install and
   prints what END TURN would then cost.
3. **END TURN** resolves, in this order (each step drawn on the board before you press it, then played back step by
   step after, about 1.5 s; a click or Space skips to the end):
   1. **Guns fire.** Each GUN deals 1 to **every** drone in its own sector (INNER first, then OUTER).
   2. **INNER hits.** Each INNER drone still alive hits the socket it faces. An installed slice takes 1 damage
      (destroyed at 0 HP; the excess never carries to you); an **empty socket costs you 5 HP**. The drone is spent by
      its hit and gone. Two drones on one socket hit in letter order (if the first breaks the slice, the second hits an empty
      socket).
   3. **OUTER steps in** to INNER, same sector.
   4. **The next wave** appears on OUTER (4 drones, sectors from the fixed seed). Its sectors are marked on the board's
      edge one turn ahead.

Fight: 8 waves of 4 (9 turns of play, the last wave hits at the 9th END TURN). One fixed seed per fight; **Restart**
replays the same fight, **New seed** draws another.

## What the board shows (this turn only)
- An **arrow from each GUN to the drone it will hit**, with the damage on the arrow; a skull on a drone the shot kills.
- An **arrow from each INNER drone to the socket it hits**: **red with the HP it costs** on an empty socket; **light grey
  with the slice HP it takes** ("-1" in a box) on a slice, and a **red cross** on the slice when the hit destroys it.
- A drone whose hit lands this END TURN is drawn **breaking** (darkened, cracked, its rim broken): it is spent by the
  hit. The slice it hits shows its HP after the hit.
- A **"next" ring** (dashed yellow, small skull) on a drone a gun's shot leaves one shot from dead, still facing the same
  standing gun: that is this END TURN's result, not a forecast.
- A bright **chevron** on the inner side of each OUTER drone (it steps straight in).
- A bright **marker on the edge** for each drone of the next wave.
- Hovering the deck | discard counter explains it.
- In the center, one big number: **HP lost this END TURN**.
- No text panel. Hovering anything names it and gives its numbers.

## Input
- Install: click a card, then click a socket (or drag the card onto the socket). Right click or Esc cancels; a click on
  nothing cancels too.
- Keyboard: 1-4 pick a card, Space ends the turn (and skips the playback), Z undoes, R restarts.

## Play harness for tester agents
`python tools/proto_slice/proto_slice_play.py <session_dir> new --seed N | move <id> | undo | restart | show`. Move ids
name the card and the socket, not the hand position: `gun_socket2`, `shield_socket0`, `end_turn`. Each call replays the
session (seed + move list in `session.json`) in a quiet windowed Godot (about 12 s) and writes `board.png` (1280x720,
normal words), `moves.txt` (state, sockets, drones, next wave and one line per legal move: id, words and the END TURN
cost after it) and, after `move end_turn`, `log.txt` (one plain line per resolved step).

## Rules choices (designer sketch fixed; the rest by solver, DECISIONS.md PROTO2)
- **Drones are consumed by their hit** (`drone_consumed` true). The other reading (a drone stays on INNER and hits
  every END TURN until a gun kills it) was built behind the same flag and measured: drones pile up faster than two
  installs a turn can answer, a drone in front of a shield can never be shot (one slice per socket), and no policy wins
  (RANDOM 0 %, GREEDY 0 % at these numbers; 0.38-0.9 GREEDY with half the drones, but fights of 9-24 turns).
- With drones consumed, **both slices matter**: a GUN placed while a drone is still OUTER shoots it twice (OUTER, then
  INNER) and kills a 2 HP drone before it hits; a SHIELD takes two hits over two turns but kills nothing.
- **PROTO2b levers (DECISIONS.md PROTO2b, SLICE_PROTO_TUNING.md):** L1 a gun fires at every drone in its sector
  (`gun_fires_all`) and L3 lanes (`lane_count` 4, `lane_shift_every` 1, `lane_shift` 1) are kept, with L4 retuning
  (hand 4, 8 waves, empty socket 5, HP 72). L2 (gun damage 2 vs drone HP 3) is the same game as damage 1 vs HP 2
  (two shots to kill either way; measured identical) and is not used. BEST invests in a gun (a socket no INNER drone
  faces) on 0.48 of turns and differs from GREEDY's plug-vs-invest choice on 0.31; installs 0.60 GUN / 0.40 SHIELD.
- A played card goes to the discard like any card; the slice on the tower is a board piece.
- Drones step straight in (`drone_steps` [0]); the P1 testers found sideways steps hard to follow, and the targets are
  met without them.

## Fight 2 (PROTO2d, `fight_hard.tres`): the same board and turn, three changes
Everything above holds; fight 2 changes only these (DECISIONS.md PROTO2d, SLICE_PROTO_TUNING.md PROTO2d):
1. **Waves of 5 on the 4 lanes:** one lane carries **two drones** each wave (they stand side by side in the sector).
2. **Heavy drone** (one per wave from wave 2 on): **3 HP**, drawn on an **armored hexagon plate** with three HP dots
   (its next-wave marker has the same light armor rim and a bar). A gun shoots any drone at most twice before it lands
   (OUTER, then INNER), so a heavy **always hits**: it takes 1 HP of the slice it faces (a GUN there breaks) or costs
   5 on an empty socket. Answer: a SHIELD in front of it, or let it break a gun (and buy the gun again).
3. **Slice lifetime (lever LIFE):** every slice, GUN or SHIELD, lasts **3 END TURNs** from the turn it is installed
   (replacing a slice starts a fresh one). The **yellow squares** along a slice's counter-clockwise edge are the END
   TURNs it has left **after** this one (a hollow square is the one this END TURN uses up, like the HP dots). With none
   left it **expires at this END TURN, after the hits** (it still takes this turn's hit): drawn with a **dashed yellow
   outline and an hourglass**; the tooltip says "expires at this END TURN". A placed gun now pays for two or three
   waves, not for the rest of the fight, so guns are bought again all fight long.
- **HP 38** (fight 1: 72). Hand 4, energy 2, deck 4 GUN + 4 SHIELD, 8 waves, empty socket 5: as fight 1.

## Viability checks (run by Claude before the designer plays)
1. **Solver** (`proto_slice_solver.gd`, 200 seeds, beam 6): see SLICE_PROTO_TUNING.md.
2. **No-words read:** 24 boards with every word hidden, a fresh model says what each gun hits, what each hit does,
   what each socket holds after END TURN and the HP lost (`proto_slice_quiz.py`).
3. **Input check:** scripted real mouse clicks (three points in each socket) and drags on every card and socket, 100 %
   registered (`tests/unit/test_proto_slice_input.gd`).
