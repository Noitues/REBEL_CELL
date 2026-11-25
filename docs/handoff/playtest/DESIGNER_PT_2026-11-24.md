# Designer playtest 2026-11-24 (campaign B, port-campaign-b 8079154a4): city, netrun, combat, reward

Source: the designer's notes, 2026-11-24 (in chat), restated as target states with ids. Raids not played yet ("I will
playtest that after these netrun changes"). Screenshot: rain drawn as slanted lines in the netrun street (NR15).
Status: RULING = designer directive, build it; ASK = needs a call (sheet below); BUG = defect.

## City (CY)
| id | target state | status |
|---|---|---|
| CY1 | City view much brighter ("way too dark") | RULING |
| CY2 | Choosing the runner for a netrun: the player can view that operative's deck (slap stack) | RULING |
| CY3 | Start: choose 1 operative paired with a starting implant (Guildrun style); no recruiting until after the first netrun, then only what you can afford. Raids: weak bot operatives offered as placeables, not kept after the raid | RULING (rules change) |
| CY4 | No JACK IN sticker. Click a raid node to select it and the netrun starts. Hover: grease pen circle around the node, "Jack in" written, arrow from the words to the circle | RULING |
| CY5 | Jack-in cinematic: 1 select; 2 all grease pen wipes, other raid nodes vanish; 3 electric pulse runs fast from our HQ along the raid paths to the node as the camera starts zooming; 4 pulse lands by 1/4 of the zoom; 5 camera also rotates about the node toward the netrun view angle, zoom and angle land together; 6 LOD rises (signs, holos), occluders between camera and street hide, ground fades to reveal the underground; 7 land at the netrun camera (with underground); 8 only facades + dirt / pipes, no rooms; 9 facades dissolve into binary bits; 10 grease pen traces every room and path, start to end; 11 stickers slap onto the rooms open now; 12 interaction on | RULING |

## Netrun (NR)
| id | target state | status |
|---|---|---|
| NR1 | Branching paths like Slay the Spire: several start rooms converging on one boss room | RULING |
| NR2 | Hover a room: grease pen arrow + written room type (Elite, Normal, Event, Shop, Server, ...) | RULING |
| NR3 | Unhover removes only that hover pen; the rest stays | RULING |
| NR4 | Alive: random sign / room-light flicker, dripping pipes in sewer rooms, etc.; every room version has at least one animated effect | RULING |
| NR5 | Underground darker, esp. the solid-ground areas; no glow | RULING |
| NR6 | Underground built by a logical rule set (not haphazard) | RULING (rules to propose) |
| NR7 | Remove the bottom-left mini-map | RULING |
| NR8 | Remove the GO button | RULING |
| NR9 | Remove the CITY button; scroll out = abbreviated (2-3x faster) zoom to the city, scroll in = back to the active netrun (between combats) | RULING |
| NR10 | All buttons are stickers | RULING (standing) |
| NR11 | Remove "The Vault" sticker on the final room | RULING |
| NR12 | Final (boss) room has its own distinct room design | RULING |
| NR13 | Room -> combat cinematic: room sticker dissolves to bits that fly to the wheel center while the camera zooms into the room and pans so the 3D room sits on the right; wheel un-dissolves from the center out, landing with the camera; bits run along the rim to the top segment and cascade down, filling it in operative color (every starting owned segment); notebook rises CLOSED from the bottom and flips open to page 1; SEND IT slaps down as the HUD appears; interaction on | RULING |
| NR14 | End-of-netrun cinematic: wipe grease pen; room walls seal with rising bits; zoom-out = zoom-in reversed (zoom + angle land together at the city camera, LOD steps down); then grease pen + GO / STAY stickers slap down | RULING |
| NR15 | Rain in the street view falls as slanted lines (screenshot) | BUG |

## Combat (CB)
| id | target state | status |
|---|---|---|
| CB1 | No text under stickers; the grayed-out sticker is enough | RULING |
| CB2 | Tooltip design pass: try a design with NO tooltip; assume players learn tags | ASK (options) |
| CB3 | No black circle / cross for not placeable; the yellow circle is enough | RULING |
| CB4 | Plays not aimed at segments: grease pen circle around the corp center as the target | RULING |
| CB5 | PAYLOADS renamed STICKERS; the word moves to the center of the sticker page | RULING |
| CB6 | Remove "LOADED . KEYS 1-5 QUEUE 5 SPENT 0" | RULING |
| CB7 | Exhausted = "deleted". Dog-eared page corner shows "Deleted #"; click flips to a page of all deleted stickers (rises over the wheel if needed); duplicates = one sticker "x2"; more pages = arrow + page flip; every such page has a "back" dog-ear top-left | RULING |
| CB8 | Main page top-left dog-ear "Slap Stack" flips to all stickers in the deck (same paging + back) | RULING |
| CB9 | Stickers at rest do not float | RULING |
| CB10 | Hover a sticker: its corner dog-ears in anticipation | RULING |
| CB11 | Select: the sticker peels off from that dog-ear, then follows the cursor | RULING |
| CB12 | Valid spots: grease pen highlight. Hovering a valid spot shows only the sticker under the cursor + the pen circle beneath; no arrow, no circled number, no result | RULING |
| CB13 | Remove idle helper marks (tiny pen numbers outside affected segments) | RULING |
| CB14 | Forecast on hover. Segment hover: that segment only, pen numbers + source arrows, in and out: red damage, green heal, yellow armor/defense, purple everything else; white "#4" outside the segment = its place in the resolution order. SEND IT hover: white order numbers on every segment; red final health crossing out each value; red cross-hatch on segments to be lost, green on segments to be gained; nothing else | RULING (supersedes 11-09 "forecasts dev-only") |
| CB15 | Remove the commit forecast panel | RULING |
| CB16 | Remove the "GYRO FIGHT TURN 1 ESCALATION ..." panel; "Turn #" in grease pen above SEND IT | RULING |
| CB17 | Remove the schedule panel | RULING |
| CB18 | UNDO is a sticker, grayed when unavailable | RULING |
| CB19 | Remove the operative health / RAM panel; iterate a health + RAM visualization in the wheel center | ASK (options) |
| CB20 | SEND IT animations: attack = wedge rotates/moves, bumps the target, small bounce, binary-bit sparks at the impact edge, returns; corp takes = segment dissolves to bits; player takes = operative-colored bits fill center to edge; defense added = shimmer shield across the wedge; hit on defense = shimmer if it holds, tiny white bits shatter if it breaks; heal = green bits from source to target value, then the value rises; the rest = a list for the designer's call | RULING + ASK |
| CB21 | A shielded segment shows a wedge-wide overlay, not just the red bar | RULING |
| CB22 | Pointers: outline the segments acting this round; pointed segments act twice / stronger; big symbol = active action, little grayed symbol = inactive, swapped when empowered. Balance change accepted by the designer | ASK (exact rule) |
| CB23 | After a NUDGE (+/- click) the next sticker is stuck under the cursor; only right-click / ESC spam frees it | BUG |
| CB24 | ESC with nothing dragged does nothing; it should open the menu | BUG |
| CB25 | NUDGE redesign: two big arrows beside the wheel (left points down = counter-clockwise, right points down = clockwise); drop the sticker on one to turn the wheel; any drawn cards go to the sticker sheet, never the cursor | RULING |
| CB26 | Remove the pencil sticker outlines on the sheet paper | RULING |
| CB27 | Win: no grease pen circle around the wheel; cinematic slap of the TAKEN sticker on the wheel, wheel shakes a little, 0.25 s pause, reward notebook rises from the bottom | RULING |
| CB28 | A draw (e.g. FORTIFY) draws whenever the draw or discard pile has cards; empty draw pile = shuffle discard into draw, then draw; no draw only if both are empty | BUG |

## Reward (RW) and Stash (ST)
| id | target state | status |
|---|---|---|
| RW1 | Remove "PEEL 1 OF 3" | RULING |
| RW2 | Remove "ROUTER CLEARED" | RULING |
| RW3 | Remove the DECK pocket; same top-left dog-ear "Slap Stack" | RULING |
| RW4 | Notebook = two full pages splayed open | RULING |
| RW5 | Left page = hacker's log of the fight: operative integrity lost, challenges achieved, credits stolen, ... | RULING |
| RW6 | Right page = all rewards, no page flipping (elite fights too) | RULING |
| RW7 | Stickers at combat size | RULING |
| RW8 | No text under reward stickers, incl. "#1 COMMON", the title, "PARTNERS: ..." | RULING |
| RW9 | Same sticker hover / select everywhere (CB10 / CB11) | RULING |
| RW10 | REROLL sticker in color, above the reward row on the left; its cost in grease pen, not on the sticker | RULING |
| RW11 | SKIP sticker while rewards remain; when all are taken, CONTINUE slaps over SKIP | RULING |
| RW12 | Too much empty space: first shrink the notebook; then everything on one page as a half-page view; then drop the notebook's bottom off screen | RULING (order) |
| RW13 | Stickers never change face: costs are circled grease pen, never printed on the sticker (all screens) | RULING |
| ST1 | TERMINAL becomes a STASH: a cardboard box with a pile of implant chips (the choice on top), a torn notebook page with the upgraded stickers, a medkit; grease pen over each: implant name + short pen tooltip, "UPGRADES!!!", "HEAL UP" | RULING |

## Build order (coordinator proposal, one agent at a time)
1. Bugs: CB23, CB24, CB28, NR15.
2. Strip pass (removals and renames): CB1, CB3, CB5, CB6, CB13, CB15, CB16, CB17, CB18, CB26, CB9, NR7, NR8, NR11, RW1, RW2, RW13.
3. Sticker handling everywhere: CB10, CB11, CB12, CB4, CB25, CB7, CB8, RW3.
4. Forecast + shield: CB14, CB21.
5. Reward notebook + stash: RW4-RW12, ST1.
6. City: CY1, CY2, CY4; netrun map: NR1, NR2, NR3, NR12, NR9.
7. Cinematics: CY5, NR13, CB27, NR14.
8. Send-it animations: CB20.
9. Life + underground: NR4, NR5, NR6.
10. Rules changes after the designer's calls: CB22 pointers, CY3 roster + bots, CB19, CB2.

## Designer answers 2026-11-24 (DECISIONS "Designer answers to the playtest sheet")
1B pointers: normal + empowered action per segment, pointer picks empowered (big), default empowered = doubled. 2A shared effect family. 3B twin rings in the hub. 4A no tooltips, Slap Stack holds the text, implants get tags. 5C 3 random operatives each paired with a random implant. 6B bot strength/count set by the raid balancing session (placeholder config here). 7A branches on the one street.

## Added 2026-11-24 (implants)
| IM1 | Every page showing an implant chip (reward, stash box, shop): a post-it tucked slightly under the chip with its description in handwriting | RULING |
| IM2 | Implant tags = masking-tape strips on the chip just under its letter, tag word in black ink | RULING |
Build order: IM1 + IM2 go with step 5 (reward notebook + stash).
