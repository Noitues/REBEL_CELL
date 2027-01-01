VERDICT: REBEL_CELL is close to one game. Solace's infection fiction ties the netrun, Heat and the Infected Tide raid together through real rules (the Bloom front, INFECTED cards, doses, stationed crew cards). Two things break it: the GDD no longer describes the raid or the Bloom that ship, and the Shifting Waves E10 candidate is sized for a single fight, not for a netrun that carries HP and Heat across ~5 fights.

Reviewer: fresh full-game critic, 2026-10-28. No earlier reviews opened. No Godot run. Sim run: `D4_E10/sim.py --selftest` (PASS).

---

## 1. Scores

Rubric: 1-10, where 7 = "a good shipped game does this about this well". Anchors: StS ~44, ItB ~46, XCOM 2 ~45, MT ~38, Hades ~47.

### (a) With the shipped wheel (GDD §2 + RP1/RP2) and the shipped Infected Tide

| Letter | Score | Ceiling | What caps it (where the cap lives) |
|---|---|---|---|
| L Loop clarity | 6 | 8 | **Presentation/docs.** The GDD still describes the old raid (§7) and leaves out the Bloom entirely. Playtesters never finished a netrun (PB-SOL-1: furthest T1; PB-012: no Site cleared), so no player has yet seen the full loop. |
| K Stakes chain | 6 | 8 | **Rules.** Raids never touch operatives (RD-03 test pins it), so link 1 and link 3 never meet. The clean-defense Heat link runs backwards. |
| T Tension curve | 5 | 7 | **Rules.** A skilled raid player almost never loses (skilled loss 0.11, HOME hit 0.08). The tail is a spiral: a failed breach costs the best operative, 3 runs to re-rank, and death Heat. The campaign runs 29 runs (heuristic) against the target of 24. |
| V Variety without re-learning | 5 | 6 | **Rules (structural).** Wheel precision and Tide path-blocking share the preview contract but no verb. Pillar 4 makes this deliberate, which also sets the cap. |
| F Fiction fit | 7 | 8 | **Content.** The infection story is done through mechanics: Bloom, INFECTED, doses, a boss scaled by infection. The wheel is abstract "precision", which is fine for hacking, but its link to the implant story is thin (Dose/CORRUPTED only). |
| A Agency across layers | 6 | 8 | **Rules.** The cross-layer trades are real: station an operative (raid class card) or run with them, retake a Site or advance, CLEAN / COOL / PATCH, +2 Heat per raid response. What is missing is a trade that risks an operative to protect the network. |
| **Total** | **35 / 60** | **45** | |

### (b) With Shifting Waves E10 in place of the wheel (as it stands in D4_E10 today)

| Letter | Score | Ceiling | What caps it (where the cap lives) |
|---|---|---|---|
| L | 5 | 8 | **Rules/docs.** Nothing maps stars to rewards yet ("feed rewards", undefined). Slice-HP carry is reported but not persisted. Trace becomes Heat with no stated rate. |
| K | 4 | 8 | **Rules (sizing).** One good fight costs ~46-59 % of a 15-HP pool, so the HP chain cannot carry ~5 fights. Trace adds ~2.1-2.5 Heat per fight, ~10-12 per netrun, which is larger than a Rack (2-8) and drowns the Heat sources the GDD planned. |
| T | 4 | 7 | **Rules.** HP and Heat both snowball. At "okay" play an operative dies about every netrun, each death adds +10+tier Heat, and that crosses MAJOR thresholds, which fire more raids. That is a death spiral. |
| V | 7 | 8 | **Rules.** Waves and the Tide ask for the same thinking: read printed incoming lines, block typed threats, weigh what lands on you against what you give up. That is one family of skill. It drops pillar 1 (precision) entirely. |
| F | 5 | 6 | **Rules.** In fiction a netrun is an intrusion (the Cell jacks in), but Waves plays as tower defense of "your code base". Netrun and raid both become defense, and the attacker fantasy is lost. |
| A | 6 | 8 | **Rules.** The star challenges (heat / scrap / daemon) and soak (HP vs slice) are good cross-layer hooks once they feed the campaign. |
| **Total** | **31 / 60** | **45** | |

The ceilings match. Waves wins V and loses K, T and F. The K/T loss comes from sizing, not structure: with the HP mapping fixed (change 1 below), (b) climbs to about 36.

---

## 2. Cold map (written after the GDD only, before any other input; kept as written)

PROFILE → CAMPAIGN (one corporation, Solace) → HQ → NETRUN (one operative, one Site, ~15 min, 7 layers, ~5 fights) → back to HQ, or a raid interlude → repeat, 8 runs (fast) to 24 (average) → breach the Genome Core with 3 Exploits.

- **Combat (§2).** 30-tick wheels with 6 slices. The pointer reads a slice and a precision tier (Perfect 1.5× / Good / WEAK 0.5×). Cards and RAM manipulate both your wheel and the enemy's (nudge / spin / flip / respin / freeze). Full preview, and rewind back to the checkpoint. Enemy wheels respin each turn; your own wheel keeps its rotation. HP carries across the netrun's fights.
- **Netrun (§4.2).** The map has Routers, Elites, Terminals, Mainframes and Server Racks. Cycles buy cards, Firmware and Daemons. Racks bank Schematics and Armory assets. On T2+ the final Rack holds an Exploit.
  - Death: the operative is lost with everything unbanked, and the campaign gains +10+tier Heat.
  - Survival: full heal, the build is kept, Rank +1 (inner ring, tier access).
- **Campaign (§3, §4.1).** A City Grid of 32 Sites in tier chains. Cleared Sites become claimable. Schematics buy nodes, recruits (15), repairs and Heat cuts (−7). The roster starts at 2 rookies. Veterans keep their builds, so a death also loses a build.
- **Heat (§4.3, §11.5).** A 0-100 meter, raised by Racks, Exploits, Elites, deaths, Burner and clean raids. The 25 / 50 / 75 thresholds fire raids and add ongoing combat modifiers. 100 = Purge.
- **Raid (§7).** A deterministic graph auto-battle after a ~4 min setup: threats walk links, the player places Armory assets, and each node shows its projected HOLDS / DOWN / TAKEN. TAKEN Sites become entry points. Home at 0 loses the campaign. A clean defense pays Schematics but adds +5 Heat (inverted).
- **Profile (§3.4).** Class unlocks for 80 Schematics, the ICE ladder, corporations.
- **The spine as read cold.** Heat is the clock, Schematics the campaign currency, and the operative carries build power. Combat skill → HP kept → the operative survives → Rank and build → deeper tiers → Exploits.
- **Cold worries.**
  1. The raid uses no wheel skill (pillar 4 says so on purpose), so it may play as a second game.
  2. The GDD never says where INFECTED cards come from.
  3. Most Heat sources are progress (Racks, Exploits), so Heat mostly measures progress rather than choices.
  4. A 1.5× Perfect with full preview suggests each turn is a solvable puzzle.

**What the cold map got wrong (found in later inputs).** The shipped Solace game has two systems the GDD never mentions:
- **The Bloom:** a virus front that chases the operative through the netrun. Every fight turn moves it (S3), Heat speeds it (S2), and it kills when it catches you.
- **The Infected Tide** in place of §7.

Both turn out to be the strongest cohesion in the game.

---

## 3. The stakes chain (one row per link)

Felt = the cause is visible when the effect lands. Chosen = it trades against another layer. Sized = neither noise nor all-dominating.

| # | Link | Felt | Chosen | Sized | Evidence / mark |
|---|---|---|---|---|---|
| 1a | Fight HP loss → run HP (wheel) | yes (HP carries; route file shows "HP on arrival") | yes (REST: PATCH 35 % or REWIRE) | **yes** | TARGETS.md T1 normal ≤ 8 of 60 HP over 1.5-3.5 turns (≈13 %/fight); 5 fights ≈ 40 HP against 60 + 21 REST. Survivable at good play, tight at okay. |
| 1a' | Fight HP loss → run HP (Waves E10) | yes (pips) | partly (soak: HP vs slice pips) | **NO, oversized** | census fin15: lookahead-2 loses 8.8 of 15 per fight (23 % of fights lost; won fights ≈ 7.0 = 46 %); greedy 11.5 of 15. Two fights empty the pool. If HP carries (E9 soak text says it "carries through the run"), the run ends at fight 2-3. |
| 1b | Fight length → Bloom front → death by CAUGHT | partly (FRONT 4.0 badge unexplained, PB-SOL-1 C-01) | yes (fast kill vs safe play) | yes (wheel); **oversized for Waves** (6.6-7.0 turns per fight against 1.5-3.5) | DECISIONS 2026-10-19 Bloom v2 S3: every fight class pays turns × pace. Waves fights are 2-4× longer, so the Bloom pace would need a full retune. |
| 1c | Death → roster size → recruit | yes | yes (recruit 15 Schematics vs a node at 20) | yes for an expert, unclear for okay play | The reference policy dies 0-2 times a campaign; the builtin bot dies 16-28 (DECISIONS 2026-10-25). Okay human play is unmeasured. A recruit is a rookie, so a death also costs Rank (tier access), and that loss is larger than the Schematics. |
| 1d | Death → Heat (+10 + tier) | yes | no | **large** | One death ≈ half a MAJOR band. It is double-counted with the roster loss, but intentionally (pillar 2). |
| 2a | Fight rewards → build → later power | yes (loot sheet) | yes | yes for the wheel (Firmware/Daemons are wheel rules) | §6.1-6.2. In Waves, **missing**: nothing from §6 applies to a tower of slices. |
| 2b | Stars → rewards | — | — | **missing** | E10 rules line 66: stars exist (win +1 per challenge, max 4), but no reward table exists. Wheel: none. |
| 2c | Build → survives netrun → kept (veteran) | yes | yes (who to run vs station) | yes | §4.2 completion, §5.3 Rank. |
| 3a | Netrun → Heat | yes (Site file "HEAT +N → T", PT-003) | yes (elites +1, Racks, Exploits) | yes (wheel) / **oversized (Waves Trace)** | config: rack 2/3/5/8, exploit 5, elite 1. Waves: Trace left ≈ 2.1-2.5 per fight (census `heat`), about 10-12 per netrun, larger than every other source. |
| 3b | Heat → raid trigger | partly | weak | **mostly replaced by a clock** | Tide: a raid every 3 netruns (`solace_tide_raid_every` 3) **or** a first threshold crossing. 0.39 raids per netrun (H7C). Cadence, not Heat, drives most raids, so Heat sets raid *strength* (HOME damage 5/10/13/29/43 by band, hand +1 per band, extra known beams at 75/100) more than raid *timing*. |
| 3c | Raid → Sites lost → INFECTED cards | yes (the card flies, H7c) | yes (sentries, responses at +2 Heat, SACRIFICE) | yes | R-D, H7c "unguarded falls". |
| 3d | INFECTED → back into netruns | partly (front start closer) | yes (CLEAN 10 Schematics vs COOL vs PATCH) | yes, small and steady | R-D revised: each INFECTED card moves the Bloom start one entry-pace step closer. No combat-deck pollution (deferred Q4). The return is real but felt only as a number on the front. |
| 3e | INFECTED at breach → boss HP | weak (one screen) | yes | moderate | +25 % Genome Core HP per INFECTED card (calibrated on the builtin bot with a wide CI; flagged as unverified there). |
| 3f | Raid result → Heat (+5 on a clean defense) | yes (stamp line) | **one-way and inverted** | small | §7.2 R2: good defense is punished with Heat. As a pacing valve it works; as a stake it teaches "don't defend too well". |
| 3g | Raid → operatives | — | — | **missing** | RD-03: nothing in a raid touches operatives. A stationed operative only adds a card while the Site stands. |
| 4a | Schematics → profile unlocks (class 80) | yes | yes (spend now or unlock) | yes | §3.4 / §11.4. |
| 4b | ICE ladder across campaigns | yes | yes | yes | §11.9. |
| 4c | Story beats / DISPATCH across campaigns | text only | no | n/a | §8.2, §8.4. Fiction only, not mechanics. |

**Missing / one-way / double-counted, in short:**
- Missing: 2b (stars → rewards), 3g (raid → operatives), 2a for Waves.
- One-way: 3f (clean defense → Heat), 3b (Heat → raid timing has become cadence).
- Double-counted: 1d death = roster + Rank + Heat (intended); Waves Trace + the Bloom pace both price long fights.

### Numbers checked against their sources

| # | Claim | Source checked | Result |
|---|---|---|---|
| 1 | E10 lookahead-2: 9.4 % HP per enemy turn and 8.8 of 15 lost per fight | census.json `fin15.look` (taken_pct 9.4, hplost 8.8, turns 6.8): 0.094 × 15 × 6.24 enemy turns = 8.8 | **PASS** (consistent) |
| 2 | E10 preview == resolve, refund, HP-first order | `python sim.py --selftest` | **PASS** |
| 3 | Tide raid cadence 3 (H7c) | campaign_config.tres `solace_tide_raid_every = 3` | **PASS** |
| 4 | INTEGRATION_DECISION: "a DOSE every 2nd netrun" | config `solace_tide_dose_every = 4` | **FAIL** (decision doc stale) |
| 5 | INTEGRATION_DECISION: "known beam routes to HOME 60 % in raids 1-3, then 10 %" | config `early_raids 4`, `early_route_pct 100`, `known_route_pct 0` | **FAIL** (doc stale) |
| 6 | GDD §11.6: enemy HP base × 1.6^(tier−1) | config `enemy_hp_scale_by_tier 1.25 / 2 / 3.2 / 5.12` (RP1-d) | **FAIL** (GDD §11.6 not updated; only the A.3 note was) |
| 7 | GDD §11.5 Exploit +5, §4.2 death 10 + tier, §5.4 2 rookies / 20 Schematics | config `exploit_heat 5`, `death_heat_base 10`, `starting_rookies 2`, `starting_schematics 20` | **PASS** |
| 8 | GDD §7.2 clean defense +5 Heat and tier Schematics | config `clean_defense_heat 5`, `raid_schematics_by_tier 8/12/18/25`; spec §2 clean reward | **PASS** |
| 9 | REST heals 35 % | config `rest_heal_pct 35`, DECISIONS RG-02 | **PASS** |
| 10 | INTEGRATION_DECISION table "skilled loss 0.00 at 12 netruns" | superseded by H7C 0.112 (DECISIONS 2026-10-26) | **FAIL as current** (historical row) |

---

## 4. Cohesion questions

### One verb or many?
- **Wheel combat** asks for alignment: count ticks, pick an offset, sequence the manipulations.
- **Tide raid** asks for path reading: which typed beam crosses which owned Site, where a D/N/E sentry blocks, and whether to pay +2 Heat to answer the sealed B line.
- **City map** asks for route and pressure planning: tier chains, Exploit Sites, retakes.

Under the wheel these are three unrelated skills joined only by the preview contract ("preview = result" holds in all three: GDD §2.10, the Tide's `project_tide_raid`, the Site file). That is variety, but it costs re-learning. The raid has its own nouns (beam, sealed, hunter, ghost, DECAY, DIVERT) and none of them reuse a combat noun.

Under Waves, combat and raid become one family: printed incoming lines, typed blocking (Brace ≈ sentry), and what lands on you against what you give up (soak ≈ sacrifice). It is the stronger cohesion bet. It contradicts pillar 1 ("precision is the currency of skill"), which would have to be rewritten as "reading the printed future is the skill".

### Damage bands across a run
Bands are HP lost per enemy turn. At ~6.2 enemy turns per Waves fight, each band costs per fight:

| Band | Per turn | Per fight | Fights from full HP, no heal | With one REST (+35 %) |
|---|---|---|---|---|
| best | 0-5 % (mid 2.5) | ~16 % | ~6 | ~8 |
| great | 3-8 % (mid 5.5) | ~34 % | ~3 | ~4 |
| good | 5-12 % (mid 8.5) | ~53 % | ~2 | ~2.5 |
| okay | 8-15 % (mid 11.5) | ~71 % | ~1.4 | ~1.9 |
| bad | 12-20 % | ~100 % | 1 | 1.4 |

A GDD netrun is ~5 combats plus the final Rack (§4.2). At the designer's bands only "best" play finishes a netrun if fight HP is run HP. "Okay" play loses an operative every netrun. Each death adds +10+tier Heat, so 8-24 runs at that pace would cross every MAJOR threshold and reach the Purge. The roster (2 rookies, recruits at 15 Schematics against a T1 Rack paying 10) cannot carry it.

The bands work only in one of two forms:
- as **per-fight** bands on a separate fight pool, with a small fixed conversion into run HP (see change 1);
- or with fights cut to ~2 per netrun, which breaks §4.2 and §11.8 pacing.

Fight length is a second problem. Waves fights run 6.6-7.0 turns against 1.5-3.5 for T1 wheel normals (TARGETS.md). Five of them do not fit a 15-minute netrun, and the Bloom charges per fight turn.

The shipped wheel fits: T1 normals at ≤ 13 %/fight are inside "best/great". The T4 bands (≤ 35 of 60) need REST and veterans, which matches "difficulty scales with what veterans carry" (§5.3).

### Heat as the spine
Heat touches nearly every layer:
- netrun: Racks, Exploits and Elites add it; the Bloom pace is +10…+60 % by band (S2); elites are more frequent at 25+;
- combat: +1 resistance at 50 (**wheel only; meaningless in Waves**);
- raid: HOME damage by band, hand size +1 per band, extra known beams at 75/100, +2 Heat per card response, +5 on a clean defense;
- campaign: purchases −7 for 25 (+5 each).

Can a player ignore it? Partly. Under the Tide, raids come every 3 netruns whatever the Heat, so Heat no longer decides *when* the corp hits you, only how hard. Nothing in the rules gates the breach on Heat: the reference policy's "breach at Heat ≤ 10" is a strategist setting, not a game rule (SOLACE_BAL_r2). A player can rush the breach hot.

Heat is still the best spine in the game, but it has become a strength dial rather than a clock. Under Waves, Trace → Heat would make combat the largest Heat source and swamp the rest.

### Raid versus netrun time
- Measured 0.39 raids per netrun (H7C) and a GDD raid ≈ 5 min.
- At the heuristic campaign length (29 runs), that is about 11 raids, ~55 min of ~450, about 12 % of play time.
- At the fast path (8-11 runs) it is 3-4 raids.

The share is right. The felt cause is weaker. A cadence raid reads as "it's been three runs", an interruption. A threshold, story or retaliation raid reads as a consequence. The Tide also shows its "why" chain (Heat 51 > 50) only for threshold raids.

The consequence side is strong: Sites lost become INFECTED cards, the Bloom starts closer next netrun, and the boss gets bigger. That is the best-coupled part of the game.

### Combat swap risk
See §5 below. In short: everything in GDD §2, §6, the §5.2 class table, the §4.3 combat modifiers, §9.2, §9.5, §10, Appendix A.1-A.4 and the Solace enemy roster is wheel-specific. HP, Heat and Bloom pacing all need re-sizing.

### Fiction fit
What fits:
- Solace sells subscription implants, bricks non-payers, and (the Tide ruling) infects the city to sell the antidote.
- The mechanics tell this: the Bloom chases you in its systems, lost districts become INFECTED cards in your own deck, doses are stolen antidote samples that cure a district, the boss is stronger the more the city is infected, and the win is leaking the antidote. That is one story told through rules, and it is the game's best idea.

What doesn't fit:
- The operative's personal stake (permadeath, rank) never meets the city's (RD-03).
- Combat's tie to the implant story is only the Dose slice / CORRUPTED.
- Waves inverts the netrun's role: the operative is the intruder, yet Waves has them defending a "code base" against incoming waves.
- **Name collisions blur the fiction:**
  - Solace's combat DOSE slice applies CORRUPTED, while the Tide's DOSE cures;
  - an INFECT slice type sits next to INFECTED cards and the CORRUPTED status;
  - SHIELD is both a combat slice and a Tide sentry state;
  - DETOUR is shown as SANDBOX, and the SANDBOX slice is shown as SHIELD (GDD §2.6).

### Onboarding load (concepts a new player must hold)

| Layer | Concepts (count) | Count |
|---|---|---|
| Wheel combat | ticks/slices, pointer, 3 tiers, NULL, 8 slice types, nudge / spin / flip / respin / freeze, resistance, RAM + free nudge, block vs shield vs sandbox charge, hub, inner ring, satellites, drones, 3 statuses, preview chips, rewind + checkpoint, Firmware, Daemons | ~30 |
| Netrun | 10 node kinds (incl. REST / WORKSHOP / CACHE), Cycles, banking, Racks, Exploit on final Rack, Bloom front / pace / CAUGHT, death vs completion, Rank | ~14 |
| Campaign / HQ | Sites, tiers / chains, claim, 6 node types, Schematics, 5 Heat bands + thresholds, Exploits ×3, stationing, recruit, repair / patch, retake, profile / ICE | ~20 |
| Tide raid | beams (known / sealed A / sealed B / hunter), route vs street, D/N/E types, GUARD / SHIFT / JAM, 7 responses, ghost, INFECTED, DOSE, DECAY, spread, CITY LOST, 5 outcome tiers, sentry shield, unguarded falls, PATCH / REPAIR / CLEAN / COOL | ~25 |
| **Total (wheel)** | | **~89** |
| Waves E10 instead of wheel | rings ×3, sectors, shared printed rotation, Hold / Twist, 4 units + Ring + Adjuster, growth, wound cap, shield / armor / ward, tower slices + pips, Brace, soak, Trigger + refund, Trace / lockdown, Shove / Pull / Firewall, star challenges | ~25 (total ~84) |

What could be merged or cut:
1. **Merge Heat and Trace** into one meter in combat (Waves): Trace *is* Heat, shown live.
2. **Cut one of block / shield / sandbox-charge** (three soak words in the wheel).
3. **Cut the inner ring or the satellites** from the T1 onboarding (introduce them at Rank 1 / T2 as the GDD already half does).
4. **Tide responses:** fold JAM_B into JAM and DIVERT into REDEPLOY (7 → 5).
5. **Rename the collisions:** DOSE ×2, SANDBOX / SHIELD / DETOUR, INFECT / INFECTED / CORRUPTED.
6. **Stars:** either feed them into existing rewards or cut them. A fourth reward axis with no payout is pure load.

---

## 5. Combat swap list: what moving to Shifting Waves E10 breaks, by GDD section

| GDD section | What breaks / needs redesign |
|---|---|
| §1.1 Pitch, §1.2 pillar 1, pillar 4 | "Every action resolves through spinning wheels", "precision / alignment is the skill" and "wheel mechanics exist only in combat" must be rewritten (Waves has no precision tiers; the tower is turned only by cards). Pillar 4's split between raid and combat stops being true in spirit (both become defense). |
| §2.1-2.11 (all) | Replaced. Wheel anatomy, turn flow, resolution math, precision tiers, manipulation table, slice types, Pointer rule, satellites, hubs, statuses, preview / rewind, boss pointer phases. Rewind changes from "back to the last random event" to "back to turn start" (the Waves checkpoint). |
| §2.9 Statuses | CORRUPTED / OVERCLOCKED / ENCRYPTED have no target. Solace's DOSE identity goes with them. |
| §4.2 Netrun | ~5 fights × 6.6-7 turns breaks the 15-min pacing. HP carry (15-HP pool) breaks survival (§4 above). The Elite / Server Rack "elite-strength combat" needs Waves elite lineups. REST PATCH 35 % of 15 HP = 5 HP. |
| §4.2 + Bloom (DECISIONS S3) | The Bloom's per-fight-turn pace must be retuned for fights 2-4× longer. |
| §4.3 Heat modifiers | "Elites more frequent" still works. "All enemies +1 resistance" has no meaning (Waves has no resistance) and needs a Waves equivalent (e.g. +1 growth). |
| §5.1-5.2 Classes | The HP column (60/50/55/45 vs 15), the wheels, the Hub Core passives, the Perfect hooks and Botnet drones are all wheel rules. Waves has Breaker and Ghost towers (codebase.md, E3 text), not four. The station bonuses are already superseded by Tide class cards (R-C), so they survive. |
| §5.3 Rank | "Class Inner Ring installed", "Upgraded Hub Core", "segment swap": every rank reward is a wheel feature and needs a Waves rank ladder (more rings? tower slice slots?). |
| §6.1 Firmware | All 6 (Patch+, Hardened, Burner, Leech, Mirror, Shunt) are slice-under-pointer rules. They need a tower-slice version (reward slices RAILGUN / BULWARK / THORN exist in E3 text only). |
| §6.2 Daemons | 9 of 10 key on Perfect, NULL or nudges (Clean Signal, Cold Exit, Fault Tolerance, Kernel Sync, Zero Day, Linked Bus, Stolen Intent, Twin Pointer, Botnet Seed). Scrubber alone survives. Two Heat sinks (Clean Signal, Cold Exit) disappear. |
| §6.4 Inner Ring | No equivalent. |
| §6.3 / §11.2 Acquisition and shop | Card / Firmware / Daemon / slice-overwrite prices and the WORKSHOP node (slice refit) need Waves items. Card removal survives. |
| §11.3 RAM | +4 / turn, max 12, respin 4: Waves RAM is 4 flat with no carry. |
| §11.5 Heat sources | Add Trace → Heat at a stated rate (today ~2.1-2.5 per fight, unscaled). Burner trigger +1 goes. |
| §11.6 Scaling | The HP × tier and damage × tier formulas need Waves analogues (unit HP / hit pips, lineup size, growth). |
| §11.7 Exploits | Intel ("reveals boss phases and pointer moves"), Breach ("one fewer pointer") and Virus ("CORRUPTED slices") are all wheel-specific. The tide's R-F (+25 % boss HP per INFECTED) needs a Waves boss. |
| §11.9 ICE | "+1 resistance", "no free nudge on turn 1", "bosses change pointers earlier", "final boss +1 pointer", the Bug card (drains RAM): all need rewriting. |
| §8.3-8.5 Corporations | Each corp's combat identity is a wheel rule: Solace self-heal / Dose / Compliance Lock, Meridian WEIGHT / PRIORITY / Conveyors, Halcyon Citations, Orbital Flares / orbit, REBEL_CELL mirror elites "use your wheel". All need Waves units. |
| §9.2, §9.5, §10 | Combat readability, Q/E nudge keys, and the ratchet audio ("players can hear wheel position") are wheel presentation. |
| App. A.1-A.4 | Starting decks, the shared pool of 20 (rotation / precision groups), the Solace enemy table and the slice firmware are all replaced. |
| §4.5, §2.10 save | Mid-fight save must save the Waves state (exists in WavesSession). Low risk. |
| Unchanged | §3 territory, §4.1 grid, the Tide (§7 as superseded), profile, Schematics economy. The Tide's D/N/E typed sentries could reuse Waves unit types (a cohesion gain). |

---

## 6. The 5 changes that would most raise cohesion
None adds a layer or a currency.

1. **[Combat ↔ Netrun] Size combat damage to the netrun, not to the fight.**
   - Set the bands as "share of run HP per normal fight" (target: good play ≤ 15 % per T1 normal, so ~5 fights + 1 REST fit).
   - For Waves, keep the 15-pip fight pool and pay run HP only for pips lost beyond a per-fight allowance (or at a fixed rate, e.g. 1 pip = 2 run HP).
   - Measure fights per netrun survived at each band in the census before any other Waves tuning.
   - Also cap fight length (or cut the Waves lineup from 6 waves to 4) so 5 fights fit 15 minutes and the Bloom pace.
2. **[Heat, all layers] Make Heat one honest clock.**
   - (a) Let threshold crossings, not a 3-netrun cadence, fire most raids. Keep the cadence only as a floor, e.g. every 5, so the raid always reads as a consequence.
   - (b) Replace the clean-defense +5 with Heat from the responses actually played (already +2 each), so good defense is not punished.
   - (c) If Waves ships, Trace → Heat at a rate that keeps a netrun's combat Heat ≤ one Rack (e.g. Heat = floor(Trace / 2) per fight).
3. **[Raid ↔ Roster] Put operatives at stake in the raid without killing them.**
   - A stationed operative whose Site falls TAKEN during the raid starts their next netrun wounded (e.g. −25 % HP) or is unavailable for one netrun.
   - This turns stationing into a real "risk an operative for the network" trade (A, K). It keeps RD-03 (no raid deaths).
4. **[Combat → Raid] Feed fight results into the Tide deck, not a new reward track.**
   - Stars (Waves) or Perfect streaks (wheel) pay into existing campaign objects: a star = a DOSE card, a raid-deck sentry card or a −Heat tick.
   - Then fight skill reaches the city and the stars mean something (closes missing link 2b).
5. **[Docs / onboarding, every layer] Rewrite the GDD to the shipped game and remove the name collisions.**
   - GDD §1.2 pillar 4, §1.3 (CITY LOST loss), §3.3 (DECAY, unguarded falls, retake via R-K), §4.2 (the Bloom), §4.4 (cadence, claim / node raids off), §5.2 station bonuses → class cards, §7 → the Tide, §11.4 raid pay, §11.6 HP scale, §11.7 INFECTED boss scaling and breach retry.
   - Rename DOSE (combat) vs DOSE (Tide), the SANDBOX / SHIELD / DETOUR triple, and INFECT / INFECTED / CORRUPTED.
   - Fold the Tide's 7 responses to 5.
   - Today the source of truth describes a game that no longer exists, so every agent and tester re-learns the game from the code.

### Where the GDD and the shipped Tide disagree (cohesion findings in themselves)
- **§1.2 pillar 4 / §7.** "Raids are deterministic graph auto-battles with a planning phase." The Tide has a card hand drawn from a seeded stream, sealed lines revealed after the PLAN, and a RESPONSE step. Each outcome is exact, but the raid is no longer a placed-asset auto-battle.
- **§1.3 loss.** The GDD has home integrity 0 only. The Tide adds CITY LOST (INFECTED outnumber healthy cards, R-E / R-I).
- **§1.3 win, §11.7.** The breach now gets one retry, then the Exploits are spent (Phase 1 rule 2). The boss gains +25 % HP per INFECTED card (R-F). The GDD has neither.
- **§3.3.** The GDD says DOWN can be repaired for 50 %. The Tide adds DECAY (still DOWN at the next raid → TAKEN, R-H) and unguarded falls (DOWN with no sentry → TAKEN at raid close, H7c). The GDD's Reclaim is a "single combat, tiny rewards"; the Tide's retake is a full netrun that brings the Site back with a Firewall Relay installed for free (R-K).
- **§4.4.** The GDD fires raids from Heat thresholds, claims, built nodes, story and retaliation. The Tide uses a 3-netrun cadence or a first threshold crossing. Claim and node-built raids are off; story and retaliation are kept.
- **§5.2 station bonus column, §7.3 Armory.** The Armory and station bonuses are replaced by deck cards (R-C: Turret → D GUARD, ICE Lock → N JAM, Decoy → E SHIFT; each class adds a card). Armory max 6 assets and "assets persist on their node" do not apply.
- **§7.1 setup ~4 min / §7.2 30-step playout / A.5 threats.** These describe the old resolver, which still runs for the other corporations, so the GDD describes Meridian / Halcyon / Orbital raids and not Solace's.
- **§3.2 Proxy Relay / Heat objective Sites.** These were the infection cure and are dropped for Solace (doses cure now; Phase 2b R-G). The GDD still lists them.
- **§4.2 and the GDD as a whole.** The Solace Bloom (street virus front, CAUGHT death, Heat-scaled pace, INFECTED-shifted start, Exploit slow-downs) is not in the GDD at all.
- **INTEGRATION_DECISION.md itself** is stale against config: DOSE every 2nd netrun vs `dose_every 4`; early-threat 60 % / 10 % vs `early_route_pct 100 / known_route_pct 0`; "skilled never loses" vs H7C 0.112.

---

## 7. Unverified
- Okay-human death rate per netrun with the wheel. Only the reference (0-2 deaths per campaign) and builtin (16-28) bots are measured; human play never got past T1 (PB-SOL-1, PB-012).
- Whether Waves E10's 15 HP is meant to be the operative's run HP or a per-fight pool. The E9 soak text says HP "carries through the run", while E3's "Carry-over" names only slice HP and Trace. The netrun brief maps `hp_left` to run HP.
- Waves fight length against the Bloom pace: not measured; the Bloom pace numbers were not read.
- Tide time per raid in real play (GDD ~5 min). No measurement found.
- The +25 % boss HP per INFECTED card under the reference policy (calibrated on the builtin bot; DECISIONS says re-measure).
- The wheel census "bot HP lost 18.9" (RP2): which tier mix and per-fight vs per-campaign was not confirmed. I used TARGETS.md T1 bands instead.
- Whether Proxy Relay still gives −1 Heat per run for Solace (only its infection cure was dropped).
- Heuristic campaign length after the Tide (29 runs was measured before the Tide port).
- No Godot run, no plate read beyond `p1_decide.png`. Raid and city screens were not seen.
