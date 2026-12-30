# G2: A STICKER FOR /root, 0.35 + 0.5 + 0.35 s
**The look changed after this board** (designer, 2026-12-30: `briefs/notebook.md`, `plates/notebook_root_wheel.jpg`); section 3b says what that means here. The beats stand. The sheet still shows the first page. The moves are built (section 9) and play on panels' notebook page: the wheel on the inside of the cover, the offers as notes on the right page, one below the other. A sticker in the hand is a scrap of torn paper; on the wheel it is a whole painted wedge.
Sheet: `G2_root_sticker.jpg`. The page belongs to "panels" (HQ, leaf OURS). Here: the moment, the way there, the slap, the way back. An upgrade won in a run goes the same way.

## 1. Idea
Our house on the map IS the wheel. We open it, press something of ours onto it with the flat hand, and a piece of it starts to glow.

## 2. From and to
- **From:** E2, news 4: chevrons on our HQ. Or: TO THE POSTS or JACK IN was pressed while a choice waits.
- **To:** the city as it was, without chevrons. Or what was asked for: F2, or the jack-in.
- **Carries across:** the HQ's round coin, which is the wheel; then the sticker in the hand.

## 3. Today
In Godot nothing of this exists. "panels" has built the page: wheel, three offers, and a taken card that shrinks into one wedge fixed beforehand. The other cards vanish.

## 3b. On the notebook
- The wheel is the one painted on the marbled cover. The HQ's coin grows into it **from the coin's exact place**; the cover comes in round it, lying over the darkened city.
- **The sticker** has no outline. Its rarity is the colour of the halo behind it. Hover: a corner peels. Picked: it lifts. Let go over a wedge: it slams down.
- **The wedge** is bare cover before; from the sticker outwards it becomes torn paper with spray and stencil (shot 8, in place of plum to pink).
- The slap is the loud thing. The two others fall quickly and quietly, together.
- Where the page's own numbers differ from the table (place and size of the wheel), the page wins.

## 4. Shots
| # | Time | What happens | Camera | Eye | Light and value | Marks | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | in E2, 0.20 | Chevrons slap onto our HQ. Hover: it lifts, CHOOSE | still, all through | HQ | none | chevrons | all |
| 2 | 0.00-0.35 | Press: the coin grows into the wheel at its place on the page (278, 316); the house becomes the hub's number | still | with the coin, to the left | city to 18 %, two steps | none | tabs |
| 3 | 0.20-0.35 | Three offers are dealt beside it, 0.05 apart | page | wheel, then offers | offers brightest | CHOOSE ONE | the boss's lines |
| 4 | as long as wanted | Hover lifts an offer | page | offer | none | none | all |
| 5 | at once | Press or drag: the round sticker comes off its card and hangs at the pointer, 1.35 as large. **Every free wedge calls**: dashed ring, its number large | page | to the wheel | wheel +10 %, offers 60 % | dashed rings | Heat, boss |
| 6 | 0.00-0.08 | Let go or press over a wedge: pressed flat, 1.35 to 0.95 | page | sticker | none | none | all |
| 7 | 0.08-0.16 | **Contact.** The wheel gives 6 px that way and turns 3 degrees; stop 0.05 | knock 4 px | sticker | wedge white, 1 frame | none | all |
| 8 | 0.16-0.40 | The wedge lights from the sticker outwards, dull plum to pink; the wheel swings back. The other two fall, quick and quiet | page | wedge | wedge brightest | rings go | hub |
| 9 | 0.40-0.50 | Stands | page | wedge | rest | none | all |
| 10 | 0.50-0.85 | The wheel shrinks back into the coin on the map; it beats once | page, then city | HQ | city back, two steps | none | all |

**The weight is in 6 to 8** and needs nothing new: size, a knock, the swing. No bits, no sparks: this is glue, not electricity.
**An upgrade:** 2 to 10 on the leaf FOR THE RAID. The coin flies to the tab H, which is its sign there; the sticker lands in the one open slot, so 5 falls away. The slot lights instead of the wedge.
**Both wait:** the sticker first, then the page turns to the leaf FOR THE RAID with the upgrade. One way home.

## 5. Repeats and skips
Five times a campaign, upgrades more often. A press in 2, 3 or 6 to 10 ends the motion and counts. Esc or a right click with a sticker in the hand puts it back; without one: home, chevrons stay.
**When it opens by itself** (raid or run asked for): the same page, straight from the press, without 1. Closing it without choosing leads back to the city, not on: neither the raid nor a new run starts while a choice is open. The chevrons stay.
Reduce motion: page, choice, sticker on the wedge, city.

## 6. Build list
**ACTING**
- MUST 1. Coin to wheel and back: one round picture that changes size. Shared with G1's photo flight.
- MUST 2. The slap: size, knock, swing, one stop. Reused for talents and upgrades.
**UI AND MARKS**
- MUST 3. "panels": all free wedges open instead of one; a sticker that hangs at the pointer; `picked` names the wedge. `ChoiceMark` stays the sign.
- NICE. The wedge lights from a point.
**DATA**
- MUST 4. Offers are drawn once, saved, and the same after closing.
- MUST 5. "Go on" (posts, jack-in) opens a waiting choice first, and goes on only once it is made.

## 7. Rules (ruled in review)
1. A cracked wedge takes a sticker: it sleeps until the HQ is repaired, its ring is grey. Only an occupied wedge is refused. The wedge at 0-20 % cracks last; its number is the brightest while the sticker is in the hand.
2. Stickers are moved between raids only, with the same hand: two change places, or one goes onto a free wedge. No page of its own.
3. Closing without choosing is allowed, and one may look round the city; the raid and the next run wait (section 5).
4. There is no "none of these" for `/root`. An upgrade has SKIP.

## 8. Checks for a stranger
1. Stopped at 0.2 s of 2: what is this circle? Our house.
2. With the sticker in the hand: where can it go, and what is the difference between the places? (the number)
3. Stopped at 0.12 s of the slap: is it light or heavy?
4. At the end: what is new on the wheel, without reading?

## 9. Test entry
`tools/transition_lab/root_lab.tscn -- --edge=G2`, `G2_upgrade`, `G2_both`, `G2_later` (closed without choosing); a scripted hand plays them. The moves are `RootChoice`, every number is in `RootChoiceLook`. The sheet was drawn before any of it.

**As built**
- The wheel that flies and the two that take the slap are second copies of panels' `RootWheel`; its page is not changed. The old wheel lies over the new one and a torn hole opens in the wedge, so whatever art the wheel has, the bare wedge turns into the full one.
- While the slap plays, the page shows only its frame (Heat, boss). What else belongs on it comes when it is opened again.
- The sticker lies on the white wedge in the frame of contact: it is never gone from sight.
- An upgrade flies into its slot by panels' own move; the white frame and the knock are ours.
- OPEN, for "city": while the house is away as the wheel, the map still shows it. It needs a way to leave our HQ's coin out.
- OPEN, for the joining: "go on opens the choice first" (MUST 5) waits for the rules.
