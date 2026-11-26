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

## Designer review 2026-11-25 (PTR1 + PTC1 sheets; DECISIONS "Designer review 2026-11-25")
Answers to the open question: NUDGE is immediate (the wheel turns as the sticker lands; rules and turn order unchanged).
Perf A/B for PTC1 skipped by the designer (machine not quiet).

| Id | Target state | Kind |
|---|---|---|
| CY6 | City view lighter still (PTC1's lift was not enough) | RULING |
| CY7 | The hills at the left and top-left of the city become mountains; no city elements (towers, roads, lights) on them | RULING |
| CY8 | The white "Slap Stack" scrap on the city screen becomes a closed composition notebook titled "ROSTER" in graffiti | RULING |
| PN1 | Sticker cost: NO circle; the number alone, bigger, in a colored grease pen (not black). Shortlist blues + greens (D:/rc_tmp/port_b/pen_colors/pen_colors_cost_sheet2.png); indigo, plum, magenta, orange, umber, slate dropped | RULING (color pending) |
| PN2 | The "x2" counts on Slap Stack pages stay black | RULING |
| NR16 | Netrun room stickers: no number, words only, black on yellow | RULING |
| NR17 | No hover words on rooms that already carry a sticker; every written pen word about 50 % bigger | RULING |
| NR18 | Jack-in zoom: the black splotches are road puddle reflections of the dark sky. Puddles become glossy clear (the road shows through); reflections only at grazing angles (like the netrun street camera) | RULING |
| NR19 | Netrun map pen: each room outlined as a rectangle; pen paths between every pair of connected rooms, ALL paths shown. Paths: behind us / unreachable gray, next orange, future reachable white. Room outlines: visited yellow, past unvisited / unreachable gray, next reachable orange, future reachable white. The boss server rack is not circled | RULING |
| NR20 | Room hover = pen room type + arrow, removed on unhover (restates NR2/NR3; with NR17) | RULING |
| MF1 | Mainframe (shop): no deck strip at the bottom; a closed composition notebook "SLAP STACK" there, click opens it to the deck pages | RULING |
| MF2 | Pegboard: two rows of stickers for sale, smaller stickers | RULING |
| MF3 | No black circles anywhere in the game (standing) | RULING |
| MF4 | No pen circle over a "FREE" tag; the tag stands alone | RULING |
| MF5 | Remove the "1 FREE MOVE" panel. New UPGRADE sticker: bought on the pegboard beside the two rows (where the implant sits now) and slapped onto any un-upgraded sticker in the deck (sticker on sticker) | RULING (rules change) |
| MF6 | Implants move to a cardboard box of parts (like the stash box) where the "1 FREE MOVE" panel was | RULING |
| HQ1 | WORKSHOP: remove "+1 STAR 20 cr"; add a STAR sticker to the device stickers; remove the pen circle + 20 under each sticker; grease pen "20 Credits" beside the WORKSHOP sticker | RULING |
| HQ2 | CITY SERVICES: services as stickers, not text rows; credit cost un-circled and bigger; READY becomes a big pen checkmark (or the cost in pen) | RULING |
| HQ3 | WEAPON ORDER: the designer did not follow it; explained 2026-11-25, redesign after the designer decides | QUESTION |
| HQ4 | /root wheel: more texture in the wedges, animated like Matrix code rain (scrolling ASCII of varied brightness) | RULING |
| HQ5 | BUILD and DEPOT / VAULT: explained 2026-11-25, redesign after the designer decides | QUESTION |
| HQ6 | Remove the NEXT RAID panel | RULING |
| HQ7 | CREW panel: extends down into NEXT RAID's area; shows all 4 crew slots, empty ones as dotted outlines holding a BOT icon | RULING |
| HQ8 | TALENTS button becomes DOSSIER: info on every operative, talent, weapon, sticker ... (selecting a crew member already shows its talents) | RULING |
| HQ9 | RECRUIT leaves the HQ. Recruiting is a reward for completing a netrun, on its own netrun-complete reward screen (operatives, upgraded implants, weapons, raid / game-wide upgrades; never single stickers) | RULING (rules change; design to propose) |
| HQ10 | HQ STASH door (weapons + roster): designer asked what it is; explained 2026-11-25 (name clashes with the netrun STASH box) | QUESTION |
| RW14 | Reward post-its: sized to their text, fewer words (keywords + tags), slightly tilted; "IMPLANT" line loses " - TAKE 1 OF 2"; an "OR" between the implant options | RULING |
| RW15 | Hacker's log: no CHALLENGES line (the rules have no challenges) | RULING |
| RW16 | Hacker's log: no SEGMENTS HELD line | RULING |
| RW17 | OVER CAP: designer asked what it is; explained 2026-11-25 | QUESTION |
| ST2 | Stash: NOT on the notebook. Looking down into an open cardboard box (flaps showing, slightly angled), the front barely seen with big black "STASH" partly legible; floor tile around it. Inside: a pile of implants, randomly rotated and stacked, the offered one on top with its post-it; a torn composition page leaning on the pile with ONE UPGRADE sticker (balance change: applied to any un-upgraded sticker, as MF5); a tilted first-aid kit lower left. Hover any option: pen circle + words ("Implant", "Upgrade", "Heal Integrity") | RULING (rules change) |
| GL1 | Operative HP is called Integrity everywhere | RULING |
| CB29 | NUDGE arrows: a plain arc with an arrowhead, not sickle shaped. NUDGE is immediate (answers the open question) | RULING |
| CB30 | Forecast: (1) damage arrows from the source wedge icon to the target wedge number; (2) damage written "-2" beside the number, as large as the wedge value; (3) remove the yellow words; (4) statuses: arrow icon to icon, status name + "x1" in bigger letters; (5) lost wedge = a big red X; (6) gained wedge = a big green circle around it; (7) block: no shimmer; the block sticker lifts and runs into the incoming damage arrow, rebounds with its new value if it survives, tears in two and dissolves to bits if overcome (SEND IT animation); (8) block forecast = blue line from source icon to target wedge name + blue "BLOCK x3" | RULING |
| CB31 | Hub: (1) wider green integrity ring, its right-most 3 units replaced by "25/27"; (2) wider RAM ring, clearer segment gaps, right middle reserved for "2/3"; (3) remove CORP SPIN in the center; (4) the center number is the TURN number, number only, a bit smaller; (5) remove the pen TURN above SEND IT | RULING |

Build order (coordinator, one agent at a time): A combat (CB29, CB30 1-6 + 8, CB31, GL1, PN2, MF3 sweep) -> B city + netrun (CY6, CY7,
CY8, NR16, NR17, NR19, NR20, NR18) -> C UPGRADE sticker rule (MF5 rule + ST2 rule, rules agent) -> D reward + stash (RW14-16, ST2)
-> E mainframe (MF1-MF6) -> F HQ (HQ1, HQ2, HQ4, HQ6-HQ8) -> then the 2026-11-24 order: NR1 branching (rules), cinematics,
send-it animations (with CB30.7), life + underground, rules (CB22, CY3, HQ9 netrun-complete reward). PN1 waits on the color.

### Designer rulings 2026-11-25 (later)
| Id | Target state | Kind |
|---|---|---|
| PN1 | Cobalt (31, 79, 191): the sticker cost number in cobalt grease pen, bigger, no circle | RULING |
| RW17 | Over-cap credits removed from the rules; the hacker's log loses OVER CAP > CREDITS | RULING (rules change) |
| HQ10 | HQ crew panel: the STASH door (and S key) removed; MARKET on the city map still opens that screen | RULING |
| HQ3 / HQ5 | WEAPON ORDER, BUILD, DEPOT / VAULT stay as they are until the designer decides | PARKED |
| JS1 | Jump-in saves / start commands: raid incoming, netrun final boss, campaign final boss, ready for the final HQ netrun; kept working on every update | RULING |


### Designer review 2026-11-25 (PTK1 + PTO1 sheets)
| Id | Target state | Kind |
|---|---|---|
| CB29 | NUDGE arrows accepted ("look good") | ACCEPTED |
| FC1 | Damage forecast: the arrow is right; the "-2" sits BESIDE the target wedge's number (not under the sticker tag) | RULING |
| FC2 | Block forecast: arrow from the source icon to the target wedge's NAME; "BLOCK x3" written above / below that line; no BLOCK sticker tag in the forecast (the tag comes after SEND IT resolves) | RULING |
| FC3 | No purple "TAKEN" word | RULING |
| FC4 | SEND IT preview: the strike goes through the "-2", and no final value number is written | RULING |
| FC5 | SEND IT preview: the green gained circle is an oval that encloses the whole wedge | RULING |
| FC6 | Hub: integrity and RAM numbers read left to right (not rotated 90 degrees) | RULING |
| FC7 | SEND IT preview: the lost wedge's red X is aligned to the wedge (one slash from the wedge's outer top-left to its inner bottom-right, the other opposite) | RULING |
| RW18 | REROLL's cost not in black pen (credit cost: red with $, see CR1) | RULING |
| RW19 | Remove "YOU HAVE n CR" from the reward page (the HUD shows credits) | RULING |
| UP1 | The black box with a white number on a sticker (identify it; if it is the upgrade mark): an "UPGRADE" sticker, yellow with black text, askew on the top-right of the sticker's name (e.g. NUDGE: slanting down from the middle, over the "GE", partly clipping the E) | RULING |
| PN3 | NO black grease pen anywhere (standing). Exception kept from the earlier ruling: the Slap Stack "x2" counts (designer: "keep the x2 ... black ... Those look good"), unless the designer says otherwise | RULING |
| BC1 | Remaining black circles (wheel hub disc, HQ operative sticker discs, lock / no-entry badges, counter rivets): show the designer screenshots of each before changing | QUESTION |
| CR1 | Every credit cost in RED grease pen with a "$" in front ($3, $20, ...); sticker RAM cost stays the cobalt number | RULING |
| CR2 | No "FREE" anywhere: "$0" instead | RULING |
| RW17b | Over-cap credit loss: do not replace it yet | RULING |
| FC4b | SEND IT preview "-2" unstruck (designer answer) | RULING |
| BC1b | The 8 remaining black circles kept ("Yes all are ok") | RULING |
| CY9 | City look fix pass after PTN1 (washed out, pale hills, black road): agent PTN2 | RULING |

### Designer notebook references 2026-11-25 (ROSTER, ARCHIVE; refs in docs/art_review/notebook_refs/)
Designer: "ideas for how we want the notebooks for the ROSTER and ARCHIVE (DOSSIER replacement). Then some pages with stickers,
Operatives, Implants, and a talent tree. These are not meant to be taken as gospel, but have a general look that we would like to mimic."

| Id | Target state (what NOT to do) | Kind |
|---|---|---|
| NB1 | ROSTER notebook cover (nb_ref_1): closed composition book with a black cloth spine; the cover sticker-bombed on black (neon pink / cyan / lime graffiti tags, small die-cut stickers, drips); a white rounded label glowing at its edge, "ROSTER" in dripping pink-cyan graffiti, a few short typed lines under it. Not the placeholder text (UNIT_734, STREET SAMURAI); not gibberish | RULING (look) |
| NB2 | DOSSIER becomes ARCHIVE: same notebook style (nb_ref_2), "ARCHIVE" label; the HQ DOSSIER door and its screen are renamed ARCHIVE | RULING |
| NB3 | Sticker pages (nb_ref_3): an open notebook, white lined paper, die-cut stickers (white border, icon + bold colored word) in a loose grid, small pen notes and highlighter swipes between them | RULING (look) |
| NB4 | Implant pages (nb_ref_4): implant chips taped to the page (tape strips), each with a colored post-it naming it, pen arrows / doodles, a highlighted "IMPLANTS" header | RULING (look) |
| NB5 | Operative pages (nb_ref_5): taped instant-photo portraits in a grid, each operative's name in graffiti under it, pen notes beside it | RULING (look) |
| NB6 | Operative detail / talent tree (nb_ref_6): left page a big taped photo, name in graffiti, pen notes and circled tags; right page the talents as a pen-drawn circuit (chips as nodes, colored traces to talent labels, highlighter on the taken path) | RULING (look) |
