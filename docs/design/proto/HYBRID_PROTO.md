# Hybrid prototype P4: slice cards on the lane wheel (designer 2026-11-05, PROTO4)

Designer: "Try the hybrid": P2's slices and buff cards (`tools/proto_slice`, SLICE_PROTO.md) on a board with P3's
visible incoming columns and one free wheel turn a turn (`tools/proto_lanewheel`, LANEWHEEL_PROTO.md). P3 on its own
is on hold. Placeholder look only. Launch (from the game-v2 checkout, branch `v2-proto-hybrid`):

```
godot --path . res://tools/proto_hybrid/proto_hybrid.tscn -- --seed=1 [--fight=easy|hard] [--deck=main|guns|shields|tempo] [--consistency=swap|keep] [--no-words]
```

Keys: 1-5 pick a card, click a lane (anywhere on its row; HARDEN / CHARGE anywhere on the board) or drag the card
there; Q / E or Up / Down turn the wheel; S makes the hand move on the picked card (or drop a card on the SWAP / KEEP
spot above END TURN); Space END TURN; Z undo; R restart; Esc / right click cancel. The buttons on the right: Undo,
Restart, New seed, **Fight** (1 easy / 2 hard), **Deck** (cycles fight 2's decks, shows the deck's HP), **Hand move**
(swap <-> keep 1; restarts the same seed). Solver log: HYBRID_TUNING.md. Decisions: DECISIONS.md PROTO4.

## Board
- **Our wheel** on the LEFT edge: 6 sockets, one per **lane** (row). Lanes wrap (the top lane is next to the bottom one).
  Each socket carries its own small number (it turns with the wheel); each lane's own number stands left of column 1.
- **Columns 1-6** run to the right (column 1 is next to the wheel). The dashed **next** column on the far right holds the
  next wave: it enters column 6 at this END TURN. The opening waves stand on columns 4-6, so every enemy is in sight
  for 6 END TURNs before it arrives.
- **Enemies** (P3's): **walker** (red circle, 2 HP, hits for 3), **tough** (fight 2; dark hexagon, 3 HP), **drifter**
  (fight 2; purple diamond, 2 HP, moves one lane DOWN with each step, wrapping). Letters name them for the whole fight;
  dots above are HP (hollow = taken by this END TURN's shots).
- **HP:** per fight / deck (below). At 0 the fight is lost; it is won when every wave has entered and the board is clear.

## Cards (P2's, adapted to lanes with the smallest change)
Each card costs its energy (the yellow circle). A **slice** installs into the socket facing a lane (a filled socket is
replaced by the fresh slice). A **buff** installs nothing: AMP / EXTEND / MIRROR pick a lane (their area starts there
and runs down, wrapping), HARDEN covers every lane, CHARGE acts at once. Buffs act at END TURN, first, on the slices
standing in their lanes then, so the order of a turn's cards never matters; **buffs stay on their lanes** (turning the
wheel after an AMP moves the slice out of the AMP'd lanes).

| card | energy | what it does |
|---|---|---|
| GUN (slice, 1 HP) | 1 | shoots the **nearest** enemy of its lane for 1, every END TURN (range: the whole lane) |
| SHIELD (slice, 2 HP) | 1 | takes the hits of the enemies reaching its socket |
| SWEEP (slice, 1 HP) | 2 | shoots the nearest enemy of each of the **two lanes beside it** (not its own) |
| REPEL (slice, 1 HP) | 1 | before the hits, pushes its lane's front enemy back 1 column; it then steps back: held one turn. No damage |
| DECOY (slice) | 1 | absorbs **every** hit on its socket this END TURN, then goes (EXTEND does not keep it) |
| AMP (buff, 2 lanes) | 1 | slices there do double this END TURN (a GUN / SWEEP shoots for 2, a blocker has twice its HP) |
| EXTEND (buff, 3 lanes) | 1 | slices there last 1 END TURN longer |
| HARDEN (buff, all lanes) | 0 | +1 HP on every slice this END TURN (hits take it first) |
| MIRROR (buff, 1 lane) | 1 | a copy of that lane's slice works in the opposite lane (3 away) this END TURN, then goes; it replaces what stood there |
| CHARGE (buff) | 0 | +1 energy now |
| DRAW (pool only) | 0 | draw 2 now (not in a shipped deck: dominant in P2) |

**Lifetime (the key lever, provisional):** a slice works for **`slice_life` END TURNs** after it is installed, then goes
(after that END TURN's hits). The yellow squares on a slice count the END TURNs it still works; a slice going at this
END TURN wears a dashed yellow outline. See HYBRID_TUNING.md for lifetime 1 / 2 / 3.

## Turn
1. Draw to the hand size and gain the energy (unspent energy is lost; unplayed cards go to the discard, a kept card
   stays). The first hand holds a GUN.
2. In any order, each undoable (Z) except a swap:
   - **Turn the wheel** one step up or down: every slice moves one lane (wrapping), with its HP and lifetime. The first
     step a turn is **free**; each step beyond it costs 1 energy; a step back refunds. At most half a turn a turn. The
     buttons say "free" or show the energy the next step costs.
   - **Play cards** (above).
   - **The hand move** (one of two, the launch flag / the Hand move button): **swap** (free, once a turn: discard a
     card, draw the next; can't be undone) or **keep 1** (mark a card: it stays in hand for next turn; "STAYS NEXT
     TURN" on the card; Z takes the mark back).
3. **END TURN** (Space): 0. buffs act (MIRROR copies first); 1. shooters fire, top lane first (a GUN at its lane's
   nearest enemy, lowest column then letter; SWEEP at the lanes beside); 1b. REPELs push; 2. enemies on column 1 reach
   the wheel, by letter: a slice loses 1 HP (buff HP first; destroyed at 0), a DECOY absorbs, an empty socket costs the
   enemy's hit in HP; the enemy is spent either way; 2b. slices age (one whose time is up goes; a DECOY and a copy
   always go); 3. the rest step one column left (a drifter also one lane down); 4. the next wave enters column 6.

## What the board shows (this turn only, exact)
- A yellow **shot line** from each shooter to the enemy it hits, the damage in a yellow dot; the targeted enemy wears a
  **yellow ring** (of two enemies stacked in one cell, the ring says which one the gun shoots); a yellow X on a kill.
- An **arrow into the wheel** from each enemy that reaches it: a red box with the HP it costs on an empty socket, a grey
  box with the slice HP it takes, an infinity on a DECOY; a red X on a slice the hit breaks. Slice HP dots show its HP
  after END TURN (hollow = lost); pink / green dots are this END TURN's AMP / HARDEN HP.
- A grey arrow from every other enemy to a **dashed outline: where it will stand after END TURN**; a purple arrow on an
  enemy a REPEL pushes.
- This turn's buffs: a colored band right of the wheel on each lane they cover (pink AMP, yellow EXTEND, green HARDEN,
  light blue MIRROR with a dashed arrow to its copy, drawn faint in its lane).
- **Hover previews:** a picked card over a legal target redraws the board as it would stand after that play (its lane
  or area outlined); the pointer on a rotate button redraws it turned.
- The big number on the right: **HP lost at this END TURN**. No tutorial (by design).

## Fights (`tools/proto_hybrid/fight_easy.tres`, `fight_hard.tres`)
Both: 6 lanes x 6 columns, **lifetime 2**, energy 2 (one free wheel step, extra steps 1 energy), swap by default,
the first hand holds a GUN, an empty socket costs the enemy's hit (3). Numbers by solver (HYBRID_TUNING.md), provisional.
- **Fight 1 (easy):** deck 4 GUN, 4 SHIELD, 1 HARDEN, 1 EXTEND; hand 4; HP 20; walkers only; 10 waves (3, then nine of
  4), the first three on the board at the start. 6 seeds beam 2: BEST loses 1.0, GREEDY 6.5 (always wins), RANDOM 63.
- **Fight 2 (hard):** hand 5; 12 waves of 4-5 (4,4,4,5,4,5,4,5,5,4,5,5), up to 2 tough / drifter a wave from wave 2.
  The **Deck** button picks one of four decks, each with its own HP:
  - `main` (21): 4 GUN, 4 SHIELD, 2 REPEL, 1 SWEEP, 1 DECOY, 2 AMP, 2 EXTEND, 2 HARDEN, 1 MIRROR, 2 CHARGE; **HP 32**
    (6 seeds beam 2: BEST 20.0, GREEDY 27.0, GREEDY wins 0.83, RANDOM 0).
  - `guns` (17): 6 GUN, 3 SHIELD, 3 AMP, 3 MIRROR, 2 CHARGE; **HP 43**.
  - `shields` (18): 6 SHIELD, 3 GUN, 3 HARDEN, 3 EXTEND, 1 CHARGE, 1 REPEL, 1 DECOY; **HP 22**.
  - `tempo` (17): 4 REPEL, 3 SWEEP, 3 GUN, 3 SHIELD, 2 CHARGE, 2 EXTEND; **HP 40**.

## Play harness for tester agents
`python tools/proto_hybrid/proto_hybrid_play.py <session_dir> new --seed N [--fight easy|hard] [--deck main|guns|shields|tempo]
[--consistency swap|keep] | move <id> | undo | restart | show`. Each call replays the session in a quiet windowed Godot
and writes `board.png` (1280x720), `moves.txt` (state, sockets with HP and lifetime, enemies, next wave, one line per
legal move with the END TURN cost after it) and, after `move end_turn`, `log.txt`. Move ids: `gun_lane2`,
`amp_lane5` (lanes 5 and 0), `harden`, `charge`, `swap_gun` / `keep_gun`, `rotate_up`, `rotate_down`, `end_turn`.

## Tools
- Solver: `tools/proto_hybrid/proto_hybrid_solver.gd` (BEST beam / GREEDY / RANDOM), run ONLY through
  `python tools/run_solver.py --max-par 1 ...` (header of the file).
- Shots: `--shots=DIR` through `tools/run_windowed.py` (8 boards + no-words copies + truth JSON + hover frames).
- Tests: `tests/unit/test_proto_hybrid_rules.gd` (preview == resolve over random play with swaps and keeps, rotation
  with lifetimes, the buffs on lanes, stacked targets, REPEL, DECOY, swap, keep-1, fights and decks load, seeded
  replay), `test_proto_hybrid_input.gd` (every card on every target by click at three points and by drag, the swap /
  keep spot by drag, click and S, the toggles, rotate buttons and keys, move ids), `test_proto_hybrid_play_harness.gd`.
