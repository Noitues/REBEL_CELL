VERDICT: v2 is one game, not several sharing a menu. Heat and INFECTED really do carry state from each layer into the others, and "read the printed future, commit to an exact preview" is the shared verb. But four structural gaps hold it at 34/60: the stakes chain has no retreat, stationing costs the roster nothing, there is no tier axis for combat, and one lost Site is counted three times, which turns city losses into a Bloom cliff.

## 1. Score

| Letter | Score | Ceiling | What caps it (rules / content / presentation) |
|---|---|---|---|
| L Loop clarity | 6 | 8 | **Rules and presentation.** Why each layer exists is clear. Muddied by: three things named DOSE; "Retake" and "re-take", two different runs with almost the same name; stationing that playtesters could not find (PB-SOL-1 C-10, B-07); and no per-node Heat on the map (C-01). |
| K Stakes chain | 5 | 8 | **Rules.** There is no retreat or extraction (abandoning counts as death). The roster link runs one way only. INFECTED is triple-counted. Build growth is unmeasured because the sim has no Firmware or Daemon hooks. |
| T Tension curve | 5 | 8 | **Rules first, content second.** Combat has no per-tier enemy table at all, so T2-T4 pressure comes only from the Bloom, Heat and the Tide. The Bloom goes off a cliff at T3+ under FLAGGED Heat. The novice faces a death spiral (Heat -> Bloom and elites -> deaths -> Heat). Only the tier table's content is expected to be thin. |
| V Variety without re-learning | 7 | 8 | **Rules.** Combat and the raid share foresight and preview = result. The netrun map asks for route and Bloom reading, which is related. The raid adds typing (D/N/E), which combat lacks. Measured: the third printed turn is worth almost nothing (lookahead-3 is about equal to lookahead-2), and that weakens pillar 1. |
| F Fiction fit | 6 | 8 | **Rules and content.** The Tide, the Bloom, INFECTED and the DOSE "antidote" tell one Solace story. Implant bricking and the subscription have no mechanic. The operative is the intruder, yet combat is a siege on the operative's rig (DECISIONS call 6, still unresolved). |
| A Agency across layers | 5 | 8 | **Rules.** Real trades exist: the optional layer-4 Rack (Heat vs Schematics, a Daemon and banking assets that become defense cards), Cycles spent in the run vs banked 10:1, and profile unlocks paid from campaign Schematics. Missing: raids never touch operatives, stationing is free, and nothing lets a player trade run HP for an early exit. |
| **Total** | **34 / 60** | **48** | Anchors: StS ~44, ItB ~46, XCOM 2 ~45, MT ~38, Hades ~47. |

## 2. Cold map (written from the GDD alone, before reading anything else; full copy: `cold_map.md`)
```
PROFILE  Schematics -> class / home / node unlocks; ICE ladder
 CAMPAIGN  32 Sites; win = 3 Exploits + Rank 3 operative breaches the Genome Core;
           loss = home 0 (BREACHED) or INFECTED > healthy at raid close (CITY LOST)
   HQ      nodes 20-30, rookie 15, repair 0.5x, CLEAN 10, COOL 25+5n, patch 1/pt; station on Safehouse
   NETRUN  7 layers, ~5 fights, run HP 30 carries, REST +9; the Bloom front chases (entry pace + 100/fight turn, x Heat band)
     FIGHT 6-slice tower, 3 rings, printed rotation; 4 RAM, hand 5; 4 waves + climax (~80 % of HP loss)
           soak: slice pips (this fight) vs run HP (this netrun)
     out:  Cycles (spend in run or bank 10:1), 3-card offer, stars -> typed reward, 40 % asset (unbanked)
     Heat: Elite +1, Rack +2/3/5/8, Exploit +5, death +10+tier
     death: operative, build and unbanked haul lost; completion: Rank +1 (= tier access), keep build
   TIDE    every 3 netruns / MAJOR Heat 25-50-75-100 / story / retaliation
           defense deck (8 + asset cards + station cards; INFECTED and DOSE are dead draws), hand 4-7 by Heat
           beams from the Genome Core: OK -> DOWN -> TAKEN; TAKEN -> INFECTED card
           INFECTED -> raid hand rot, Bloom start gap closer, +25 % Core HP
           clean defense -> Schematics AND +5 Heat
```
The spine: Heat (from netrun choices) -> raid pressure -> lost Sites -> INFECTED -> harder netruns and a harder breach.
The roster stake is Rank, which is tier access.

## 3. Stakes chain

| # | Link | Felt | Chosen | Sized | Evidence / verdict |
|---|---|---|---|---|---|
| 1a | Fight HP loss -> run HP | **Yes**: the run HP pips are colored for left, lost this fight and lost earlier (shots/netrun_seed9.png) | **Yes**: soak trades slice pips against run HP; Brace; the climax read | **Yes**: per normal fight, good 6.4 %, okay 10.7 %, novice 27.1 % of 30; climax about 80 % | Strongest link. The novice misses the band (27 % vs 12-25 %). |
| 1b | Run HP -> loss or retreat | Yes for loss | **No: there is no retreat.** §4.2 counts abandoning as death. At low HP the only choice is to push on. | Measured on a 5-fight path: okay 90 %, novice 15 % (REST) | **Missing link (retreat).** The census path also does not match the shipped map (see 6, C7), so survival is optimistic. |
| 1c | Death -> operative and build lost -> roster | Yes: +10+tier Heat, Rank lost, build lost | Partly: chosen only through route risk (Elite or Rack) | Heavy: +11 to +14 Heat is about half a band, plus up to 3 netruns of Rank | Sized and felt. Recruits are free when no one is alive, so the roster floor never ends a campaign by itself; the loss runs through Heat. |
| 1d | Roster size -> anything | Barely | **No**: the idle operative is always worth stationing, at no cost (§5.4, recall any time) | Station card = +1 healthy card (raises the CITY LOST margin) | **One-way.** Raids never touch operatives (§3.3), and there are no wounds or fatigue in v2. |
| 2a | Rewards and stars -> build | Yes: a star names its reward type | Yes: chasing a challenge (Trigger hits, slices) can cost HP | Unverified (placeholders) | Structure is good: the reward type is chosen per challenge. |
| 2b | Build -> later fights and netruns | Unverified | Yes: veterans keep deck, Firmware and Daemons | **Unmeasured**: the sim runs the starting deck only and has no Firmware or Daemon hook | "Netrun tiers scale to match what they carry" (§5.3) has no rule behind it. |
| 3a | Netrun -> Heat | Partly: no per-node Heat on the route map (PB-SOL-1 C-01) | **Yes**: the optional layer-4 Rack (map_generator picks one node of 2-4), Elites | Rack +2..8, Exploit +5, death +11..14 | Good. A death is the biggest Heat event, so a novice drifts upward fast (D-07: "piling on"). |
| 3b | Heat -> raid trigger and strength | Yes: "raid queued" notes | Weakly: cadence (every 3 netruns) fires regardless, and each MAJOR level fires once | Hand +1 and beams +1 by Heat; home hit 5/10/13/29/43 | Mostly a timer. A clean defense adds +5 Heat, so raid skill pushes toward the next MAJOR raid. |
| 3c | Raid -> Sites lost | Yes: exact preview per Site | Yes: sentries, responses, SACRIFICE | 0-3 Sites per raid (unverified on real numbers) | Good, and the most foresight-heavy layer after combat. |
| 3d | Sites lost -> INFECTED -> netruns | Weak: without Intel the start gap shows only as a band | No (automatic) | **Too strong at T2+**: each INFECTED card moves the start gap one entry step (scaled by Heat). See the Bloom table in 5. | **Triple-counted**: one TAKEN Site = a dead raid draw + Bloom start closer in every netrun + 25 % Genome Core HP, on top of losing the node and its station post. |
| 3e | INFECTED -> back into netruns (retake) | Yes | Yes: a retake is one fight and counts toward raid cadence | Tiny rewards, the card stays | Fine, but a retake costs a raid-cadence tick while removing no INFECTED card. |
| 4 | Schematics -> profile unlocks | Yes | **Yes**: unlocks are paid from the current campaign's Schematics (§3.4), a real trade | 30-80 vs a node at 20-30 | Good cross-campaign lever. Only nodes and home variants are live (expected). |

## 4. Cohesion answers

**One verb or many?** One verb, at three levels of fidelity. Combat prints three turns of rotation and the lineup. The
raid prints known beams plus two sealed candidates. The netrun map prints the Bloom gap (exact only with Intel). All three
end in a preview that equals the result. This is a strength, and the relearning cost is low. Two dents: (1) the raid's D/N/E
typing has no counterpart in combat, although pillar 4 says both use "typed blockers"; and (2) the measured value of
the third look-ahead turn is close to zero (lookahead-3 6.5 % vs lookahead-2 6.4 % per normal fight). The pillar says
"read three turns out", and the sim says two is enough.

**Run HP economy.** Per-fight losses are measured on R, R, E, R, REST, Rack:
- good (lookahead-2): 6.4 × 3 + 9.3 + 18.0 = about 46 % of run HP, so about 14 pips. Survives 100 %.
- okay (greedy): 10.7 × 3 + 16.1 + 26.8 = about 75 % (22.5 pips) before the REST's 9 pips. Survives 90 %. Deaths cluster at the Rack.
- novice: 27 × 3 + 28 + 30 = about 139 %. Dead by fight 4. Survives 15 % even with the REST.

So a good player survives about 5+ fights per netrun with a third of HP to spare, an okay player about 5 with
little margin, and a novice about 3-4. That fits a 15-minute, 5-fight netrun for good and okay players. It does not fit
the campaign for a novice. At 15 % survival, each death adds +11 Heat, and free rookies restart at Rank 0. PURGE (home
hit 43 of 50) arrives after about 9 deaths, so a novice campaign ends by BREACHED in about 10 netruns without ever
reaching T2. That is a coherent loss, but it is also a death spiral: Heat raises the Bloom's pace and elite frequency,
which raises the death rate. The census also understates every tier. The shipped map (rack_layers 4, 7; REST
guaranteed in layers 4-5; elites in layers 3-6) usually puts one more node, often a fight, between the REST and the
final Rack, and the census path does not. There is no retreat, so "how many fights does an okay player survive" has
only one answer: all of them, or death.

**Heat as the spine.** It reaches every layer:
- **Netrun** (source and receiver): Elite and Rack choices; the Bloom pace × 110-160 %, more elites, units pre-grown.
- **Raid:** triggers, hand size, beams, home damage and the clean reward.
- **Roster:** death Heat.
- **Campaign:** COOL, Heat-objective Sites, Proxy Relay.

Can a player ignore it? No, but only because its two effects arrive late: the 4 MAJOR raids (each fires once) and the
Bloom multiplier. Day to day, cadence raids (every 3 netruns) arrive whatever the Heat. Two weak spots:
- Heat 50's "units enter grown +1" (and ICE 7) uses a lever the E11 census measured as inert ("Elite entry growth does
  nothing measurable"), so Heat's combat effect is close to dead.
- A clean defense adds +5 Heat, which taxes raid skill.

**Raid vs netrun time.** About 0.4 raids per netrun × 5 min is about 2 min of raid per 15-min netrun, about 12 % of
time. That share is right for a consequence layer. The raid reads as a consequence of expansion: candidates follow the
paths through the most owned Sites, and assets come in as defense cards. It reads less as a consequence of the netrun
just played: most raids are cadence, and Heat crossings are one-shot. Raids never touch operatives, so the raid cannot
raise the stakes of the next netrun except through INFECTED, and that effect is too strong (next answer).

**The Bloom cliff (derived from the shipped `bloom_rules.gd` and config, `py/bloom2.py`).** Take a 6-fight shipped path
(5, 5, 5, 5 turns, REST, 5, 6) and count the DOSEs needed (+1000 each) to avoid CAUGHT:

| Case | 0 INFECTED | 2 INFECTED | 4 INFECTED |
|---|---|---|---|
| T1, COOL | 0 | 0 | 0 |
| T2, FLAGGED | 0 | 1 | 2 |
| T3, FLAGGED | 0 (441 left) | 2 | 3 |
| T3, HUNTED | 1 | 3 | 5 |
| T4, HUNTED | 2 | 4 | 6 |

At T1 COOL, a fight node costs the front exactly the 1000 the operative advances, so the Bloom is inert there. GDD
§11.4 targets an average campaign peak of Heat 85-90 (HUNTED), exactly when T3 and T4 netruns happen, and there the
Bloom alone decides the netrun. It becomes a Cycles tax paid at the one Mainframe. Whether a Mainframe sells several DOSEs is unverified.

**Internal consistency.** See 6.

**Fiction fit.** Solace is tight: the Bloom is its virus chasing the operative, lost districts become INFECTED cards in
the defense deck, a DOSE is a stolen antidote sample, and the Genome Core grows stronger with the infection. Two gaps
remain:
- The pitch's hook, implants bricked for missed payments, has no mechanic. No layer prices anything as a subscription
  or a leash.
- The fight framing is inverted. The operative jacks in as the intruder, but combat is a siege defense of the rig
  against incoming ICE.

Both are fixable in rules or text, without content volume.

**Onboarding load (concepts to hold):**

| Layer | Concepts | Count |
|---|---|---|
| Combat | tower, slices, slice HP, 4 slice abilities, rings, sectors, width, shared rotation, lineup and climax, 5 kinds, 3 defenses, growth, wounds, jam, wear, Adjuster (cycle, ward, strike), RAM, hand, 11 cards, Trigger path, refund, Brace, soak, Firewall, run HP, stars | about 30 |
| Netrun | node types, Bloom (gap, 4 bands, two paces, Heat multiplier, INFECTED offset, DOSE, 3 keys), Cycles, banked vs unbanked, Firmware, Daemons, REWIRE, WORKSHOP, removal | about 18 |
| Campaign | Site tiers, 7 node types, reach, 3 Site states, Schematics, Heat (meter, 5 bands, MINOR, MAJOR, ongoing), Rank as tier access, stationing, recruits, 3 Exploits and keys, objective Sites, locked links, retake, re-take, patrol, COOL, CLEAN, patch, repair, unlocks | about 24 |
| Raid | D/N/E, ROUTE/STREET, known beams, sealed A/B, hunter, verbs, sentries, sentry shield, ghost and kit, 7 responses, SACRIFICE, DECAY, spread, unguarded fall, INFECTED, DOSE, 4 outcome tiers, CITY LOST | about 22 |
| **Total** | | **about 94** |

Merge or cut:
1. **DOSE** means three things: a Bloom pushback bought at a Mainframe, a dead-draw Tide card that cancels spread at DECAY, and a star reward. Make it one object.
2. **"Retake" vs "re-take"** are two different runs. "Retake" gets Rank in one place and "no Rank check" in another (§4.2). Use one word.
3. **DECAY vs the unguarded fall** are two rules for "DOWN becomes TAKEN". Keep one.
4. **The 7 responses:** REDEPLOY, DEPLOY and DIVERT are all SHIFT verbs. Merge them.
5. **The Bloom's two paces:** fold them into one "per fight turn" pace plus a flat entry cost.

**Levers:**

| Lever | Written | Wired | Sized | Verdict |
|---|---|---|---|---|
| Tier scaling (combat) | §11.5 table | **No**: the sim has no tier input; the scaling knobs (E_STEPS, E_WU/E_WMAX, E_CU, growth) exist but nothing maps them to a tier | — | **Missing in the rules.** Rewards scale × 1.7^(t−1), and enemies do not scale. |
| Tier scaling (Heat and ICE "pre-grown +1") | §4.4, §11.8 | Config still holds "rm_major_resistance" (v0.9) | **Measured inert** | **Dead lever.** Replace it with a lever the census shows moves HP, such as climax size or the step mix. |
| Rank | §5.3 lists 5 levers | Schema `rank_reward_data.gd` has only max_netrun_tier, inner_ring, hub_upgrade, ring_segment_options, station_bonus_multiplier (wheel-shaped) | — | **Written, not wired.** The port must add Firmware-socket, slice-refit, HP-pip, passive and station-card fields. |
| Build diversity | §6.4 | Tower layout, slice kinds and cards: yes (sim). Firmware and Daemon hooks: **no** (sim). | Unmeasured | **Half wired.** Daemons are "run-wide rules on Waves hooks" with no hook points defined in the sim. |
| Campaign growth | §11.5 | Node types, the defense deck and unlocks: yes | Node upgrades are a sink with no effect (§3.2, §11.5) | **Dead lever**: a Schematics sink that buys nothing is a trap. |

## 5. Numbers checked against their sources

| # | Number | GDD | Source | Result |
|---|---|---|---|---|
| 1 | Census per fight and survival (6.5/5.6, 6.4, 10.7, 27.1 %; Elite and Rack; 100/100/90/15 %) | §2.10 | census.md | PASS |
| 2 | REST heal 30 % | §2.10, §4.2 | config `rest_heal_pct = 35` | FAIL (known; replaced at the port) |
| 3 | Home hit damage 5/10/13/29/43 | §7.3 | config `solace_tide_home_hit_damage_by_band` | PASS |
| 4 | Clean defense 8/8/12/18/25 Schematics, +5 Heat | §7.3 | `solace_tide_rules.gd:792-793` (band − 1 clamp over 8, 12, 18, 25), `clean_defense_heat = 5` | PASS |
| 5 | Hand 4, +1 at 25/50/75; beams +1 at 75 and 100; 2 sentries; ghost 2, +5; response +2 | §7.2 | config | PASS |
| 6 | DOSE card every 4th netrun | §7.4 | `netrun_closed` (n % 4); INTEGRATION_DECISION says every 2nd | PASS vs code; the integration doc is stale |
| 7 | Known beams are ROUTEs in the first 4 raids | §7.2 | config early_raids 4 at 100 %; INTEGRATION_DECISION says 60 % in raids 1-3 | PASS vs code; doc stale |
| 8 | Bloom gaps 4000/3500/3000/2500, pace 500-700, 100 per turn, Heat 100-160 % | §4.3 | `campaign_config_data.gd:271-295` | PASS |
| 9 | Heat 50: units enter grown +1 | §4.4 | config ht_50 = `rm_major_resistance` | FAIL (pending port; and the lever is inert) |
| 10 | Raids per campaign: about 7 average at about 0.4 per netrun over about 24 runs | §11.7 | arithmetic: 24 × 0.4 = 9.6; cadence alone gives 8 | FAIL |
| 11 | "Fast 5-run path" | §11.4 | §4.1 minimum winning path 8 runs (**locked**), §11.7 fast = 8 | FAIL |
| 12 | Death Heat 10 + tier; Rack Heat 2/3/5/8; retaliation at Heat 50 | §4.2, §11.4, §7.1 | config | PASS |
| 13 | Netrun = Router, Router, Elite, Router, REST, Rack | §2.10 | map_generator: one Rack among the layer-4 nodes (optional), final Rack layer 7, REST in layers 4-5, elites in layers 3-6 | FAIL (shape; see C7) |
| 14 | Sim selftest | §2 | `python sim.py --selftest` | PASS ("problems: none") |

## 6. Contradictions

| # | Where | Sources | Which should win |
|---|---|---|---|
| C1 | Climax composition | §2.3 (normal climax = Payload + 1, width ≤ 4) vs Appendix A.2 ("The climax is a Payload plus 2 units, or a single Ring 30 %") | §2.3. A.2 describes the Elite climax and should say so. |
| C2 | The Adjuster's presence | §2.5 "optional boss", §2.10 "can appear in any of them" vs E11 rules.md "The Adjuster is in every fight as before" | Decide. The census measured every-fight, so either the GDD says "every fight" or the census is re-run with a frequency. |
| C3 | Fast path length | §11.4 "a fast 5-run path" vs §4.1 locked 8 runs and §11.7 8 runs | §4.1 (locked). Restate the §11.4 Heat target for 8 runs. |
| C4 | Raids per campaign | §11.7 "about 7 on average" vs its own 0.4 per netrun × 24 = 9.6 and cadence ≥ 8 | Recompute from the campaign simulator; most likely 9-10. |
| C5 | When a raid lands | §4.4 "queued when the netrun closes" and `netrun_closed` vs §7.1 "a raid can interrupt a netrun at its next map return" | The code (queue at close). Drop the interrupt sentence or say when it applies. |
| C6 | Rank from retakes | §4.2 "Rank +1 for … re-takes" vs §4.2 "Retake … no Rank check", two different runs with near-identical names | Rename one (for example "reclaim" for a TAKEN Site). |
| C7 | Census path vs shipped map | §2.10 reference netrun (5 fights, REST directly before the Rack) vs map_generator (optional layer-4 Rack, REST in layers 4-5, a layer-6 node before the final Rack) and DECISIONS 2026-10-29 item 8 | The map. Re-run the census on generated paths. |
| C8 | Heat 50 modifier | §4.4 "grown +1" vs config `rm_major_resistance`; and the census says entry growth is inert | Neither: replace the lever (change 2). |
| C9 | REST heal | §2.10 30 % vs config 35 % | The GDD (already logged). |
| C10 | MINOR elite complication | §4.4 "+25 % elite frequency" vs config event text "An extra elite patrols the next netrun" | Unverified which the code applies. Make the GDD say what the code does. |
| C11 | Pillar 4 "typed blockers" in combat | §1.2 vs §2 (combat blockers are not typed; only the raid has D/N/E) | Reword the pillar, or give the raid typing a combat echo. |
| C12 | Pillar 1 "read three turns out" | §1.2 vs census (lookahead-3 ≈ lookahead-2) and §13.5 | The pillar; the rules must make turn 3 matter (change 5). |
| C13 | "Netrun tiers scale to match what they carry" | §5.3 vs §4.1 and §5.3 (tier = Site tier, gated by Rank) | Define it or cut it. As written, it contradicts Site tiers. |
| C14 | Raid design status | INTEGRATION_DECISION misses ("skilled player never loses at 12 netruns", measured at home = 3 pips) vs shipped home 50 and damage 5-43 | The re-measure the doc itself asks for (Phase 1). Still not cited in the GDD. |
| C15 | Prices line | §11.2 "All prices × ICE 4" | Garbled: presumably "ICE 1-4: prices +10 %" (§11.8). |
| C16 | Prototype reference | §2 names `waves_e11/play.py` as the prototype | `play.py --shot` fails on game-v2: it imports `docs/design/v2/_common_K/gfx.py`, which is not on the branch (FileNotFoundError). Commit `_common_K` or vendor it. |

## 7. The 5 changes that would most raise the score (ranked)

1. **Extraction at the layer-4 Rack.**
   - **Layer:** netrun. **Section:** §4.2 Death / Completion.
   - **Rule:** after capturing the layer-4 Rack, the operative may jack out. They keep their build and the banked haul, earn no Site clear and no Rank, and the Bloom resets.
   - **Effect:** run HP becomes a push-your-luck decision instead of all-or-death, and the missing retreat link appears.
   - **Raises:** K, A, T. **Sim:** yes (tuning/netrun.py with an HP-threshold extract policy; measure survival and Rank pace per tier).
2. **Count a lost Site once in the netrun, and retune the Bloom to the Waves fight.**
   - **Layer:** netrun and raid. **Sections:** §4.3, §7.4.
   - **Rule:** INFECTED offsets the start gap by a capped total (for example at most 2 entry steps), or the offset applies only to runs on Sites adjacent to infected ones. Set the turn pace so that HUNTED at T3 needs at most one DOSE.
   - **Effect:** removes the cliff in the table in section 4 and the triple-count.
   - **Raises:** T, K. **Sim:** yes (`py/bloom2.py` style over generated maps; the campaign_simulator for the CITY LOST timing).
3. **A per-tier combat table, using only levers the census shows move HP, and a census on generated map paths.**
   - **Layer:** combat and netrun. **Sections:** §2.10, §11.5, §4.4.
   - **Rule:** T1-T4 each pull named knobs (climax units and width, the step mix, waves per lineup). Heat 50 and ICE 7 switch from the inert "grown +1" to one of those knobs.
   - **Effect:** gives the tension curve a combat axis, and the Heat lever starts working.
   - **Raises:** T, K, L. **Sim:** yes (netrun.py with an E_TIER knob; the per-tier band targets).
4. **Make the raid touch the roster.**
   - **Layer:** campaign and raid. **Sections:** §5.4, §3.3, §5.3.
   - **Rule:** a stationed operative cannot run the next netrun and earns Rank on a clean defense of their Site. If their Site goes TAKEN, they are wounded for one netrun.
   - **Effect:** stationing becomes a choice and the roster link runs both ways, through the existing station card and rank-upgrade lever. No new currency.
   - **Raises:** A, K, F. **Sim:** partly (the campaign simulator: Rank pace, raid outcomes with and without stationing).
5. **Make the third printed turn matter.**
   - **Layer:** combat. **Sections:** §2.1, §13.5.
   - **Rule:** for example, ring +2's sectors are known but its step is printed only at T+2, or the climax's sector shows only when it enters ring +2 while its width and kind show earlier.
   - **Effect:** "read three turns out" becomes true and the skill ceiling opens.
   - **Raises:** V, T. **Sim:** yes (the lookahead-3 vs lookahead-2 gap per normal fight; target ≥ 2 pp).

None adds a layer, a currency or content volume. Change 4 reuses the station card and the §5.3 rank levers.

## 8. Unverified
- The raid oracle numbers (skilled loss, response-decides, HOME hit rate) at the real home 50 and damage 5-43. Not re-measured anywhere I could find.
- The Heat targets (peak 85-90 at ICE 5; crossing 50 on the fast path). Not simulated here.
- Whether a Mainframe sells more than one DOSE per visit, and its price × tier or ICE.
- Combat power at T2-T4 and with a grown build (no tier input, no Firmware or Daemon hooks in the sim).
- Whether the shipped code ever lets a raid interrupt a netrun (C5).
- Which elite complication the MINOR levels apply in code (C10).
- The effect of §13.6 "asset cards stay in the deck after the asset is deployed".
- Board screenshots: I could not generate my own (C16). I used the committed `waves_e11/shots/netrun_seed9.png`. One observation from it: "44 of 160 lines take 0 HP" on an Elite turn 3.
- The Bloom table assumes 5-turn fights, a 6-turn final Rack, and REST and non-fight nodes costing only entry pace. The model matches `bloom_rules.gd` (enter / end_fight) but does not simulate path choice.

Scratch: `D:/rc_tmp/full_game_critic/v2_r1/` (`cold_map.md`, `py/bloom.py`, `py/bloom2.py`, `selftest.txt`, `shot.txt`).
