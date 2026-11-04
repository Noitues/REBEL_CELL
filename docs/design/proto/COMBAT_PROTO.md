# Combat prototype P1 (designer 2026-11-03)

Designer: "very lightweight prototypes of both combat and raid and I will playtest those until it feels right. Then we
add more cards, slices, enemy mechanics, enemies." The v2 Shifting Waves (GDD §2) was judged nearly unplayable: the
outcome was a mystery without a wall of text, targeting limits were unexplained, the multi-turn ghost was noise, FIRE
looked random, ring moves failed. P1 keeps one idea and drops the rest. Every number below lives in
`tools/proto_combat/proto_config.tres`, so it can be tuned between sessions.

**Iteration 3 (PROTO1d, 2026-11-03):** both fresh testers scored iteration 2 5/10 ("it plays itself once you know to rotate both ways and read the number"). Turning is now a decision (one free step a turn, more cost energy), shields block fully, the pressure comes from geometry (more, harder waves), a Shove previews its result, and drones have letters. Sections below describe iteration 3.

**Iteration 2 (PROTO1, 2026-11-03, coordinator rulings R1-R5):** free tower turning (no Turn cards), the next wave
shown one turn ahead, Shove on INNER drones only, fewer drones with more HP, an END TURN playback. The numbers were
tuned by solver (`docs/design/proto/COMBAT_PROTO_TUNING.md`).

## The one puzzle
Enemies march in from the edge. **Turning the tower aims your guns and your shield at the same time**: face the guns at
what you can kill, or face the shield at what is about to hit you. You rarely can do both. Cards bend that.

## Board
- **Tower** in the center, 6 slices: `GUN GUN SHIELD GUN SHIELD (blank)`. Slices never break.
- **Two rings** of 6 sectors around it: **INNER** (lands at the end of this turn) and **OUTER**.
- **Enemies:** one kind, the **Drone**: 4 HP, hits for 3 every END TURN while it stands on INNER (0 when it lands on a SHIELD or a braced slice: a shield blocks fully), 1 sector wide. Each drone wears a letter (A, B, C...) for the whole fight; the board and the move list use it.
- **One drone per INNER sector.** An OUTER drone steps in only if its target INNER sector is free; otherwise it waits on OUTER (drawn with BLOCKED). A full INNER ring is the loss spiral.
- **HP:** 56. At 0 the fight is lost. Survive every wave to win.

## Turn
1. Draw to 3 cards and gain 2 energy (unspent energy is lost).
2. **Turn the tower:** the first step each turn (either way) is free; each further step costs 1 energy (drag it or use
   the arrow buttons, which say "turn cw: free" or "turn cw: 1 energy"). The tower stays where you leave it for the
   next turn.
3. Play cards. Every card and every turn shows its result on the board at once; **Undo** takes back any card or turn
   this turn. Choosing now commits energy, so trying every line is no longer free.
4. **END TURN** resolves, in this order, and each step is drawn on the board before you press it (and played back step by
   step after, about 1.5 s; a click or Space skips to the end):
   1. **Guns fire.** Each GUN slice deals 2 to the nearest enemy in its sector (INNER first, then OUTER).
   2. **INNER lands.** Each INNER enemy still alive hits the slice it faces: a SHIELD (or a braced slice) blocks it
      (`shield_chip` 0; set it above 0 for a chip), anything else costs the full 3. **The enemy stays on INNER** and hits again next END TURN; it leaves only when killed. Killing an INNER drone frees its sector for the queue behind it.
   3. **OUTER steps in.** OUTER enemies (lowest id first) move to INNER, turning by the printed step (0, +1 or -1
      sector), unless that INNER sector is held: then they wait on OUTER and keep their printed step.
   4. **The next wave** appears on OUTER (5 drones, sectors from the fixed seed). Its sectors are marked on the board's
      edge one turn ahead.
5. Unplayed cards are discarded; the deck reshuffles when empty.

Fight: 5 waves of 5 (the fight ends when the field is empty after the last wave). One fixed seed per fight; **Restart** replays the same fight,
**New seed** draws another.

## Cards (deck of 7: Zap x3, Shove x1, Brace x3)
| Card | Cost | Effect | Targets |
|---|---|---|---|
| Zap ×3 | 1 | 2 damage to one enemy | any enemy |
| Shove ×1 | 2 | Move one INNER enemy one sector left or right; into another enemy, it stays put and both take 2 | INNER enemies |
| Brace ×3 | 1 | The slice you pick counts as a SHIELD this turn | any slice |

Every target that is legal lights up when the card is picked. If a card can't target something, hovering it says why
(Shove on an OUTER drone: "Shove moves INNER drones only").

## What the board shows (this turn only)
- An **arrow from each GUN to the enemy it will hit**, with the damage on the arrow. A shot that kills shows a skull on
  the drone. A braced GUN still fires: its arrow stays and the slice is also drawn as a shield.
- An **arrow from each landing enemy to the slice it hits**, red with the HP it costs (a landing on a SHIELD or braced slice shows a grey BLOCKED).
- A **ghost** (dashed outline) where each OUTER enemy will stand after it steps in, reached by an arrow along the OUTER
  ring, so it never crosses an INNER drone.
- A dim **marker on the edge** for each drone of the next wave.
- In the center, one big number: **HP lost this END TURN** (red), and under it a small drone dot with a second number: **drones still on INNER after this END TURN** (what carries over). Hovering the core explains both. Nothing looks further ahead than this END TURN.
- A **BLOCKED** label on an OUTER drone that cannot step in because its INNER sector is held.
- **Zap preview:** with Zap selected, hovering a drone shows its HP after this END TURN's gun fire and a skull if the Zap then kills it.
- **Shove preview:** with Shove selected, hovering a chip shows the result before you click: a dashed outline where the
  drone will stand (or the bump damage, -2, on both drones), the slice it will then face with the cost of that landing,
  and what END TURN will cost after the shove.
- Sector numbers 0-5 sit on the tower's rim; a drone is always drawn wholly inside one sector.
- No text panel. Hovering anything names it and gives its numbers.

## Input
- Cards: click a card, then click a lit target (or drag the card onto it). Right click or Esc cancels.
- Turn: click the arrow buttons beside the tower, or drag the tower; every 60 degrees of drag turns it one slice, and
  dragging back turns it back.
- Keyboard: 1-4 pick a card, Space ends the turn (and skips the playback), Z undoes, R restarts.

## Play harness for tester agents
`python tools/proto_combat/proto_play.py <session_dir> new --seed N | move <id> | undo | restart | show`. Move ids name the card and the drone letter, not the hand position: `zap_A`, `shove_C_ccw`,
`brace_s3` (the slice facing sector 3), `turn_cw`, `end_turn`. Each call
replays the session (seed + move list in `session.json`) in a quiet windowed Godot (about 5-12 s) and writes `board.png`
(1280x720, normal words), `moves.txt` (state, tower facing and one line per legal move: id and words) and, after
`move end_turn`, `log.txt` (one plain line per resolved step). `undo` takes back the last move of this turn only.

## Cut from v2 for P1
Third ring, printed shared rotation, set-step, Twist, Pull, Trigger / FIRE, Scorch, soak, slice HP, REPAIR, growth,
wards, armor, barrier, glitch, wide units, Halo, the Adjuster, stars, rewards, run HP carry-over, the city / netrun
around it. Each comes back only if a playtest asks for it.

## Viability checks (run by Claude before the designer plays)
1. **No-words read:** a fresh model sees only a screenshot with the words blanked and says what hits what, for how much,
   and the HP lost this turn; graded against the rules. Target: 90 %+.
2. **Puzzle check:** a solver plays every line of a turn. Wanted: on most turns 2+ sensible lines, the best line beats
   "turn the guns at the nearest enemy" often enough to matter, and no card always wins.
3. **Input check:** scripted real mouse drags and clicks on the tower and every card, 100 % registered.
4. **Fresh playtester agents** play it and write where they were confused; a new agent each round.
