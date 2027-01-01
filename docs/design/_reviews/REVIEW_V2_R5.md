# REBEL_CELL v2 full-game critic, round v2_r5 (fresh)

VERDICT: The layers really do feed each other now. Heat ties combat, the netrun map and the raid together, and INFECTED comes back into netruns as Bug cards. But three links are wired and close to dead: the raid's clean-defense reward (home is hit in about 3 raids of 4 by structure), the Rank stake (Rank gating does not bind), and the reward for hungry routing (unmeasured, so careful play dominates in the sims). The campaign numbers in the GDD also come from two inconsistent models.

Scope: structure and levers only. Thin content is deliberate and is not scored down. The v2 rules that exist only in the GDD are judged as design. Code drift is listed as port items (section 6b).

## 1. Score

| Letter | Score | Ceiling | What caps it (rules / content / presentation) |
|---|---|---|---|
| L Loop clarity | 6 | 8 | **Rules:** there are three run kinds besides the street netrun (reclaim, re-take, patrol). The T3 layer is not needed by any rule on the win path (§11.6). Rank's only job, tier access, does not bind (M4). |
| K Stakes chain | 6 | 8 | **Rules:** a clean defense needs home untouched, but home is hit in 72 % of raids, so the raid's three rewards (Schematics, −5 Heat, +1 Rank on post) seldom fire. The roster stake is mostly the build, not tier access. |
| T Tension curve | 6 | 8 | **Rules/tuning:** the PURGE home hit (25) is below the HUNTED hit (29). Veteran survival rises with tier (T4 87 % vs T2 81 %). Careful routing is safer *and* faster in M4, because the build is not modelled, so hungry routing has no measured upside (a solved state). |
| V Variety w/o re-learning | 7 | 8 | **Rules/presentation:** combat reads geometry while the raid reads D/N/E types, so the two "printed incoming lines" share a verb but not a grammar. |
| F Fiction fit | 7 | 8 | **Content:** Solace unit identity is still to come in the enemy design pass. The structure itself (run HP = implant integrity, Bloom, INFECTED → Bugs, DOSE = antidote) is tight. |
| A Agency across layers | 6 | 8 | **Rules:** the cross-layer trades exist on paper: station vs run, DOSE carry vs keep, profile unlock vs campaign spend, Elite Heat vs reward, CLEAN vs patch vs COOL. Most are unmeasured (M4 models no stationing, COOL, profile spend or build) or undersized (DOSE matters at T3-T4 only). |
| **Total** | **38 / 60** | **48** | |

Anchors: Slay the Spire about 44, Into the Breach about 46, Monster Train about 38. The ceiling of 48 is capped in rules, not content: every cap above can be lifted without new content volume.

## 2. Cold map (written from the GDD alone; raw notes in `cold_map.md`)

```
PROFILE  unlocks (classes 80, home variants 40-80, nodes 30) paid from the CURRENT campaign's Schematics; ICE records
CAMPAIGN Solace, 32 Sites; home 50; Heat 0-100 (5 bands, MINOR every 10, MAJOR 25/50/75/100 + re-arm);
         Schematics; roster (2 rookies, recruit 15, free at 0); defense deck (8 + assets + station cards + INFECTED + DOSE)
  HQ     recruit / station (Safehouse) / install, upgrade, repair / patch home 1:1 / CLEAN 10 / COOL -7 / unlocks
  NETRUN 1 operative, 1 Site, 7 layers, ~5 fights, run HP 30 carries, REST +9 or REWIRE;
         Bloom front (start gap by tier, Heat x pace, DOSE +1000); Elite +2 Heat; final Rack = objective,
         +2/3/5/8 Heat, 14/24/41/70 Schematics; jack out at 2 points; death = operative lost + (10 + tier) Heat
         completion = Site claimable, Rank +1, Cycles -> Schematics 40:1, build kept
    COMBAT 6-slice tower, 3 rings, one printed rotation, 4 waves + climax, 4 RAM, hand 5;
           Trigger (outer fires inward), set-step, soak (run HP vs slice HP), Adjuster boss, stars -> typed rewards
  RAID   queued at netrun close (MAJOR crossing | 13 Heat gained | 5-netrun backstop); played at HQ, ~5 min
         known beams 1-3 by Heat + sealed A/B ROUTEs + hunter STREET; hand 5; 2 typed sentries; ghost (+5 Heat);
         one response (+2); OK -> DOWN -> TAKEN (one fall rule); TAKEN / home hit -> INFECTED card
         clean defense = +Schematics, -5 Heat, +1 Rank on post; CITY LOST when INFECTED > healthy
  BACK INTO NETRUNS  INFECTED -> up to 2 Bugs at launch; DOSE carry (up to 2) vs keep for SPREAD;
                     Heat band -> Adjuster frequency, Elites, Bloom pace, Mainframe stock
WIN   3 Exploits (T2) + a Rank 3 operative -> breach ladder (7 fights + mini-boss Rack + Core; Core +25 % per INFECTED, cap 2)
LOSS  home 0 (BREACHED) or CITY LOST
```

## 3. Stakes chain

| # | Link | Felt | Chosen | Sized | Evidence / verdict |
|---|---|---|---|---|---|
| 1a | Fight HP loss → run HP | yes: run HP bar, "lands → through" preview | yes: soak trades run HP for slice HP; Brace | yes | Okay Router 9.7 %, Elite 16.4 %, final Rack 25.8 % of 30 (M1 tables.md). Every tier is in its band. |
| 1b | Run HP → loss or retreat | yes: the final Rack lineup and danger label are printed from launch | yes: jack out at 2 points | yes | Okay 87 % survival / 80 % clear with jack out; novice 33 / 8 %. Most deaths are at the final Rack (93 of 130 for okay). |
| 1c | Death → roster | yes: +(10+tier) Heat is shown up front (PB-SOL-1 praised this) | partly | **build: yes; Rank: no** | About 3.1 deaths per campaign (M4 exp10 "plan"). Recruit 15 or free. "Rank gating is not binding (Rank 3 by about attempt 9)" (DECISIONS M4 §4). The §5.3 stake "loses tier access" is weak. The real stake is the build: a T3 starting deck survives 64 % vs 80 % for a veteran (§11.5). **Half dead.** |
| 1d | Wound / station → roster | partly (players could not find stationing: PB-SOL-1 C-10) | yes on paper | **unmeasured** | M4 has no stationing (grep: no station, Safehouse or COOL in campaign.py or raid.py). +1 Rank fires only on a clean defense, which comes about 25-36 % of the time (M3 task2: 0.245 greedy, 0.364 lookahead). **Undersized, one-way.** |
| 2a | Fight rewards and stars → build | yes: the reward type is named per challenge | yes: which challenge to fight for | **no** | Met rates: ≤1 pip 25 %, ≤1 slice 11 %, Adjuster kill 3 %, Trigger hits 0.5 % (§2.11). Two of the four star challenges are close to dead. PATCH +2 HP moves survival by 0.1-0.4 points. |
| 2b | Build → later-fight power | yes | yes: WORKSHOP, REWIRE vs heal, Mainframe | yes in combat, **no in the campaign** | B1: one shot chip ≈ ×0.83 of the HP loss at T3. The veteran is at ×1.21-1.31 of T1. But M4 does not model the build ("Cycles spent do not strengthen the deck", §13.15), so the campaign never sees this link. |
| 3a | Netrun → Heat | yes | yes: Elite +2, layer-4 Rack 0 Heat, final Rack Heat | yes | Raid cadence comes from Heat gained (R 13), and a death is about one raid's worth of Heat. This is the cleanest link in the game. |
| 3b | Heat → raid strength | yes: one band table | partly: COOL, Proxy, objective Sites | **inverted at the top** | Home hit 5/10/13/29/**25**. PURGE hits less per line than HUNTED. |
| 3c | Raid → Sites lost → INFECTED | yes: projection matches the playout (PB-SOL-1 "Home 50→40 HOLDS") | yes: sentries, ghost, response | **home side over-sized** | Home is hit in 0.72 of raids (M4), against 0.17-0.19 in the integration oracle. About 8 reclaims per campaign, about 30 % of all attempts (exp10 "plan" R 7.88 of about 27 runs). The raid's output is mostly a reclaim chore plus home patching. |
| 3d | INFECTED → Bugs → netrun | yes: Bug cards in hand | yes: CLEAN 10 or DOSE at SPREAD | yes up to 2, **flat beyond** | Okay play at T1: ×1.29 / ×1.32 per fight with 1 / 2 Bugs; at T3 survival falls 52 → 46 → 35 %. Both caps are 2, so INFECTED #3 and later only count toward CITY LOST. |
| 3e | INFECTED → raid hand | not stated as a feature | no | **feedback loop** | INFECTED and DOSE cards are dead raid draws in a 5-card hand. More INFECTED means weaker sentries, then more hits, then more INFECTED: a spiral whose only brake is CLEAN. Its size is unmeasured. |
| 3f | DOSE carry vs keep | yes | yes | **T3-T4 only** | DOSEs needed per netrun: T1 0, T2 0.04, T3 0.44, T4 1.08 (§4.3). At T1-T2 there is no trade. |
| 4 | Schematics → profile unlocks | unverified (no profile screen read) | yes: spent from the current campaign | **unmeasured** | M4 does not model profile spend, so the campaign economy (loss 10-16 %) ignores this whole sink. |

Number checks (at least five against their sources):

| # | GDD claim | Source | Result |
|---|---|---|---|
| 1 | §2.10 okay 9.7 / 16.4 / 25.8 %, 87.0 / 80.4 % with jack out | `netrun_m1/tables.md` Task 1 | PASS |
| 2 | §11.5 T3 5.53 (×1.91), veteran 3.73 ×1.29, 80 % | `heat_m2/task3_table_pick.md` | PASS |
| 3 | §11.3 Rack Schematics 14 / 24 / 41 / 70 = ×1.4 | `campaign_m4/campaign.py` RACK_SCH 10/17/29/50 | PASS (rounded) |
| 4 | §11.7 okay play loses 10-16 % at 25 / 50 / 75 % spend | `campaign_m4/exp7.txt` sp25/50/75_none "plan" 9.8 / 13.1 / 15.8 | PASS, but see #7 |
| 5 | §11.7 home hit in about 3 raids of 4 | exp10 hh/raid 0.72-0.73 | PASS |
| 6 | §11.4 Heat model "60 % of raids clean" | `campaign_m3/task2_*.json` clean 0.245 (greedy) / 0.364 (lookahead) | **FAIL**: the §11.4 Heat finals (≈88, 39 % touch 100) are built on more than twice the measured clean rate, so too many −5 sinks |
| 7 | §4.2 breach: 7 fights, 71 % at 0 INFECTED | `campaign_m4/h.py` BP = {0: .922, 1: .787, 2: .643} = `campaign_m3/task3.json` greedy 92.2 / 78.7 / 64.3, the **5-fight** budget the GDD calls "too easy" | **FAIL**: the M4 campaign loss and length (§11.7) were run with the rejected breach. Confirmed for exp10, likely for exp7 (same harness default). |
| 8 | §11.4 agency: careful 8.3 vs hungry 13.0 raids | exp10 E row: careful 6.0 / plan 8.8 / hungry 8.9 raids | **FAIL** (stale M2 number). In M4, hungry ≈ okay. |
| 9 | §7.2 hand 5; §7.3 PURGE 25 | config `solace_tide_hand_base = 4` + `hand_heat (25,50,75)`; `home_hit_damage_by_band (…,43)` | code drift; **neither is on the §13.12 port list** |

## 4. Cohesion answers

**One verb or many?** One verb, mostly. Combat (printed rotation and lineup), the netrun map (printed nodes, Adjuster flags, a final Rack labelled from launch, the Bloom gap), the raid (known beams with exact projections) and the campaign (printed Heat levels and a Heat-gained raid count) all ask the player to read what is printed and sequence a reply. That is a strength. The re-learning cost is the raid's **type** grammar (D/N/E sentries match line types), which has no counterpart in combat, where answers are geometric. The raid also keeps the one hidden draw (sealed A/B), which goes against Pillar 1's spirit. It is disclosed, but it is where most home hits come from. A raid response that is geometric (bend a path, SHIFT) speaks combat's language. JAM_B and DEPLOY do not.

**Run HP economy.** Fights per run: good 6.2, okay 5.4, novice 4.4 (M1). Pips per run for okay: about 3.4 Routers × 2.9 + an Elite 4.9 + the final Rack 7.7 ≈ 22.5, minus REST 9, so about 13.5 of 30 lost. A good or okay player usually finishes the run and dies about 13 % of the time, mostly at the final Rack, which is the designed climax. A novice loses about 7 pips per Router and runs out by fight 3-4; jack out rescues 33 %. This fits about 15-minute netruns (the fight count matches §11.7; turn time is unverified) and the death and retreat rules. Roster fit: about 3 deaths per campaign with a free or 15-Schematic recruit is affordable. The cost lands as Heat (about one raid per death) and a lost build, not as a roster shortage. Rank is not the stake §5.3 claims.

**Heat as the spine.** Heat touches every layer: netrun (Adjuster frequency, Elites, Bloom pace, Mainframe stock), raid (cadence, beams, home hit, clean pay) and campaign (COOL, Proxy, objective Sites, death Heat). It cannot be ignored: R 13 makes every Elite, Rack and death bring the next raid closer. Two defects remain. First, the top of the curve is inverted (PURGE 25 < HUNTED 29). Second, the GDD's Heat figures come from a model with 60 % clean raids, while the campaign sim measures 25-36 %. The spine is real, but its numbers are not one source.

**Raid versus netrun time.** About 9 raids × 5 min ≈ 45 min of about 6.5 h ≈ 11 %, about one raid per 2.7 netruns. Cadence by Heat gained makes raids feel like consequences, and PB-SOL-1 read death Heat as cause and effect. The raid's *output*, though, feels like an interruption: home is hit 72 % of the time almost regardless of play, and a TAKEN Site sends the player on a one-fight reclaim (about 8 per campaign, about 30 % of attempts). Raids that are consequences produce errands. Early raids hit home for 5 of 50 and are close to free (PB-SOL-1 testers met their first raid before they understood the basics; D-07).

**Internal consistency:** see section 6.

**Fiction fit.** Strong, and it runs through the mechanics: run HP is the implant's integrity, and the implant bricks at 0 (pillar fiction played as the death rule). The Bloom is Solace's virus chasing the operative inside its systems. Lost districts become INFECTED cards that ride into the rig as Bugs. DOSEs are stolen antidote samples split between the city and the operative. The Genome Core grows with the infection. Weak spots: the 40:1 Cycles → Schematics conversion is abstract, and stationing (adding a D GUARD card) says little about an operative guarding a Safehouse. The subscription / bricking-of-citizens theme lives only in the text; no city-side mechanic expresses it (a content matter, not scored down).

**Onboarding load** (concepts a new player must hold): combat about 30 (tower, 6 slice kinds, slice HP, rings, rotation, 3-step schedule, set-step, 5 units, width, wounds, growth, 3 defenses, ward, Adjuster cycle and lash, RAM, hand, 11 card kinds, two Trigger reaches, refund, soak, Brace, Glitch, Scorch, lineup and climax, stars). Netrun about 22. Raid about 22. Campaign about 30. **About 100 in total.** Merge or cut:
- **PATCH** means three things: the star +2 HP, the REST heal and home repair. Rename two of them.
- **MINOR Heat levels** (Mainframe item fewer / extra Elite) duplicate the band table's "Elites more frequent", and ICE 1-4 "more elites" makes three Elite-frequency rules. Fold them into the band table.
- **Patrol:** a full netrun with no objective that only gives Rank. Rank does not bind, so cut it. Reclaim and re-take are two more run kinds; at least name them as one family.
- **DOSE is "one object" but has two behaviors** (a deck DOSE returns home; a Mainframe DOSE is run-only). Make it one, or give the Mainframe one its own name.
- **Responses:** HOLD / SHIFT / DEPLOY / JAM / JAM_B. DEPLOY's effect is still unconfirmed (DECISIONS Q5). Cut DEPLOY and JAM_B, or merge them.
- **Two Trigger reaches** (ring +2 at Routers, ring +1 also at boss fights): measured as necessary, so keep it, but teach it as "bosses let you fire closer".

**Levers.**

| Lever | Written | Wired to a rule | Sized | Verdict |
|---|---|---|---|---|
| Tier scaling (§11.5) | yes | yes: wave density, climax, Adjuster frequency, Bloom start gap | yes: start ×1.69 / 1.91 / 2.92 | **Live.** Unit HP is untested; step mix, +1 hit and climax width 5 were measured inert. T2 → T3 for a starting deck is only ×1.13. |
| Rank (§5.3) | yes (4 future rewards) | **no**: `rank_reward_data.gd` is wheel-shaped (§13.10), and the only live effect, tier access, does not bind | n/a | **Missing wiring.** Rank today is a counter with a non-binding gate. The station-card upgrade is the one rank lever that touches the raid, and it has no field. |
| Build: tower slices, Firmware, Daemons, cards, class | yes (§6.4) | yes in B1 sim hooks (chip, soak) | yes: the §6.1 sizing rule | **Live in combat, dead in the campaign sim** (no build in M4). MIRROR and BUFFER have names but no abilities (content, fine). |
| Star rewards as build-axis choice | yes | yes | **no**: 2 of 4 challenges at 0.5-3 % | **Wired but dead** until the challenge set is retuned. |
| Campaign growth: nodes, upgrades, defense deck, profile, ICE | yes | partly | partly | **Relay nest home variant (third sentry) measured inert** (§11.7): a dead lever being sold. Node upgrades have no raid effect, by rule. ICE 5 is "the tuning target" but is a reserved, empty entry. 6 of 20 ICE levels are empty Tide slots. |
| Raid levers (hand, sentries, beams, home hit) | yes | yes | **home coverage is structural** (0.72), and a third sentry does not move it | **The raid's defender levers do not reach the dominant loss channel (home).** |

## 5. (see section 1 for scores)

## 6. Contradictions list

a) Design contradictions inside the GDD, or between the GDD and its measurements

| # | Where | Contradiction | Which side should win |
|---|---|---|---|
| C1 | §2.11 / §4.2 / §3.3, §7.5 | PATCH = star +2 run HP, = REST heal 9, = home repair at 1 Schematic per point | Rename: REST heal → MEND, home → REPAIR HOME; keep PATCH for the star |
| C2 | §4.3 "DOSE (one object)" vs §4.3 and §11.2 Mainframe DOSE | Run-only, never enters the deck: a second object | Either the Mainframe sells a deck DOSE (priced against CLEAN) or it gets another name |
| C3 | §7.4 | Broken sentence: "DOSEs are added after every 4th closed netrun, from and stars". Whether a star DOSE is unbanked (lost on death) or goes straight to the deck is unstated. Code counts deaths as closed netruns (`runs_completed + deaths`). | Code's count; state the star DOSE's banking |
| C4 | §4.4 band table / §7.3 | Home hit HUNTED 29 > PURGE 25. The first-raid-after-PURGE line duplicates the table. | Make the curve monotone (re-run M3 with HUNTED ≤ PURGE) |
| C5 | §11.4 model assumption "60 % of raids clean" vs §11.7 "home hit about 3 raids of 4" and M3 clean 24.5-36.4 % | The §11.4 Heat finals rest on a clean rate the campaign sim contradicts | M3 / M4 (the campaign sim plays the raids); re-derive §11.4 from it |
| C6 | §11.4 agency "careful 8.3 vs hungry 13.0 raids" vs M4 6.0 / 8.8 / 8.9 | Stale | M4 |
| C7 | §4.2 breach "7 fights, 71 %" vs M4 harness BP = 5-fight 92 / 79 / 64 | §11.7 campaign loss and length were measured with the rejected breach | The GDD rule (7 fights); re-run M4 |
| C8 | §5.3 rank lever list vs §13.10 port fields ("HP pip") vs §11.5 veteran "run HP 31 / 32 / 33" | The +1 HP per rank lever was retired in round 4, but the tier table's veteran still carries it and §13.10 still lists it | Retired; drop it from §13.10 and footnote the table (effect ≤ 0.6 points, B1) |
| C9 | §13.10 "the Waves sim has no Firmware or Daemon hook points yet, so build growth is unmeasured" vs §6.1, §6.2, §11.5 (B1 hooks measured) | Stale open item | §6 (B1 exists); narrow §13.10 to "the campaign sim has no build" |
| C10 | §4.4 MINOR 20/40/70/90 extra Elite + NOTICED "Elites more frequent" + §11.8 ICE 1-4 "more elites" | Three Elite-frequency rules; does FLAGGED keep NOTICED's Elite rate? | One band table row |
| C11 | §2.5 vs §4.4 band table | §2.5 names Heat 50 and ICE 7 only; HUNTED → every Router is only in the table | §2.5 points to the table |
| C12 | §3.2 relay nest "a third sentry each raid" vs §11.7 "a third sentry does not change it" | A home variant sold on an inert lever | Re-purpose the variant (a lever that reaches home), or mark it a placeholder |
| C13 | §4.2 "Reclaim … no Rank check" vs §4.2 Rank +1 list vs §5.3 "Rank = netruns completed" | Is a reclaim a completed netrun? Does "no Rank check" mean no gate or no gain? | State: no tier gate, no Rank gain |
| C14 | §11.8 ICE 11-13 "a starting Bug … a Mainframe can remove it" vs §7.4 INFECTED Bugs | Can card removal (50 Cycles) remove an INFECTED Bug? If yes, it undercuts CLEAN, and the GDD already guarded the DOSE against exactly this. | INFECTED Bugs are not removable in-run |
| C15 | §7.3 SITES LOST "2 or more Sites newly DOWN" vs §3.3 one fall rule | At the close only sentried DOWN Sites survive, so the DOWN clause is nearly dead | Simplify to "1 or more newly TAKEN, or 2 or more DOWN on sentried Sites" |
| C16 | §11.8 "ICE 5 = the average-player tuning target" vs ICE 5 reserved (empty) | The target level has no entry of its own | Fine if intentional; say ICE 5 = ICE 4 until the raid pass |
| C17 | §4.1 "every T3 links to the boss" vs §11.6 breach needs only 3 Exploits + Rank 3 | The map implies a T3 approach the rules never require; the T3 layer is off the win path | Decide (see change 3) |

b) Code drift (port items, not design contradictions). Already on §13.12: REST 35 %, Bloom numbers, `ht_50` / `ht_75` texts, DOSE split, the TERRITORY_CLAIM tag, `raid_every = 3`, clean defense +5 (`clean_defense_heat = 5`), SACRIFICE (`solace_tide_sacrifice_gap`), DIVERT (`solace_tide_divert`), `infected_front_step_pct = 100`. **Not on the list:**
- `solace_tide_hand_base = 4` plus `solace_tide_hand_heat = (25,50,75)` (the hand grows with Heat) vs §7.2 "5 cards at every Heat";
- `solace_tide_home_hit_damage_by_band = (5,10,13,29,43)` vs §7.3 PURGE 25.

Checked and consistent: the claim and node-built raid triggers are off for the Tide (`campaign_rules.gd` queue_raid, lines 434-443), as §7.1 says.

## 7. The 5 changes that would most raise the score (ranked)

None adds a layer, a currency or content volume.

1. **Make the clean defense reachable by defender skill.** Layer: raid. GDD §7.2, §7.3, §11.7. Raises K, A, T (about +3).
   - Today home is hit in 72 % of raids by structure (two sealed ROUTEs of distinct types against 2 sentries), so the clean defense comes 25-36 % of the time. With it go its −5 Heat, its Schematics and the +1 Rank on post: the raid's whole reward channel and the stationing trade.
   - Options, each one rule: (a) a sealed line can be answered by type once it is revealed (the response step resolves *after* A is shown); (b) "clean" means no Site newly TAKEN and at most one home hit; (c) the ghost covers one sealed line rather than home outright.
   - Target: home hit about 40-50 % for a good defender, about 70 % for auto-defense.
   - Sim: yes (`campaign_m4/raid.py` + campaign.py; measure the clean rate by policy, reclaims per campaign and stationed-Rank yield).
2. **One campaign source of truth that includes the build and the adopted breach.** Layer: campaign / netrun. §11.4, §11.7, §4.2, §6. Raises T, A, K (about +2).
   - Re-run M4 with the 7-fight breach (C7), the measured clean rate (C5), stationing and COOL.
   - Add B1's chip and soak hooks so Elites and the layer-4 Rack pay build power.
   - Today careful beats hungry on loss (8.8 vs 13.1 %) **and** on speed (19.8 vs 25.6 attempts) because hungry's reward is unmodelled: a solved routing state.
   - The rule change it implies, if hungry still loses: Elite and layer-4 Rack rewards guarantee one build-axis pick (Firmware or slice) sized by the §6.1 chip rule.
   - Sim: yes.
3. **Make Rank a real stake and the T3 layer part of the win path.** Layer: campaign / roster. §5.3, §11.6, §4.1. Raises L, K, T (about +2).
   - Wire the §5.3 rank table (one field per reward, including the station-card upgrade that ties Rank to the raid), so a veteran death loses something besides the deck.
   - Make the breach launch from an owned T3 Site: the map already links every T3 to the Core (C17). Rank 3 and T3 survival then bind, the "intended path" becomes a rule, and the Rank gate stops being non-binding (M4: Rank 3 by about attempt 9).
   - Sim: yes (M4 PLAN and BREACH_RANK).
4. **Fix the top of the Heat curve and the INFECTED feedback sizes.** Layer: Heat / raid. §4.4, §7.3, §7.4. Raises T, L (about +1).
   - Make the home hit monotone by band (PURGE ≥ HUNTED, C4).
   - Measure the INFECTED → dead raid draw spiral (3e). If it outruns CLEAN, cap INFECTED raid draws like the Bug cap (2), so one sizing rule covers the netrun, the Core and the raid.
   - Sim: yes (M3 raid model).
5. **Onboarding merges without content loss.** Layer: all. §2.11, §4.2, §4.4, §7.2, §3.3. Raises L, V (about +1).
   - Rename the three PATCHes (C1).
   - Fold MINOR levels and ICE "more elites" into the band table (C10).
   - Cut patrol (it only grants Rank).
   - Make DOSE truly one object (C2).
   - Cut DEPLOY and JAM_B to leave HOLD / SHIFT / JAM, so responses are geometric or typed, not both.
   - Name the Bug card after its INFECTED Site, so the player sees the cause when the effect lands.
   - Sim: partly (the response cut in raid.py; the rest is text). This takes the load from about 100 concepts to about 90.

## 8. Unverified

- Real turn time per fight, so whether 5.4 fights take about 15 minutes (no timing data read).
- Whether `campaign_m4/exp7.txt`'s 40:1 rows (the §11.7 source) used `h.BP` (5-fight breach). Confirmed for exp10 only.
- The CITY LOST vs BREACHED split of M4 losses, and Heat end values in M4 (not printed).
- The profile unlock screen and its costs in code.
- DEPLOY's actual effect in `solace_tide_rules.gd`.
- Whether the shipped UI shows the "Heat gained since last raid" count (needed for R 13 cadence to be felt).
- Sim reruns: none executed. The selftest files exist (29 PASS lines in `campaign_m3/selftest.txt`). No new screenshot was made; the existing `waves_e12/shots/netrun_seed9.png` was read (it shows E12 naming, "Jammer" and "Ring", pre-Q5).
- The HQ ladder's Bloom start gap (3000, "to be re-run", §4.3).
