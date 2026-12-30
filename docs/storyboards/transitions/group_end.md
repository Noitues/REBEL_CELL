# Group "end": their HQ, won and lost
| Board | Length | In one line |
|---|---|---|
| `H1_their_hq` | 8.8 s, again 3.9 s | we do not go down, we go AT the tower, look up, and read our own work on its wall |
| `H3_won` | 15 s, once | what we did to a house happens to the tower, then to the city; through the frames of the lost shines the city |
| `H6_case_file` | 3.2 s won, 2.4 s lost | lost: their folder comes down on us. Won: their papers snow over the city, and we close the case |

**One line through all three:** the avenue. In along it (H1), out along it (H3), and from its far end we see the file and the title (H6, H7).

## 1. Shared
| Piece | Used by | State |
|---|---|---|
| **The tower as a building**: five storeys with board and band, gate, crown; per board red / out / ours; two heights for "their light ends here" and "ours has come to here" | H1, H3, H6, H7; G3 (its MUST 3) | tried: about 900 m high, 106 px at REST |
| The avenue to its gate | H1, H3 | tried |
| One far pose with a horizon | H3, H6, H7, title | tried: 4700 m from the tower, 1250 m up |
| The front over the city | H3 | "answer" builds it (E2); here from one centre |
| Photos, empty frames, TAKEN | H1, H3 | "runend" (D3, D4) |

How the stills were made: the city view of "city" as built (branch `claude/helper-city`), with a trial tower. That city is not in this branch yet, so the lab lies here as a patch: `tools/transition_lab/end_stills.patch` (apply it on that branch). Sheets: `make_end_sheets.py`.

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
| 1 | Is the HQ run a street in Godot, or today's compound page? | street, tower at its end; today's fade until then |
| 2 | One tower for all five bosses, or five landmarks (bible 2.4)? | one body, boss's colour on crest and crown, **boards red for all**; landmarks NICE |
| 3 | Does the save know which site took which power, and who won it? | store it at the win |
| 4 | OVERTHROWN as the last word | yes |
| 5 | H7 after a win (above) | tower turns ours, not dark |
| 6 | Tiers 2 and 3, or only tier 3, take a power? `PROGRAM.md` says both in different places | tier 3 only, as the latest ruling |
| 7 | Tier 3 and their HQ open together, so a first try with five red boards is possible | H1 plays it in 7.9 s, without strikes |

## 5. What was filmed, and what not
Filmed today: won and lost to the file (6 and 4 fps), HQ run page and gate (Meridian). **Not tried: any motion.** All times are intent. No reader but me has seen the sheets. Signs on the boards, crew and place names are stand-ins. The tower is plain at eye level: no grime, few props, no crest; that is the largest piece of work in stage 2.
