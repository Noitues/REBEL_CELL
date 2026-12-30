# E2: WHAT CHANGED, 0.3 to 3.2 s
Sheet: `E2_what_changed.jpg`. A = the usual win, B = everything at once, C = a lost run.

## 1. Idea
The city itself pays out, and only then comes the price. The order never changes: **WON, GOT, PAID, NEXT**. At the end the player has read no text and is looking at what to do now.

## 2. From and to
- **From:** end of E1: a win: close on the site, last shown state, one block of it ours, the photo small beside it. A loss: REST.
- **To:** the city view with the new state. Eye on the new lamps, or on the Heat line if a raid comes (F7 takes over).
- **Carries across:** the photo.

## 3. Today
Filmed after E1: the city page appears with its new numbers. Nothing on the map changes before the eye.

## 4. Shots
Only news that exist play, in this order. Between two: 0.08 s with nothing starting (0.15 left dead frames when filmed).

| # | News | Exists when | Length | What happens | Eye |
|---|---|---|---|---|---|
| 1 | **WON: ground** | owner changed | 0.60 | **Close.** One held breath (0.08), then our power runs from our one block to the district's edge as a front: the streets white-hot for a step, warm for a step, then in their colours; the houses come on behind them in clusters. The coin turns from yellow to lime when it passes | site, outward |
| 2 | **WON: person** | winner is locked there | 0.40 | Photo slaps down beside the coin (0.15), padlock snaps shut (0.10). **If a level is given:** two chevrons land on its corner (0.10). One place, one group | site |
| 3 | **GOT: boss** | first win of a tier 3 site: its one power is gone for good | 0.40 | On their tower one bar of light flares white (`CityViewGround.set_tower`), breaks into 0s and 1s and stays black | up left, by the only flash |
| 4 | **GOT: choice** | an upgrade or a `/root` sticker is to be chosen | 0.20 | The same chevrons land on our HQ. It never opens by itself here; the raid or the next run opens it first and waits for it | HQ |
| 5 | **GOT: recruit** | somebody joined | 0.25 | A new photo is dealt into the hand, last place | hand |
| 6 | **PAID: Heat** | Heat changed | 0.30 | The hatched part fills solid, left to right; the number counts | top line |
| 7a | **NEXT: lamps** | new sites are free, no raid | 0.35 | The camera is at the new REST already (it drew back under 2 to 6, 0.78 from the end of 1); the new lamps fall open, 0.06 apart, nearest first; names with them | lamps |
| 7b | **NEXT: raid** | a raid line was crossed | 0.60 | Line and sign turn red and grow, RAID; all lamps go out; for a beat the city falls to half of what the eye sees, then it waits at -25 %. The district they want stays fully lit, ringed and named. Still. F7 starts | the line |

**7a and 7b never both:** with a raid at hand nothing can be taken, so new lamps, new tiers (G3) and their HQ wait until the raid is over and belong to F6.

| Run | Plays | Ends at |
|---|---|---|
| Usual win, tier 1 | 1, 2, 6, 7a | 1.89 s |
| Tier 2 with a choice, no raid | 1, 2, 4, 6, 7a | 2.17 |
| **Everything with a raid** | 1, 2, 3, 4, 5, 6, 7b | **3.23** |
| Everything with lamps | 1 to 7a | 2.98 |
| Lost | 6 | 0.30; with 7b 0.98 |
| Visit, load, nothing changed | none | 0 |

**Together:** coin with 1; name with its lamp; lamps out with the red line. Nothing else. The camera draws back once, from the end of 1; after a loss it does not move.
**Lost:** the empty photo lies in the hand (E1). Heat fills. Nothing is lit, no word. The empty place goes at the next pick.
**Light:** new ground flashes to 130 % at the front, rests at the value of "ours".

**Roads:** a road is lit by the houses beside it (55 m). One that leads away from them stays dark, else a loose piece of light lies in the dark. In the lab the district map is cut to that (`AnswerLight.built`); proposed to group city.

## 5. Repeats and skips
About 24 times a campaign, mostly 1.9 s or less. **Never blocks:** the new state is true from frame 1; a press on a site or photo ends all news *and* acts, on what was under it as it was pressed; any other press only ends them, and with a raid at hand every press only does that. What was missed stays readable on the map. Reduce motion and headless: end state at once.
**Panels:** the news stand still and go on after closing.

## 6. Build list
**DATA**
- MUST 1. `CityNews`: pure, from two states of the rules to an ordered list with times. Tested without a scene.

**LIGHT AND WORLD**
- MUST 2. A district's power as a **front**: share of its ground lit from its site outwards, 0 to 1; by distance, a few far blocks make it rush (today one value for all of it). F6 needs it backwards.

**UI AND MARKS**
- MUST 3. Photo, padlock and chevrons in turn; one sign "a choice waits", at a photo and at our HQ.
- MUST 4. Heat line: hatched, fill, crossed; end state handed to F7.
- MUST 5. Their tower: one bar of light per power, on or off by the rules.

## 7. Open rule questions
None left; the rulings are in `group_answer.md`, 5.

## 8. Checks for a stranger
1. Stopped at 0.6 s: what is new?
2. End of A: who did it, where are they, can they leave? (padlock)
3. End of B: what happens next? A raid. End of A: what can I do next? The lamp.
4. Stop B anywhere: only one thing moves.
5. Lost run: "what did we get?" Nothing.

## 9. Test entry
`answer_lab.tscn -- --run=won`, `lost`, `raid`, `all`, `none` (E1 from over the site, and E2, as one piece).
