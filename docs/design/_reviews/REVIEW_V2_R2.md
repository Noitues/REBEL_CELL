VERDICT: One game in intent and mostly in vocabulary (everything is a printed threat you answer before you commit), but the stakes chain still has its risk and its decisions in different places: deaths pile up at the final Rack while the only exit is at the layer-4 Rack, Heat only goes up (even when you win a raid), INFECTED barely touches a netrun before T3, and the build and rank levers that are meant to close a 31-41 % tier step are written but have no hooks in any sim. 35/60, ceiling 48.

Round v2_r2 · fresh full-game critic · read on game-v2 @ f1ecde7c (checkout `D:/Godot/rebel_cell/.claude/worktrees/rebel-cell-combat-critic-91c106`) · no earlier review opened · no sims run (CPU shared); arithmetic checks were done by hand against the docs and the code.

---

## 2. Scores (1-10; 7 = a good shipped game)

| Letter | Score | Why | Ceiling | What caps it (rules / content / presentation) |
|---|---|---|---|---|
| **L** Loop clarity | 6 | Each layer has a job you can name: the netrun earns Sites, Exploits, Schematics and Rank; the raid costs Sites; Heat ties them together. But the player has to hold four separate clocks (run HP, the Bloom gap, Heat, the raid cadence) plus two loss counters (home integrity, INFECTED against healthy cards). The "every 3 netruns" raid is a timer, not a consequence. | 8 | **Rules**: merging clocks (§4.3 Bloom vs Heat, the cadence vs Heat crossings) and DOWN/DECAY/unguarded fall. Presentation does the rest. |
| **K** Stakes chain | 5 | Run HP carry-over is felt and sized (30 pips, REST 9, final Rack 6.5-8.9 pips). Other links are weak, one-way or unwired: INFECTED to netrun is at most 400 of a 5000 gap and needs 0 DOSEs at T1-T2; reward to build is unmeasured (no hooks); rank only opens tiers; raid to roster (v2 rule) is not in the code. | 8 | **Rules** (hooks, the jack-out point, INFECTED meaning). The build's size is content (expected). |
| **T** Tension curve | 5 | For a good player, T1 combat is close to solved: 28-38 % of normal fights end at 0 HP, and best ≈ good. Survival is then a final-Rack lottery: 85-90 % of good and okay deaths happen there. Heat is a one-way ratchet: death +11, a clean defense +5, Heat 50 makes fights harder. For weaker players that is a slow death spiral. The T3-T4 curve rests on a build the sim cannot model. | 8 | **Rules** (Heat direction, risk point, E12). How far the build closes the tier steps is content (expected; the hooks are not). |
| **V** Variety without re-learning | 7 | A real strength. Combat reads printed rings and steps; the netrun map reads node kinds, the Adjuster flag and the Bloom gap; the raid reads printed lines and an exact forecast. It is one verb (read the print, place the answer) on three boards. Two costs: the raid's D/N/E line types and 7 responses are new grammar, and combat's third printed turn is worth nothing in E11 (forecast value 16 %). | 8 | **Rules** (E12 third turn; merging the SHIFT verbs). |
| **F** Fiction fit | 6 | The Bloom as a chasing virus, lost districts as INFECTED cards in your own deck, DOSE as a stolen antidote and a Genome Core that grows with infection all tell one Solace story through mechanics. Implant bricking, Solace's defining evil, is told but not played (§13.11). D/N/E line types have no fiction. The cell's own operatives never meet a leash. | 8 | **Presentation** and naming, mostly (see change 3 and the fiction answer). |
| **A** Agency across layers | 6 | There are real cross-layer trades: station vs run (raid safety and slow Rank vs Cycles, build and Rank), carry a DOSE vs keep it home, profile unlock vs campaign spend, elite routes for +1 Heat, ghost +5 Heat, SACRIFICE a Site to shield home. But carrying a DOSE is pointless at T1-T2 (0 needed), jack out sits before the risk instead of at it, and winning a raid cleanly costs Heat. | 8 | **Rules**. |
| **Total** | **35 / 60** | Anchors: StS 44, ItB 46, XCOM 2 45, Monster Train 38, Hades 47. | **48** | Every cap above is rules or presentation except the build's size, which is a content cap and expected in the vertical. |

---

## 3. Cold map (written after one cold read of GDD v2, before the sims and code)

```
PROFILE ── unlocks (classes 60-80, homes 40-80, nodes 30) paid from the CURRENT campaign's Schematics; ICE records
   │
CAMPAIGN (Solace, City Grid 32 Sites, home 50 integrity, 2 Breaker rookies, 20 Schematics)
   │  HQ: recruit 15 · station on a Safehouse (on post until the next raid) · install/upgrade/repair nodes · CLEAN 10 · COOL 25+
   │  pick Site (tier ≤ Rank+1) + operative
   │
   ├─► NETRUN (~15 min, 7 layers, 4.6-6.8 fights)  ── run HP 30 carries; REST +9; Bloom chases (gap 5000 → 0 = CAUGHT)
   │       fights: Shifting Waves (6-slice tower, 3 rings, printed shared rotation, 4-wave lineup → climax; Adjuster 1/3 Routers,
   │               every Elite and Rack; 5-card hand, 4 RAM; Trigger/Brace/soak; stars → reward types)
   │       rewards: Cycles (→ Schematics 10:1 at the end), card picks, assets (banked at a Rack), Firmware, Daemons, slices, DOSE
   │       L4 Rack: Schematics + Daemon + JACK OUT option │ L7 Rack: objective (Site cleared / Exploit)
   │       outcome: complete (Rank +1, Site claimable, Heat +Rack +Exploit) │ jack out (keep banked, no clear, no Rank)
   │                 │ death (operative lost + everything unbanked, Heat +10+tier)
   │
   ├─► HEAT 0-100 (one meter): MINOR 10s = next-map complications; MAJOR 25/50/75/100 = queue a raid; 50 = Adjuster 2/3 Routers;
   │       scales the Bloom pace, Tide hand/beams/home damage
   │
   └─► INFECTED TIDE RAID (~5 min, every 3 netruns or on a MAJOR crossing; at HQ)
           DECAY (DOWN→TAKEN, spread, ≤2 DOSE cures) → lines from the Genome Core (known beams, sealed A/B, hunter)
           → hand 4-7 from the defense deck → place ≤2 sentries (+ ghost) → 1 response → exact resolve
           → OK→DOWN→TAKEN; TAKEN adds INFECTED (dead card; Bloom start -200, cap 2; Genome Core +25 % HP each)
           → close: unguarded DOWN falls; clean defense = Schematics + 5 Heat + Rank to on-post operatives
   Win: 3 Exploits (T2 Sites) + a Rank 3 operative breach the Genome Core (HQ ladder).
   Loss: home 0 (BREACHED) or INFECTED > healthy cards at a raid close (CITY LOST). Operative loss is a stake, not a loss.
```

Cold impression: the loop is legible as "run to take ground, defend the ground you took". What I could not answer from the GDD alone: what the player gains from the build per tier, why a clean defense raises Heat, and what INFECTED does to a T1 netrun (answer, from bloom_n1: nothing).

---

## 4. Stakes chain (one row per link)

Legend: **Y** yes, **~** partly, **N** no. "Sized" = moves an outcome without drowning the rest.

| # | Link | Felt | Chosen | Sized | Evidence | Mark |
|---|---|---|---|---|---|---|
| 1a | Fight HP loss → run HP | Y | Y (soak trades run HP for slice abilities, §2.8) | Y | N1 pools, T1 % of 30: good Router 7.6 %, okay 9.6 %, novice 22.3 %; Elite 10.6 / 16.9 / 32.8 %; Rack 21.8 / 29.5 / 56.8 % | sound |
| 1b | Run HP across the netrun → death | Y | ~ | **N (concentrated)** | 85-90 % of good and okay deaths are at the final Rack (N1 task 1). HP on arrival: good 17.6, okay 21.0. The final Rack's Adjuster is the largest single HP source (greedy Rack 8.85 pips with it, 3.20 without). Good and okay survive at the same rate (84 %), so skill buys route greed, not survival. | lottery at one node |
| 1c | Low HP → retreat (jack out) | ~ | ~ | **N (misplaced)** | Jack out exists only at the L4 Rack (§4.2). At X = 9 it adds +1 point for good and okay (83.5 → 84.6 %) and +12 for the novice. The risk sits at L7, three layers later, with nothing printed about it at L4. | decision before the risk |
| 1d | Death → operative lost → roster | Y | ~ | ~ | Free recruits when no one is alive (§5.4) floor the roster. The real roster stake is tier access (§5.3: a veteran's death loses T2-T4 access). With rank levers unwired, a veteran is just a key plus a deck. | half-wired |
| 1e | Death → Heat | Y (Heat cost shown up front: PB-SOL-1 §6) | ~ | **Y, maybe too big** | +10 + tier per death. A novice at 11 % survival adds ~11 Heat per run with no progress, so the third death crosses 25 and queues a raid (PB-SOL-1 D-07: "piling on"). | feeds a spiral (see T) |
| 2a | Fight rewards, stars → build | ~ | Y (star reward types §2.11; card picks) | **unmeasured** | The Waves sim has no Firmware, Daemon or rank hooks (§13.10, N1 README). | dead in the sim |
| 2b | Build → later fights / tiers | N | — | **unmeasured** | Tier steps with the starting deck: ×1.31, ×1.41, ×1.36; greedy survival 84 → 80 → 61 → 36 %. "The build is expected to close them" (§11.5) is not modeled. | missing lever wiring |
| 2c | Rank → power | N | — | N | §5.3 rank levers are listed; `rank_reward_data.gd` is still wheel-shaped (§13.10). Rank = tier access only. | dead lever (written, not wired) |
| 3a | Netrun → Heat | Y | Y (elite routes +1, Rack Heat by tier, Exploit +5, Heat objectives −5/−8) | Y | §11.4 vs config: rack_heat 2/3/5/8, exploit_heat 5, elite_heat 1, death 10+tier: all PASS | sound |
| 3b | Heat → raid trigger | Y | ~ | ~ | MAJOR crossings queue a raid (code `add_heat` / `sweep_crossings`). Heat gained **inside** a raid (clean +5, ghost +5, response +2) fires at the next netrun's close, so a clean defense at Heat 21-24 queues the next raid. | **double-counted against skill** |
| 3c | Cadence → raid | Y | N | Y | Every 3 netruns regardless of play (§7.1; config `solace_tide_raid_every = 3`) | timer, not consequence |
| 3d | Raid → Sites lost → INFECTED | Y | Y (sentries, response, SACRIFICE) | Y | Exact forecast (locked); TAKEN adds INFECTED; DECAY spread at 2+ lost | sound |
| 3e | INFECTED → netruns | **N at T1-T2** | ~ (DOSE carry) | **N** | Start gap −200 per card, cap 2 (§4.3). bloom_n1: T1 COOL needs 0 / 0 / 0 DOSEs at 0 / 2 / 4 INFECTED; T2 FLAGGED 0.04 / 0.14 / 0.14. It only bites at T3 HUNTED (0.44 → 0.84). | near-silent one-way |
| 3f | INFECTED → breach | ~ | ~ | **uncapped** | +25 % Genome Core HP per INFECTED card (§7.4, §11.6), with no cap. The Bloom side caps at 2 cards "so it cannot cliff"; the breach side can cliff. | inconsistent sizing |
| 3g | Raid → roster | ~ (GDD only) | Y (station vs run) | ? | v2 rules (on post until the raid, clean defense +1 Rank, wounded) are not in the code: `CampaignRules.station` recalls freely; no rank or wound path | GDD ahead of code |
| 3h | DOSE ↔ city vs operative | ~ | Y on paper | **N (price)** | One object (§4.3, §7.4), but a Mainframe DOSE costs 15 Cycles (= 1.5 Schematics at 10:1) and cures one INFECTED at DECAY, while CLEAN costs 10 Schematics (≈ 6.7× more). Carrying is useless at T1-T2. The code still has two objects (BloomState.doses_held vs Tide DOSE cards). | mis-sized, unported |
| 4a | Schematics → profile unlocks | ~ | **Y (good)** | ? | Unlocks are paid from the current campaign's Schematics (§3.4), so spending on the future trades against this city. Size unverified. | sound in shape |
| 4b | Profile / ICE → next campaign | ~ | Y | ? | ICE ladder §11.8 pulls the same levers as Heat (one language). ICE 5/10/14/15/19/20 reserved; Heat 75 and ICE 5/14/19 inert for the Tide (§13.6). | partly dead |

**Number checks (≥ 5 required):**

| # | Claim (section) | Source | Result |
|---|---|---|---|
| 1 | Clean defense Schematics 8/8/12/18/25 by band (§7.3) | `close()` indexes `raid_schematics_by_tier[max(0, band−1)]` = [8,12,18,25] | **PASS** |
| 2 | Home damage 5/10/13/29, PURGE 43; story raid ≥ 13 (§7.3) | config `solace_tide_home_hit_damage_by_band`, `solace_tide_story_band = 2`, `home_damage()` | **PASS** |
| 3 | Hand 4 +1 at 25/50/75; known beams 1 +1 at 75 and 100; first 4 raids ROUTE (§7.2) | config hand/beam keys, `early_raids 4`, `early_route_pct 100`, `known_route_pct 0` | **PASS** |
| 4 | DOSE after every 4th closed netrun (§7.4) | config `solace_tide_dose_every = 4`; code counts `runs_completed + deaths` | **PASS** (INTEGRATION_DECISION's "every 2nd" is stale) |
| 5 | Death Heat 10 + tier, Rack Heat 2/3/5/8, Exploit +5 (§11.4) | config `death_heat_base 10`, `rack_heat_by_tier`, `exploit_heat 5` | **PASS** |
| 6 | REST heals 30 % = 9 (§2.10, §4.2) | config `rest_heal_pct = 35` | **FAIL** (logged as a port item) |
| 7 | Bloom start 5000/4750/4500/3750, entry 400, turn 210, Heat 100-130 %, INFECTED 200 capped at 2 (§4.3) | config defaults 4000/3500/3000/2500, per-tier 500-700, 100, 100-160 %; `bloom_start_gap()` = gap − INFECTED × entry pace × 100 %, uncapped | **FAIL** (GDD ahead of code; port pending) |
| 8 | Bloom typical path T1 COOL min gap 2900; T3 HUNTED 580 (bloom_n1 tables) | by hand: per normal fight 1000−400−4.8×210 = −408; REST +600; Rack −660 → 5000−2040+600−660 = 2900. T3 HUNTED: −690×5 + 520 − 992 = −3922 → 578 | **PASS** |
| 9 | Novice Rack fight 30 % of run HP (§2.10 table) | N1 pool: novice R = 17.05 pips = **56.8 %** (n 40); E11's 30.3 % is n = 13 survivors (survivor bias) | **FAIL**: the GDD understates the novice's final Rack by about 2× |
| 10 | Greedy normal fight 2.87 pips = 9.6 % (§2.10, §11.5) | N1 task 4, T1 greedy 2.87 (9.6 %) | **PASS** |
| 11 | Good / okay / novice survival 84 / 84 / 11 %, novice 23 % with jack out (§2.10) | N1: 83.5 / 84.3 / 11.0; novice X = 9: 23.0 | **PASS** |
| 12 | Heat 50 = Adjuster in 2 of 3 Routers (§4.4) | config `ht_50` event text: "every enemy gains +1 resistance" | **FAIL** (player-facing text is v0.9) |

---

## 5. Cohesion questions

### One verb or many?
Mostly one verb. Combat prints where every unit lands three steps out and asks you to sequence an answer. The netrun map prints node kinds and the Adjuster flag, and the Bloom prints its gap. The raid prints lines and the exact Site outcome before you commit. The campaign map prints Heat costs ("FLATLINE: HEAT +N"). Pillar 4 ("one way of reading") holds. Two places break it:
- **Combat's third printed turn adds nothing** (§13.5). In E11 every answer stays open until the last turn, so lookahead-3 ≈ lookahead-2 (6.5 % vs 6.4 %) and forecast value is 16 %. Pillar 1 claims "reading three turns out"; the measurements say two is enough. E12 is the right lever and is already running.
- **The raid adds its own grammar**: D/N/E line types, ROUTE vs STREET, sealed A/B with a corporate lean, a hunter, a ghost with kit charges and 7 responses, three of them SHIFT verbs. The reading habit carries over; the vocabulary does not. That is a re-learning cost of about 20 concepts for about 10 % of play time.
- **The netrun map asks the least foresight where it matters most**: the final Rack's lineup is not printed when you choose to push or jack out at L4.

### Run HP economy
With the N1 T1 pools, a REST (+9) and 30 HP, the budget is 39 pips:
- **Good** (2.27 / normal, 3.17 / Elite, 6.53 / Rack): about 17 normal fights' worth. The path takes 6.2 fights and arrives at the final Rack with 17.6 HP. Survival is 84 %, and almost every death is at the final Rack.
- **Okay** (2.87 / 5.08 / 8.85): about 13.6 normal fights' worth. 5.4 fights, 21.0 HP at the final Rack, 84 % survival.
- **Novice** (6.7 / 9.85 / 17.05): about 5.8 normal fights' worth. **The final Rack alone costs 57 % of run HP**, so a novice who fights 3 Routers first cannot afford it. Survival is 11 %, or 23 % with jack out.

Fit with the ~15-minute netrun: yes (4.8-turn fights, about 5-6 fights). Fit with death and retreat: **no**. Retreat sits at L4 while 85-90 % of deaths happen at L7. Good and okay players survive at the same rate because the route chooser spends the good player's margin on greed. That is defensible as a choice, but it means skill shows up as loot, not as survival. Fit with the roster: free recruits floor the roster, so the novice never runs out of bodies. They run out of Heat headroom instead (third death crosses 25, fifth about 50, PURGE at about 9). The real cost of a death is Heat plus tier access, and tier access only matters once rank levers make veterans special.

### Heat as the spine
Heat touches every layer: netrun map complications (MINOR), combat (Heat 50 Adjuster lever, +11-18 % per normal fight), the Bloom pace (100-130 %), raid frequency (MAJOR crossings), raid strength (hand, beams, home damage), and HQ (COOL, Proxy Relay). So it is a spine. Two problems:
1. **It is a ratchet.** Every skill outcome adds Heat (a clean defense +5, a Rack capture, an Exploit). Sinks are few and fixed: 4 objective Sites, COOL at a rising price, Proxy Relay, Scrubber. Death adds the most (11-14). A good player cannot steer Heat by playing better, only by spending Schematics or picking objective Sites.
2. **Winning a raid can queue the next raid**: Heat gained in a raid fires the crossing at the next netrun close (`sweep_crossings`).

Can a player ignore it? A good player largely can until 50: the Bloom needs 0 DOSEs at T1-T2 even at FLAGGED, and Heat 50 adds only +3 % per fight for lookahead-2 (2.27 → 2.33). Heat bites the weak player hardest, which is the wrong way round for a skill spine.

### Raid versus netrun time
At ~5 minutes per raid against ~45 minutes of netruns between cadence raids, the raid is about 10 % of play time. That is right for a consequence layer. But half the raids come from the 3-netrun timer, not from what the player did, and the oracle notes (INTEGRATION_DECISION) say a skilled player never loses at 12 netruns. Those numbers predate home 50 and damage 5-43 and still need the Phase 1 re-measure (§13.9). The v2 roster rules (station on post, clean-defense Rank, wounds) are the strongest new link, because they make the raid cost a netrun slot. Today they exist only in the GDD.

So the raid reads as a consequence when Heat-triggered and as an interruption when cadence-triggered. Player voice (PB-SOL-1 D-07, C-10) supports both: "a raid arrived before I understood the basics", and players could not find where stationing happens.

### Internal consistency
See section 6.

### Fiction fit
Strong where the corporation acts: the virus front chases you, lost districts infect your own deck, the antidote is stolen, the Core grows with infection. The operative-as-intruder-defending-a-foothold framing (§1.1) works.

Weak where Solace's defining cruelty should land: **implant bricking never touches the player**. There is a cheap, structure-only fit already sitting in the rules. A Jammer disables a slice for a turn and a broken slice "loses its ability for the rest of the fight": that is exactly a bricked implant. The rig is the operative's implants. Naming Jam/broken as BRICKED, and INFECTED as a leash, would make the fiction played without a new mechanic.

D/N/E line types have no fiction at all. Name collisions also blur the story: CACHE is a slice and a node, DECOY a slice and an asset, Firewall a card and a node, SHIELD a slice and a defense type, Ring a unit and a board ring.

### Onboarding load (concepts a new player must hold)
| Layer | Count | Concepts |
|---|---|---|
| Combat | ~30 | tower, 6 slices, slice HP 3 states, 4 abilities, 3 rings, sectors, unit width, shared printed step, lineup/climax, 5 unit kinds, 4 defense kinds (plain/shield/armor/ward), growth, wound rule, jam, worm wear, Adjuster cycle/range/strike/ward, RAM, hand/draw, 11 cards, Trigger path + consume + refund, Brace, soak, chip, block, Firewall, run HP, stars |
| Netrun | ~15 | layers, 8 node kinds, Cycles, unbanked/banked assets, Rack capture, Bloom gap, 4 bands, pace, DOSE, jack out, death, Adjuster flag |
| Campaign | ~20 | Grid, Sites, tiers, Rank gate, claim reach, 6 node kinds + upgrades, OK/DOWN/TAKEN, Schematics, Heat 5 bands, MINOR ×2 kinds, MAJOR, ongoing mods, 3 Exploit keys, breach ladder, roster, station/on post/wounded, recruit, profile, ICE |
| Raid | ~22 | ROUTE/STREET, D/N/E, known/sealed A/B/hunter, defense deck, hand, sentries, ghost + kit charges, 7 responses, SACRIFICE, DECAY, spread, unguarded fall, INFECTED, DOSE, CITY LOST, BREACHED, 4 outcome tiers, clean defense, HQ step |
| **Total** | **~87** | |

Merge or cut:
- DECAY + unguarded fall + the DOWN window: with the unguarded fall, DOWN survives only on a sentried Site, so make it one rule.
- REDEPLOY / DEPLOY / DIVERT: all SHIFT verbs; make them one SHIFT response with a target.
- MINOR "extra Elite" (20/40/70/90) and Heat 25's "elites more frequent": the same lever twice.
- The ghost's kit charges: a second limited resource beside Heat.
- DAMAGED / SITES LOST / HOLDS / EVADED (the code's tier): the player needs "clean or not".
- Ward vs armor on the Adjuster.
- The name collisions above.

### Levers
| Lever | Written | Wired to a rule | Sized for content | Verdict |
|---|---|---|---|---|
| Tier scaling | Y (§11.5 table) | Y (N1 `E_TIER`) | ~ steps 31-41 % (target 20-30); step mix, unit hit and climax width measured **inert**; unit HP untested | live but coarse; finer step levers missing |
| Heat / ICE difficulty | Y | Y (Heat 50 = Adjuster 2/3, measured) | Y | live; Heat 75 and ICE 5/14/19 inert for the Tide (§13.6): dead |
| Rank / veteran growth | Y (§5.3 list) | **N** (rank_reward_data wheel-shaped; no sim hook) | N | **dead lever** |
| Build: slices, Firmware, Daemons | Y (§6.4) | **N in the sim** (no hook points); WORKSHOP slices exist as content names | N | **dead in measurement**: the T curve depends on it |
| Build: cards (two families) | Y | Y (the deck in the sim) | Y | live |
| Class | Y | partly (tower + deck + station card wired; passive "later") | — | live shape, the passive hook is missing |
| Star rewards | Y | ~ (challenges placeholder) | — | live shape |
| Campaign growth: node upgrades | Y (one step each) | Y in the GDD; code unverified | small | live |
| Campaign growth: raid deck | Y | Y (assets, station cards, DOSE) | Y | live |
| Profile | Y | Y | — | live |

---

## 6. Contradictions list

| # | Where | Against | Which should win |
|---|---|---|---|
| X1 | §2.10 / §4.2 REST 30 % (9) | config `rest_heal_pct = 35` | GDD (measured); port |
| X2 | §4.3 Bloom numbers (5000…, 400 + 210, 100-130 %, 200 × INFECTED capped at 2) | `campaign_config_data.gd` defaults and `SolaceTideRules.bloom_start_gap` (entry pace × INFECTED, uncapped) | GDD (bloom_n1); port |
| X3 | §4.4 Heat 50 = Adjuster 2 of 3 Routers | config `ht_50` event text "+1 resistance" | GDD; fix the text |
| X4 | §4.4 / §13.6: Heat 75 has no ongoing modifier | config `ht_75` text "raids are 25 % stronger" (inert) | Remove the text, or make it a real lever (raid pass) |
| X5 | §2.10 table: novice Rack 30 %, good 18 %, okay 27 % (E11 fixed path) | N1 pools: 56.8 / 21.8 / 29.5 % | N1 (larger n, no survivor bias); one source per table |
| X6 | §5.3 "Rank = netruns survived" | §4.2 jack out survives but "Rank does not rise"; code "full netruns survived" means completed | Say "netruns completed" |
| X7 | §5.4 on post until the next raid, clean defense +1 Rank, wounded | `CampaignRules.station` recalls from elsewhere at any time; no rank or wound path | GDD; port (strongest new link) |
| X8 | §4.3 / §7.4 DOSE is one object (carry ≤ 2, return, Mainframe buys go home) | code: `BloomState.doses_held` (Mainframe only) separate from Tide DOSE cards | GDD; port |
| X9 | §7.2 "INFECTED and DOSE cards are dead draws" (implies not healthy) | `check_loss`: DOSE counts as healthy for CITY LOST | Code is the better rule; write it into §7.3, and note that carrying a DOSE out lowers the CITY LOST margin while it is gone |
| X10 | §4.3 INFECTED capped at 2 "so it cannot cliff" | §7.4 / §11.6 Genome Core +25 % HP per INFECTED, uncapped (plus ICE 9 +25 %) | Cap the Core side the same way (one sizing philosophy) |
| X11 | §3.3 DOWN → TAKEN by DECAY and by the unguarded fall | itself (§13.9) | One rule (raid pass) |
| X12 | §2.5 Heat 50 and ICE 7 raise Adjusters to 2 in 3 | §11.8 "stacks to every Router if both" | Put the stacking in §2.5 / §4.4 too |
| X13 | §13.1 "still open: the Bloom's turn pace at 5-turn fights" | bloom_n1 already retuned at 4.8-turn fights (210) | Close the item, or narrow it to the HQ ladder re-run |
| X14 | INTEGRATION_DECISION: DOSE every 2nd netrun, auto-spent, INFECTED discard for +2 Heat; early ROUTE 60 % then 10 % | GDD / config: every 4th, 100 % for 4 raids then 0 %, no discard | GDD and config; mark the doc superseded |
| X15 | §9.1 "The Cell's color is hot pink" | §2.12 "Pink is for unit screens only" | Unverified intent; one sentence should say which pink belongs to whom |
| X16 | §7.1 "Claiming Sites and building nodes never queue a raid" | code tags the cadence raid `RaidTriggerSource.TERRITORY_CLAIM` | Rules agree; rename the source (it leaks into logs and UI) |
| X17 | §1.2 pillar 1 "reading three turns out" | E11 census: forecast value 16 %, lookahead-3 ≈ lookahead-2 | The measurement; E12 (§13.5) or soften the pillar |
| X18 | §2.6 / §4.2 / §6.4 names: CACHE slice vs CACHE node; DECOY slice vs Decoy asset; Firewall card vs Firewall Relay | itself | Rename the slices |

---

## 7. The 5 changes that would most raise the score (ranked)

None adds a layer, a currency or content volume.

1. **Put the push-or-leave decision at the risk point, and print the risk.**
   - **Layer and section:** netrun, §4.2 (jack out), §2.10, §4.2 map.
   - **Change:** show the final Rack's lineup (it is fixed) on the netrun map from launch, as the combat lineup strip already does. Allow JACK OUT at the last node before the final Rack as well as after the L4 Rack (same payout rules: banked haul kept, no clear, no Rank).
   - **Why:** today 85-90 % of good and okay deaths are at a node the player cannot see coming or step back from. The decision moves to where the HP is spent, and the foresight pillar reaches the netrun.
   - **Raises:** K, A, T, L.
   - **Sim:** yes. N1's composer already has extraction thresholds; add an L6 exit and report survival, clears and deaths by node per tier.

2. **Stop Heat from taxing skill; let raid skill be a Heat sink.**
   - **Layer and section:** raid and Heat, §7.3, §11.4, §4.4.
   - **Change:** a clean defense gives −N Heat instead of +5. Heat gained inside a raid (ghost, responses) never queues the next raid by itself; it counts toward the next MAJOR crossing only through netrun-closed Heat. Optionally size death Heat to tier only (+tier, not +10 + tier) for T1.
   - **Why:** Heat becomes a meter the player steers by playing well, the novice death spiral softens (PB-SOL-1 D-07), and raids become consequences rather than self-renewing.
   - **Raises:** T, A, K.
   - **Sim:** yes. The Tide oracle / campaign simulator, re-measured with home 50 and damage 5-43 (the §13.9 Phase 1 work), reporting the Heat curve, raids per 24 netruns and skilled vs careless loss.

3. **Give INFECTED one meaning in both decks.**
   - **Layer and section:** campaign to netrun, §4.3, §7.4, §11.6.
   - **Change:** an INFECTED card is a dead draw in the defense deck (today) and, capped at 2, the same dead card shuffled into the launching operative's combat deck: the existing ICE 11 Bug-card lever ("0 RAM, drains 1 RAM, exhaust"). This replaces the 200-milli Bloom nudge that does nothing before T3. A DOSE carried into the run can cure one (DOSE is already one object). Cap the Genome Core's +25 % per INFECTED at the same 2.
   - **Why:** lost ground is felt in the very next fight at every tier, the city and the operative share one infection, and the fiction (a leash riding in with you) is played.
   - **Note:** this reopens the designer's R-D ruling (2026-10-25); flag it for the designer.
   - **Raises:** K, F, L, A.
   - **Sim:** yes. Waves sim with 0 / 1 / 2 Bug cards in the deck: HP per fight and survival on N1 maps.

4. **Wire the build and rank levers into the sim and the port, with one placeholder each.**
   - **Layer and section:** build and roster, §5.3, §6.1-6.2, §11.5, §13.10.
   - **Change:** add the hook points: one Firmware socket rider, one Daemon on a Waves hook (e.g. "first soak each fight is free"), one rank reward (+1 run HP pip or a socket). Re-run the tier table with a "typical veteran" build at T2-T4, and measure lookahead-2 survival at T2-T4 (currently "not measured").
   - **Why:** this is structure, not content volume. The whole T3-T4 tension curve (greedy 61 % / 36 % with a starting deck) is asserted to be closed by a lever that no tool can move. Until it is measured, T and K cannot be judged.
   - **Raises:** T, K, A.
   - **Sim:** yes; this is the sim change.

5. **Make the third printed turn matter (adopt E12's winner once E12b confirms).**
   - **Layer and section:** combat, §2.7 (Trigger), §2.1 (step), §13.5.
   - **Change:** the candidate "Trigger fires ring +2 units only, plus SET next turn's step at END TURN", or the runner-up (ring +2 Twist plus SET), whichever holds a gap of at least 2 points with greedy netrun survival in 80-90 % on N1 maps.
   - **Why:** pillar 1's claim becomes true, the good-vs-best gap opens, and T1 stops being near-solved for good players (28-38 % of normal fights at 0 HP).
   - **Raises:** V, T, L.
   - **Sim:** yes (E12b is already running).

Honorable mention (sizing, cheap): price the Mainframe DOSE against CLEAN (15 Cycles ≈ 1.5 Schematics vs CLEAN 10 Schematics). Either raise it, or let a DOSE brought home only cancel the spread, so the city-vs-operative DOSE trade is real.

---

## 8. Unverified

- How many DOSEs a Mainframe sells per visit (a cap would soften the DOSE vs CLEAN price gap).
- Whether a reclaim run counts toward the raid cadence in code (§4.2 says it does).
- Whether `SolaceTideRules.netrun_complete`'s Schematics are a mirror of the netrun session's banking or a second payout (it adds `rack_schematics_by_tier` once per netrun; the session banks per Rack capture).
- Node upgrade effects in code (§3.2 v2 rule).
- §11.4 "a fast 8-run path crosses 50 before the boss": a hand estimate (3 T1 runs, 3 T2 Exploit runs, Elite Heat, 2-3 clean defenses) gives about 50-55, plausible but not simulated.
- §11.7 "about 9 raids per 24 netruns": not re-measured (the doc says so too).
- Lookahead-2 survival at T2-T4 (N1 "not measured").
- The INTEGRATION_DECISION oracle results with home 50 and damage 5-43 (the Phase 1 re-measure is pending).
- Whether §9.1 hot pink and §2.12 unit-screen pink conflict in ART_BIBLE (not opened).
- No `play.py --shot` was taken and no selftest run (shared CPU). Board readability was judged from the rules only.
- Profile unlock prices against typical campaign Schematics income (link 4a sizing).
