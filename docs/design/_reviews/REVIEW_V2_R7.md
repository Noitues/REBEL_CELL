# REBEL_CELL v2: full-game cohesion review, round v2_r7 (fresh critic)

VERDICT: The layers are wired into one chain (fight HP, the netrun, Heat, the Tide, INFECTED, Bugs, the Genome Core), but the measured chain is lopsided. Campaign loss comes almost entirely from structural home hits in raids (about 83 % of loss). Combat skill and hungry routing buy nothing at campaign scale, and careful play beats okay play on both loss and speed. So the game holds together on paper and is only partly a single game in play: **38/60**.

Sources read (read-only, branch game-v2): `docs/GDD.md` (all), `docs/DECISIONS.md` 2026-10-28 and later plus the open-questions heading, `docs/design/v2/waves_e12b/` (rules, README; selftest re-run: PASS), `waves_e12/play.py` (one shot made), `netrun_m1/tables.md`, `campaign_m7/speed.json`, `campaign_m8/` (campaign.py, cfg8n_out.json, selftest8.txt), `raid_concepts/INTEGRATION_DECISION.md`, `scripts/core/solace_tide_rules.gd`, `content/config/campaign_config.tres` (tide, economy and REST keys), and `docs/playtest/` (PT-002a feedback, PB-SOL-1 findings, PT-003). I did not read any earlier review. I saw the score lines in the DECISIONS entries and ignored them. Scratch: `D:/rc_tmp/full_game_critic/v2_r7/` (m8sum.py, speed.py, selftest_e12b.txt, seed7.png).

Scope respected: thin content (one class, one corp, a few units, placeholder Firmware and Daemons) is not scored down, and no fix adds content volume. The 8-run minimum is treated as an anti-cheese floor and about 15 runs as the average target.

---

## 2. Scores

| Letter | Score | Ceiling | What caps it (rules / content / presentation) |
|---|---|---|---|
| **L** Loop clarity | 6 | 8 | **Rules:** about 90 concepts across four layers (section 5.7). Several layers have a purpose the numbers do not back: Rank never binds and its reward is inert, COOL is neutral, and the Bloom barely acts at T1-T2. **Presentation:** playtesters could not find where stationing happens or what map nodes cost in Heat (PB-SOL-1 C-01, C-10). |
| **K** Stakes chain | 6 | 8 | **Rules:** the links are felt and named (a Bug carries its Site's name, and the Core scales with INFECTED), but the sizing is lopsided. Combat skill does not reach the campaign (good and okay players survive netruns at the same rate). SPREAD counts lost Sites twice. Wounds happen 0.01 times per campaign, so that link is dead. The rewards-to-build-to-power link is modelled as a fixed veteran, not grown. |
| **T** Tension curve | 6 | 8 | **Rules:** Heat climbs, home hits scale 5 → 35, and caps (2 Bugs, 2 INFECTED per hand) prevent a spiral. However, careful play dominates, and the clean rate is 15 %, so raids are a near-constant structural tax rather than a rising test. **Content:** tier identity is a content cap and expected. |
| **V** Variety without re-learning | 7 | 8 | Combat and the raid share "printed incoming lines, an answer, an exact preview". The netrun map adds route risk against a printed final Rack. The raid's verb (typed matching and placement) is related to combat geometry but not the same skill. **Rules:** combat alone has three step tools (SET, Hold, Twist) plus a Trigger reach that depends on whether the Adjuster is present. |
| **F** Fiction fit | 7 | 9 | Implant bricking is the death rule, DOSEs are antidote samples, infected districts become Bugs in the operative's own deck, and the Core grows with the infection. That is strong. **Content:** combat units are generic network security without a Solace medical identity (expected in the vertical). **Rules:** the Firewall Relay and the other node types have no raid effect, so "the network you build" and "the network that is raided" are only path counts. |
| **A** Agency across layers | 6 | 8 | **Rules:** the trades are all present (carry a DOSE or keep it home, station or run, chip or defense card, CLEAN before the breach, jack out), but the measured ones are weak. Hungry routing gives +1.8 loss points for 0.6 fewer runs. The defense-card option is taken about once per campaign. COOL is neutral. Stationing yields 0.9 Rank per campaign. |
| **Total** | **38 / 60** | **49** | Anchors: Slay the Spire about 44, Into the Breach about 46, Monster Train about 38. |

---

## 3. Cold map (written after the GDD cold read, before any other source)

```
PROFILE ── Schematics from the current campaign buy class / home-variant / node unlocks; ICE ladder 1-20; ICE records
 └ CAMPAIGN (Solace City Grid, 32 Sites; home 50 integrity; 2 Breaker rookies, 20 Schematics)
    HQ:  recruit (15) · install nodes (20-30, needs an adjacent Relay) · upgrade nodes · repair DOWN (0.5 x install)
         · repair home (1 per pt) · CLEAN (10, removes 1 INFECTED) · COOL (-10 Heat, 25 + 5n) · station an op on a Safehouse
    NETRUN (1 op, 1 Site, 7 layers, ~5 fights, ~15 min; run HP 30 = implant integrity)
       fight = Shifting Waves: 6-slice tower, 3 rings, printed rotation (+SET), 4-wave lineup -> climax;
               cards turn the tower / bend the waves / Trigger an outer wave into an inner one; exact preview; rewind in turn
       HP carries fight to fight; 1 REST (+9); Bloom front chases (gap by tier, pace by node + fight turns, x Heat band;
       DOSE pushes it back); jack out after the layer-4 Rack or layer 6 if HP < 9
       rewards: Cycles (shops), cards, star challenges (typed rewards), Firmware (Elite / Rack), Daemons, assets (banked at Racks)
       outcomes: clear -> claim the Site, Rank +1 (at the highest open tier), Schematics (Rack 16-80, Cycles 40:1)
                 death -> op lost with the unbanked haul, Heat +10 + tier
    HEAT 0-100 (one meter): Elites +2, final Rack +2..8, Exploit +5, death +10+tier; sinks: objective Sites, Proxy, COOL,
         clean defense -5. Bands change the netrun (extra Elite; the Adjuster in more Routers), Bloom pace, and raid
         size (known beams, home hit 5..35, clean pay 8..25)
    TIDE RAID (queued at a netrun's close: every 13 Heat gained, a MAJOR level, retaliation, story, 5-run backstop)
       SPREAD (+1 INFECTED if 2+ Sites lost; DOSEs cancel) -> lines from the Core (known beams, sealed A/B of 3 candidates,
       hunter) -> hand of 5 typed cards -> 2 sentries + ghost -> 1 response (HOLD/SHIFT/JAM) -> resolve:
       OK -> DOWN -> TAKEN; a ROUTE hits home
       TAKEN Site -> INFECTED card -> a Bug in every netrun deck (cap 2) and +25 % Core HP (cap 2); CITY LOST if INFECTED > healthy
 WIN: 3 Exploits (T2 Sites) + an owned T3 Site + a Rank 3 op -> the breach ladder (7 fights + mini-boss Rack + Genome Core)
 LOSS: home 0 (BREACHED) or CITY LOST
```

What I expected each layer to feed, from the cold read: combat feeds run HP; run HP feeds survival and the roster; routing feeds Heat; Heat feeds raids; raids feed INFECTED; INFECTED feeds combat (Bugs) and the finale (Core HP); Schematics feed territory and the profile. On paper every arrow is present, and nothing is a separate game sharing a menu. The question is the sizes, which the cold read cannot settle.

---

## 4. Stakes chain (numbers from the docs and sims)

Okay play, M8 rules unless stated (`campaign_m8/cfg8n_out.json`, pick Y at 50 % spend).

| # | Link | Felt | Chosen | Sized | Evidence |
|---|---|---|---|---|---|
| 1a | Fight HP loss → run HP | **Yes.** Pips, "lands T+k for N", an exact preview | **Yes.** Soak trades slices for HP; Brace; the Trigger timing | **Yes.** Okay Router 9.7 %, Elite 16.4 %, final Rack 25.8 % of 30; about 80 % of a fight's loss lands on the climax | netrun_m1/tables.md; GDD §2.10 |
| 1b | Run HP → death or jack out | Yes. Two exit points, and the final Rack is printed from launch | Yes (jack out below 9 HP) | **Partly.** Okay survival 87 %, good 88 %: **good and okay are the same**, and good clears less (75 vs 80 %). Skill shows only against the novice (33 %) | tables.md Task 1 |
| 1c | Death → roster and tier access | Yes. Permadeath, plus Heat +10 + tier | Indirect (jack out) | **Moderate.** 1.7 deaths per campaign *including failed breaches* (the GDD says about 0.6). Each death adds 11-14 Heat, roughly one raid step of R = 13, so a death also brings the next raid. That is a strong chained stake, and testers called it "piling on" (PB-SOL-1 D-07) | cfg8n_out `deaths`; campaign.py lines 178 and 198 |
| 1d | Stationed op → wounds | Unverified in the UI | Yes (station or run) | **Dead.** Wounds 0.01 per campaign | cfg8n_out `wounds` |
| 2a | Rewards and stars → build | Yes. Typed star rewards and the Elite chip-or-card choice | Yes | **Assumed, not grown.** The campaign sim plays T2 and T3 with a fixed "typical veteran" pool plus a per-chip factor. Careful play takes 10 chips per campaign against okay's 28 and still loses less (11.1 vs 12.7 %) | campaign.py header and `CHIP_F`; cfg8n_out `chips` |
| 2b | Build → power in later fights | Yes, sized by tier: the start deck costs ×1.69-2.92 of T1, a veteran ×1.21-1.31 | Yes | **Yes in combat** (the strongest lever in the game). **Weak in the campaign:** deaths are rare, so the build pays into the layer that loses least | GDD §11.5 |
| 2c | Rank-up → sockets | Yes | No (automatic) | **Dead as measured.** "No sockets gives the same result" (M8 call 1). Rank 3 arrives at run 9.8 and the breach at about 12.3, so it never binds | DECISIONS M8; cfg8n_out `rank3_mean`, `gap_rank3_to_breach` 2.5 |
| 3a | Netrun → Heat | Partly. The design shows it; testers saw no per-node Heat (old build, C-01) | Yes (route Elites, Exploit order) | **Sized, but one-way:** hungry routing gains 0.6 runs and costs 1.8 loss points | cfg8n_out careful / plan / hungry |
| 3b | Heat → raid trigger | Yes. Queued at the netrun's close and named | Yes (Heat gained is the player's) | Yes. 7.6 raids per campaign (the GDD says 9.35 and 10.7) | cfg8n_out `raids` |
| 3c | Raid → home and Sites | Yes. Exact forecast (code `forecast`, 12 rows) | **Weak.** Home is hit in 80 % of raids "by structure" | **Over-sized.** Breached 10.6 of 12.7 loss points (83 %). Clean rate 14.9 %. 4.6 Sites lost and 21.6 repairs per campaign | cfg8n_out |
| 3d | Lost Site → INFECTED → Bugs in the netrun | **Yes.** The Bug is named after its Site | Yes (CLEAN 10, DOSE at SPREAD) | **Small in netruns:** 0.41 Bugs per run; T1 okay ×1.29 per fight, survival 86.5 → 82.6 / 85.8 % (one Bug costs more than two, so this is noise level) | GDD §7.4; cfg8n_out `bugs_run` |
| 3e | INFECTED → Genome Core | Yes | **Yes.** CLEAN before the breach | **Strong:** breach 60 / 38 / 22 % at 0 / 1 / 2 INFECTED | GDD §4.2, §11.7 |
| 3f | SPREAD | Partly | DOSE spend | **Double count:** each TAKEN Site already adds its INFECTED card (§3.3), and SPREAD adds another when 2+ were lost | GDD §7.4 against §3.3 |
| 3g | DOSE: carry it or keep it home | Yes | Yes (a real two-layer trade on paper) | **Only bites at T3+ HUNTED:** DOSEs needed per netrun are 0 at T1, 0.04-0.14 at T2, 0.44-0.84 at T3 HUNTED | GDD §4.3 |
| 4a | Schematics → territory, repairs and boosts | Yes | Yes (spend share 25 / 50 / 75 % swings loss 9.7 / 12.7 / 20.9 %) | **Yes, and the spend decision is the largest player-facing campaign lever measured** | cfg8n_out Y sp25 / sp50 / sp75 |
| 4b | Schematics → profile unlocks across campaigns | Yes (paid from the current campaign, a real trade) | Yes | **Unmeasured.** No sim buys unlocks. The relay nest's third sentry is measured inert (§11.7). The 5 Tide ICE slots are reserved and inert (§13.6) | GDD §3.4, §11.8 |

**Number checks (at least five, against their sources):**

| # | GDD claim | Source | Result |
|---|---|---|---|
| 1 | §11.7: okay loses 12.7 % (breached 10.6, city lost 2.1), wins in 15.6 runs (median 13), fastest 10 | cfg8n_out Y sp50 plan: 12.7 / 10.6 / 2.1 / 15.6 / 13 / win_min 10 | **PASS** |
| 2 | §11.7: careful 11.1 < okay 12.7 < hungry 14.5; 25 / 75 % spend 9.7 / 20.9 | cfg8n_out: 11.1 / 12.7 / 14.5; 9.7 / 20.9 | **PASS** |
| 3 | §11.7: "Deaths are rare (about 0.6 per campaign)" | cfg8n_out `deaths` = 1.70 (careful 1.72, hungry 1.67). This counts failed breaches (campaign.py line 178); the netrun-only share is not reported | **FAIL** (or an undefined metric) |
| 4 | §11.4: raids average 9.35; §11.7: about 10.7 | cfg8n_out `raids` = 7.61 | **FAIL** (stale M2 / M6 numbers) |
| 5 | §11.7: home hit in about 3 raids of 4 | `home_hits_raid` 0.80 | **PASS** |
| 6 | §11.7: "first Rank 3 at about attempt 4" | `rank3_mean` 9.8 (median about 9) | **FAIL** |
| 7 | §13.16: "clean defense fixed (41 %)" | `clean_rate` 0.149 under the ≤ 1 DOWN rule | **FAIL** (stale) |
| 8 | §4.1: a careful rush wins in exactly 8 about half the time, Heat 43 | campaign_m7/speed.json RUSH_careful: at8 1477, heat_end 43.3, lt8 0 | **PASS**, but under the M7 package (100 % win). The rush was not re-run under M8 |
| 9 | §7.4: 1 Bug ×1.29 gives 12.4-12.7 % per fight | 9.7 % × 1.29 = 12.5 % | **PASS** |
| 10 | §2.10: REST = 30 % = 9 pips | 30 × 0.3 = 9; config `rest_heal_pct = 35` | **PASS** in the GDD; config drift (port) |
| 11 | §4.4: "the first raid after PURGE hits home for 25" | §4.4 table and §7.3: PURGE 35 (M8) | **FAIL** (internal) |
| 12 | waves_e12b selftest | re-run here: "problems: none", PASS | **PASS** |

---

## 5. Cohesion questions

### 5.1 One verb or many?
Mostly one verb: **read the printed threat, then sequence the answer.**
- **Combat** is the purest form: three rings, three printed steps plus SET, an exact landing preview, and a Trigger path preview. The shot I made (seed 7, turn 2) shows the whole board legible from the wheel, with every unit's fate badge drawn.
- **The raid** uses the same grammar: printed lines, exact per-Site outcomes, and a forecast covering every sealed outcome (the code's `forecast`). But the answer is a different skill: matching types (D, N, E) and placing two sentries.
- **The netrun map** is risk routing against a printed final Rack and a Bloom gap.
- **The campaign map** is an economy and a territory graph whose only raid meaning is "which paths run through the most owned Sites".

That is a strength: four related, not identical, foresight problems. The re-learning cost sits in vocabulary, not skill. The raid's typed cards, sentries, shields, hunter, sealed B and corp pick share no nouns with combat. The cost is acceptable, and V is the best letter.

### 5.2 Run HP economy
Per normal fight, as a share of 30 HP (E12, netrun_m1): good 8.5 %, okay 9.7 %, novice 23.4 %. Elite: 11 / 16 / 35 %. Final Rack: 18 / 26 / 52 %. Fights per run: 6.2 / 5.4 / 4.4.

A typical path is 3 Routers, 1 Elite, the layer-4 Rack (Elite strength), a REST (+9) and the final Rack. Cost before the final Rack:
- **Okay:** about 3 × 2.9 + 4.9 + 4.9 = 18.5 pips. The operative arrives at about 20 HP of 39 available, and the final Rack costs 7.7 on average with a long tail. Survival is 87 %.
- **Good:** about 14 pips spent, arriving near 25. Yet survival is 88 % and clears are lower, because the final Rack's tail and the jack-out rule dominate.
- **Novice:** 57 pips against 39, dead around fight 4, 33 % survival with jack out.

So the good and okay players both survive about 6 fights, and the novice 3-4. Fight count fits the 15-minute netrun (4.8-turn fights, about 5 fights). The economy fits the death and retreat rules: deaths concentrate at the printed final Rack, which is the right place, and the jack out is a fallback, not a plan (N1b). It fits the roster less well. Skill above okay buys nothing at the netrun level, and the campaign sim plays only okay pools, so the design has not shown that a better fighter has a better campaign. That matters for a game whose pillar is "foresight is the skill".

### 5.3 Heat as the spine
Heat touches every layer:
- the netrun (an extra Elite at NOTICED; the Adjuster in 2/3 of Routers at FLAGGED and in every Router at HUNTED);
- the Bloom (×100-130 %);
- raid frequency (R = 13 plus MAJOR levels);
- raid size (home hit 5 → 35, extra known beams);
- raid reward (clean pay 8 → 25, a good rubber band).

It is the spine on paper. In play:
1. **The Bloom multiplier is too small to matter** below T3. DOSEs needed at T1 are 0, so Heat's Bloom arm is decorative for half the campaign.
2. **The FLAGGED Adjuster lever partly cancels itself.** An Adjuster on the board grants the ring +1 Trigger, which made Adjuster Routers cheaper (okay 3.96 → 3.03 pips). The §4.4 "+11-18 %" figure predates that and is stale.
3. **The sinks are not decisions:** COOL is neutral (M6), and Heat-objective Sites are once each.

Can a player ignore Heat? Mostly yes. The policy that minds Heat least (hungry) loses only 1.8 points more than okay, and the one that minds it most (careful) is better on every axis. A player who never looks at the meter still has raids arrive on a cadence, so Heat is felt as the raid clock but rarely steered.

### 5.4 Raid versus netrun time
Time: about 15.6 runs × 15 minutes ≈ 3.9 h of netruns, against 7.6 raids × about 5 minutes ≈ 38 minutes. The raid is about 14 % of play time. Loss: the raid decides about 83 % of campaign losses (breached 10.6 of 12.7).

Raids are causally a consequence of netruns (Heat gained, deaths, Exploits), which reads as earned. But inside the raid, home is hit in 80 % of raids "by structure" (two sealed lines of different types against two sentries). The raid's main loss channel is therefore a tax the planning cannot remove, and its size is set by the Heat band when the raid fires. The raid gets too much weight for its share of attention, and the weight does not depend on raid skill. Playtest voice agrees from the old build: a raid arrived "before I understood the basics", and raid escalation "feels like piling on" (PB-SOL-1 D-07).

### 5.5 Internal consistency
See section 6. There are 23 items. Most are stale numbers left by eight measurement passes in one day (M1-M8). Five are rule contradictions: the fall-rule timing, Rank +1 on street netruns, the star thresholds, the PURGE home hit, and §7's claim to describe the shipped code.

### 5.6 Fiction fit
Strong where the mechanics carry the story:
- run HP is implant integrity, and 0 bricks it;
- Solace infects the city and sells the cure, so lost districts become INFECTED cards that ride into your own operative's deck as Bugs named after the district;
- DOSEs are stolen antidote samples, spent on the city or carried on the run;
- the Genome Core grows with the infection;
- the Claims Adjuster as a boss is a sharp joke on the insurer.

Weak where structure ignores the fiction:
- node types (Firewall Relay, Safehouse, Vault) have **no raid effect** (§3.2: "a node matters only as OK, DOWN or TAKEN"), so building a Firewall does nothing against the Tide;
- combat units are generic packets and worms (expected content cap);
- the intruder defending a rig is explained but still reads inverted.

### 5.7 Onboarding load (concepts a new player must hold)

| Layer | Concepts (approximate count) |
|---|---|
| Combat (~30) | tower, 6 slices, slice HP (3 states), soak, Brace, block (2 vs 1), 3 rings, sectors, unit width, Halo, shared rotation, 3 printed steps, SET, Hold, Twist, lineup strip, climax, 5 unit kinds, growth, wounds, plain / barrier / armor, ward, Adjuster (cycle, range, lash), TURRET / BURST / REPAIR, Trigger (path, consume, refund, **reach that depends on the Adjuster**), Pull, Shove, Scorch, Glitch jam, RAM, rewind, 4 challenges and their reward types |
| Netrun (~18) | run HP, 8 node kinds, Bloom gap, 4 Bloom bands, pace, carried DOSE, 2 jack-out points and the threshold, Cycles, unbanked assets, Firmware, Daemons, reward slices, PATCH / REWIRE, CAUGHT, the death rule |
| Campaign (~25) | Sites, tiers, claim reach, 6 node types plus home, upgrades, OK / DOWN / TAKEN, the fall rule, reclaim vs re-take, 3 Exploits × 2-4 effects, locked links, Heat-objective Sites, Heat (5 bands, MAJOR levels, re-arm, R, backstop), Schematics, Rank (tier access, sockets), stationing (on post, wounds, clean Rank), recruits, repair, CLEAN, COOL, breach requirements, profile unlocks |
| Raid (~20) | D / N / E types, ROUTE / STREET, known beams, sealed A / B and candidates, corp pick, hunter, SPREAD, hand of 5, 2 sentries, sentry shield, ghost (charges, +5 Heat), HOLD / SHIFT / JAM, 4 outcome tiers, clean defense, INFECTED, DOSE, the hand cap, CITY LOST, auto-defense |
| **Total** | **about 90-95** (Slay the Spire's run layer is about 35) |

Merge or cut, structure only:
1. **SPREAD's extra INFECTED.** It double-counts lost Sites. Keep SPREAD as "DOSEs are spent here" only.
2. **SET, Hold and Twist** are three step tools. Fold Hold into SET (SET 0 now, or as a 0-RAM card that lets you set this turn's step).
3. **The Adjuster-keyed Trigger reach** is a conditional rule the player must check every fight. Either fixed ring +1 / +2 reach with the Router climax absorbing it, or ring +2 everywhere with the boss fights' climax retuned (sim-measurable; earlier attempts lost survival).
4. **The two jack-out points** could become one: after layer 6, which holds most of the use.
5. **Sentry shield "from the next beam"** and the hunter add rules for little decision. Unverified: no number in the docs isolates them.
6. **Exploit effects:** Intel carries 4 effects. One effect per layer at most.

### 5.8 Levers

| Lever | Written | Wired to a rule | Sized so content can move it | Verdict |
|---|---|---|---|---|
| Tier scaling | §11.5 table | Yes (wave density, climax shape, Adjuster HP 12 at T3-T4) | Yes: start deck ×1.69 / 1.91 / 2.92 | **Live.** Note the measured inert sub-levers (step mix, +1 hit, climax width 5, 4-unit climax). Unit HP is untested and is the next one to prove |
| Rank and veteran | §5.3 (4 future levers) | Only sockets, and only as capacity | **Inert:** "no sockets gives the same result" (M8). Rank 3 does not bind the breach | **Dead lever in practice.** The structure needs a rank reward that changes a decision |
| Build diversity | §6.4 (7 axes) | Cards, slices (WORKSHOP), star typing, chips (B1 hooks) | Chip sizing rule written (§6.1) | **Live in combat, dead in the campaign:** the campaign sim never grows a build, and §13.10 even says hooks do not exist (contradicting B1) |
| Campaign growth | §11.5 list | Node upgrades have effects, the defense deck grows (assets, station cards, Elite cards) | Defense cards about 1 per campaign. Node types have no raid effect. ICE Tide slots inert. The relay nest's third sentry is inert | **Half-wired:** territory growth does not touch the raid except through path ownership |
| Stars | §2.11 | Yes, typed rewards, 20-50 % met | MEND inert; DOSE from stars has no stated banking rule | Live, but it pays into the netrun only |

---

## 6. Contradictions list

"Port" marks code drift (GDD §13.12 port list), not a design contradiction.

| # | Where | Conflict | Which side should win |
|---|---|---|---|
| 1 | §4.4 text vs §4.4 table and §7.3 | "The first raid after PURGE hits home for 25" vs PURGE 35 (M8) | 35 (M8). Fix the §4.4 sentence |
| 2 | §3.3 vs §7.4 and §7.2 step 7 | The fall happens "when the next raid starts" vs SPREAD's "(DOWN Sites now fall at the close, §3.3)" and "Close: apply the fall rule" | Next raid start (M6 measured that rule). Also state whether the fall precedes SPREAD's "2+ Sites lost" count |
| 3 | §4.2 Completion vs §5.3 | "Rank +1 for street netruns and re-takes" vs Rank counts only clears at the highest open tier | §5.3 (designer ruling, round 6 change 4) |
| 4 | §2.11, two lists in one section | "At most 1 slice broken … kill the Adjuster" vs "at most 2 slices broken … 5+ damage or kill" (M7). "Draws 3 challenges" from a set of 4, one of which is Adjuster-only | The M7 thresholds. State the draw rule for fights without the Adjuster |
| 5 | §11.7 vs campaign_m8 | Deaths "about 0.6 per campaign" vs `deaths` 1.70 (failed breaches included) | Report netrun deaths and breach deaths separately |
| 6 | §11.4 (9.35), §11.7 (10.7) vs M8 | Raids per average campaign | M8: 7.6. Re-check the §11.7 "fast path 3-4" too |
| 7 | §11.7 | "First Rank 3 at about attempt 4" vs M8 `rank3_mean` 9.8 | M8 |
| 8 | §13.16 vs §7.3 and M8 | "Clean defense fixed (41 %)" vs a clean rate of 14.9 % under ≤ 1 DOWN | M8. Flag that clean is now rare, a design problem (change 2) |
| 9 | §13.12 port list vs §11.3 and §7.3 | Port targets "Rack 10/17/29/50 → 22/38/66/112" and "PURGE 43 → 25, HUNTED 29 → 25" vs the current 16/28/47/80 and 29/35 | §11.3 and §7.3. Correct the port list or the port will ship stale numbers |
| 10 | §7 intro vs §13.9 / §13.12 and the code | "This section describes them as they ship" vs code with the old rules. Port items: `solace_tide_raid_every = 3` (no Heat-gained cadence, no re-arm, `note_netrun` "first time"); `solace_tide_unguarded_fall = true` (fall at the same close); `solace_tide_home_hit_infects = true`; DECAY, REDEPLOY, DEPLOY, SACRIFICE, JAM_B, DIVERT still in `response_options`; `hand_base 4` plus Heat growth; clean = home untouched and nothing changed, with `clean_defense_heat = +5`; no 2-INFECTED cap in `draw_hand`; an EVADED tier the GDD does not list; `bloom_start_gap` still applies the INFECTED offset; `rest_heal_pct 35`, `cycles_per_schematic 10`, `rack_schematics 10/17/29/50`, `elite_heat 1`, PURGE 43 | GDD v2 wins. Change the §7 intro to "the v2 rules; the code is behind, §13.12". Also decide EVADED (keep it as a word or fold it into HOLDS) |
| 11 | §4.1 vs §11.7 | Floor evidence "a careful rush wins in exactly 8 about half the time" (M7, an easy package) vs "fastest win is 10" (M8, no rush policy run) | Re-run the rush under M8. The 8-run floor holds either way (lt8 = 0) |
| 12 | §2.10 table vs §2.10 M7 bullet | Good / okay clear with jack out 74.8 / 80.4 vs 79 / 82 | M7 bullet. Refresh the table |
| 13 | §4.4 FLAGGED cell | "Greedy +11-18 % HP per normal fight" predates the Adjuster-keyed Trigger reach (Adjuster Routers now cheaper) | Re-measure |
| 14 | §6.1 vs §5.3 | "One socket per tower slice" vs Rank 2 / 3 open a second chip on a slice | Reword §6.1 |
| 15 | §13.10 vs §6.1, §6.2, §11.5 | "The Waves sim has no Firmware or Daemon hook points" vs B1 hook measurements cited as sizing rules | B1. Reword to "the real chip list is unmeasured" |
| 16 | §11.5 veteran rows vs §2.10 and §13.12 | Veterans measured at run HP 31 / 32 / 33; the HP rank reward is retired; run HP is 30 | Re-measure at 30 |
| 17 | §3.2 relay nest vs §11.7 | A home variant sold as "a third sentry each raid" vs "a third sentry does not change it" | Either give the variant a live effect or name it a dead lever |
| 18 | §7.4 SPREAD vs §3.3 | Each TAKEN Site adds INFECTED, and SPREAD adds another when 2+ are lost (a double count) | Design call (change 4) |
| 19 | §6.3 vs §4.2 | "Server Racks: a Daemon offer" vs only the layer-4 Rack offers a Daemon | §4.2 |
| 20 | §2.11 / §7.4 | A star DOSE won mid-netrun: banked or unbanked, lost on death? Unstated | Treat it like an asset (unbanked until a Rack or the run's end) |
| 21 | §4.2 breach ladder | "9 rungs", ward rests on 5 and 8, mini-bosses on 9 vs "7 fights, then a mini-boss Rack and the Core". The rungs do not add up as written | State the rung-by-rung list |
| 22 | §4.3 | "The front closes about half the start gap" vs N1's measured 42 % (accepted miss) | N1 |
| 23 | Prototype vs GDD | waves_e12 `play.py` still draws Jammer / Ring / Firewall / shield and the old stars (8+ Trigger hits, take 0 HP) | Port note; the GDD wins |

---

## 7. The 5 changes that would most raise the score (ranked)

None adds a layer, a currency or content volume. Each re-wires existing pieces.

### 1. Make home hits answerable by planning (raid; GDD §7.2, §7.3, §11.7)
- **Problem:** the raid decides about 83 % of campaign loss, and home is hit in 80 % of raids "by structure". Loss is a Heat-banded tax, not a test.
- **Change:** in PLAN, print each candidate ROUTE's **type** (paths stay sealed). Let a sentry on the last owned Site before home on a ROUTE guard home against that line. Make the home-hit *size* scale with Heat, but take the *frequency* out of structure.
- **Target:** okay home-hit rate 40-60 %, careful below okay, the clean rate back to 30-40 %, and loss still 10-20 % via a larger hit.
- **Letters:** K, T, A, L (pillar 1: all incoming threat is printed).
- **Sim:** yes. Use the campaign_m8 raid model plus the shipped `forecast` for the exactness check.

### 2. Route fight skill and hungry routing into the layer that loses (netrun → raid; GDD §2.11, §4.2 Elite row, §6.4)
- **Problem:** good ≈ okay netrun survival; careful beats okay on loss *and* speed; hungry routing costs 1.8 points for 0.6 runs; the Elite defense card is taken about once per campaign.
- **Change:**
  - an Elite or layer-4 Rack defense card is **dealt into the next raid hand** (a guaranteed draw, then it joins the deck), which fixes "the hand rarely holds the matching GUARD";
  - star reward typing weights raid-facing types (defense card, DOSE) in the challenges that reward the hard plays (Adjuster damage, Trigger hits);
  - run the campaign sim once with lookahead-2 pools.
- **Target:** good < okay loss by at least 3 points, and hungry trades Heat for a measurable drop in home hits.
- **Letters:** A, K, T.
- **Sim:** yes. Use campaign_m8 with good pools from netrun_m1 and a card-vs-chip policy.

### 3. Give Rank a reward that changes a decision (roster; GDD §5.3, §5.4)
- **Problem:** sockets as capacity are inert ("no sockets gives the same result"), Rank 3 never binds the breach, and wounds happen 0.01 times per campaign.
- **Change:** make each rank-up a **choice from the §5.3 list that already exists**: a socket, or a slice refit from the existing reward slices (SHIELD → BULWARK or THORN), or an upgraded station card ("a GUARD that shields its Site for 2 beams"). The station-card option makes a veteran on post worth more to the raid than a rookie, so "risk the veteran on a netrun or keep it on post" becomes a real trade. Count a wound on any TAKEN Site *on a raid line the operative's station card covered*, so the wound link fires.
- **Letters:** A, K, L.
- **Sim:** yes. B1 hooks for the refit; the campaign sim for the station-card option.

### 4. Cut the double counts and conditional rules (all layers; GDD §7.4, §2.7, §4.2 jack out, §6.6 / §11.6 Intel)
- **Changes:**
  - SPREAD only spends DOSEs; drop its extra INFECTED, since lost Sites already add one;
  - fold Hold into SET;
  - one jack-out point (after layer 6), unless the layer-4 point is shown to carry more than a third of the novice lift;
  - one effect per layer per Exploit;
  - choose one Trigger reach rule for all fights, and retune the boss climax instead of conditioning reach on the Adjuster.
- **Target:** about 10 fewer concepts, and the measured bands held (okay 8-15 %, novice survival 15-40 % with jack out).
- **Letters:** L, V, K.
- **Sim:** yes for the Trigger, Hold and jack out (waves_e12b, netrun_m1); a rules check for SPREAD.

### 5. Let the network you build matter to the Tide (territory ↔ raid; GDD §3.2, §11.5 campaign growth)
- **Problem:** node types have no raid effect, so territory growth touches the raid only through path ownership. The Firewall Relay's name promises a defense it lacks.
- **Change:** give each existing node one raid-facing effect *in place of* nothing, using the existing raid verbs:
  - Firewall Relay: blocks the first beam of one type, as a fixed sentry;
  - Safehouse: its stationed card is always in hand;
  - Proxy Relay: −1 home hit on a ROUTE through it.

  Keep upgrades as the content lever.
- **Letters:** F, A, T.
- **Sim:** yes. Use the campaign_m8 raid model with node placement in the policy.

---

## 8. Unverified

- Netrun-only deaths per campaign (M8 reports deaths including failed breaches, 1.70; the split is not in the output).
- Whether the M8 rules still let a rush reach the 8-run floor, and how often (the rush was only run under M7). The floor itself holds: lt8 = 0.
- How often CAUGHT (the Bloom) kills, per tier and band. No table isolates Bloom deaths under E12 fight lengths.
- The value of the Elite defense-card option. The sim policy almost never takes it (`ncards` 0.98), so its strength is untested rather than measured weak.
- Profile unlock value (classes, home variants, nodes) across campaigns. Not simulated.
- The hunter's and the sentry shield's share of raid outcomes. Not isolated in any v2 table.
- The FLAGGED Adjuster effect after the M7 Trigger rule (§4.4 still carries the old figure).
- Breach ladder rung layout (section 6, item 21).
- In-game felt quality of the v2 UI. Playtests cover the old wheel build only. The v2 combat feel comes from one prototype shot (`D:/rc_tmp/full_game_critic/v2_r7/seed7.png`), which reads clearly but is dense.
- Raid time per raid (about 5 minutes is the GDD target; no v2 measurement).
