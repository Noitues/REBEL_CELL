# B2: SITE TO WHO GOES, 0.6 s
Sheet: `B2_send_somebody.jpg`.

## 1. Idea
You take a friend's photo and put it down in the enemy's dark. At the end the player has sent *somebody*, not filled in a field, and the only thing left is JACK IN.

## 2. From and to
- **From:** PICKED (end of B1): free photos in the hand, locked ones on the map.
- **To:** the photo stands beside the coin, its outline is left in the hand, JACK IN is on the screen. Enter or a click starts the dive (B3) at the coin.
- **Carries across:** the photo, all the way, and then into the dive.

## 3. Today
Godot: a photo hand on the same page; a click marks a card as the runner, nothing goes anywhere. Browser: a second page of text. JACK IN is always there and shares its spot with UPGRADE and CLAIM. From code and older captures, not filmed anew.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | before | Two photos wait | still | Hand | none | none | none | City |
| 2 | 0.00-0.10 | One comes up, yellow edge, 6 degrees | still, all through | Photo | Its shadow deepens | none | Outline stays in the hand | Other photos |
| 3a | as long as the hand takes | Drag: hangs from the pointer, leans with its speed, up to 10 degrees | still | Photo to lamp | Free lamps to full; the nearest opens wider | none | none | Heat line |
| 3b | 0.10-0.35 | Click, or key 1 to 5: it flies there by itself in a flat arc | still | Photo | same | none | none | same |
| 4 | 0.35-0.45 | Lands beside the coin, never on it: 108 % to 100 % | still | Photo and name, one group | Lamp settles | none | none | Signs move aside 44 px |
| 5 | 0.45-0.60 | JACK IN slaps on, lower right | still | Verb | Pink is the loudest thing | none | Verb sticker | All |

**Changing your mind.** Another photo: the two swap in the air, 0.25 s, the verb stays. Right click or Backspace: photo home in 0.2 s, verb peels. (Escape is the pause panel.)
**Not allowed.** Over ground that is not free: red slash on the photo, no words. Let go: home in 0.2 s. A locked photo on the map cannot be picked up: pointed at it says HERE UNTIL AFTER THE NEXT RAID, with dashes to that raid on the Heat line; clicked it offers PULL OUT with its Heat (16, 24 or 32), shown on the Heat line too.
**Person first.** With no site picked, taking a photo lights every free lamp; dropping it on one is B1 and B2 together: the lean starts at the drop, 0.6 s in all.

## 5. Repeats and skips
About 24 times a campaign. With keys, 0.25 s after the pick the verb already takes Enter: **input is open from the frame the photo is chosen**, the flight is only seen. Reduce motion: photo and verb in place on the next frame.
A run that crosses a raid line plays the same; the photo is 0.8 of its size, as the camera did not lean.
**Panels** (Esc, H, C): a flying photo stops in the air and flies on after closing; a dragged one goes home.

## 6. Build list
**UI AND MARKS**
- MUST 1. Photos as objects over the city: hand, held, at a site, locked, lost, outline.
- MUST 2. Three ways to one result: drag, click then click, keys (1 to 5, Enter, Backspace). One flow test for each.
- MUST 3. JACK IN only with both chosen; alone on its spot. UPGRADE and CLAIM leave it.

**CAMERA AND TIMING**
- MUST 4. Hand over the photo's place on the screen to the dive, so B3 starts from it (helper "doors").

**ACTING**
- NICE: lean with speed; the others in the hand close up after 0.1 s; one small sound per person.

Reused: `CityPhoto` (lab) and the portraits of today's crew cards, `RaidSticker`.

## 7. Open rule questions
1. May a hurt person be sent? *Default: yes, the photo shows it.*
2. Does each photo need a level or a kind of deck to choose by? *Default: no in the hand; both on hover, all of it in the CREW panel; a second click on a photo opens it at that person.*

## 8. Checks for a stranger
1. Stopped at 0.6 s: who goes where?
2. Without being told, they find a way to send somebody within three seconds.
3. Nobody looks for JACK IN before it is there, and nobody misses it after.
4. Hex is wanted but locked: they can say Hex is on the map, not gone.

## 9. Test entry
`tools/transition_lab/city_lab.tscn -- --edge=b2`, `b2_keys`, `b2_person`: as B1, PISTON GARAGE picked, ROOK and FLINT free.
