# Group "end": their HQ, won and lost
| Board | Length | In one line |
|---|---|---|
| `H1_their_hq` | 6.0 s, again 1.6 s | we do not go down on a place, we go AT the helix through a real street, and read our own work on its five lengths |
| `H3_won` | 15 s, once | the lock breaks, we sink with the dark, then our light climbs both strands and takes the city; through the frames of the lost shines the city |
| `H6_case_file` | 3.45 s won, 2.4 s lost | lost: their folder comes down on us. Won: their papers snow over the city, and we close the case |

**One line through all three:** the street from the south. In through it (H1), out of it (H3), and from beyond it we see the file and the title (H6, H7).

## 0. Where it stands (night of 2026-12-30)
All three are built and filmed in the one `World` (`scripts/ui/world/`) with the one `GenomeCore`. The tower, the avenue and the city of my own are gone.
- `HqEdge` (`HqApproach`, `HqWon`, `HqCaseFile`) takes the World and `HqFacts`. Name and powers come from `HqFacts`; the lab reads `world_1.json` (THE BLOOM: FEED, SHORT, MORE, SHIELD, DEEP; the browser's short keys, see 4.8).
- What I added to shared things: `GenomeCore.set_ours`, `set_alarm`, the gate in the plinth; `World.finish_street`, `set_street_power`, and no house sinks out of the line of sight while the eye looks up; `CityViewGround.set_wide_front`, `drop_fronts`; their HQ's street is the one from the south.
- Stand-ins: the fight in H3 is a plate (so it says AUTOCLAVE), given as two pictures, the door with the ring and what hangs before it; old busts for the crew; the numbers in the file.
- Built: the way from the gate to the run's first rooms (`HqApproach.go_in`), the last fight's room with fight's own lock (`HqLastRoom`), the plinth's ground (`GenomeCoreDeck`).
- Stand-in: the ring and the papers of the last fight come from `tools/fight_lab` until the fight screen gives them (`HqWon.from_fight`).
- Not done: people in the street; the joining to the campaign.

## 1. Shared
| Piece | Used by | State |
|---|---|---|
| `GenomeCore`: per length theirs / alarm / out / ours; the bridges; the gate | H1, H3, H6, H7; G3 | built, "doors" owns it |
| The street that runs at it | H1, the HQ run, H3 | built, "world" owns it |
| One far pose with a horizon (`poses.md`) | H3, H6, H7 | built: 5500 m from the Core, 1250 m up |
| The front over the city | H3 | "answer" builds it (E2); here from one centre |
| Photos, crossed photos, TAKEN | H1, H3 | "runend" (D3, D4) |

Lab: `tools/transition_lab/end_lab.tscn`. Films: branch `claude/helper-end-films`.

## 2. Order of building
1. Tower and avenue, seen from REST and from the street; far pose. **Film first; all else stands on it.** G3 can use it at once.
2. H3 shots 3 to 8 (light), then the row and the word, then 1 and 2.
3. H1, both lengths. 4. H6 lost (small), then won.
5. `end_lab.tscn`, one flow test per edge.

## 3. Conflicts
| With | About | Proposal |
|---|---|---|
| **city** | The tower is drawn as a mark there; blocks and an avenue at its foot | I bring the building and hand it over; they take the mark out |
| **answer** | G3 needs the same tower and gate | I build it first, they use it. The gate opens in G3 and stays open |
| **doors** | H7, won: "their tower goes dark" comes too late after H3; and the folder is gone | `H6`, 7.1: a small change to their board. Title's pose = the far pose, if they agree |
| **runend** | H3 begins like D3 (photo out of the hub) and speaks D4's language | their class, my times |
| **rooms** | HQ runs keep today's fade until the street exists | H1 shot 7 calls `RoomDoor` / the street when it is there |
| **cityraid** | One holder of the meshes: the tower belongs in it | they hold, I build |
| **H2, H4** | not touched | |

## 4. Open questions, with what I do meanwhile
| # | Question | Default |
|---|---|---|
| 1 | The HQ run | decided: it climbs the helix, UP or ACROSS |
| 2 | One tower for all five bosses, or five landmarks (bible 2.4)? | one body, boss's colour on crest and crown, **boards red for all**; landmarks NICE |
| 3 | Does the save know which site took which power, and who won it? | store it at the win |
| 4 | OVERTHROWN as the last word | yes |
| 5 | H7 after a win | decided: no light changes, see `H6` 7.1 |
| 6 | Tiers 2 and 3, or only tier 3, take a power? `PROGRAM.md` says both in different places | tier 3 only, as the latest ruling |
| 8 | What are the five powers of each boss called for the player? The fixture has keys only (SHORT, FEED, ...); AUTOCLAVE's are on the plate (SECOND BARRIER, REGROWTH, FAST MENDING, DEFUSING BARRIER) | the key until somebody reads the words from the browser build |
| 7 | Tier 3 and their HQ open together, so a first try with five red boards is possible | H1 plays it in 7.9 s, without strikes |
