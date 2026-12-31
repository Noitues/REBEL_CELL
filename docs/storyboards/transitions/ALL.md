# Every transition, raid event and ending
Made from `tools/transition_lab/all_transitions.json` by `tools/transition_lab/all_transitions_table.gd`: change that, not this page.

**Try them:** `godot --path . res://tools/transition_lab/all_transitions.tscn`. Number key or click plays, SPACE again, F the other version, ESC the list.

**Film one:** `bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/all_transitions.tscn -- --play <id> --quit [--version "<version>"]`; on the designer's computer the same scene and arguments behind `python tools/run_windowed.py --log <file> --`.

In the game 0, lab only 66, missing 43. "In the game": the game plays it today. "Lab only": built, not joined to the game. "Missing": not built on this branch; where it can be played all the same, it shows what stands there today.

## Title and doors
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| A1 | Launch to title | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| A2 | Title to a new campaign | lab only | no cut | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| A3 | New campaign to the first city | lab only | first, later |  |
| A4 | Continue to the city | lab only | no cut | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| A5 | Continue into a run | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| A6 | Title to practice and back | lab only | there and back, only in, only home | the fight in it is a stand-in |
| P2 | Pause to title | lab only | no cut | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| P3 | Resume into an open room | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| P4 | Quit to desktop | lab only | from the pause menu |  |
| H7 | Case file to title | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |

## City
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| B1 | Pick a site | lab only | now |  |
| B1x | Pick a site across a raid line | lab only | now |  |
| B2 | Send somebody | lab only | drag, keys, person first |  |
| B3 | Jack in, down to the street, and up again | lab only | now | the game still plays the old dive |
| B4 | Hub event and back | missing | nothing to play | dropped: the rules have no hub events |
| G5 | Market, repair, recruit | lab only | now |  |

## Into a room
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| C1 | Street into a fight | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C1e | Street into an elite fight | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C1r | Street into a server rack | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C2 | Fight: from the door to the last turn | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C3 | Street into the mainframe | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C4 | Street to a terminal event and back | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C5 | Street to the rest room | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C5w | Street to the workshop | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| C7 | Street to the grid view and back | missing | nothing to play | in the game (key Z in the street), but no lab plays it alone |
| C8 | Street to the cache | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |

## Out of a room, end of a run
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| C6 | A room back to the street | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| D1 | Fight won, the door opens | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| D2 | Reward to the next room | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| D3 | DOWN: a fight is lost | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| D3s | DOWN: given up in the street | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| D4 | TAKEN: a run is won | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| H5 | The last runner is lost | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| H5s | We stop: a campaign is given up | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |

## The city answers
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| E1 | Back to the city, and what changed: won | lab only | tier 2, tier 3 | E1 and E2 are one piece |
| E1l | Back to the city: somebody lost | lab only | now |  |
| E1f | A run's end as one flight, from the fight's last turn to the city | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| E1r | Back to the city: the run draws a raid | lab only | now |  |
| E1n | Back to the city: a visit, nothing changed | lab only | now |  |
| G1 | A level is given | missing | nothing to play | built on claude/helper-answer, not on this branch yet; the chevrons on the photo are in E1 |
| G2 | A sticker for /root | lab only | sticker, then an upgrade, closed without choosing |  |
| G2u | An upgrade is chosen | lab only | now |  |
| G3 | New ground opens | lab only | now |  |
| G3h | Their HQ opens | missing | nothing to play | no lab run opens it yet |

## City and raid
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| F1 | The raid is at hand | lab only | now |  |
| F7 | Straight from the run into the raid at hand | lab only | now |  |
| F2 | To the posts | lab only | now, and the board opens |  |
| F6 | Raid over, back to the city: a place is lost | lab only | now |  |
| F6b | Raid over, back to the city: we burned it | lab only | now |  |
| Fx | F7, F2, the end and F6 in one go | lab only | now |  |
| E0 | The round: a runner goes, the run ends, the city | lab only | won, lost, a raid | the run itself is left out |
| LOOP | The whole game once round: city, run, city, raid, city | lab only | now | about a minute and a half |
| F3 | Posts, plan, walk, site | lab only | a whole turn | one by one in the raid groups |
| F8 | Raid in the middle of a run | missing | nothing to play | dropped with the old rules |

## The end of a campaign
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| H1 | To their HQ, through the gate, into the first rooms | lab only | first, again, none of their powers out |  |
| H2 | Gate to boss: the boss in his phases | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 1 of the join. |
| H3 | Won | lab only | two lost, the last one alive |  |
| H4 | Our HQ falls: the lock closes | missing | nothing to play | the old lock is in the game; the end of the new raid is under raid endings (R10) |
| H6 | The case file: won | lab only | now |  |
| H6l | The case file: lost | lab only | lost, we stopped |  |

## Panels, always within reach
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| P1 | Pause, options, codex | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |
| PA | A panel opens | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 2 of the join. |
| PB | From one panel to another | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 2 of the join. |
| PC | A panel closes | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 2 of the join. |
| PR | Panels in the middle of a raid | lab only | now |  |
| PW | HQ in the middle of the dive into a street | missing | nothing to play | Its scene played the old game, which is gone; it comes back with slice 5 of the join. |

## Raid: opening and our hand
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| R1 | The raid opens | lab only | first, later |  |
| R1c | The raid opens, coming from the city | lab only | first, later |  |
| R2 | Crew to their posts, pieces go down | lab only | now |  |
| R3 | Double up, tripwires, a container, a burned card | lab only | now |  |
| R4 | Start: they set off | lab only | first, later |  |
| R5 | A turn ends, the next group is here | lab only | first, later |  |
| R6 | A roadblock is driven elsewhere | lab only | now |  |
| R7 | A netrun card is burned | lab only | KILL SWITCH, GHOST, OVERCLOCK, REWIRE, SPIKE |  |

## Raid: traps and walls
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| T1 | FOAM | lab only | first, later |  |
| T2 | CAR FIRE | lab only | first, later |  |
| T3 | JAM | lab only | first, later |  |
| T4 | FALSE ORDERS | lab only | first, later |  |
| T5 | BLACKOUT | lab only | first, later |  |
| T6 | A roadblock is rammed | lab only | first, later |  |
| T7 | A gate holds and breaks | lab only | breaks, a crowd at it |  |
| T8 | The lasting works | lab only | now |  |

## Raid: combos
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| K1 | FLASHOVER | lab only | first, later, again |  |
| K2 | CRUSH | lab only | first, later, again |  |
| K3 | STAMPEDE | lab only | first, later, again |  |
| K4 | BOOMERANG | lab only | first, later, again |  |
| K5 | BLIND PANIC | lab only | first, later, again |  |
| K6 | MUTINY | lab only | first, later, again |  |
| K7 | ROADBLOCK FOR GOOD | missing | first, later, again | its own beats are not built here yet: plays the plain version |
| K8 | WIPEOUT | lab only | first, later, again |  |
| K9 | SPILL | missing | first, later, again | its own beats are not built here yet: plays the plain version |
| K10 | BUSY HANDS | missing | first, later, again | its own beats are not built here yet: plays the plain version |

## Raid: combos 2, sites
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| K11 | BACKFIRE | missing | first, later, again | its own beats are not built here yet: plays the plain version |
| K12 | MARKET DAY | missing | first, later, again | its own beats are not built here yet: plays the plain version |
| S1 | FREIGHT YARD: a container comes down | missing | now | its own beats are not built here yet: plays the plain version |
| S2 | HARBOR: a boat takes a sprung trap back | missing | now | its own beats are not built here yet: plays the plain version |
| S3 | MARKET: a stall in their way | missing | now | its own beats are not built here yet: plays the plain version |
| S4 | POWER STATION: a trap holds a step longer | lab only | now | part of the hold |
| S5 | RADIO: the crew hears it first | missing | nothing to play | no recording of it |

## Raid: endings
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| R8 | The site is held | lab only | now |  |
| R8f | They found something | lab only | now |  |
| R8b | We burned it all | lab only | now |  |
| R8g | A place falls, the raid goes on to the next | lab only | now |  |
| R9 | At the door: stay or leave | lab only | the choice, they stay |  |
| R9h | The HQ holds | lab only | now, the last raid |  |
| R10 | The HQ falls | lab only | now |  |
| R11 | Their report | lab only | first, later |  |
| R12 | Keep a play | lab only | first, later, keep none |  |
| R13 | An upgrade is gained | lab only | one has to go, there is room |  |

## What is missing
- **A1 Launch to title**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **A5 Continue into a run**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **P3 Resume into an open room**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **H7 Case file to title**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **B4 Hub event and back**: dropped: the rules have no hub events
- **C1 Street into a fight**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C1e Street into an elite fight**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C1r Street into a server rack**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C2 Fight: from the door to the last turn**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C3 Street into the mainframe**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C4 Street to a terminal event and back**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C5 Street to the rest room**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C5w Street to the workshop**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C7 Street to the grid view and back**: in the game (key Z in the street), but no lab plays it alone
- **C8 Street to the cache**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **C6 A room back to the street**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **D1 Fight won, the door opens**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **D2 Reward to the next room**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **D3 DOWN: a fight is lost**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **D3s DOWN: given up in the street**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **D4 TAKEN: a run is won**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **H5 The last runner is lost**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **H5s We stop: a campaign is given up**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **E1f A run's end as one flight, from the fight's last turn to the city**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **G1 A level is given**: built on claude/helper-answer, not on this branch yet; the chevrons on the photo are in E1
- **G3h Their HQ opens**: no lab run opens it yet
- **F8 Raid in the middle of a run**: dropped with the old rules
- **H2 Gate to boss: the boss in his phases**: Its scene played the old game, which is gone; it comes back with slice 1 of the join.
- **H4 Our HQ falls: the lock closes**: the old lock is in the game; the end of the new raid is under raid endings (R10)
- **P1 Pause, options, codex**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **PA A panel opens**: Its scene played the old game, which is gone; it comes back with slice 2 of the join.
- **PB From one panel to another**: Its scene played the old game, which is gone; it comes back with slice 2 of the join.
- **PC A panel closes**: Its scene played the old game, which is gone; it comes back with slice 2 of the join.
- **PW HQ in the middle of the dive into a street**: Its scene played the old game, which is gone; it comes back with slice 5 of the join.
- **K7 ROADBLOCK FOR GOOD**: its own beats are not built here yet: plays the plain version
- **K9 SPILL**: its own beats are not built here yet: plays the plain version
- **K10 BUSY HANDS**: its own beats are not built here yet: plays the plain version
- **K11 BACKFIRE**: its own beats are not built here yet: plays the plain version
- **K12 MARKET DAY**: its own beats are not built here yet: plays the plain version
- **S1 FREIGHT YARD: a container comes down**: its own beats are not built here yet: plays the plain version
- **S2 HARBOR: a boat takes a sprung trap back**: its own beats are not built here yet: plays the plain version
- **S3 MARKET: a stall in their way**: its own beats are not built here yet: plays the plain version
- **S5 RADIO: the crew hears it first**: no recording of it
