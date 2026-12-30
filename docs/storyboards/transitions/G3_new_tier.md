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

## 9. Test entry
Now: `answer_stills.tscn -- --shots=t0_before,t1_wide,t2_awake,t3_first,t4_all,h0_before,h1_lamps,h2_lean,h3_open,h4_rest`. Stage 2: `--edge=G3_tier2`, `--edge=G3_hq`.
