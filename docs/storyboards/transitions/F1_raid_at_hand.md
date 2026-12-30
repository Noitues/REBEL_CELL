# F1: THE RAID IS AT HAND, 3.0 s
Sheet: `F1_raid_at_hand.jpg`. Film: lab `--edge=F1`.

## 1. Idea
Their moment, on our map. The threat the player accepted when picking the run stops being dashes: at the end they know who comes, from where, for which house, and that the next press is theirs.

## 2. From and to
- **From:** city view at REST. The run's Heat is about to be added. The red dashes from their start to our site are still drawn (B1), because this run crossed the line.
- **To:** the same city, one step darker. Solid red line, crosshair and name on the site, their order top left, the verb lower right. The eye rests on the verb.
- **Carries across:** the red line. Dashed at the pick, solid here, in the streets after F2.

## 3. Today
In Godot the order is one paper among others on the HQ page; the old raid then replaces the page. In the browser build a text says that the raid comes now. No film: there is no sequence. Nothing says *where* on a city the player has just been looking at.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, and what leads it | Light and value | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.3 | Heat runs into the raid's mark | Starts to make room, 0.6 s in all | Up, to the only thing moving | As at REST | Heat line; dashes stand | City |
| 2 | 0.3-0.6 | The mark is reached: one knock, one ring | Settles; their start is now inside the picture | The mark, then down to their red sign, the only other red | Lamps out in one step, city -25 % | Sign over their start grows once, 1.3 to 1.0 | Coins, photos |
| 3 | 0.75-1.35 | The dashes fill in, from them to us | Still, to the end | The pencil's point | Red the only thing moving | Line 0.6 s, whatever its length | All else |
| 4 | 1.35-1.55 | Crosshair closes on the site; its name | Still | The site | none | Crosshair 60 to 27 px, name | Line |
| 5 | 1.7-2.2 | Their order slaps down top left; stamp at 2.0 | Still | The brightest thing on the screen | Paper lightest | Order at px (12, 12): its place in the raid | Site |
| 6 | 2.5 | The verb slaps on where JACK IN hangs | Still | Lower right | none | TO THE POSTS | All; waits |

**Making room.** REST is a fit of our ground, and their start lies outside it: in this example the site stood on the bottom edge (y 670), its name cut off. While a raid is at hand the fit also takes their start (24 px room) and the site's name (60 px): 9012 becomes 10611 m across. 

**Last raid (two sites, then the HQ):** beats 3 and 4 once per target, 0.4 s each, the HQ last: 3.6 s.

## 5. Repeats and skips
About four times a campaign. First raid 3.0 s; later 1.6 s: 2 and 3 together, order and verb together. A press at any time: the end picture at once; that press does not press the verb. Reduce motion: the end picture.

**While it waits:** pause, HQ, crew and MARKET open as always and close back to this picture. A site cannot be picked; its coin shows no lamp. A panel opened in the middle of beats 1 to 6 stops time; it goes on from the same frame.

## 6. Build list
- **CAMERA. MUST 1:** the fit with their start in it, eased 0.6 s.
- **MARKS. MUST 2:** the line's three states (dashed, filling, solid) as one mark on city points, used by B1, F1 and F2.
- **UI. MUST 3:** `RaidPaper` at its raid place, stamp shown late. The same node is kept through F2.
- **UI. MUST 4:** verb with the word for the raid; Heat line's reached mark.
- **DATA. MUST 5:** the raid at hand (start, targets, route, order) before the raid's board exists.
- NICE: paper and stamp sound; the order's third row as a black bar (ruling on raid group 1).

**Built:** `RaidAtHandView`, `RaidAtHandPlan`, `RaidLine` (`scripts/ui/transition/`), numbers in `content/config/raid_at_hand_look.tres`. The city gives a function from metres to pixels and answers one signal.

## 7. Open rule questions
1. May the player still buy, level and look before the posts? *Default: yes, everything but a new run.*
2. The verb's word. *Default: TO THE POSTS.*
3. `city_view.md` puts the order on the right. *Default: top left, so that it never moves; at REST only dark ground lies there.*

## 8. Checks for a stranger
1. Stopped at 1.5 s: "Which house do they want, and where do they come from?"
2. At 0.5 s: "Why do they come?" They point at the Heat line.
3. At the end: "What can you still do?" They try the verb first.
4. Nothing red is in the picture but theirs.

## 9. Test entry
`cityraid_lab.tscn -- --edge=F1`: `raid_works`, second raid, CHROME GARAGE from BOLT STATION, ten sites ours, Heat 44 to 52.
