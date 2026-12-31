# F6: RAID OVER, BACK TO THE CITY, 1.1 to 2.9 s
Sheet: `F6_raid_over.jpg`. Film: `cityraid_joined --edge=F6` (found), `--edge=F6b` (all burned).

## 1. Idea
We straighten up from the table and see what it cost, on the ground itself. At the end the player knows what is dark, who is back, and that the next run can be chosen.

## 2. From and to
- **From:** last frame of `leave_board`: the raid's pose, no panels, no plan, one mark on the site (red cross or yellow loop). **Or the house's door**, when nothing is chosen after the report (the last raid: HELD or FOUND, a wipeout): the camera does not go up to the map first, it rises from the house in one move, `up` (0.75 s) longer, the mark shrinking with it; all other beats are so much later. Sheet: `F6_from_the_house.jpg`. Test entry: `round_lab --edge=raid --raid=held`. The city still shows the owners of before.
- **To:** REST of the **new** ground. Hand full, lamps on, next raid's mark named. Everything can be pressed.
- **Carries across:** the mark, on its house.

## 3. Today
The city page shows nothing.

## 4. Shots
Only what changed is played.
| # | Time (s) | What happens | Camera | Eye, and what leads it | Light and value | Marks and UI | Only if |
|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.65 | The tilt back, down beside the site | To the city's slant, 5000 m across, site at px (660, 390) | The mark, down its line | Our lights come home from the edges to the site; the plan fades | One mark | always |
| 2 | 0.7-1.25 | **Found:** the quarter dies back into their dark, outer streets first. **All burned:** the same, but fire glows on | Still, beside it | The mark, alone in the dark | 92 to 25; embers 60 | Cross becomes a dark coin; the loop stays | site lost |
| 3 | 1.0-1.25 | Who was taken goes out with the lights | Still | At the site already | Photo dark | Crossed photo; it lies crossed in the hand | somebody taken |
| 4 | 1.25-2.1 | It draws back to REST; HQ bars break on the way, 1.9-2.2 | Up, site on its line | From the hole in our lights to the pink house | Bars red, then empty | Heat line 1.75-2.0; bars | HQ lost health |
| 5 | 2.1-2.8 | Padlocks open, people walk into the hand, 0.1 s apart | Still | Left, down to the hand | City back to full light | Photos on one arc, 0.4 s each | somebody was locked |
| 6 | 2.9 | Lamps on, the lost site's too | Still | From hand to lamps | Lamps 163 | Coins, names, tiers | always |

**The endings in the city**
| Ending | Site | Mark at the end | HQ | Length |
|---|---|---|---|---|
| Found | dark, cold | struck coin, then lamp | bars gone | 2.9 |
| All burned | dark, embers | yellow loop, then lamp | whole | 2.9 |
| Last raid, some places fell | beat 2 once per place, 0.3 s each | as each fell | bars gone | up to 4.0 |
| HQ fell | not played: campaign's end | | | |

Nothing lost: beats 2 to 4 fall away and the tilt goes straight to REST in 1.1 s. The owner changes while the camera stands still: two changes at once hide each other.

## 5. Repeats and skips
About four times a campaign. After the first raid beats 2 to 5 run at 0.7: 2.6 s. A press: end picture at once, and it acts if it is on a photo, a coin or the hand, because all of that is true already. Reduce motion: end picture. A panel opened in the middle stops time; the crew panel already tells the new state.

News that waited for the raid (F7) come with beat 6; a level or a new tier plays after it (group "answer").

## 6. Build list
- **DATA. MUST 1:** the hand-over record of `leave_board` (width, middle, angle, mark's px and kind, new owner), plus who is freed, who is taken, HQ before and after.
- **LIGHT. MUST 2:** a quarter's power goes out as a front from its site (the city view's `set_front`, falling share).
- **CAMERA. MUST 3:** `HeldPose` in one `CameraPath`: beside the site, rest, REST.
- **UI. MUST 4:** photos from site to hand; padlock opens; the crossed photo.
- **WORLD. MUST 5:** what we built in the raid and keep is not shown in the city view; it goes with the light front.

## 7. Rules (approved)
1. A found site can be tried again at once, as a burned one: yes, for 12 Heat; both get a lamp.
2. The crossed photo lies in the hand until the next run starts.
3. All people are freed after every raid.

## 8. Checks for a stranger
1. "What did you lose?" They point at the dark quarter (and name who is missing).
2. "What did the HQ lose?" Within one bar.
3. Found and all burned are told apart in one still, in grey.
4. A finger on the mark at 0.0 s is on the same house at 2.1 s.

## 9. Test entry
`cityraid_joined.tscn -- --edge=F6|F6b`: `raid_works` with the result of `raid_found`. Class `RaidOver`: it compares the city before and after; the marks it is told. The loss of three bars is a stand-in: the recording only says 53 %.
