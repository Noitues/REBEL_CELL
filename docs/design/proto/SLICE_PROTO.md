# Slice prototype P2: build the tower from slice cards (designer 2026-11-03)

## The pattern (designer 2026-11-04, PROTO2e)
**Slice cards are simple and basic (GUN, SHIELD, ...). Buff cards change slices. Buffs take a draw and an energy from
slices, so deck mix is a real decision and a design lever.** New cards come in these two families: a basic slice is one
plain rule on one socket; a buff (or alter) card changes the slices in an area, or the hand. The levers are a slice
type's lifetime and HP, the number of each card in the deck, energy, hand size, card cost and the buff numbers.

A separate prototype from P1 (`tools/proto_combat`, `COMBAT_PROTO.md`); the designer playtests both. Launch:
`godot --path . res://tools/proto_slice/proto_slice.tscn` (after `--`: `--seed=N`, `--no-words`,
`--fight=easy|hard`, `--deck=main|guns|shields|tempo`; the old `--fight=hard_guns` etc. still work).
**Fights** (PROTO2d, PROTO2f, PROTO2g): every number of fight 1 lives in `tools/proto_slice/fight_easy.tres`; fight 2
has **four decks** (PROTO2g, designer: "make each themed deck an option to choose"), the same enemies with another
deck and its own HP: `main` (`fight_hard.tres`), `guns`, `shields`, `tempo` (`fight_hard_guns.tres`, ...). The
**Fight** button under the seed switches fight 1 / fight 2; the **Deck** button under it cycles fight 2's decks and
shows the deck's HP ("Deck: guns, 30 HP"; on fight 1 it goes to fight 2), both on the same seed. The solver log is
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
- **Enemies:** one kind, the **Drone**: 2 HP (the number in its body), a name for the whole fight (A..Z, then A2, B2...;
  PROTO2g: unique, the letters used to repeat). Drones walk straight in (they never change sector). A drone a REPEL
  pushed back at the last END TURN wears a purple ring and an outward chevron until it steps in again (PROTO2g tester:
  a pushed drone looked gone).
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
- An **arrow from each GUN to every drone it will hit**, with the damage on the arrow; a skull on a drone the shot kills.
  A shot at an INNER drone starts inside the slice (PROTO2f: the drone touches the tower's rim, so a rim-to-drone arrow
  had no length and testers saw only the OUTER shot); its damage badge sits beside it and a slice-hit box sits on the
  hit arrow's side.
- An **arrow from each INNER drone to the socket it hits**: **red with the HP it costs** on an empty socket; **light grey
  with the slice HP it takes** ("-1" in a box) on a slice, and a **red cross** on the slice when the hit destroys it.
- A drone whose hit lands this END TURN is drawn **breaking** (darkened, cracked, its rim broken): it is spent by the
  hit. The slice it hits shows its HP after the hit.
- A **"next" ring** (dashed yellow, small skull) on a drone a gun's shot leaves one shot from dead, still facing the same
  standing gun: that is this END TURN's result, not a forecast.
- A bright **chevron** on the inner side of each OUTER drone (it steps straight in).
- A bright **marker on the edge** for each drone of the next wave.
- Hovering the deck | discard counter explains it. **Energy left** is a yellow number beside the energy dots (PROTO2f).
- A card's words fit inside the card (three lines; PROTO2f shortened AMP's and REPEL's: "Delays INNER drones in its
  sector 1 turn. No damage").
- In the center, one big number: **HP lost this END TURN**.
- No text panel. Hovering anything names it and gives its numbers.

## Input
- Install: click a card, then click a socket (or drag the card onto the socket). Right click or Esc cancels; a click on
  nothing cancels too.
- Keyboard: 1-5 pick a card (fight 2 holds 5), Space ends the turn (and skips the playback), Z undoes, R restarts,
  S makes the fight's consistency move (fight 2: swap the picked card).
- **Swap** (fight 2, PROTO2g): drag a card onto the **Swap** spot above END TURN (two arrows in a circle), or pick a card
  and click the spot, or pick it and press S: it is discarded and the next card is drawn. Free, once a turn; the spot's
  dot is filled while the swap is open and hollow once used. A card you can't afford can still be picked to swap it.
  A draw can't be undone: Undo stops at a swap (and at a DRAW card), the cards played before it stay played.
- A buff card with an area (AMP, EXTEND, MIRROR): pick it, then hover a socket: the area that **starts there** (clockwise) is
  outlined and the board shows the END TURN with it; click (or drop) to play it there. HARDEN, CHARGE and DRAW have no pick:
  click any socket or the core.

## Play harness for tester agents
`python tools/proto_slice/proto_slice_play.py <session_dir> new --seed N | move <id> | undo | restart | show`. Move ids
name the card and the socket, not the hand position: `gun_socket2`, `shield_socket0`, `end_turn`; a buff names the
socket its area starts at (`amp_socket5` = sockets 5 and 0) or only its kind when it has no pick (`harden`, `charge`);
the swap is `swap_<card>` (`swap_amp`). `new --seed N --deck guns` plays fight 2 with that deck. Each call replays the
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

## Fight 1 (PROTO2f): one buff
Fight 1 keeps its enemies, hand 4, energy 2 and 72 HP, and adds **one HARDEN (0 energy)** to its 4 GUN + 4 SHIELD deck
(9 cards): the simplest buff to read (no pick, a green ring, +1 HP on every slice this END TURN), so a new operator meets
the pattern early. Numbers in SLICE_PROTO_TUNING.md PROTO2f.

## Fight 2 (PROTO2e, PROTO2f, PROTO2g; `fight_hard.tres` + the decks): lifetime 1, buff cards, the swap
Fight 2 keeps PROTO2d's enemy side (waves of 5 on the 4 lanes, one lane doubled; a **heavy drone**, 3 HP on an armored
hexagon, one per wave from wave 2) and changes the player side (DECISIONS.md PROTO2e, PROTO2f; SLICE_PROTO_TUNING.md):
1. **Lifetime 1:** a slice works for the END TURN after it is placed, then goes (after the hits). Every slice shows the
   expiry mark (dashed yellow outline and hourglass) unless EXTEND keeps it.
2. **Buff cards** (they install nothing). A buff acts **at END TURN, first**, on the slices standing in its area
   **then**, so the order of a turn's cards never matters (a buff played before the slice works).
   - **AMP** (1 energy; pick 2 adjacent sockets, a third of the tower; 6 choices): slices there do **double** this END
     TURN: a GUN shoots for 2 (a 2 HP drone dies to one shot, on either ring), a SHIELD takes twice the hits (2 HP -> 4).
     Pink band; pink x2 chip and pink HP dots on the slice.
   - **EXTEND** (1 energy; pick 3 adjacent sockets, half the tower): slices there get **+1 lifetime** (it stays: the
     slice stands one more turn). Yellow band; the added lifetime square has a white rim and the expiry mark goes.
   - **HARDEN** (**0 energy**, PROTO2f; no pick): **+1 HP to every slice** this END TURN (taken first by the hits, gone
     after; PROTO2g card words: "Hits take it first", so a slice EXTEND keeps still has its own HP next turn). Green ring
     all the way round; a green HP dot on each slice.
   - **MIRROR** (1 energy; pick 1 socket): at END TURN a copy of the slice there stands in the opposite socket and works
     like it this END TURN (a copy holds no card). Light blue dashed arrow across the core; the copy is drawn faint.
   - **CHARGE** (0 energy, no pick): **+1 energy now**. It costs a draw, not energy: a hand slot turned into energy.
3. **Slices besides GUN and SHIELD:**
   - **REPEL** (1 energy, 1 HP, purple with an outward chevron): before the hits, it pushes the INNER drones of its
     sector back to OUTER (purple arrow); they skip this END TURN's step in, so they **hit one turn later**. It **does no
     damage** (designer 2026-11-04: as built) and is not hit by a drone it pushes.
   - **SWEEP** (**2 energy**, PROTO2f; 1 HP, pale yellow, two sideways barrels): shoots every drone in the **two sectors
     beside it** (not its own), INNER then OUTER, 1 each.
4. **Swap** (PROTO2g, replaces PROTO2f's hand floor; `consistency` "swap"): once a turn, free, discard one card from hand
   and draw one (the Swap spot above END TURN, or S; move `swap_<card>`). It can't be undone. The hand floor
   (`min_slice_cards`) is 0 on every deck; the lever stays. Measured against a fight-wide redraw, keeping a card and a
   1-energy cycle (SLICE_PROTO_TUNING.md PROTO2g): the swap cuts hand luck most and is used on about 0.7 of turns.
5. **Opening hand** (PROTO2g, `opening_guns` 1): the first hand holds a GUN (every drone starts OUTER, where only a gun
   does anything; a tester's all-SHIELD first hand had no useful play).
- Several AMPs on one socket multiply; HARDEN is added before AMP doubles a blocker's HP. Buffs on empty sockets do
  nothing. AMP doubles a shot's damage (GUN, SWEEP) or a blocker's HP (SHIELD, REPEL, DECOY); never a shooter's HP.
- **Decks** (PROTO2g: the Deck button / `--deck=`; same enemies and rules, each its own deck and HP; hand 5, energy 3,
  8 waves, empty socket 5):
  - `main` (20): 4 GUN, 4 SHIELD, 2 REPEL, 1 SWEEP, 2 AMP, 2 EXTEND, 2 HARDEN, 1 MIRROR, 2 CHARGE; **HP 32**.
  - `guns` (17): 6 GUN, 3 SHIELD, 3 AMP, 3 MIRROR, 2 CHARGE; **HP 30**. Shoot first: AMP'd and mirrored guns.
  - `shields` (18): 6 SHIELD, 3 GUN, 3 HARDEN, 3 EXTEND, 1 CHARGE, 1 REPEL, **1 DECOY** (PROTO4); **HP 42**. Block
    and hold.
  - `tempo` (17): 4 REPEL, 3 SWEEP, 3 GUN, 3 SHIELD, 2 CHARGE, 2 EXTEND; **HP 30**. Push drones back, sweep the
    lanes beside; longer fights.
- **DECOY** is in the `shields` deck (PROTO4, designer 2026-11-05 "Yes add decoy"; SLICE_PROTO_TUNING.md PROTO4 item D);
  in the pool for the others. **DRAW** is in the pool only (config `deck_counts` puts it in a fight):
  - **DECOY** (PROTO2g, 1 energy, `decoy_absorbs_all`): absorbs **every** hit on its socket this END TURN (no HP drops;
    an infinity sign where the HP dots go and in the hit's box), then goes, whatever its lifetime (EXTEND does not keep
    it). At 2 energy it is rarely played and dilutes the deck; at 1 it is live (0.88 of the times held) but changes the
    loss little.
  - **DRAW** (PROTO2g, 0 energy): draw 2 cards now (can't be undone). Dominant: played whenever held and a quarter off
    the loss, so it is not shipped.
## Viability checks (run by Claude before the designer plays)
1. **Solver** (`proto_slice_solver.gd`, 200 seeds, beam 6): see SLICE_PROTO_TUNING.md.
2. **No-words read:** 24 boards with every word hidden, a fresh model says what each gun hits, what each hit does,
   what each socket holds after END TURN and the HP lost (`proto_slice_quiz.py`).
3. **Input check:** scripted real mouse clicks (three points in each socket) and drags on every card and socket, 100 %
   registered (`tests/unit/test_proto_slice_input.gd`).
