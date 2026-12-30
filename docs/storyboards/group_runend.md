# Group "runend": how a run ends
| Board | Edges | Length | In one line |
|---|---|---|---|
| `transitions/D3_down` | D3 | 3.9 s and the player's wait | the photo comes out of the dead wheel and its face falls into bits |
| `transitions/D4_taken_out` | D4 | 2.4 s each | TAKEN: the house changes its lights and HEX stays there. OUT (on file, **not built**): HEX is pulled back along the street, whole |
| `transitions/H5_nobody_left` | H5 | 6.0 s and 5.0 s | all the frames are empty and our ground goes dark; or we turn it off ourselves |

**One rule for all:** *up and light = ours, back and whole = out, down and bits = gone.* The run ends in the street where it happened, not on a map page. The report page goes; its numbers are on hover.

## 1. Shared
| Piece | Used by | From |
|---|---|---|
| The run's street view stays alive behind fight, reward and end | D3, D4, E1 | needs "rooms": the same view serves C1, C3, C5, C6, D2 |
| End state: photo, word, Heat line, one verb TO THE CITY | D3, D4 | new, one class; Heat line in the city view's place (group "city") |
| Photo that slaps on, runs, falls apart, hangs empty | D3, D4, H5 | new, over `Polaroid` |
| A house / our ground: lights ours, theirs, off | D4, H5, later E2 and F6 | new, one value 0 to 1; colours agreed with "city" |
| `person` carry, camera path | all | group "doors", `SHARED.md` draft 1 |

## 2. Hand-over to the dive backwards (E1)
On the press of TO THE CITY the screen shows exactly this, and nothing moves:

| | TAKEN | OUT | DOWN |
|---|---|---|---|
| Street view | alive, prepared, `entry_active` false | same | same |
| Camera | DECISION, the run's last room | OVERVIEW | DECISION, the room of the fight |
| Rooms | last room open, lit ours | all shut | last room open, no power |
| Street light | as played, plus our spill | as played | 45 % |
| `person` | photo by the house, face | photo at the route's start, face | photo in the middle, no face |
| Where it lands in the city | on the site, locked | in the hand | an empty place in the hand |
| Word | on the photo; peels as the dive starts | same | stays on it |
| Heat line | shown, final value, does not move | shown | shown |
| Route, stickers, top bar, verb | verb peels first; route still drawn | route gone | route still drawn |

E1 then plays the entry backwards from there: TAKEN and DOWN from `zoom_settle`, OUT from `mark_hold`. Today the view is built only after the press, with a wait of up to 600 frames; that wait disappears.

## 3. Order of building
1. Street view kept alive (with "rooms"), lab `tools/transition_lab/runend_lab.tscn`.
2. End state and photo class; D4 TAKEN, D3, H5 on it.
3. H5 in the lab on the browser city; joined after the city view.

## 4. Conflicts
- **panels** (pause, HQ, crew, always within reach): opening one ends our edge at once, then it opens; closing it shows our end state. We use the middle, the Heat line at the top and the verb at the lower right; both upper corners and the left edge stay free. If their fixed place is the lower right, our verb moves.
- **rooms:** who keeps the street view alive? Proposal: rooms builds it, we ask for it. Until then we keep it alive in the lab only.
- **doors:** H5 needs the camera path from street to city; the dive has one, theirs is for the city. One of the two must do it.
- **city:** Heat line place, photo size in the hand, colours of our ground.
- **H4:** untouched, but its notice needs a reason (H5, MUST 5).
- Tests that change on purpose in stage 2: the run-end page's names and rows (`test_parity_netrun`, `test_anim_r5_netrun`, `test_anim_r6_netrun`, `test_horizontal_pass20/21_screens`), the verb after a defeat (`test_anim_r5_combat`, `test_anim_r6_combat`).
- HOME FELL (raid in the middle of a run) keeps today's page until that rule is gone (F8 is not boarded).

## 5. Open questions, with what we do meanwhile
| # | Question | Default |
|---|---|---|
| 1 | Does giving up a run cost the runner's life? Brief: no. GDD 4.5 and Godot: yes | Settled: yes. Giving up plays DOWN without the fight (2.8 s); OUT is not built |
| 2 | Does the last runner's loss end the campaign? Browser rules: yes. Godot: no, a free recruit | Settled: H5 plays when the rules end the campaign; the rule is not changed here |
| 3 | Word for a lost person: DOWN (in the raid: can be repaired) | DOWN in red on an empty photo |
| 4 | TAKEN is also the raid's word for what they take | ours yellow sticker, theirs violet mark |
| 5 | Verb after a lost fight: JACK OUT is wrong for the dead | CONTINUE, small, paper colour |
| 6 | May the numbers page go (fights, elites, Cycles, banked)? | yes, on hover over the photo |

## 6. What was filmed
Today's lost fight, run end lost and won, street, campaign lost, at 3 to 6 fps on a slow machine: good for looks and order, **times "today" are from the code**. Not filmed: giving up (same page as lost, by the code), abandoning a campaign, the dive backwards.
