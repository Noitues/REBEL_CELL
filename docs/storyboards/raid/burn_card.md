# burn_card: one card, for good
## 0. KILL SWITCH as built (31 Dec 2026)
The camera and the map stay. While the card burns, whoever it ends **rises out of its own sign**, large over the map (`RaidBoardLooming`), two red lines from the sign to its feet. It stands where it hides no sign, no site and no trap, standing or lying (`RaidBoardLooming.place`): it gets smaller before it hides one.

| Seconds from the hit | |
|---|---|
| -0.1 to 0.2 | A bolt from the burning card into its chest |
| 0.0 | Its visor and its sign go out |
| 0.15 to 0.4 | Its knees give |
| 0.68 | It lies, beside the sign of the trap: its shadow has run out under it, dust shoots out flat on both sides, the map jumps. Until now the card has been burning in the picture |
| 0.78 | Only now it breaks into 0s and 1s, and their red way passes on to the next machine, which grows |

With reduced motion there is none of it.

## 1. Idea
The player destroys something they own to change this raid. Its ash flies to where it acts: the cause is seen touching the effect.

## 2. From and to
**Before:** they walk; three card heads look out of the lower edge; map from above. **After:** the row is gone for this raid, the city shows the effect, STEP is back. **Carries across:** the ash: card, air, target.

## 3. Today
`raid_extras` frames 13-15 (REROUTE only). The card stands up, foot alight; second press: it burns down in 0.75 s. Then the effect is there, unconnected. The others were never filmed; fixtures of all five: `work/fx/`.

## 4. Shots
**All five**
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | press 1 | The card stands up, foot alight, and waits | Map, still to the end | Card | City -25 %; card brightest | Small flames | Card's own words in the tip; other two cards sink | All |
| 2 | press 2, 0.0-0.5 | Fire eats it from the foot up; it comes off as orange 0s and 1s | Still | Upward | -45 % | Bits, one stream | STEP drops away | All |
| 3 | 0.5-0.85 | The stream flies to its target | Still | With the stream | as 2 | One arc, 0.35 s | none | All |

**Then one of these, from contact (t = 0, that is 0.85 s after press 2)**
| Card | Time | What happens | Eye | Light, effects | Marks | Quiet |
|---|---|---|---|---|---|---|
| ROAD SPIKES | 0.0-0.7 | The stream bursts wide over the map; under each unit a strip of teeth snaps open, nearest first, front to back in 0.4 s | The wave | Steel white 2 frames each, then grey | Each symbol jolts, its beads fill by 3 at contact | Traps |
| FALSE ALARM | 0.0-0.9 | It rains on them; symbols spin round and turn violet, front first; the TRUCKS do not | Front to back, then the red ones that stayed | Violet arrows, as FALSE ORDERS | Red line written anew from who leads now | Trucks |
| ACCELERANT | 0.0-0.6 | It hits the end of the burning stack; the flame doubles | Top bar | Flame twice as high; two sheets fall | 5 beads under the flame, one gone each step | Map |
| REROUTE | 0.0-0.4 | It lands on every ready trap; their corners curl up | From trap to trap | Those stickers full, streets to where they may go lit | Two pips at the pointer; press one, carry, slap (0.22), twice at most | Units |
| KILL SWITCH | 0.0-1.3 | It closes on the one at the head of the red line; its light goes out (0.2 s of nothing); it breaks into red 0s and 1s | That one | Dark, then bits 0.7 s | Line lets go of it and starts at the next in front; its mark on the order is struck out | All other units |

**Out:** hush back over 0.4 s, STEP slaps on. After REROUTE the player may walk on with a move unspent.

No names on the map: the card just said its name.

## 5. Repeats and skips
One card a raid, from the second raid on: at most 3 times a campaign, never the same. 1.3 to 2.2 s from the second press. A press shows the end state. Reduce motion: card gone, effect there. Right click after press 1: it sinks back.

Pause, HQ or crew panel opened in between: time stops; a card that stands ready stays ready.

## 6. Build list
- **Effects. MUST:** a stream of bits from the card to 1 to 12 places (`RaidBoardBits`).
- **Effects. MUST:** spike strip: one faceted mesh across the street, opens in 0.1 s, lies until the hold ends.
- **Marks. MUST:** a cue for each card keyed to contact: beads, violet, break-up, strike after the stream has landed, in a wave by distance.
- **Marks. MUST:** piece B for KILL SWITCH and FALSE ALARM.
- **UI. MUST:** card that burns into bits.
- Exists: rise, doubled flame (`set_fast`), break-up, strike, violet arrows, hush.

## 7. Open rule questions
1. KILL SWITCH takes the unit that would arrive first; that can be one not on the map yet. **Default:** ash goes to the ring it would come out of, which goes dark; struck on the order.
2. FALSE ALARM leaves the TRUCKS walking, and the red line then belongs to whoever leads now, usually a truck. **Default:** the line is written anew from there.
3. ACCELERANT or KILL SWITCH can end the raid at once. **Default:** its beat plays, then `end_burned` starts.

## 8. Checks
1. For each: "what did the card do, and to whom?" sound off.
2. FALSE ALARM: do they notice that the trucks kept coming?
3. KILL SWITCH: can they point at who goes, before?

## 9. Test entry
New export `cards`: one state, five endings (`work/cards_export.js`, result `work/fx/raid_card_*.json`, frame 0 to 1). REROUTE also `raid_extras` 13-15.
