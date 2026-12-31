# G3: A NEW TIER, 2.8 s; THEIR HQ OPENS, 5.6 s
Sheet: `G3_new_tier.jpg`. Top: tier 2. Bottom: tier 3 with their HQ.

## 1. Idea
**Tier 2:** ground that was only dark turns out to be city, with places in it. **Their HQ:** the tower we have seen since the first night has a door. The player knows now how this ends.

## 2. From and to
- **From:** E2, after news 6. G3 takes the place of 7a, never with a raid: then it plays at the end of F6.
- **To:** REST of the new ground, all free sites under lamps.
- **Carries across:** our lit ground and its border: the front starts there.
- Rules: tier 2 after two of tier 1; tier 3 **and** their HQ after three of tier 2.

## 3. Today
A changed number (code, flow map).

## 4. Shots
**TIER 2**
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.60 | We step back | old REST to new REST, `travel` | our ground, getting smaller | none | none | none | Heat, hand |
| 2 | 0.75-1.30 | From our border outwards the shut ground comes up from black: roofs, cold windows | still | outward with the front | shut to "theirs" (25) | front, hard edge | none | our ground |
| 3 | 1.45-1.95 | Lamps fall on the new sites, nearest first, 0.15 apart, each with coin and name | still | from lamp to lamp | lamps 163 | none | coins, names | dark |
| 4 | 2.10-2.35 | TIER 2 OPEN slaps on in the new ground | knock 3 px | word | sticker brightest | none | yellow sticker | all |
| 5 | 2.35-2.80 | Read; peels after 1.5 s or at a press | still | back to the lamps | none | none | none | all |

**TIER 3 AND THEIR HQ**
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 6 | 0.00-1.40 | As 1 to 3, quicker, without a word | to new REST | lamps | as above | front | coins, names | tower |
| 7 | 1.60-2.30 | We lean towards the tower | width x 0.5, tower to the upper middle, `travel` | tower | city -25 % | none | other names off | lamps dim |
| 8 | 2.45-2.95 | Its five bars blink once, from the top; all burn, each tier 3 site puts out one | still | counts what is to be taken | red bars the only colour | none | none | all |
| 9 | 3.10-3.50 | The foot of the tower splits: a gate, cold light on the road in front of it | still, knock 5 px | down to the gate | white light, first in their ground | dust, two puffs | none | bars |
| 10 | 3.65-4.05 | Our lamp falls on it; its name turns yellow | still | lamp to name | lamp 163 | none | SOLACE HQ, yellow | gate |
| 11 | 4.20-4.90 | THE WAY IN slaps on, is read | still | word | none | none | yellow sticker | all |
| 12 | 4.90-5.60 | Back to REST. The word peels on the way | to REST, `travel` | tower among the lamps | full | none | names on | all |

## 5. Repeats and skips
Each once a campaign: no shorter version. With the news before it 4.55 s and at most 8.65 s (limit 9). A press ends it at REST; on a site it also picks. Reduce motion: end state, the word for 1.5 s.
**Panels:** it stands and goes on. Loading never plays it again.

## 6. Build list
**CAMERA AND TIMING**
- MUST 1. Old REST to new REST, and the lean on their HQ (`CameraPath`; pose added to `poses.md`).

**LIGHT AND WORLD**
- MUST 2. Shut ground to theirs as one front by distance from our border (as E2).
- MUST 3. Their tower as a **building** in the city: bars per power, a gate shut and open.

**UI AND MARKS**
- MUST 4. Lamps, coins and names one after the other (same call as E2, 7a).

**DATA**
- MUST 5. `CityNews` tells tier and HQ apart from ordinary new sites and holds both back while a raid is at hand.

## 7. Open rule questions
1. Does shut ground hide where its sites are? *Default: yes, dark without marks, as in the city view.*
2. A tier that closes again because ground was lost? *Default: once open, it stays open.*
3. Words: TIER 2 OPEN, THE WAY IN. *Default: these; the designer may have better.*

## 8. Checks for a stranger
1. Before and after side by side: what is different? "More city, more places."
2. Stopped at 1.3 s: is the new ground ours? No.
3. At 4.9 s: where does the game end? At the tower.

## 9. As built
`tools/transition_lab/answer_lab.tscn -- --run=tier2` and `--run=hq`: the whole way from the run's last picture, with G3 at its end. `Opening` says how far each thing is at a second, `OpeningLookData` (`content/config/opening_look.tres`) every number, `AnswerView` shows it. The sheet's pictures are still the drawn ones.

**Tier 2, 2.8 s:** as the board has it. TIER 2 OPEN stands a second longer than the news and goes by itself; the city can be used already.

**Tier 3 and their HQ, 5.6 s**
| Time | What happens | Camera |
|---|---|---|
| 0.00-1.50 | Ground wakes, five lamps fall, no word | to the new REST |
| 1.50-2.30 | The map's marks and photos step back; we lean to THE GENOME CORE | from the slant into depth, over the roofs of the street that runs at it |
| 2.10-2.85 | Its five lengths flare one after the other from the foot up; beside each its sign and name: FEED, SHORT, MORE, SHIELD, DEEP | arrives, still |
| 3.15-3.65 | On, down to its foot | `travel` |
| 3.55-3.95 | The gate opens, cold white light | knock 5 px |
| 3.90-4.10 | Our lamp falls on it, SOLACE HQ turns yellow | still |
| 4.15-4.95 | THE WAY IN | still |
| 4.95-5.60 | Back to REST, the word fades on the way | `travel` |

**Different from the board, and why**
- The lean goes into depth and has a second step. On the slant the houses before it hide the gate, and it is 10 px high. From the south, over the roofs, the whole helix faces us and the street leads to the gate. H1 comes in over the same roofs, so the way is known when it is taken.
- The lengths flare from the foot up, not from the top, and say their names: the same order as everywhere else.
- No dust at the gate: the light and the knock carry it.

**A press** ends it at REST; while the camera is at their HQ only their HQ itself can be picked by it.
