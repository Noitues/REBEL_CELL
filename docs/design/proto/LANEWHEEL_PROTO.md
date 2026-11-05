# Lane wheel prototype P3: lanes plus a turning wheel (designer 2026-11-04, PROTO3)

A third combat prototype beside P1 (`tools/proto_combat`, the fixed wheel) and P2 (`tools/proto_slice`, slice install).
Designer: "take plants vs zombies approach and enable rotations ... player on left and enemy wave incoming on right."
Placeholder look only (shapes and letters); the look is done elsewhere. Launch (from the game-v2 checkout):

```
godot --path . res://tools/proto_lanewheel/proto_lanewheel.tscn -- --seed=1 [--fight=easy|hard] [--no-words]
```

## Board
- **Our wheel** stands on the LEFT edge: 6 sockets, one per **lane** (row). Lanes wrap: the top lane is next to the
  bottom one (wrap marks at the wheel's ends). Each socket carries its own small number (it turns with the wheel).
- **Columns 1-6** run to the right: distance. Column 1 is next to the wheel. A dashed **next** column on the far right
  shows the next wave: it enters column 6 at this END TURN. With the opening waves already standing on columns 4-6,
  every enemy is in sight for 6 END TURNs before it arrives.
- **Slices** (cards install them; they STAY until destroyed, no lifetime): **GUN** (1 HP, orange square with a barrel)
  shoots the **nearest** enemy in its lane, 1 damage, every END TURN (range: the whole lane). **SHIELD** (2 HP, blue
  plate) shoots nothing. Installing on a filled socket replaces the slice with a fresh one.
- **Enemies** carry a letter (A, B, ... AA) for the whole fight; dots above are HP.
  - **Walker** (red circle): 2 HP, hits for 3.
  - **Tough** (fight 2; dark hexagon with a light rim): 3 HP, hits for 3.
  - **Drifter** (fight 2; purple diamond with a down arrow): 2 HP, hits for 3, moves one lane DOWN with each step
    (the bottom lane wraps to the top).
- **HP 20.** At 0 the fight is lost; the fight is won when every wave has entered and the board is empty.

## Turn
1. Draw to the hand size, gain the energy (unspent energy is lost; unplayed cards go to the discard).
2. In any order, each one undoable (Z):
   - **Turn the wheel** one step up (Q / Up arrow / the upper button) or down (E / Down arrow / the lower button):
     every slice moves one lane, wrapping. The first step a turn is **free**; each step beyond it costs **1 energy**;
     a step back toward where the wheel started this turn refunds. At most half a turn (3 steps) a turn.
   - **Play a card** (1 energy each): click the card (or 1-5), then a lane (anywhere on its row) or, for SHIFT, a column;
     or drag the card onto it. Right click / Esc cancels.
     - **GUN / SHIELD**: install into the socket facing that lane.
     - **PUSH** (fight 2): the lane's front enemy goes back 1 column (not past column 6).
     - **SHIFT** (fight 2): every enemy of the column moves one lane down (wrapping).
3. **END TURN** (Space) resolves, in this order:
   1. **Guns fire**, top lane first: each GUN deals 1 to the nearest enemy of its lane (lowest column, then letter).
   2. **Enemies on column 1 reach the wheel**: each hits the socket of its lane. A slice there loses 1 HP (destroyed at
      0); an empty socket costs the enemy's hit in HP. The enemy is spent either way.
   3. **The rest step one column left** (a drifter also one lane down).
   4. **The next wave enters column 6.**

## What the board shows (this turn only, exact)
- A yellow **shot line** from each GUN to the enemy it hits, the damage in a yellow dot; a yellow X on an enemy it kills;
  hollow HP dots on an enemy for the HP this END TURN's shots take.
- An **arrow into the wheel** from each enemy that reaches it: a red box with the HP it costs on an empty socket, a light
  grey "-1" box on a slice, a red X on a slice the hit breaks; the slice's HP dots show its HP after END TURN.
- A grey arrow from every other enemy to a **dashed outline: where it will stand after END TURN**.
- The **next wave** in the dashed column on the right, arrows pointing in.
- The big number on the right: **HP lost at this END TURN**.
- **Hover previews:** a picked card over a legal target redraws the whole board as it would stand after that play
  (target outlined); the pointer on a rotate button redraws it turned. The button shows the energy the step would
  cost (a yellow dot; none when free).
- Hovering an enemy or a socket names it. No tutorial (by design).

## Fights (`tools/proto_lanewheel/fight_easy.tres`, `fight_hard.tres`)
- **Fight 1 (easy, PROTO3b):** GUN + SHIELD + rotation only. Deck 4 GUN + 4 SHIELD, hand 3, **energy 1** (one card a
  turn: the wheel turn is the other choice), HP 20; walkers only; 10 waves (2, then nine of 3), the first three on the
  board at the start (columns 4-6). The first cut (energy 2, waves of 2-3) cost a careful player nothing.
- **Fight 2 (hard, PROTO3c; LANEWHEEL_TUNING.md Try 4):** deck 4 GUN, 3 SHIELD, 2 PUSH, 2 SHIFT; hand 4, **energy 1**,
  **HP 27**; 12 waves of 3-4 (3,3,3,4,3,4,3,4,4,3,4,4), up to 2 tough / drifter a wave from wave 2. Measured (8 seeds,
  beam 3): BEST loses 13.9 (wins 1.00), GREEDY 21.8 (wins 0.75), RANDOM 85 (never wins). PUSH / SHIFT are almost never
  worth the turn's one energy.

## Play harness for tester agents
`python tools/proto_lanewheel/proto_lanewheel_play.py <session_dir> new --seed N [--fight easy|hard] | move <id> | undo |
restart | show` (same shape as proto_slice's). Each call replays the session in a quiet windowed Godot (about 12 s) and
writes `board.png` (1280x720), `moves.txt` (state, sockets per lane, enemies with lane / column / HP, the next wave,
and one line per legal move with the END TURN cost after it) and, after `move end_turn`, `log.txt`. Move ids:
`gun_lane2`, `shield_lane0`, `push_lane3`, `shift_col4`, `rotate_up`, `rotate_down`, `end_turn`.

## Tools
- Solver: `tools/proto_lanewheel/proto_lanewheel_solver.gd` (BEST beam / GREEDY / BLIND / RANDOM), run ONLY through
  `python tools/run_solver.py --max-par 1 ...` (header of the file). Peak 0.4 GB at beam 3.
- Shots: `--shots=DIR` through `tools/run_windowed.py` (24 boards + no-words copies + truth JSON + hover frames).
- No-words quiz: `tools/proto_lanewheel/proto_lanewheel_quiz.py` (Batch, Haiku + Sonnet).
- Tests: `tests/unit/test_proto_lanewheel_rules.gd` (preview == resolve, rotation wrap and cost, gun targeting, hits,
  PUSH / SHIFT, drifter wrap, fights load, seeded replay), `test_proto_lanewheel_input.gd` (every card on every target
  at three points by click and by drag, rotate buttons and Q / E / arrow keys, Space / Z / R / Esc, move ids),
  `test_proto_lanewheel_play_harness.gd`.
