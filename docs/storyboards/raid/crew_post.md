# crew_post: somebody goes there
## 1. Idea
The player gives a person a place. They feel responsible: a light goes up where that person now stands, and something real comes into the hand because of it.

## 2. From and to
**Before:** end of `raid_open`: map, posts open, crew rows lit, cards grey. **After:** everybody posted; the posts nobody took are gone, cards in colour, START on the board; the eye rests on the cards. **Carries across:** the beacon at the raided site, which stays up all raid and is what `at_the_door` asks about.

## 3. Today
Fixture `hand`, frames 0-4. Row pressed, beacon hangs at the pointer, click, beacon is there. As a sequence:
- Carried and standing look the same: no moment of arriving.
- What the site or person brings changes the hand silently (ONYX the HACKER on FALCON MAST: FALSE ORDERS 3 to 4), on cards that are greyed out.
- After the last post the free sites vanish and START appears in one frame.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | press, 0.0-0.12 | Row lights; the person's emblem comes to the pointer, small and unlit | Map, still throughout | The pointer | Open posts to full, streets to 45 % | none | Emblem only: no cone yet | Route, order |
| 2 | while held | Over a post: one yellow ring | Still | The ring | Unchanged | none | Ring writes 0.12 s | Everything |
| 3 | click, 0.0-0.45 | The emblem drops on the pad; the cone shoots up from it; the emblem rides up, name tag last | Still | Straight up from the click | Cone the brightest thing for 0.1 s | none | Pad 0.08, cone 0.2, tag 0.1; dashed ring closes to solid | Rest |
| 4 | 0.5-0.75 | What that brings drops into the hand: one more pip on its card | Still | Right, to the one card that moves | That card shows colour for 0.6 s though the hand is still grey | none | Card hops 6 px as the pip lands | Beacon |
| 5 | after the last one, 0.8-1.4 | Posts nobody took go dark; cards take colour left to right; START slaps on | Still | Left to right, ends on START | Hand comes up to full | none | Cards 0.05 s apart; START 0.22 | Map |

Beat 4 only when the stock changes in that frame.

**Changing your mind** (allowed until the first piece is placed): press a posted row or its beacon: cone drops into the pad (0.15 s), emblem at the pointer. Onto a taken post: the two emblems cross in 0.25 s, both cones up again. The pip leaves its card the same way it came.
**Refused** (last raid: a person for each place they come for first): red slash over that post. No sound of arrival, emblem stays in hand.
**Raided site empty:** its ring turns slowly, as today; the others stand still. That is the only pressure, and it is a fact.

## 5. Repeats and skips
3 to 4 people, 4 raids: about 15 times a campaign. 0.45 s each, 0.75 with a gift. The next press may come at any time and finishes the one before. Beat 5 once a raid, 0.6 s. Reduce motion: beacon, pip and START simply there.

Pause, HQ or crew panel: time stops; the person stays in hand. This is where players look people up.

## 6. Build list
- **Marks. MUST:** beacon with a rise (0 to 1): crop the existing strip from the pad upward, emblem on top. Carried form: emblem without cone.
- **UI. MUST:** a card that receives a pip (hop, pip lands), from the difference in `stock`. Shared with burning and `turn_end`.
- **UI. MUST:** hand wakes in order, then START (cue list).
- **Light. NICE:** streets step back to 45 % while a person is in hand (`heed_least`).
- **NICE:** two emblems that cross.
- Exists: beacons per class, posts at the edge, slash, rows.

## 7. Open rule questions
1. When the last person is posted planning begins by itself. **Default:** keep; no confirm. Changing stays possible until the first piece.
2. With as many people as sites the rules fill the other posts themselves (`fill`). **Default:** they go up one after another, 0.12 s apart, after the player's own.
3. Off-map sites wait at the edge. **Default:** keep; after beat 5 a posted off-map site keeps no beacon on the map, its crew row says it.

## 8. Checks
1. Stopped 0.5 s after the click: who stands where?
2. With the sound off: "putting ONYX there gave me one more of these" (points at FALSE ORDERS).
3. Can four people be posted in under 5 s without waiting for a picture?
4. At the end, does the eye go to the cards or START, not to the edge?

## 9. Test entry
`raid_hand` frame 0; `raid_hands_mock.tscn -- --part=hand` plays posts at frames 1-4 (gift at frame 1). Last raid with a refusal: new export needed.
