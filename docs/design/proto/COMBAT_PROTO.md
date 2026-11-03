# Combat prototype P1 (designer 2026-11-03)

Designer: "very lightweight prototypes of both combat and raid and I will playtest those until it feels right. Then we
add more cards, slices, enemy mechanics, enemies." The v2 Shifting Waves (GDD §2) was judged nearly unplayable: the
outcome was a mystery without a wall of text, targeting limits were unexplained, the multi-turn ghost was noise, FIRE
looked random, ring moves failed. P1 keeps one idea and drops the rest. Every number below lives in
`tools/proto_combat/proto_config.tres`, so it can be tuned between sessions.

## The one puzzle
Enemies march in from the edge. **Turning the tower aims your guns and your shields at the same time**: face the guns at
what you can kill, or face the shields at what is about to hit you. You rarely can do both. Cards bend that.

## Board
- **Tower** in the center, 6 slices: `GUN GUN SHIELD GUN SHIELD (blank)`. Slices never break.
- **Two rings** of 6 sectors around it: **INNER** (lands at the end of this turn) and **OUTER**.
- **Enemies:** one kind, the **Drone**: 3 HP, hits for 2, 1 sector wide.
- **HP:** 20. At 0 the fight is lost. Survive every wave to win.

## Turn
1. Draw to 4 cards and gain 3 energy (unspent energy is lost).
2. Play cards. Every card shows its result on the board at once; **Undo** takes back any card this turn.
3. **END TURN** resolves, in this order, and each step is drawn on the board before you press it:
   1. **Guns fire.** Each GUN slice deals 1 to the nearest enemy in its sector (INNER first, then OUTER).
   2. **INNER lands.** Each INNER enemy still alive hits the slice it faces: a SHIELD blocks it all, anything else
      costs HP equal to the hit. The enemy is gone after it lands.
   3. **OUTER steps in.** OUTER enemies move to INNER, turning by the printed step (0, +1 or -1 sector), shown as an
      arrow on each one.
   4. **The next wave** appears on OUTER (2 drones, sectors from the fixed seed).
4. Unplayed cards are discarded; the deck reshuffles when empty.

Fight: 4 waves (about 6 turns). One fixed seed per fight; **Restart** replays the same fight, **New seed** draws another.

## Cards (deck of 8)
| Card | Cost | Effect | Targets |
|---|---|---|---|
| Turn ×3 | 1 | Turn the tower one slice left or right | — |
| Zap ×2 | 1 | 2 damage to one enemy | any enemy |
| Shove ×2 | 1 | Move one enemy one sector left or right; into another enemy, both take 1 | any enemy |
| Brace ×1 | 1 | The slice you pick blocks like a SHIELD this turn | any slice |

Every target that is legal lights up when the card is picked. P1 has no card with a hidden limit: if a card can't
target something, it says why on hover.

## What the board shows (this turn only)
- An **arrow from each GUN to the enemy it will hit**, with the damage on the arrow. A shot that kills shows a skull.
- An **arrow from each landing enemy to the slice it hits**, red with the HP it costs, or grey "BLOCKED".
- A **ghost** of each OUTER enemy where it will stand after it steps in (one step only, no further turns).
- In the center, one big number: **HP lost this END TURN**.
- No text panel. Hovering anything names it and gives its numbers.

## Input
- Cards: click a card, then click a lit target (or drag the card onto it). Right click or Esc cancels.
- Turn: click the arrow buttons beside the tower, or drag the tower; every drag of at least one slice turns it.
- Keyboard: 1-4 pick a card, Space ends the turn, Z undoes, R restarts.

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
