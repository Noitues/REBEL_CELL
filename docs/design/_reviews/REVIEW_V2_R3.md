# REBEL_CELL v2 — full-game critic, round v2_r3 (fresh, cohesion pass)

Read on the `game-v2` worktree: `docs/GDD.md` (v2), the DECISIONS entries from 2026-10-28 on, `docs/design/v2/waves_e12b/`
(rules, README, gap table, survival.jsonl, selftests), `waves_e12/play.py` (one shot), `netrun_n1b/`, `bloom_n1/`,
`build_b1/` (via GDD and DECISIONS), `raid_concepts/INTEGRATION_DECISION.md`, `scripts/core/solace_tide_*.gd`,
`heat_rules.gd`, `netrun_session.gd`, `content/config/campaign_config.tres`, and `docs/playtest/` (PT-002a, PT-003,
PB-SOL-1 findings) as player voice on campaign, raid and onboarding only. No earlier review was opened. Scratch:
`D:/rc_tmp/full_game_critic/v2_r3/` (`seed7.png`, `heat_budget.py`, `surv.py`).

Scope note followed: thin content is deliberate; this review judges the structure and whether the levers are wired.

## 1. VERDICT
The layers now feed each other along a real chain (fight HP → run HP → death Heat → raid → INFECTED → Bloom / Core), and
the combat is a strong foresight core, but Heat, the intended spine, saturates at PURGE in an average campaign by my
budget estimate, raids are mostly a 3-netrun clock rather than a consequence, and a lost Site is barely felt in the
next netrun at T1-T2. The result is a coherent but flat-pressure campaign: **35 / 60**.

## 2. Score

| Letter | Score | Ceiling | What caps it | Cap is in |
|---|---|---|---|---|
| **L** Loop clarity | 6 | 8 | About 95 concepts across four layers. Name collisions (Ring, Firewall, Strike, JAM, ICE, SHIELD). Trigger reach changes by node type. Two "DOWN becomes TAKEN" rules. | rules (merges) and presentation |
| **K** Stakes chain | 6 | 8 | INFECTED reaches the netrun only as a Bloom start-gap nudge, which needs 0 DOSEs at T1 and 0.1 at T2. Roster loss has a floor (free recruit). Fight rewards to build are still placeholder hooks (B1). | rules, plus expected content |
| **T** Tension curve | 5 | 8 | Heat gross in a 24-run campaign is about 2.5× the sinks, so it pegs at 100 and stops moving (estimate). MAJOR levels fire once each. Veterans play T2-T4 fights at T1's cost (B1). Novices clear 9 % of netruns. | rules (Heat sizing), plus a content call (tier feel) |
| **V** Variety without re-learning | 6 | 8 | Every layer shares "printed threat, exact preview". The raid's D/N/E type-matching on a graph has no analogue in combat. Under E12, okay and good players lose the same at no-Adjuster Routers (7.8 vs 7.9 %), which are 2 Routers in 3. | rules |
| **F** Fiction fit | 6 | 8 | Bloom, stolen antidote DOSEs, INFECTED districts and Core growth are mechanics that tell the story. Implant bricking, the pitch's first sentence, is told but not played (GDD §13.11). "ICE" means both enemies and the difficulty ladder. | rules (one hook) and content |
| **A** Agency across layers | 6 | 8 | The trades exist: station vs run, carry vs keep DOSEs, jack out vs Rank, elite routes vs Heat, COOL vs nodes vs recruits. The DOSE carry trade is dead at T1-T2. Once Heat pegs, Elite and Rack choices lose their Heat side. | rules |
| **Total** | **35** | **48** | | |

Anchors: Slay the Spire ~44, Into the Breach ~46, XCOM 2 ~45, Monster Train ~38, Hades ~47. The rules gaps cap the
ceiling at 48. The rest of the distance to the anchors is content and presentation, which is expected in the vertical
and not scored down.

## 3. Cold map (written after the GDD only, before the other sources)

```
PROFILE: Schematics → unlocks (classes, home variants, nodes); ICE records
CAMPAIGN (Solace, City Grid of 32 Sites, home 50 integrity, Heat 0-100, Schematics, roster of operatives, defense deck)
  HQ: recruit 15 | install/repair/upgrade nodes | patch home | CLEAN 10 | COOL -7 Heat | station an operative on a Safehouse
  pick Site (touching territory; tier = Site tier; Rank gates tier) + operative (+ up to 2 DOSEs from the defense deck)
   └─ NETRUN (~15 min, 7 layers, ~5.4 fights): Routers / Elites (+1 Heat) / Racks L4 & L7 (Schematics + Heat + assets banked)
        Terminal, Mainframe (Cycles shop), REST (heal 9), WORKSHOP (slice), CACHE
        Bloom front chases: start gap by tier, −200 per INFECTED (cap 2), pace per node and per fight turn × Heat band; CAUGHT = death
        Jack out at the L4 Rack or after L6: keep build and banked haul, no clear, no Rank
        └─ FIGHT (Shifting Waves): 6-slice tower vs 3 rings of printed waves, 4 RAM, 5 cards, ~5 turns; climax = most of the HP loss
             fight HP loss = run HP (30); stars → reward type (Cycles, card, Firmware, Daemon, DOSE)
        Close: completion → full HP, Cycles 10:1 → Schematics, Rank +1, Site claimable
               death → operative and unbanked haul lost, Heat +10+tier
  RAID QUEUE: every 3 netruns, or a first crossing of Heat 25/50/75/100, story, retaliation
   └─ INFECTED TIDE at HQ: DECAY → lines (known beams, sealed A/B, hunter) → hand 4-7 → 2 sentries (+ghost) → 1 response → resolve
        OK→DOWN→TAKEN; TAKEN Site = INFECTED card; home hit 5-43; clean defense = Schematics + 5 Heat + Rank for those on post
  LOSS: home 0 (BREACHED) or INFECTED > healthy at a raid's close (CITY LOST)
  WIN: 3 Exploits (T2 Sites) + a Rank 3 operative → breach the Genome Core (HQ ladder; +25 % HP per INFECTED, cap 2)
```

Cold reading: the spine is Heat (netruns add it, raids read it, combat and the Bloom scale with it). The cross-layer
objects are the operative (HP, Rank, station card), the DOSE (Bloom or DECAY) and the INFECTED card (raid deck, Bloom,
Core). The questions I took into the rest: does Heat stay a decision through a campaign? Does INFECTED come back into
netruns hard enough to be felt? Is the raid a consequence, or a clock?

## 4. Stakes chain

| # | Link | Felt | Chosen | Sized | Evidence |
|---|---|---|---|---|---|
| 1a | Fight HP loss → run HP | **Yes.** Run HP pips on the wheel; preview = result (locked). | **Yes.** Soak trades run HP against slices (§2.8). | **Yes.** E12 per-fight share (good / okay / novice): Router 9.0 / 9.5 / 23.4 %, Elite 12.0 / 16.9 / 32.8 %, final Rack 25.2 / 29.5 / 56.8 % (`waves_e12b/survival.jsonl`, checked). About 80 % of loss lands on the climax. | GDD §2.10 |
| 1b | Run HP → loss or retreat | **Yes.** The final Rack lineup and its danger label are printed from launch. | **Yes.** Jack out at two points; leavers would have cleared 58-62 % (N1b, checked). | **Mostly.** Good 92 / 83 %, okay 90 / 81 %, novice 36 / 9 % (survive / clear, E11, checked). Not re-run under E12. Under E12 without jack out: 86.7 / 82.6 / 8.6 %. | §2.10, §4.2, `netrun_n1b/tables_n1b.md` |
| 1c | Death → roster | **Partly.** Death costs the operative, the build, tier access (Rank) and +10+tier Heat. | **Yes.** Jack out, and which operative to risk. | **Soft floor.** A recruit is free when no one is alive (§5.4), so the roster never reaches 0. At Rank 3 the tier access loss is heavy: a rookie needs 3 completed netruns to breach. The death's campaign cost is mostly Heat. | §4.2, §5.3, §5.4 |
| 1d | Raid → roster (station, wounds, Rank) | **Not shipped.** The code recalls a stationed operative without a wound (`solace_tide_campaign.gd:148`). Testers could not find stationing (PB-SOL-1 B-07, C-10, old build). | **Yes, in the GDD:** a netrun traded for raid safety and slower Rank. | **Unmeasured.** | §5.4, §13.12 |
| 2 | Rewards and stars → build → later power | **Placeholder.** Star rewards name their type. | **Yes, structurally.** Each star names a build axis. | **Measured with placeholders only.** One +1-shot chip ≈ ×0.83 per fight at T3. A typical veteran plays T2-T4 at T1's cost (B1, under E11). | §2.11, §6, §11.5 |
| 3a | Netrun → Heat | **Yes.** Site files forecast death Heat (PT-003). | **Yes, but one-sided.** Success adds Heat too: 2 Racks per run (`netrun_session._capture_rack`), 4 / 6 / 10 / 16 by tier, plus Elites, plus Exploits 5. A T4 success (~17) exceeds an early T4 death (14). | **Oversized** (§5, Heat as the spine). | §4.2, §11.4 |
| 3b | Heat → raids | **Partly.** MAJOR levels fire **once per campaign** (`thresholds_fired`), so about 4 of about 9 raids are consequences and the rest come from the 3-netrun clock. | **Weak.** Lowering Heat does not re-arm a level, so COOL buys only the ongoing modifiers. | **Mixed sign.** Higher Heat also adds raid hand cards (+1 per band) and clean-defense Schematics (8 → 25). | §4.4, §7.1, `heat_rules.gd`, `solace_tide_rules.gd:793` |
| 3c | Raid → Sites lost → INFECTED | **Yes.** Exact preview, red pencil lines, DOWN bolt. | **Yes.** Sentries, response, SACRIFICE. | **OK** in the raid itself. CITY LOST needs more INFECTED than healthy cards (8+ at start), so it is far. BREACHED: at HUNTED one ROUTE hit is 29 of 50, so two unpatched raids. | §7 |
| 3d | INFECTED → back into netruns | **Barely at T1-T2.** −200 start gap per card, cap 2. DOSEs needed at 0 / 2 INFECTED: T1 COOL 0 / 0, T2 FLAGGED 0.04 / 0.14, T3 HUNTED 0.44 / 0.84 (`bloom_n1`, checked against GDD). | **Yes at T3+** (carry vs keep DOSEs). | **Undersized early.** Capped at 2 so it cannot cliff, which also means it cannot build. The Core +25 % per card (cap 2) is felt once, at the end. Q2 (INFECTED as a Bug card) was measured, not adopted. | §4.3, §7.4, DECISIONS 10-29 B1 |
| 4 | Schematics and profile unlocks across campaigns | **Yes.** | **Yes.** An unlock competes with nodes, COOL, CLEAN and recruits in the same currency. | **Unmeasured.** Class unlock 80 in config, 60-80 in the GDD. | §3.4, §11.3 |

Double-counting: Heat scales the Bloom pace, the raid hand, raid beams, home damage, clean-defense rewards and the
Adjuster frequency all at once. That is one lever pulling six ropes, two of them in the player's favor. Nothing is
counted twice in a way that cliffs, thanks to the caps (INFECTED cap 2, at the Bloom and the Core).

One-way links: 3b. Heat only ever rises in effect, because levels never re-fire, and COOL cannot buy back a raid.

## 5. Cohesion questions

### One verb or many?
- **The shared verb is "read the printed threat, then pick the answer whose exact result you can see".**
  - Combat: rings, a 3-step schedule, the SET dial, lands-for-N badges.
  - Netrun: the printed final Rack lineup and danger label, the Bloom gap, and Adjuster flags on Routers.
  - Raid: lines, sealed candidates and per-Site projections.
- This is the game's best cohesion asset, and pillar 4 is honored everywhere I looked.
- **The re-learning cost is in the second half of each verb.**
  - Combat answers are spatial and timed: turn, bend, collide.
  - Raid answers are type-matching assignments on a graph: a D/N/E sentry on a Site.
  - Nothing in combat teaches D/N/E, and the shared words mean different things across layers. A Jammer jams your
    slice; a JAM card cancels a hunter. DIVERT is Twist's cousin but has its own name. SHIELD is a slice, a defense
    type and a raid sentry effect.
- **Verdict: a strength in the reading, a cost in the answering.** It is fixable by vocabulary, not by new systems
  (change 5).

### Run HP economy
- **Budget:** 30 HP plus one REST of 9, so 39.
- **Per-fight cost (E12 pools, pips):**
  - good: Router 2.7, Elite / L4 Rack 3.6, final Rack 7.6;
  - okay: 2.85 / 5.1 / 8.9;
  - novice: 7.0 / 9.8 / 17.0.
- **A typical 5.4-fight run** (3 Routers, an Elite or L4 Rack, an Elite, the final Rack):
  - **Good** spends about 23 of 39. They survive the run (86.7 % measured, E12) and arrive at the final Rack with about
    20 HP.
  - **Okay** spends about 28. They usually survive (82.6 %). The deaths cluster at the final Rack.
  - **Novice** spends about 39 by the fourth or fifth fight. They die before or at the final Rack (8.6 % survive
    without jack out; 36 % with it under E11).
- **Fit with the death and retreat rules:** good. Jack out is a real fallback, the final Rack is the run's climax, and
  the label makes the exit a choice.
- **Fit with the roster:**
  - The novice loses about 2 operatives every 3 runs, each +11 Heat at T1. The first MAJOR raid therefore comes from
    deaths within about 3 runs. PB-SOL-1 D-07 reports the same: "a raid arrived before tinroof understood the basics".
  - The free recruit stops the roster from hitting 0, but it does not stop the Heat. This is the novice death spiral:
    Heat, not roster size.
- **Fit with 15-minute netruns: unverified.** 5.4 fights × 4.9 turns is about 26 planning turns, so about 25-30 s per
  turn with the map included. A three-ring read plus the SET dial in 25 s is plausible for an expert. It is unlikely
  for a novice: the old-combat testers ran 2-4× the planned fight length.

### Heat as the spine
- **Heat reaches every layer:**
  - combat: the Adjuster in 2 of 3 Routers at 50;
  - netrun: MINOR complications, extra Elites, the Bloom pace ×100-130 %;
  - raid: hand size, beams and home damage;
  - campaign: COOL, clean-defense Schematics and the Heat-objective Sites.
- **Can a player ignore it? Mostly yes, after mid-campaign, and this is the main finding.**
  - My budget estimate (`heat_budget.py`) assumes two Racks per completed run, as the code banks Heat at each capture,
    about 1.5 Elites per path, and 85 % completion.
  - An average 24-run campaign grosses about 260 Heat against about 36 of fixed sinks.
  - COOL would need about 15 purchases and about 900 Schematics to remove 100 Heat.
  - So Heat pegs at 100 (PURGE) around the middle of an average campaign. From then on it is a constant:
    - no more MAJOR raids;
    - Elite (+1) and Rack Heat are free;
    - the clean defense's +5 is moot.
- The GDD's target ("an average ICE 5 campaign peaks around 85-90", §11.4) is not supported by any source I found, and
  it conflicts with this estimate. Even with the L4 Rack on only 35 % of paths (the Bloom model's assumption), the
  gross is about 220.
- **Sign problems:**
  - Heat makes raids *easier* in two ways (more hand cards, bigger clean-defense rewards) while making them harder in
    three (beams, home damage, Bloom).
  - A clean defense *adds* Heat (Q1, still open).

### Raid versus netrun time
- **Share:** about 5 minutes every 3 netruns (about 45 minutes), so about 10 % of time. That is about right for a
  consequence layer.
- **But the raid reads as a consequence only in part:**
  - Its targets come from what you own (the P-target rule). Good: expansion is the cause.
  - Its timing comes mostly from a clock. MAJOR levels fire once each, so about 4 of about 9 raids are Heat-caused.
    The clock raids are interruptions with good targeting.
- **It touches the roster on paper only.** Stationing, wounds and clean-defense Rank are GDD-only (§13.12). The code
  recalls without a wound.
- A raid never interrupts a netrun in the Tide path (it is queued at the close). `netrun_session._maybe_raid_interlude`
  still exists for non-tide corporations. That is fine for the vertical.

### Internal consistency
See section 6.

### Fiction fit
- **One story, mostly:** the operative's rig is a foothold, and the corporation's ICE converges to flush it out.
  - The corporation infects the city; you steal the antidote (DOSE) and decide whether to cure a district (DECAY) or
    protect the runner (Bloom).
  - The Core grows with the infection.
  - That DOSE fork is the best fiction-mechanic knot in the game.
- **Three gaps:**
  1. **Implant bricking,** the pitch, has no rule. The operative's own leash and the city's bricked citizens never touch
     a number.
  2. **"ICE"** names both the enemy software and the difficulty ladder (ICE 1-20).
  3. **The Claims Adjuster** fits the medical-billing satire, but the units are generic network names (Packet, Worm,
     Jammer, Payload). That is expected until the enemy pass (content).

### Onboarding load
Concepts a new player must hold (my count, rules only):

| Layer | Count | Concepts |
|---|---|---|
| Combat | ~32 | tower, 4 slice kinds, slice HP 3 states, 3 rings, shared step, 3-step schedule, SET, 5 unit kinds, width, 4 defense types (incl. ward), growth, wounds, jam, lineup, climax, Adjuster (cycle, range, strike, ward), RAM, hand, 11 cards, Trigger reach (differs by node), kill refund, Brace, soak, Firewall, run HP, stars |
| Netrun | ~18 | 8 node types, Cycles, banked / unbanked, Bloom gap, 4 Bloom bands, DOSE carry, 2 jack-out points, danger label, Firmware, Daemons, death rule |
| Campaign | ~25 | Sites, tiers, Rank gate, 7 node types, upgrades, 3 Site states, Schematics, Heat bands, MINOR / MAJOR / ongoing, Exploits, locked links, Heat objectives, station / on post / wounded, recruits, home integrity, patch / repair / CLEAN / COOL, ICE |
| Raid | ~22 | D / N / E, ROUTE / STREET, known beams, sealed A / B, hunter, DECAY, spread, unguarded fall, hand, sentries, sentry shield, ghost and kit charges, 7 responses, SACRIFICE, 4 outcome tiers, CITY LOST, INFECTED, DOSE |
| **Total** | **~95** | |

Merge or cut:
- **Trigger reach by node type.** Cut the exception (change 4).
- **DECAY and the unguarded fall.** Make it one rule: a DOWN Site with no sentry falls at the close.
- **REDEPLOY, DEPLOY and DIVERT.** Make them one SHIFT response with a target.
- **Ghost on home and SACRIFICE.** Both shield home, with two currencies (kit charges + Heat, a cooldown + a Site).
  Keep one.
- **Four raid line kinds** (known, sealed A, sealed B, hunter). Present them as "printed" and "sealed".
- **Rename the collisions:**
  - the unit "Ring" vs the wave rings;
  - the card Firewall vs the Firewall Relay;
  - the Strike card vs the Adjuster's strike;
  - JAM vs Jammer;
  - SHIELD as a slice vs shield pips;
  - ICE as enemies vs the ICE ladder.

### Levers

| Lever | Written | Wired to a rule | Sized for content | Finding |
|---|---|---|---|---|
| Tier scaling | §11.5 table T1-T4, Bloom start gap, rewards ×1.7^(t−1) | Yes, in the sim (N1) | Steps 31-41 %, closed exactly by a placeholder veteran (B1) | **Stale.** The T1 row says climax width 4; E12 made it 3. T2-T4 were measured under E11 only. |
| Rank and veterans | §5.3 list of five rank levers | **No.** `rank_reward_data.gd` is wheel-shaped (§13.10). The sim has only +1 HP, which is inert. | Unsized except HP | **Dead in code, written in the GDD.** The one lever measured (HP) is inert, so the list needs a non-inert first entry before content. Rank = tier access is wired and strong. |
| Build diversity | §6.4: 7 axes; card families | Partly. The B1 sim has Firmware, Daemon and rank hook points; the Waves core port does not exist yet. | Chip sizing rule written (§6.1) | Wired in the sim, not in code. B1 ran under E11. Fine for the vertical. |
| Star rewards | §2.11 | Placeholder | No | An unused lever, not dead. |
| Campaign growth | §11.5: nodes, upgrades, Site objectives, defense deck, unlocks, ICE | Yes. Upgrades have effects since round 1. | Partly | **Heat sinks are the missing lever.** No node upgrade or Daemon scales a Heat sink enough to matter against ~260 gross (Proxy −1 / run, upgrade −1 more). |
| Heat bands | §4.4 | Yes | **Saturates** | Effectively dead after PURGE (section 5, Heat as the spine). |

## 6. Contradictions

| # | Section | Sources in conflict | Which should win |
|---|---|---|---|
| C1 | §2 intro, §12 | Both say the reference implementation is `waves_e11/` (port from `waves_e11/sim.py`). E12 is adopted and lives in `waves_e12b/`. | E12b. Update both pointers. |
| C2 | §2.10 table vs §2.3 / §2.7 | The headline table and the jack-out numbers are E11. The rules are E12. Two sets of numbers sit in one section. | E12. Re-run N1b under E12, then keep one table. |
| C3 | §11.5 tier table, T1 row | "E11 (normal climax 2 units, width 4)" vs §2.3 "total width at most 3" (E12). T2-T4 rows, B1 and §6.1 chip sizing are all E11. | E12. Re-measure the tier table and B1 under E12. |
| C4 | §11.4 target | "An average ICE 5 campaign peaks around 85-90" vs the Heat sources (2 Racks per run, `netrun_session._capture_rack`) and my budget (~260 gross, ~36 fixed sinks). | The sources. The target needs a campaign Heat sim, or the sources need resizing (change 1). |
| C5 | §4.2 table | "Server Rack (layers 4 and 7)" reads as both on every path. The Bloom model assumes the L4 Rack on 35 % of paths. The census path has one Elite-strength L4 node. | State whether the L4 Rack is guaranteed; the Heat, jack-out and Bloom numbers depend on it. |
| C6 | §4.2 REST | 30 % vs config `rest_heal_pct = 35`. Known, port list §13.12. | The GDD. |
| C7 | §4.4 Heat 50 / 75 | GDD: the Adjuster in 2 Routers in 3, and 75 is inert for the Tide. Config `ht_50` text: "+1 resistance". `ht_75`: "raids are 25% stronger". Known, §13.12. | The GDD. The player-facing text is wrong today. |
| C8 | §5.4, §3.3 | Stationed operative wounded on TAKEN, on post until the next raid, clean-defense Rank (GDD) vs code: recalled to the reserves, no wound (`solace_tide_campaign.gd:148`). Known, §13.12. | The GDD. It is the only raid → roster link. |
| C9 | §4.3 | INFECTED −200 per card, cap 2 vs config `solace_tide_infected_front_step_pct = 100` (entry pace × Heat, uncapped). Bloom paces and gaps also differ from config (`bloom_n1` "now" column). Known. | The GDD. |
| C10 | §7.1 / §11.7 vs code | "Each MAJOR crossing adds one [raid]" vs `netrun_closed`: a crossing and the cadence fold into one pending raid (`if campaign.pending_raids.is_empty()`). Heat crossed inside a raid fires at the next netrun's close. | Code behavior is fine. Reword §11.7 to "a crossing queues the raid early and resets the count". |
| C11 | §3.3 | "Still DOWN at the next raid → TAKEN (DECAY)" and "a DOWN Site with no sentry → TAKEN at the close (unguarded fall)". After the unguarded fall, DECAY applies only to Sites that were sentried. Known, §13.9. | Merge into one rule (change 5). |
| C12 | §11.3 vs config | Class unlocks 60-80 vs `class_unlock_cost = 80`. Minor. | Either; state one number. |
| C13 | §2.6 / §6.4 vs config | Reward slices BULWARK, THORN, RAILGUN, MIRROR, BUFFER vs config `shop_slices`, which still holds wheel slices (shim, overflow, defrag, sandbox, detour, hotfix). | The GDD. Port item. |
| C14 | §1.2 pillar 2 vs §5.4 | "Death ... pushes the campaign toward defeat" vs a free recruit when no one is alive. Death pushes only through Heat (+10+tier) and lost tier access. | Both can stand. Say that the push is Heat. |
| C15 | INTEGRATION_DECISION vs §7 | DOSE every 2nd netrun, early ROUTE 60 % then 10 %, an oracle on 3-pip home vs §7 (DOSE every 4th, ROUTE 100 % for 4 raids, home 50, damage 5-43). Acknowledged as superseded in §13.12. | §7 and config. The oracle is stale until the Phase 1 re-measure. |

## 7. The 5 changes that would most raise the score (ranked)

None adds a layer, a currency or content volume.

**1. Resize Heat so it stays a steerable meter all campaign.**
- **Layer:** campaign. **GDD:** §4.4, §11.4, §7.3.
- **Change:**
  - Only the final Rack adds Rack Heat; the L4 Rack capture adds 0 (Scrubber still turns it negative).
  - A clean defense lowers Heat instead of raising it (open Q1).
  - A MAJOR level re-arms when Heat falls 10 below it, so COOL and the Heat-objective Sites buy back raids.
- **Target:** an average campaign that oscillates between 50 and 90 and does not peg.
- **Raises:** T (+2), A (+1), K (+1).
- **Sim:** yes. A pure-Python campaign Heat budget over N1 netrun outcomes (deaths, Racks, Elites per path), plus the
  Tide cadence, measures the Heat trace and the raid count per campaign. Designer call: it touches the Tide's clean
  defense rule (2026-10-28 ruling).

**2. Make the raid cadence follow Heat gained, not netruns counted.**
- **Layer:** raid / campaign. **GDD:** §7.1, §11.7.
- **Change:** replace "every 3 netruns" with "every R Heat gained since the last raid" (R ≈ 15-20, config), with the
  MAJOR levels kept as story-weight raids.
- **Effect:** every raid becomes a consequence of netrun choices (an Elite route, Racks, a death, a jack out). COOL and
  Scrubber become raid delays the player can read.
- **Raises:** K (+1), A (+1), L (+1), T.
- **Sim:** yes. The Tide sim over composed campaigns measures raids per campaign (target still about 9 in 24) and the
  share of raids traceable to a choice. Designer call: it reopens raid frequency, which the raid pass owns.

**3. Make a lost Site felt in the very next netrun at every tier.**
- **Layer:** netrun / raid. **GDD:** §4.3, §7.4, §5 (Q2).
- **Change:** adopt Q2. Each INFECTED card (cap 2) rides into the next netrun's combat deck as the existing ICE 11 Bug
  card (0 RAM, drains 1, exhaust). Keep the Core +25 %. Drop or keep the Bloom −200 (it is nearly inert at T1-T2).
- **Measured already (B1):** ×1.04 / ×1.11 HP at T1 for 1 / 2 Bugs, ×1.22 / ×1.32 at T3. Greedy survival 84 → 79 %
  at T1.
- **Effect:** it uses an existing card and gives "the infection follows you in" a body in the fight, where the player
  looks.
- **Raises:** K (+1), F (+1), T.
- **Sim:** yes (done under E11; re-run under E12). Designer call: it reopens R-D.

**4. One Trigger rule everywhere, with the Rack sized by the run instead of by an exception.**
- **Layer:** combat / netrun. **GDD:** §2.7, §2.10, §4.2.
- **Change:**
  - Drop the Elite / Rack ring +1 exemption.
  - Give the final Rack a guaranteed REST in layer 6 (replacing the layer 4-5 REST), with jack out after it as today.
  - Then re-run N1b, the §11.5 tier table and B1 under E12, so §2.10 has one source (C1-C3).
- **Effect:** the player learns one reach rule. The final Rack stays the climax, but the HP to meet it is a route
  decision.
- **Raises:** L (+1), V (+1).
- **Sim:** yes, with the N1b composer on the `ch` pools (no exemption) and a layer-6 REST. Measured so far: REST 40 %
  adds only 1-2 points, and no exemption gives okay 71 %. The guaranteed late REST is unmeasured, so this may need
  REST 12 at layer 6. Adopt only if okay is at least 80 %.

**5. One vocabulary across layers, and merge the raid's duplicate rules.**
- **Layer:** all (onboarding). **GDD:** §2, §7.2, §3.3, §8.
- **Change:**
  - Rename the collisions: the unit "Ring" becomes something like "Cordon"; the card "Firewall" vs the Firewall Relay;
    the "Strike" card vs the Adjuster's strike; "ICE ladder" becomes something like "Threat level"; JAM vs Jammer;
    SHIELD as a slice vs shield pips.
  - Merge DECAY and the unguarded fall into one rule.
  - Make REDEPLOY, DEPLOY and DIVERT one SHIFT response.
  - Keep either the ghost or SACRIFICE as the home shield.
  - Tie D / N / E to something the combat already shows. For example, each raid line type is drawn with the glyph of
    a combat defense type, so the raid's type-matching reads in the same alphabet.
- **Effect:** cuts about 8-10 of the ~95 concepts.
- **Raises:** L (+1), V (+1).
- **Sim:** no for the naming (a Claude playtester batch would show it). The raid merges can be checked with the Tide
  sim for outcome parity.

Also worth a look (not ranked):
- **Okay and good tie at no-Adjuster Routers under E12** (7.8 vs 7.9 %), and those are 2 Routers in 3. Skill shows
  only where the Adjuster is. Moving the Heat 50 / ICE 7 levers onto Adjuster strength, with the Adjuster in every
  Router, is a measurable alternative. It costs run HP, so it needs a resize.

## 8. Unverified
- The ~15-minute netrun and the ~5-minute raid (no timing data for Waves combat).
- The Heat budget is my estimate (`heat_budget.py`, stated assumptions), not a sim. The direction (pegging) is robust
  to the L4 Rack's share; the exact turn at which it pegs is not.
- "Fast path 8 runs", "about 9 raids on average" and "crosses 50 before the boss" (no campaign sim run on v2).
- How many Elites a typical path visits (I assumed 1.5).
- Bloom "T1 closes about half the gap": I read the model's README, not its run.
- The HQ breach ladder's Bloom (open in GDD §13.1).
- Rank and station flows in the shipped UI. The PB-SOL-1 evidence is on the old build and the old combat.
- B1 under E12 (not run by anyone).
- I did not run `sim.py --selftest`. I read its PASS outputs (`selftest_sim.txt`, `selftest_e12b.txt`). I did render
  one board (`play.py --shot`, seed 7; `D:/rc_tmp/full_game_critic/v2_r3/seed7.png`).

### Number checks (pass / fail)
| # | Claim | Source | Result |
|---|---|---|---|
| 1 | E12 normal fight 9.0 / 9.5 / 23.4 %; Elite 12.0 / 16.9 / 32.8 %; Rack 25.2 / 29.5 / 56.8 %; survival 86.7 / 82.6 / 8.6 % | `waves_e12b/survival.jsonl` (the 1/3-Adjuster mean recomputed) | PASS |
| 2 | Jack out: good 92 / 83, okay 90 / 81, novice 36 / 9; leavers 58-62 %; novice 11 → 36 %; about 5 points of clears | `netrun_n1b/tables_n1b.md` row ["b", 9, 9] | PASS |
| 3 | Final Rack death by HP on arrival: 9 HP 22 / 37 / 80; 15 HP 10 / 20 / 52; 24 HP 2 / 3 / 25 | `netrun_n1b/table2.md` | PASS |
| 4 | Lookahead-3 beats lookahead-2 by +2.5 (se 1.05, n 70); okay-to-good +1.5 | `waves_e12b/gap_table.txt` (gap_ch 2.52 / 1.05; G−L2 1.52) | PASS |
| 5 | Home damage 5 / 10 / 13 / 29, PURGE 43; hand 4 +1 at 25 / 50 / 75; beams +1 at 75 / 100; start deck 8 | config + `solace_tide_rules.home_damage` | PASS |
| 6 | Clean defense 8 / 8 / 12 / 18 / 25 by band | `raid_schematics_by_tier` [8, 12, 18, 25] indexed at band−1, floor 0 | PASS |
| 7 | REST 30 % | config `rest_heal_pct = 35` | FAIL (known) |
| 8 | §11.5 T1 climax width 4 | §2.3 E12 width 3 | FAIL |
| 9 | Average campaign peaks at Heat 85-90 | Heat sources × my budget | FAIL (estimate; unverified by sim) |
