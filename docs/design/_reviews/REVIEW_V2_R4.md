VERDICT: The v2 layers now form one loop. Run HP ties combat to the operative, Heat ties netruns to raids, and Bug cards tie lost Sites back into fights. Three things are not yet measured or sized: how the campaign is lost, how the breach is survived, and why a good player should survive more than an okay one. **36 / 60.**

Round v2_r4. Fresh full-game critic, game-v2 worktree, read-only. Brief: `docs/design/FULL_GAME_CRITIC_PROMPT.md`. I read no earlier review. I noted the scores quoted inside DECISIONS.md and ignored them.

## 1. Scores

| Letter | Score | Ceiling | What caps it (and where the cap lives) |
|---|---|---|---|
| **L** Loop clarity | 6 | 8 | Each layer's job is clear: netruns earn build, Rank and Sites; Heat calls raids; raids take Sites; INFECTED comes back as Bugs. The cap is **rules + presentation**. Heat speaks through 5 separate tables (bands, MINOR levels, MAJOR levels, ongoing modifiers, Tide and Bloom scaling). Four run kinds exist (street netrun, reclaim, re-take, patrol), plus the breach ladder. |
| **K** Stakes chain | 6 | 8 | Link 1 (HP → death → Heat / Rank) and link 3 (raid → INFECTED → Bugs, ×1.29 per fight) are felt and sized. Link 2 (build growth) rests on B1 placeholders, and the Waves sim has no Firmware or Daemon hooks (§13.10). The raid's own outcomes are an assumed constant in the campaign model (P_CLEAN 0.6). The cap is **rules + measurement**, not content. |
| **T** Tension curve | 5 | 7 | Heat now climbs well: average end 88, PURGE late in 39 % of campaigns. But no v2 measurement shows the campaign can be lost by a competent player. The breach (11 layers, about 7-9 fights, two Racks) has no run-HP budget. Good and okay players survive netruns at the same rate (82.5 vs 84.0 %). The cap is in the **rules**. |
| **V** Variety without re-learning | 6 | 7 | Combat (ring geometry, timing), the map (route against the Bloom) and the raid (cover graph paths with typed sentries) all read printed threats and give exact previews. The raid adds a second grammar: D / N / E typing, sealed lines and the corp's pick. Nothing in combat teaches it. The cap is in the **rules**. |
| **F** Fiction fit | 7 | 8 | Implant bricking is now the death rule. INFECTED districts arrive as Bug cards in your deck, a DOSE is a stolen antidote, and the Genome Core grows with the infection. Two things lag: the operative is the intruder yet defends a foothold, and Solace's units have no medical identity yet. The second is a **content** cap, expected in the vertical. |
| **A** Agency across layers | 6 | 8 | Real trades exist: carry a DOSE or keep it home, station an operative or run them, jack out, CLEAN or build, profile unlocks paid from campaign Schematics. Routing is a weak Heat choice (Elite +1; careful vs hungry is 7.9 vs 10.7 raids, mostly through deaths). Some prices dominate others (a Mainframe DOSE is cheaper than CLEAN and also has a second use). The cap is in the **rules**. |
| **Total** | **36** | **46** | Anchors: StS 44, ItB 46, XCOM 2 45, MT 38, Hades 47. |

## 2. Cold map (written after reading only the GDD)

```
PROFILE ── Schematics (from the current campaign) → classes 80, home variants 40-80, nodes 30; ICE records
  │
CAMPAIGN (Solace, 32-Site City Grid; win = breach Genome Core with 3 Exploits + a Rank 3 operative)
  │  HQ: recruit 15 · station on Safehouse · install/upgrade nodes · repair · patch home · CLEAN 10 · COOL
  │  HEAT 0-100 (one meter) ── bands COOL/NOTICED/FLAGGED/HUNTED/PURGE
  │     ├─ MINOR 10s → next netrun: −1 Mainframe item / +1 Elite
  │     ├─ ongoing 25 (more Elites), 50 (Adjuster in 2 Routers in 3)
  │     ├─ Bloom pace ×100-130 %
  │     ├─ Tide: hand 4→7, beams 1→3, home damage 5→43, clean-defense pay 8→25
  │     └─ MAJOR 25/50/75/100, or 13 Heat gained, or 5 netruns → queue a RAID
  │
  ├─ NETRUN (1 operative, 1 Site, ~15 min, 7 layers, ~5-6 fights, run HP 30, one REST +9)
  │     fight (Shifting Waves) → HP loss carries; stars → Cycles/card/Firmware/Daemon/DOSE
  │     Bloom chases (gap by tier; DOSE pushes back 1000)
  │     layer-4 Rack (optional: Daemon + bank) · final Rack (objective, printed lineup, tier Heat)
  │     jack out (after the layer-4 Rack or at layer 6, below 9 HP): keep banked haul, no clear, no Rank
  │     death (0 HP / CAUGHT): lose operative + unbanked, Heat +10+tier
  │     complete: full heal, keep build, Cycles→Schematics 10:1, Rank +1 (= tier access T1..T4)
  │     launch: +1 Bug per INFECTED card (max 2), up to 2 DOSEs taken from the defense deck
  │
  └─ INFECTED TIDE RAID (at HQ, ~5 min, preview = result)
        SPREAD (DOSEs spent) → lines from Genome Core (known beams, sealed A/B, hunter)
        → hand from defense deck (8 start + assets + station cards + INFECTED/DOSE dead draws)
        → 2 sentries (+ ghost on home) → 1 response → resolve: OK→DOWN→TAKEN; ROUTE hits home
        close: unsentried DOWN falls → TAKEN adds INFECTED; clean = Schematics, −5 Heat, +1 Rank on post
        LOSS: home 0 (BREACHED) or INFECTED > healthy (CITY LOST)
```

What each layer feeds, from the GDD alone:
- Combat feeds run HP, which decides survival, which decides Rank, Heat and roster.
- Netruns feed Schematics, Sites, Exploits, Heat and assets (assets become defense cards).
- Raids feed Site loss, INFECTED and home damage, which come back as Bugs, Genome Core HP and the loss conditions.
- Every arrow points somewhere, and on paper the loop closes.

## 3. Stakes chain

| # | Link | Felt? | Chosen? | Sized? | Evidence |
|---|---|---|---|---|---|
| 1a | Fight HP loss → run HP across the netrun | **Yes.** The run HP bar carries over, and each unit shows "lands T+k for N". | **Yes.** Soak trades slice abilities against run HP (§2.8). | **Yes.** Okay player: Router 9.7 %, Elite 16.4 %, final Rack 25.8 % of 30. | netrun_m1/tables.md, task 1 |
| 1b | Run HP → loss or retreat | **Yes.** The final Rack lineup and danger label are printed from launch. | **Yes.** Jack out below 9 HP at two points. | **Partly.** Good 82.5 % vs okay 84.0 % survival with no jack out: skill does not buy survival. Novice 9.8 % (33 % with jack out). | §2.10 |
| 1c | Death → operative, Heat, roster | **Yes.** +10 + tier Heat, and the veteran loses tier access. | **Weak.** Recruits cost 15 and are free when the crew is empty, so roster size never binds. The stake is lost Rank time, not bodies. | **Sized for okay play:** 3.3 deaths per 24-run campaign. **Unsized for novices:** about 0.67 deaths per run × 11 Heat is about +7 Heat per run from deaths alone (my estimate). | heat_sweep.json R=13 |
| 1d | Raid → wounds and Rank on post | **Yes** (GDD) | **Yes.** Stationing trades a netrun for safety and slow Rank. | **Unmeasured.** No sim models stationing. | §5.4; port list |
| 2a | Rewards and stars → build | **Partly.** Each star names its reward type. | **Yes.** A player picks a challenge by the reward type it names. | **Thin by design.** The "take 0 HP" star is out of reach for every measured tier: the best tier sits above the 0-3 % band. | §2.11, §13.5 |
| 2b | Build → power in later fights / tiers | **Yes, in principle.** | **Yes.** Six lever axes in §6.4. | **Placeholder only.** The B1 veteran sits at ×1.31 / ×1.50 / ×1.61 of T1 (the T3 retune gives ×1.29, se 0.39). The Waves sim has no Firmware or Daemon hook points (§13.10). | §11.5, task3_screen.json |
| 3a | Netrun results → Heat → raid trigger | **Yes.** A raid follows R = 13 Heat gained or a MAJOR crossing. | **Weak.** Elite +1 Heat; careful vs hungry play is 7.9 vs 10.7 raids. | **Yes.** Fast path 3.5 raids, average 9.35. | heat_agency.json, heat_sweep.json |
| 3b | Raid → Sites lost / home damage | **Yes** (exact preview) | **Yes.** Sentries, response, ghost. | **Not measured in v2.** The campaign model draws a clean raid 60 % of the time regardless of Heat or deck. The oracle predates home 50 and damage 5-43 (§13.9). Its last numbers were skilled loss 0.00 and careless loss 0.97. | m2_heat.py P_CLEAN; INTEGRATION_DECISION |
| 3c | Sites lost → INFECTED → Bugs in netruns | **Yes.** A Bug sits in the deck at launch. | **Yes.** CLEAN, or a DOSE at SPREAD, or carry the DOSE. | **Yes.** ×1.29 / ×1.32 per fight (okay, T1); T3 survival 51.7 → 34.8 %; +0.7 deaths per campaign unmanaged. The good-tier Bug rows (×0.74, n 12) are noise. | heat_m2/task1.md |
| 3d | INFECTED → Genome Core HP | **Yes** (stated) | **Yes** (CLEAN before the breach) | **Unmeasured.** The breach has no Waves measurement at all. | §11.6 |
| 4 | Schematics → profile unlocks across campaigns | **Yes** | **Yes.** Unlocks are paid from the current campaign, so they compete with nodes and CLEAN. | **Partly dead.** Ghost and relay-nest homes have 50 integrity, the same as the standard home. Under the Tide only integrity counts, so 2 of 4 home unlocks do nothing. Schematics surplus is unmeasured in v2; the old build left 1,300-1,900 unspent (ANALYSIS_2026-10-12). | §3.2, content/nodes/home_*.tres |

- **Missing links:** link 3b is assumed in the campaign model, not simulated. The breach is a full climax with no HP budget.
- **One-way links:** the raid → Rank-on-post link has no counterweight measured.
- **Double counts:** Q2 removed the old one (the Bloom nudge plus Bugs). The Heat → Elite pressure now comes three ways: MINOR 20/40/70/90 adds an Elite, ongoing 25 adds Elite frequency, and Heat 50 adds Adjuster Routers. It is legal, but it stacks on the same per-fight cost, so treat it as one lever, not three.

## 4. Cohesion questions

**One verb or many?**
- The shared verb is "read the printed threat, place the answer, see the exact result".
- Combat asks for geometry and timing: rotation, rings and Trigger paths, two turns out.
- The netrun map asks for budgeting: HP, Bloom gap, Elites against reward.
- The raid asks for graph cover: which owned Sites lie on which typed lines.
- These are related, which is a strength. But the raid's D / N / E typing and its sealed or corp-pick lines are a separate grammar that combat never teaches.
- Pillar 1 says "everything incoming is printed in advance", yet the raid is the one layer with hidden lines. That is a re-learning cost and a pillar wrinkle (C12 below).

**Run HP economy (30 pips plus one REST of 9; about 39 pips per netrun):**
- **Okay player:** 5.39 fights per run, roughly 3 Routers × 2.9 + an Elite 4.9 + the final Rack 7.7 ≈ 21-25 pips. Survives 84 %, or 87 % with jack out. Deaths cluster at the final Rack (93 of 130).
- **Good player:** 6.20 fights per run, because it takes more fights. Same survival (82.5 % / 88.4 %).
- **Novice:** 4.42 fights, about 7 pips per normal fight. Survives about 10 % (33 % with jack out). The free recruit plus Heat +11 per death means a novice campaign is a rookie churn heading for PURGE.
- **Fit:** 5-6 fights at 4.8 turns fits ~15 minutes. Jack out is a sound fallback. The roster economy does not bind, because recruits are cheap and Rank, not headcount, is the scarce thing.
- **The economy fails in one place, the breach.** The breach ladder in code is a gate Router, 9 rungs drawn at fight 45 / rest 20 / event 15 / elite 15 / shop 5, a rung-9 mini-boss Rack, and the crown Rack.
  - That is about 6-8 fights plus two Racks, against T4 Racks of about 8 pips each for a veteran.
  - No run-HP budget is written or measured for it, and its Bloom start gap (3000) is "to be re-run".

**Heat as the spine:**
- Heat reaches every layer: netrun map (Elites, Mainframe stock), combat (Adjuster frequency), Bloom pace, raid trigger and raid strength.
- It can't be ignored: deaths and Elites drive it, and PURGE hits home for 43.
- Heat 75 has no netrun effect (`ht_75` is inert by §13.6). The band where the campaign should peak feels like Heat 50.
- Heat makes the raid hand bigger (4 → 7 of about 10 cards). Rising Heat also hands the defender more answers, and at hand 7 the draw nearly stops mattering.

**Raid versus netrun time:**
- Measured cadence is 9.35 raids of about 5 minutes over 24 netruns of about 15 minutes. That is about 47 of 6 h 35 min, roughly 12 %. That share is right.
- Since Q3 (R Heat gained), raids follow the player's choices. A raid queued at close never interrupts a netrun, so it reads as a consequence.
- The weak spot is the raid's own outcome. It isn't simulated against Heat, so whether it "feels like the bill for your netruns" is unverified.

**Internal consistency:** see section 5.

**Fiction fit:**
- This is the strongest letter. Bricking is the death rule. Infected districts poison your deck, and a stolen antidote either cures a district or buys distance from the Bloom. The corporation answers your trail (Heat) by infecting the city.
- One gap: the Cell's leader is "unseen", while Heat models the corporation tracking the Cell. Fine.
- The DISPATCH twist has no mechanical hook. That is acceptable for the vertical.

**Onboarding load (my count of distinct concepts):**

| Layer | Concepts | Count |
|---|---|---|
| Combat | tower; slice kinds; slice HP; 3 rings; printed step; SET step; lineup / climax; 5 unit kinds; width; growth; wounds; barrier; armor; ward; Adjuster cycle / lash; RAM; hand; 11 cards; Trigger reach (two rules by fight type); kill refund; Brace; soak; chip; Scorch; glitched; stars / challenges; rewind | about 29 |
| Netrun | run HP; 8 node kinds; Bloom gap / 4 bands / pace; DOSE; jack out (2 points, a threshold); banked / unbanked; Cycles; death rule; node Heat; Firmware; Daemons; REST PATCH / REWIRE; danger label; Bugs | about 17 |
| Campaign | Site tiers; claim reach; 6 node types + upgrades; repair; OK / DOWN / TAKEN; reclaim / re-take / patrol / street run; 3 Exploits + keys; locked links; Heat + 5 bands + MINOR + MAJOR + re-arm + ongoing; Schematics; Rank → tier; stationing / on post / wounded; recruits; COOL; CLEAN; patch | about 25 |
| Raid | line types D / N / E; ROUTE / STREET; known / sealed A / B / hunter; hand; sentries + shield; ghost + charges; 5 responses; fall rule; 4 outcome tiers; home damage; clean defense; SPREAD; INFECTED; CITY LOST | about 18 |
| **Total** | | **about 89** |

Merge or cut:
1. **One Heat band table:** every band states its netrun, Bloom and raid effect on one row. MINOR, ongoing and Tide scaling stop being separate lists.
2. **One Trigger reach rule.** It was measured as costly; keep the exemption, but word it as "boss fights reach one ring further". The GDD already does; the prototype UI does not.
3. **Reclaim, re-take and patrol become "return runs"** with one sentence each.
4. **Jack out at one point (layer 6)** if a re-measure shows the layer-4 exit is rarely used (3.4-3.7 % of runs for good and okay).
5. **Raid D / N / E:** keep the types, but show the type match on the Site marker during PLAN so it is read, not memorized.

**Levers:**

| Lever | Written | Wired to a rule | Sized | Verdict |
|---|---|---|---|---|
| Tier scaling (climax width, wave density, units) | yes | yes (sim knobs) | T2 ×1.31 ok, T3 ×1.29 provisional (se 0.39), T4 ×1.61 open | **live.** Inert sub-levers: step mix, +1 hit, climax width 5, 4-unit climax, pre-grown. Drop them from the §11.5 lever table or mark them inert there. "Rotation schedule" and "Pre-grown waves" are listed as levers but measured inert. |
| Rank rewards | yes (§5.3) | **no.** `rank_reward_data.gd` is wheel-shaped (§13.10) | +1 HP measured inert | **half-dead.** The HP pip lever is dead; the others are unwired. |
| Firmware / Daemons | yes | **no** Waves hook points in the sim | B1 placeholder only | **unwired.** This is the biggest lever gap, structural rather than content. |
| Tower slices / WORKSHOP | yes | GDD only | unmeasured | written |
| Star reward types | yes | yes | the "take 0 HP" star is unreachable | the lever is live, one challenge is dead |
| Campaign growth: node upgrades | yes (each raises its own effect) | GDD | unmeasured | live |
| Home variants | yes | yes | ghost and relay nest equal the standard home under the Tide | **dead (2 of 4)** |
| ICE ladder | yes | partly; 5 / 10 / 14 / 15 / 19 / 20 reserved, ICE 5 / 14 / 19 inert for the Tide (§13.6) | unmeasured | partly dead |
| Heat 75 band | yes | `ht_75` inert | — | **dead** |

## 5. Contradictions list

| # | Where | Conflict | Which should win |
|---|---|---|---|
| C1 | §1.3 vs §7.1, §11.7 | §1.3 says raids come "every 3 netruns, or when Heat crosses a level". §11.7 says "cadence gives 1 per 3 netruns (8 in 24) ... to be re-measured". §7.1 and §11.4 say R = 13 Heat gained plus a 5-netrun backstop, measured at 9.35 (5.8 of them by Heat gained). | §7.1. Rewrite §1.3 and §11.7. |
| C2 | §11.4 "Agency (M2, R = 15)" | It quotes careful 7.4 raids / 72 Heat and hungry 9.8 / 98 at R 15. The adopted R 13 gives careful 7.93 / 71.3 and hungry 10.71 / 97.9 (heat_agency.json). The Elite +2 spread quoted (7.7 / 10.1 / 12.1) is also from R 15; at R 13 the careful and hungry ends are 8.3 and 13.0. I did not pull the average-path Elite +2 number at R 13. | Re-quote at R 13. |
| C3 | §4.2 jack out | It says jack out "lifts novice survival from 11 % to 36 % and costs good and okay players about 5 points of clears" (N1b, E11). §2.10 (M1, E12) says 9.8 → 33.1 %, with good −8 and okay −4 points of clears. | §2.10. |
| C4 | §13.5 vs §2.10 | §13.5 says "good-player survival 87 %, novice 9 %" (E12b). §2.10 says good 82.5 % (no jack out) / 88.4 % (jack out) and novice 9.8 / 33.1. | §2.10; restate §13.5 from M1. |
| C5 | §11.5 lever table "Wave density: normal 2 / 4; climax 3 / 6" | §2.3 sets the Router climax at 2 units, width 3 or less. 3 / 6 is the Elite or T2 climax. | §2.3; the lever row should give T1 values. |
| C6 | §4.3 "Tier difficulty comes from the start gap alone" | §11.5 has a whole combat tier table (T2-T4 levers). | Scope the sentence: "the Bloom's tier difficulty". |
| C7 | §4.2 "Reclaim ... counts toward the raid cadence" | The cadence is gone. A reclaim adds 0 Heat, so it counts only toward the 5-netrun backstop. Whether a reclaim gives Rank is also unstated: §5.3 says "netruns completed", and §4.2 says "no Rank check". | Say "counts toward the backstop" and state "no Rank". |
| C8 | §6.2 Scrubber "capturing a Server Rack removes 1 Heat instead of adding it" | Since Q4 the layer-4 Rack adds no Heat, so at that Rack the Scrubber is pure gain (−1), while at the final Rack it is −1 instead of +2 to +8. | Restate per Rack. |
| C9 | §11.2 DOSE 60 Cycles "priced against CLEAN at 10 Schematics" | 60 Cycles converts to 6 Schematics at 10:1. A Mainframe DOSE costs 40 % less than CLEAN and also has the Bloom use, so it dominates CLEAN. | Price it at 100 Cycles, or say it is cheaper on purpose. |
| C10 | §7.4 Bug survival at T1 "86.5 → 82.6 / 85.8 %" | Two Bugs show better survival than one (noise, CI overlaps). The text reads as a monotone cost. | Say the survival effect at T1 is within noise; the per-fight ×1.29 / ×1.32 is the real number. |
| C11 | §11.5 T3 retune "×1.29, adopted provisionally" | se 0.39 pips on 3.73 gives a ratio CI of about 1.0-1.55, so being inside the 1.2-1.4 target is not resolved. Candidates 3B and 3C give the same number, and the GDD names neither tag. | Keep it provisional; name the tag. |
| C12 | Pillar 1 ("Everything incoming is printed in advance") vs §7.2 | Sealed A and B, and B as "the corporation's pick", are hidden at plan time. INTEGRATION_DECISION: locked at plan 0.41-0.47. | Soften pillar 1 to "printed, or drawn from a printed set" (the raid's choice is part of the design), or show sealed candidates as dashed pencil. |
| C13 | §3.2 home variants vs §3.2 "Against the Tide ... integrity and asset slots have no raid effect" | The ghost (50) and relay nest (50) equal the standard home (50). The bunker's "built-in turret: the home server fights back" text (home_bunker.tres) is inert. | The Tide rule wins. Give each variant a Tide effect (change 5). |
| C14 | §11.4 Heat model vs its assumptions | The campaign numbers draw every netrun from the T1 okay bank (`Bank.draw` ignores tier) and a fixed 60 % clean raid. The GDD presents them as campaign measurements; only the "no COOL / Scrubber / events" assumptions are listed. | Add both assumptions to §11.4. |
| C15 | §4.2 "ward rests on rungs 5 and 8 push the Bloom back" vs §2.10 / §4.2 REST heals 30 % | It is not stated whether HQ ward rests heal. The code uses the REST node's dose push. | State the HP effect (it matters: change 4). |

**Code drift (port items, not design contradictions; all listed in §13.12 or verified here):**
- `rest_heal_pct = 35` (GDD 30).
- `solace_tide_raid_every = 3`, and there is no `tide_raid_heat_step` key (GDD R 13).
- `clean_defense_heat = 5`, applied as +5 in `solace_tide_rules.gd:792` (GDD −5).
- DECAY, SACRIFICE, REDEPLOY and DIVERT are still in `solace_tide_rules.gd` (GDD: SPREAD, cut, SHIFT).
- `solace_tide_campaign.gd:326`: a level reached inside a raid fires at the next close (GDD: never flags).
- `solace_tide_infected_front_step_pct = 100` still present (GDD: no Bloom nudge).
- The prototype (`waves_e12/play.py`) still shows Jammer, Ring and Firewall and "shield" pips (Q5 renames).

Verified match between the GDD and config / code:
- Home damage 5 / 10 / 13 / 29 / 43.
- Hand 4 + 25 / 50 / 75.
- Beams at 75 / 100.
- Early raids 4 all ROUTE.
- Ghost 2 charges / +5.
- DOSE every 4.
- CLEAN 10.
- Clean-defense Schematics 8 / 8 / 12 / 18 / 25 (code indexes [8, 12, 18, 25] by band − 1).
- The start defense deck already uses SHIFT.

**Number checks (10):**

| # | Claim | Source | Result |
|---|---|---|---|
| 1 | §2.10 table (all cells) | netrun_m1/tables.md | **PASS** |
| 2 | §2.10 deaths at the final Rack, good 62 of 116 / okay 93 of 130 | tables.md deaths with jack out | **PASS** |
| 3 | §7.4 Bugs: ×1.29 / ×1.32, T3 51.7 → 45.5 → 34.8, novice 33 → 27 → 22 | heat_m2/task1.md | **PASS** |
| 4 | §11.4 average end 88 (70-100), 75 at run 21, 100 in 39 % at about run 23, raids 9.35 (3.16 / 0.34 / 5.76 / 0.08), fast 3.5, fast reaches 50 in about 60 % | heat_sweep.json R 13 | **PASS** (50.6, 59 %) |
| 5 | §11.4 agency careful 7.4 / 72, hungry 9.8 / 98 | heat_agency.json at the adopted R 13 | **FAIL** (stale R 15) |
| 6 | §7.3 home damage by band | config `solace_tide_home_hit_damage_by_band` | **PASS** |
| 7 | §7.3 clean-defense Schematics | solace_tide_rules.gd:793 + config | **PASS** |
| 8 | §4.2 REST 30 % | config 35 | **FAIL** (port) |
| 9 | §4.2 jack out novice 11 → 36 % | M1 9.8 → 33.1 | **FAIL** (stale) |
| 10 | §11.5 T3 ×1.29 (3.73 pips) | task3_screen.json 3B / 3C | **PASS**, but se 0.39 |

Also run:
- `waves_e12b/sim.py --selftest`: **PASS** (preview == resolve across 2019+ END TURN options).
- `waves_e12/play.py --shot`: rendered `D:/rc_tmp/full_game_critic/v2_r4/seed11.png` (Server Rack, turn 4). The board reads, but it is dense.

## 6. The 5 changes that would most raise the score (ranked)

None of these adds a layer, a currency or content volume.

**1. Close the campaign loop in one sim, then size the two loss conditions.**
- **Layer:** campaign + raid.
- **GDD:** §7.3, §11.4, §13.9, §13.14.
- **Raises:** T (+1-2), K (+1).
- **Measurable:** yes (heat_m2 + the Tide oracle).
- **What changes:**
  - The heat_m2 model draws netruns by tier and Rank (rookie or veteran banks already exist in M1), not from the T1 bank.
  - It plays each raid through the Tide oracle with the real home 50, damage 5-43, the fall rule and SPREAD, instead of a fixed 60 % clean.
  - It tracks the roster (deaths, recruits, Rank 3 availability).
- **Report:** BREACHED and CITY LOST rates for careful, okay and hungry play.
- **Then:** if a competent player cannot lose (the old oracle said 0.00), move a raid lever such as damage by band or beams by Heat until the okay-player loss rate is meaningful.
- **Why first:** today T is capped because nobody knows whether the campaign can be lost.

**2. Make netrun skill buy survival: a star reward type "PATCH" (+2 run HP, at most once per fight).**
- **Layer:** combat → netrun.
- **GDD:** §2.11, §6.4.
- **Raises:** K, T, A.
- **Measurable:** yes (N1 composer with star hits).
- **Why:** good and okay players survive at the same rate (82.5 vs 84.0 %). Clean play earns build axes but never the thing that kills them at the final Rack. Run HP already exists, and it is the stake the pillar names.
- **What changes:** let a challenge name run HP as its reward, so a foresight player banks pips toward the printed final Rack.
- **Target:** good-player survival 90 %+, okay 85 %, novice unchanged.
- **Same pass:** replace the unreachable "take 0 HP" challenge with "take at most 1 pip".

**3. One Heat band table, and give Heat 75 a netrun effect.**
- **Layer:** campaign.
- **GDD:** §4.4, §7.2, §4.3, §11.4.
- **Raises:** L, A, T.
- **Measurable:** yes (heat_m2 elite2 is already run).
- **What changes:**
  - Fold the MINOR levels, ongoing modifiers, Bloom pace and Tide scaling into 5 rows: one row per band, with three columns (netrun / Bloom / raid).
  - Give HUNTED (75) a real netrun effect from an existing lever, such as the Adjuster in every Router or −1 Mainframe item permanently, replacing the inert `ht_75`.
  - Adopt Elite +2 Heat, the measured cheap lever. At R 13, careful 8.3 vs hungry 13.0 raids: routing becomes a felt Heat choice.
  - Review whether the raid hand should grow with Heat. Today rising Heat gives the defender more answers.

**4. Budget the breach as a netrun.**
- **Layer:** netrun (the HQ ladder).
- **GDD:** §4.2 breach, §11.6, §13.1.
- **Raises:** T, K, L.
- **Measurable:** yes (the N1 composer with T4 veteran pools plus the INFECTED Core HP).
- **Why:** the climax of the campaign is an 11-layer run with about 6-8 fights, a mini-boss Rack and the crown. There is no written HP budget, and the ward rests' heal is unstated.
- **What changes:**
  - State the ladder in the §4.2 shape: rungs and fight weights so the expected count is about 5 fights plus 2 Racks.
  - Ward rests heal 30 %.
  - Measure T4-veteran breach survival at 0 / 1 / 2 INFECTED.
  - Target, for example, okay 60-70 % on the first try, so the retry rule matters.
- **Also:** this is where the INFECTED → Genome Core link (3d) becomes sized.

**5. Revive the dead levers with existing terms.**
- **Layer:** profile, campaign, operative.
- **GDD:** §3.2, §5.3, §11.2.
- **Raises:** A, L.
- **Measurable:** partly. The rank lever via B1, the home variants via the Tide oracle.
- **What changes:**
  - Each home variant gets one Tide effect in existing raid terms: bunker −N home damage per hit, ghost +1 ghost charge, relay nest +1 sentry, fortress keeps integrity 100. Today ghost and relay nest equal the standard home under the Tide.
  - Retire the +1 run HP rank reward (measured inert) in favor of the Firmware socket as the default rank-up.
  - Wire `rank_reward_data` and the Firmware / Daemon hook points into the Waves sim (§13.10), so build growth stops being a placeholder.
  - Price the Mainframe DOSE at 100 Cycles, or state its discount, so CLEAN is not dominated.

## 7. Unverified

- Whether HQ ward rests heal run HP (code shows a dose push only; I did not trace `netrun_session` REST handling for the HQ graph).
- The breach's expected fight count and survival. The 6-8 fights figure is my estimate from the code's rung weights, not a sim.
- Schematics surplus in v2 (old build: 1,300-1,900 unspent). Not modeled for v2 income and sinks.
- Raid outcome rates under the v2 numbers. No v2 oracle run exists.
- Whether asset slots limit banked assets, and so defense-deck growth, under the Tide.
- Stationing's measured effect (the clean-defense Rank and wound rules exist only on the GDD side).
- Novice campaign Heat trajectory. The heat model is okay-play only; the +7 Heat per run from deaths is my arithmetic.
- The layer-4 jack-out use rate under E12 beyond 3.4-11.2 % (taken from M1 at face value).
- The Bloom HQ-ladder gap (3000, "to be re-run").
- Whether DEPLOY's effect equals SHIFT (DECISIONS says unconfirmed).
