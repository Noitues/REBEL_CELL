# Every transition, raid event and ending
Made from `tools/transition_lab/all_transitions.json` by `tools/transition_lab/all_transitions_table.gd`: change that, not this page.

**Try them:** `godot --path . res://tools/transition_lab/all_transitions.tscn`. Number key or click plays, SPACE again, F the other version, ESC the list.

**Film one:** `bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/all_transitions.tscn -- --play <id> --quit [--version "<version>"]`; on the designer's computer the same scene and arguments behind `python tools/run_windowed.py --log <file> --`.

In the game 26, lab only 57, missing 22. "In the game": the game plays it today. "Lab only": built, not joined to the game. "Missing": not built on this branch; where it can be played all the same, it shows what stands there today.

## Title and doors
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| A1 | Launch to title | in the game | now |  |
| A2 | Title to a new campaign | in the game | now, no cut |  |
| A3 | New campaign to the first city | missing | nothing to play | built on claude/helper-firstnight, not joined yet |
| A4 | Continue to the city | in the game | now, no cut |  |
| A5 | Continue into a run | in the game | now, no cut |  |
| A6 | Title to practice and back | missing | nothing to play | built on claude/helper-firstnight, not joined yet |
| P2 | Pause to title | in the game | now, no cut |  |
| P3 | Resume into an open fight | in the game | now |  |
| P4 | Quit to desktop | in the game | from the title, from the pause menu |  |
| H7 | Case file to title | in the game | now |  |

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
| C1 | Street into a fight | in the game | now, in the World | the World is still switched off in the game |
| C1e | Street into an elite fight | in the game | now, in the World |  |
| C1r | Street into a server rack | in the game | now, in the World |  |
| C2 | Fight: from the door to the last turn | lab only | router, elite | the four-wedge screen is a stand-in |
| C3 | Street into the mainframe | in the game | now, in the World |  |
| C4 | Street to a terminal event and back | in the game | now |  |
| C5 | Street to the rest room | in the game | now, in the World |  |
| C5w | Street to the workshop | in the game | now, in the World |  |
| C7 | Street to the grid view and back | missing | nothing to play | in the game (key Z in the street), but no lab plays it alone |
| C8 | Street to the cache | in the game | now, in the World |  |

## Out of a room, end of a run
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| C6 | A room back to the street | in the game | now, in the World |  |
| D1 | Fight won, the door opens | in the game | now, in the World |  |
| D2 | Reward to the next room | in the game | now, in the World |  |
| D3 | DOWN: a fight is lost | in the game | now, in the World |  |
| D3s | DOWN: given up in the street | in the game | now, in the World |  |
| D4 | TAKEN: a run is won | in the game | now, in the World, from inside the room |  |
| H5 | The last runner is lost | lab only | now |  |
| H5s | We stop: a campaign is given up | lab only | now |  |

## The city answers
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| E1 | Back to the city, and what changed: won | lab only | tier 2, tier 3 | E1 and E2 are one piece |
| E1l | Back to the city: somebody lost | lab only | now |  |
| E1r | Back to the city: the run draws a raid | lab only | now |  |
| E1n | Back to the city: a visit, nothing changed | lab only | now |  |
| G1 | A level is given | missing | nothing to play | built on claude/helper-answer, not joined yet; the chevrons on the photo are in E1 |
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
| F3 | Posts, plan, walk, site | lab only | a whole turn | one by one in the raid groups |
| F8 | Raid in the middle of a run | missing | nothing to play | dropped with the old rules |

## The end of a campaign
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| H1 | To their HQ | lab only | first, again, none of their powers out |  |
| H2 | Gate to boss: the boss in his phases | lab only | now | the four-wedge screen is a stand-in |
| H3 | Won | lab only | two lost, the last one alive |  |
| H4 | Our HQ falls: the lock closes | missing | nothing to play | the old lock is in the game; the end of the new raid is under raid endings (R10) |
| H6 | The case file: won | lab only | now |  |
| H6l | The case file: lost | lab only | lost, we stopped |  |

## Panels, always within reach
| Id | What | State | Versions | Note |
|---|---|---|---|---|
| P1 | Pause, options, codex | in the game | now |  |
| PA | A panel opens | in the game | in a fight |  |
| PB | From one panel to another | in the game | in a fight |  |
| PC | A panel closes | in the game | in a fight |  |
| PR | Panels in the middle of a raid | lab only | now |  |
| PW | HQ in the middle of the dive into a street | lab only | now |  |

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
| K1 | FLASHOVER | lab only | first, later, again | its second half is on claude/helper-raid-hold |
| K2 | CRUSH | lab only | first, later, again |  |
| K3 | STAMPEDE | missing | first, later, again | its own beats are not built here yet: plays the plain version (built on claude/helper-raid-walls) |
| K4 | BOOMERANG | missing | first, later, again | its own beats are not built here yet: plays the plain version (built on claude/helper-raid-walls) |
| K5 | BLIND PANIC | missing | first, later, again | its own beats are not built here yet: plays the plain version (built on claude/helper-raid-walls) |
| K6 | MUTINY | missing | first, later, again | its own beats are not built here yet: plays the plain version |
| K7 | ROADBLOCK FOR GOOD | missing | first, later, again | its own beats are not built here yet: plays the plain version |
| K8 | WIPEOUT | missing | first, later, again | its own beats are not built here yet: plays the plain version |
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
| R9 | At the door: stay or leave | lab only | the choice, they stay |  |
| R9h | The HQ holds | lab only | now, the last raid |  |
| R10 | The HQ falls | lab only | now |  |
| R11 | Their report | lab only | first, later |  |
| R12 | Keep a play | lab only | first, later, keep none |  |
| R13 | An upgrade is gained | lab only | one has to go, there is room |  |

## What is missing
- **A3 New campaign to the first city**: built on claude/helper-firstnight, not joined yet
- **A6 Title to practice and back**: built on claude/helper-firstnight, not joined yet
- **B4 Hub event and back**: dropped: the rules have no hub events
- **C7 Street to the grid view and back**: in the game (key Z in the street), but no lab plays it alone
- **G1 A level is given**: built on claude/helper-answer, not joined yet; the chevrons on the photo are in E1
- **G3h Their HQ opens**: no lab run opens it yet
- **F8 Raid in the middle of a run**: dropped with the old rules
- **H4 Our HQ falls: the lock closes**: the old lock is in the game; the end of the new raid is under raid endings (R10)
- **K3 STAMPEDE**: its own beats are not built here yet: plays the plain version (built on claude/helper-raid-walls)
- **K4 BOOMERANG**: its own beats are not built here yet: plays the plain version (built on claude/helper-raid-walls)
- **K5 BLIND PANIC**: its own beats are not built here yet: plays the plain version (built on claude/helper-raid-walls)
- **K6 MUTINY**: its own beats are not built here yet: plays the plain version
- **K7 ROADBLOCK FOR GOOD**: its own beats are not built here yet: plays the plain version
- **K8 WIPEOUT**: its own beats are not built here yet: plays the plain version
- **K9 SPILL**: its own beats are not built here yet: plays the plain version
- **K10 BUSY HANDS**: its own beats are not built here yet: plays the plain version
- **K11 BACKFIRE**: its own beats are not built here yet: plays the plain version
- **K12 MARKET DAY**: its own beats are not built here yet: plays the plain version
- **S1 FREIGHT YARD: a container comes down**: its own beats are not built here yet: plays the plain version
- **S2 HARBOR: a boat takes a sprung trap back**: its own beats are not built here yet: plays the plain version
- **S3 MARKET: a stall in their way**: its own beats are not built here yet: plays the plain version
- **S5 RADIO: the crew hears it first**: no recording of it
