# B1: PICK A SITE, 0.6 s
Sheet: `B1_pick_site.jpg`.

## 1. Idea
The player points at a lamp in the dark and the city leans towards it. At the end they know its name, what it gives, what it costs in Heat, and that a person is still missing.

## 2. From and to
- **From:** city view at REST (`poses.md`), nothing picked. Every free site has a lamp, a coin, its name and tier.
- **To:** PICKED: the site on px (803, 444) in the example, name sticker, three signs, hatching on the Heat line. The hand can be pressed; the eye rests on it.
- **Carries across:** the coin under the pointer. It never vanishes or swaps; the picture moves round it.

## 3. Today
`hq_scene.select_site`: the old frame is held, the page is rebuilt, the camera eases 0.5 s and cards swap. Seen in older captures (`docs/art_review/ART-12/12q/sheets_b/screen_hq_crew.jpg`), not filmed anew. Wrong as a sequence: map, file, TARGET and work order change together, so the eye has four places to go, and Heat is not one of them.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | before | Rest | still | Three lamps | Lamps 163, ours 92, theirs 25 | none | Names, tiers | City |
| 2 | hover, same frame | Ring on the coin | still | Coin under the pointer | Its lamp +15 % | none | Ring | All else |
| 3 | 0.00-0.45 | Press: lean | Width x 0.66, site 45 % of the way to px (640, 340), smoothstep | The coin, held by the pointer | Other lamps to 40 % in 0.1 s | none | Other names out at once | Hand, Heat line |
| 4 | 0.30-0.45 | Name slaps on above the coin | last third of the lean | Name | Sticker is the brightest thing | none | Yellow sticker | Signs |
| 5 | 0.35-0.50 | Hatching runs out from today's Heat; "+8" | settling | Up to the line and back | none | none | Hatching, number | Name |
| 6 | 0.45-0.60 | Three signs land, 0.05 s apart | still from 0.45 | Down from the name | none | none | "+", signs | Heat line |
| 7 | 0.60 | Free photos lift 6 px and settle, once | still | The hand | none | none | none | All |

**If it crosses a raid line,** 3 to 6 change: no lean; city -25 % in 0.2 s; hatching runs over the line at 0.35, the line's words go red; dashed red pencil draws from their start to our site, 0.40-0.60; our site gets a red loop and its name. The photos lift all the same.

**From one picked site to another:** 0.35 s straight across, no trip out. The old name peels in 0.1 s.

## 5. Repeats and skips
About 24 runs a campaign, one to three picks each. Same length every time: it never blocks. A press on another site or a photo is taken at once, from wherever the camera is. Right click or empty ground: back to REST, 0.35 s. Reduce motion: end pose on the next frame, no slap.
**Panels** (Esc, H, C): the pick ends at its end pose at once, the panel opens over it, and closing it gives the same picture back.

## 6. Build list
**CAMERA AND TIMING**
- MUST 1. REST, PICKED and the lean on the city, from look data; can be redirected in mid-flight.

**LIGHT AND WORLD**
- MUST 2. The browser city as the city view's ground, with power, lamp and dark per district. The lab's shaders, district map and `CityViewStage` are the start.

**UI AND MARKS**
- MUST 3. Coins, names and tiers over the city, following the camera every frame.
- MUST 4. One Heat line with hatching, number and raid signs, from the preview that the rules give.
- MUST 5. Red dashes for a crossing run, from the raid the rules would send.
- NICE: words on hover for the signs; ring sound; lamp flickers as it brightens.

Reused: `RaidBoardMesher`, `CityIsoCamera`, `GreasePencilMark`, `RaidSticker`, `RaidBoardGlyphs`.

## 7. Open rule questions
1. Is the target of the next raid known before the run? *Default: yes, and what is drawn is what comes.* If it is not fixed yet, only the start is drawn, no target.
2. Can a lost site be taken back at once? *Default: yes, as a free site of its old tier.*

## 8. Checks for a stranger
1. Stopped at 0.6 s: which place is chosen, and what does it cost?
2. Crossing: "does a raid come if I go?" Yes, and where to.
3. Three picks in a row in two seconds: no press lost, no jump.
4. After the pick they reach for a photo unprompted.

## 9. Test entry
`city_view_lab.tscn -- --shots=mix,b1_hover,b1_half,b1_end,b1_cross`: between raids 1 and 2, six sites ours, DRIFT and HEX locked, Heat 14 (22 for the crossing).
