# F7: STRAIGHT FROM THE RUN INTO THE RAID AT HAND, 4.1 s
Sheet: `F7_straight_to_raid.jpg`. Film: `cityraid_joined --edge=F7`; the whole way to the posts and home: `--edge=auto`.

## 1. Idea
We won, and the bill is on the table before we can enjoy it. The player sees one line of cause: this site, this Heat, this raid.

## 2. From and to
- **From:** E1 (group "answer") lands at REST: person and site at their px, lights not yet on, Heat of before.
- **To:** exactly the end of F1: order, line, crosshair, TO THE POSTS.
- **Carries across:** the site just won, then the red dashes. They were drawn at the pick, stayed over the site at JACK IN and are still here.

## 3. Today
Browser: the page "what changed" with the line that the raid comes now. Godot: nothing. Good news and bad news stand in one list, with no cause between them.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, and what leads it | Light and value | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.4 | Down beside what was won | To 5000 m across, site at px (660, 390) | The site just played | As before the run | Dashes stand | All |
| 2 | 0.35-0.85 | Its lights go on, streets first; who took it stands there, locked | Still from 0.4 | Same place | 25 to 92 | Photo, padlock | Heat |
| 3 | 1.1-1.4 | The run's Heat runs into the raid's mark | Back up to the whole city, 0.6 s, with their start in it | Up, along nothing: the only motion | none | Heat line | City |
| 4 | 1.4-3.6 | F1, beats 2 to 5 | as F1 | as F1 | Lamps out | as F1 | as F1 |
| 5 | 3.6 | TO THE POSTS | Still | Lower right | none | Verb | waits |

**What waits.** Every other news would sit between cause and effect. It is not dropped; it is shown when the raid is over.
| News | Now | At F6's end |
|---|---|---|
| Site won, person locked there, Heat | yes | |
| Level | a dot on the crew sticker, no moment | G1's moment |
| Next lamps, a new tier, their HQ opens | no | beat 6, then G3 if there is one |
| Boss weaker | no | with the lamps |
| Runner lost | the crossed photo, 0.4 s, in place of beat 2 | |

**A lost run** can cross the line too: beat 2 is the crossed photo, the site stays dark, the rest is the same.

## 5. Repeats and skips
Not a fifth sequence but the usual way into F1: a raid comes only from a run's Heat. F1 without a run before it is seen when a saved game is opened with the raid at hand (then the end picture at once) and after a costly rescue (16 to 32 Heat, bought in the city). So about four times a campaign: first 4.1 s, later 2.2 s. A press: the end picture. Reduce motion: the end picture.

Panels: as F1.

## 6. Build list
- **DATA. MUST 1:** the run's result split into "now" and "after the raid"; the second part must live in the saved game, or a player who quits here loses the level's moment (never the level).
- **TIMING. MUST 2:** one cue list for E2 and F1, so that F1 begins when Heat meets the mark, wherever E2 stands.
- UI, NICE: dot on the crew sticker (group "panels").

Reused: F1 whole; "answer": site's lights, photo, Heat line.

**Built:** `RaidAtHandCity.play(first, heat, won)`; numbers in `raid_at_hand_look.tres`.

## 7. Open rule questions
1. Is a level usable in the raid that comes at once? *Default: whatever the rules say is already true; only its show waits. The dot says so.*
2. Can one run cross two raid marks (24 or 32 Heat)? *Default: one raid, the mark reached last; the line runs over the first without a knock.*

## 8. Checks for a stranger
1. "Why does the raid come?" "Because of what I just did."
2. Stopped at 0.9 s: "Did you win?" Yes, and where.
3. Nobody asks for their level before the raid is over; asked after F6, they know it is there.

## 9. Test entry
`cityraid_joined.tscn -- --edge=F7`: HEX just won COIL STATION, Heat 44 to 52, raid at 50 on CHROME GARAGE.
