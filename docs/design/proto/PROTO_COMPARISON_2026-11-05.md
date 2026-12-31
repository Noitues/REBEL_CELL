# Three combat prototypes: viability (2026-11-05)

All three are on `game-v2` (not pushed). From the game-v2 checkout
(`D:/Godot/rebel_cell/.claude/worktrees/rebel-cell-combat-critic-91c106`):

```
godot --path . res://tools/proto_combat/proto_combat.tscn -- --seed=1
godot --path . res://tools/proto_slice/proto_slice.tscn -- --seed=1
godot --path . res://tools/proto_lanewheel/proto_lanewheel.tscn -- --seed=1 --fight=hard
```

Lane wheel keys: 1-5 pick a card, click a lane (or a column for SHIFT), Q / E or Up / Down turn the wheel, Space END
TURN, Z undo, R restart, Esc cancel. `--fight=easy` for the first fight. Tester numbers inform only; your feel decides.

## At a glance

| | P1 wheel (proto_combat) | P2 slice install (proto_slice) | P3 lane wheel (proto_lanewheel) |
|---|---|---|---|
| Core | fixed tower you turn | build slices into an empty tower; buffs alter them | PvZ lanes: wheel on the left, waves walk in from the right; slices persist; turn the whole wheel |
| Tester fun | 5, 5, 5, 5 | rounds 1-2: 4, 3, 4, 4; full pool (2f): 6, 6; 2g (swap, decks) not tester-run | 5; 3 easy / 6 to 4 hard |
| Picture-only HP prediction | 83 / 84 | high (quiz 91-94 %) | 81 / 84 (quiz: Sonnet 99 %, Haiku 75 %) |
| What testers liked | readable | buff depth, card choices, deck mix | lookahead (6 columns of warning), the free wheel turn re-aiming slices, a fresh shield eating a stack |
| What testers disliked | a checklist solves it; ~12 HP tax per fight | hand luck (now: swap); HARDEN dead | easy is solved; hard collapses mid-fight into "lose 3 or lose 6"; PUSH / SHIFT dead; one install a turn vs 3-4 arrivals |
| Depth lever left | little (stopped tuning) | many (buffs, decks, swap / keep-1, DECOY) | few so far: card layer is GUN vs SHIELD |

## P3 lane wheel, the read
- **Works:** it is the most spatial and the easiest to read. The wheel turn is the best moment in it: both testers
  named "rotate a half-dead shield onto the stacked lane for free" as the one really interesting decision. Six columns
  of warning give the planning P1 and P2 lack. Solver: lookahead pays (a player seeing only columns 1-3 loses 14.6 HP
  where GREEDY loses 2.3 on fight 1).
- **Breaks:** tuning has no middle. At energy 2 a careful player is untouchable (persistent slices hold any wave); at
  energy 1 (shipped) the hard fight is a slow loss: one install a turn against 3-4 arrivals, both testers lost both hard
  fights on the last wave. The abilities (PUSH, SHIFT) lose to the single energy every time; testers never played
  SHIFT. Easy is solved (0 HP lost by both).
- **Versus PvZ:** one slice per lane and all slices turn together (moving a shield onto a threat moves the guns off
  their lanes) is genuinely new, and the wrapping lanes plus drifters play with that. But the rest is PvZ-shaped:
  install-and-hold, a lane economy, no sun plant.
- **Small fixes testers asked for:** slice labels should follow lanes after a turn; the turn buttons should say when a
  step costs energy; show which of two stacked enemies a gun shoots; ending on 0 HP with the board clear reads as
  abrupt.

## Recommendation
**P2 slice install stays the strongest base** (best tester scores, most levers, the card layer you asked for).
**P3's wheel turn is the best single mechanic of the three.** Worth trying as a hybrid: P2's slices and buffs on a
board with P3's visible incoming columns and one free wheel turn a turn (the ROTATE idea from before), rather than
carrying P3 forward on its own. P3 on its own needs a cost to keep slices (lifetime or wear: your call, not added)
before its fights stop being either free or hopeless.

## Your calls
1. Hybrid (P2 slices + P3 lookahead and free turn), or keep the prototypes separate?
2. P2: swap (shipped, maybe too much help) or keep 1 card?
3. P3, if kept: slice lifetime / wear? PUSH / SHIFT cut, made free, or given their own energy?
4. DECOY into a P2 deck?

Sources: tester reports D:/rc_tmp/pt_proto3/lA|lB/report.md; LANEWHEEL_PROTO.md / LANEWHEEL_TUNING.md;
SLICE_PROTO_TUNING.md; DECISIONS PROTO2g, PROTO3, PROTO3b, PROTO3c.
