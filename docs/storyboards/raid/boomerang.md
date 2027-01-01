# BOOMERANG: storyboard
Drawn: `boomerang.jpg`. The only combo that happens on a STEP, not on a press at a trap. t = 0 is that STEP.

## 1. Idea
The sticker's moment. They passed our trap; now they run back into it, and it comes back to its place for another go. The player feels a trick shot. Understood: **a trap behind them catches them on the run, and it is still ready.**

## 2. From and to
- **Before:** map; units sent back by FALSE ORDERS are running; a ready trap lies on their way back.
- **After:** map; they are held or in the dark there; the trap is ready again. The eye rests on the ready sticker.
- **Carries across:** the sticker.

## 3. Today
Filmed (`work/f4.avi`): the camera flies to a truck that breaks a roadblock in the same step and pins the name BOOMERANG on it. The trap and the four it caught are never seen.

## 4. Shots (first time 5.4 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | STEP. The violet runners start back; the camera goes down WITH them and lands ahead of them, on the trap | Map to 130 m, lands at 0.6 | Violet symbols, right to left, to the sticker | Sticker brightest | none | Blueprint fades | Rest |
| 2 | 0.6-0.95 | They run in, looking over their shoulders. The first foot comes down on the sticker | Still | Sticker, foot | Runners lightest | Dust at feet | Sticker flat, glints once | Street |
| 3 | 0.95-1.4 | **Contact.** The trap's own effect as always: foam, cars or dark; the group is caught in mid-run | Knock 9 px, stop 0.09 | Runners | As in the trap's own board | The trap's, at 70 % size | Signs back to red, beads pop | Sticker, peeling up |
| 4 | 1.4-2.1 | The peeled sticker does not fall: it flies a wide arc over the street and back, a yellow pencil line running behind it, and SLAPS down on its corner | Still | The sticker, round and back | Pencil on dark road | none | Pencil arc = the combo loop; it closes with the slap | Caught units pull once |
| 5 | 2.1-4.1 | The sticker beats, ready. BOOMERANG slaps opposite it (2.4) | Creep under 2 % | Ready sticker, name | City -32 % | Effect at rest | Name; loop holds; ready ring | Rest |
| 6 | 4.1-5.4 | Out | To map 0.55 | Ready sticker, STEP | Calm | none | Name peels, loop wipes; sticker stays; STEP full | Rest |

The loop is written BEFORE the name here, by the sticker itself. It is the one exception in the group, and it is the picture.

## 5. Repeats and skips
2 in 48 test raids; a planner once or twice a campaign. Once a raid by the rules, so it never repeats inside one. Later ones 3.9 s. A press ends it. Reduce motion: units held, sticker ready, closed loop and name for 1.4 s.

## 6. Build list
- **MUST 1 (data, camera).** A frame with BOOMERANG in `combos` pushes in on a step, at its corner. `sprung_corner` cannot find it.
- **MUST 2 (marks).** Sticker flight: arc of 0.7 s, two turns, scale 1 to 1.5 to 1, with the loop stroke written along the same curve.
- **MUST 3 (effects).** `RaidBoardHits.between` strikes a trap that is not gone and not cooling, when the combo names it.
- **MUST 4 (timing).** The step's last third plays in the close look (runners arrive at 0.95).
- NICE: look over the shoulder. Reused: every trap effect, beads, spin back to red, the sticker slap of placing.

## 7. Open rule questions
- After a boomerang the trap cannot do it again this raid. Show that? Default: no; it is an ordinary ready trap, and that is true.
- They may still have blocks to run when the hold ends (`back` stays above 0). Default: signs stay violet then, beads over them.
- HEAD-ON (unnamed) often falls in the same step. Default: no mark of its own.

## 8. Checks
1. Stopped at 0.9 s: "they are about to run into that".
2. After the film: "Is the trap used up?" No.
3. They can draw the sticker's path: out and back.
4. Beside STAMPEDE: here they are stopped, there they are off.

## 9. Test entry
`fixtures/raid_boomerang.json`, frame 7, then 8 (four troopers). Repo: `raid_stay.json`, frame 2 then 3.
