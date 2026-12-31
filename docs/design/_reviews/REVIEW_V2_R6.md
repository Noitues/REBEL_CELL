VERDICT: The v2 layers now feed each other through Heat, run HP, Sites, INFECTED and the build. They read as one game on paper. Three weak links still keep it a set of good systems rather than one tight game: the careful route beats the hungry one, most INFECTED cards come from home hits the player cannot stop, and the campaign's win-path arithmetic contradicts itself.

Round v2_r6 · fresh full-game critic · branch game-v2 (worktree rebel-cell-combat-critic-91c106), read-only · 2026-10-29
Scope note honored: thin content is not scored down. Content caps are marked as such.

## 2. Score

| Letter | Score | Ceiling | What caps it (rules / content / presentation) |
|---|---|---|---|
| **L** Loop clarity | 6 | 8 | **Rules/text:** the win path contradicts itself (8-run locked target vs the 14-Site breach; §1.3 omits the Site count). Several headline numbers come from configs that are no longer adopted (§11.7 clean 41 %, §7.4 T3 Bugs, §5.3 veteran ratio). **Presentation:** the playtests show players could not read the city (PB-SOL-1 C-01, 5 of 5 testers). |
| **K** Stakes chain | 6 | 8 | **Rules:** home is hit in about 3 raids of 4 by structure, and each hit adds INFECTED. So most Bugs are a tax, not a consequence. Two of the four star challenges are dead (3 %, 0.5 %). Good and okay players survive the same (82.5 vs 84.0 %), so combat skill barely reaches the netrun's outcome. |
| **T** Tension curve | 6 | 8 | **Rules:** careful routing loses less and finishes faster than hungry routing (12.4 vs 19.0 % loss; 20.1 vs 22.1 attempts), which is a solved state. COOL is neutral. Rank never gates. Heat ramps well: the average campaign ends at 88 and 39 % of campaigns touch 100 late. Death-spiral guards are in place (2-INFECTED hand cap, 2-Bug cap, free recruit). |
| **V** Variety without re-learning | 6 | 7 | **Rules:** one reading verb runs through combat, raid and route ("printed incoming lines, answers, exact preview"). The concept load is about 95 (section 5), and Trigger has two reach rules depending on fight type. **Content cap:** one class, so variety between runs comes from the build only (expected). |
| **F** Fiction fit | 7 | 8 | **Content cap:** Solace's units have no identity yet (enemy design pass). The rules tell the story well: run HP is implant integrity, Bugs are named after lost Sites, DOSEs are stolen antidote samples, and infection scales the Genome Core. |
| **A** Agency across layers | 6 | 8 | **Rules:** the real trades are station vs run, carrying DOSEs vs keeping them home, jack out, soak, and CLEAN vs repair vs COOL. The headline trade, risking the operative for a reward, is dominated (careful wins), and Elite rewards buff only the operative, never the network. |
| **Total** | **37 / 60** | **47** | Anchors: Monster Train ~38, Slay the Spire ~44. |

## 3. Cold map (written after the GDD and before the other sources)

```
PROFILE  ── Schematics-bought unlocks (classes 80, home variants, nodes) ── ICE ladder (20 levels)
   │
CAMPAIGN (Solace City Grid: home + 10 T1, 8 chains T1→T2→T3 → Genome Core T4, 4 Heat-objective Sites)
   │  resources: Schematics (Racks, clean raids, Cycles 40:1, Vault)  ·  Heat 0-100 (5 bands)  ·  roster (2 rookies, +15 each)
   │  HQ: install nodes (reach), repair DOWN Sites (saves them from falling), repair home, CLEAN (−1 INFECTED), COOL (−10 Heat),
   │      station an operative (raid card, +1 Rank on clean, wounded if TAKEN), pick a Site + an operative
   │
   ├─► NETRUN (one operative, one Site, ~15 min, 7 layers, ~5.4 fights)
   │     run HP 30 = implant integrity; REST +9; Bloom front chases (gap; DOSE −1000; Heat speeds it)
   │     Bug cards in the deck = INFECTED Sites (cap 2)
   │     nodes: Router / Elite (+2 Heat, Firmware offer) / layer-4 Rack (optional; Schematics + Firmware + Daemon)
   │            / Mainframe / REST / WORKSHOP / CACHE / Terminal / final Rack (Site objective, +2..8 Heat)
   │     FIGHT (Shifting Waves): 6-slice tower, 3 printed rings, 4 waves + climax, 4 RAM, 14 cards;
   │            HP lost = run HP; stars → Cycles / card / Firmware / Daemon / DOSE / MEND
   │     exits: clear (Site claimable, Rank +1, Cycles→Schematics) · jack out (keep build and bank; no clear, no Rank)
   │            · death (operative and unbanked lost, +10+tier Heat)
   │
   ├─► HEAT  ← Elites, final Racks, Exploits, deaths, ghost, responses;  → sinks: objectives, Proxy, COOL, clean raids
   │     bands raise the Adjuster's frequency (FLAGGED, HUNTED), Bloom pace, known beams and home damage
   │     raid queued at every 13 Heat gained / a MAJOR crossing / 5 netruns (backstop), played at HQ
   │
   └─► INFECTED TIDE RAID (~5 min, at HQ)
         SPREAD (DOSEs cancel) → lines from the Genome Core (known, sealed A/B, hunter) → hand 5 → 2 sentries (+ ghost)
         → response HOLD/SHIFT/JAM → resolve: OK→DOWN→TAKEN; ROUTE hits home 5..25
         outputs: DOWN Sites (fall at the next raid unless repaired), TAKEN → INFECTED card → Bug in netruns
                  and +25 % Core HP; clean = Schematics, −5 Heat, Rank on post
         losses: home 0 (BREACHED), INFECTED > healthy (CITY LOST)

WIN: 3 Exploits + a Rank 3 operative + 14 owned Sites → launch from an owned T3 → breach ladder (7 fights + mini-boss + Core)
```

Cold read: each layer has an obvious job. Combat converts skill into run HP. The netrun converts run HP into Sites, build and Heat. Heat converts into raids, and raids convert into Sites lost and INFECTED, which come back into netruns as Bugs. The loop is closed. My first questions on the cold read: (a) can 8 runs ever win, when 14 Sites are needed? (b) why would anyone route hungry? (c) is the home hit, the most common raid outcome, a choice at all?

## 4. Stakes chain

| # | Link | Felt | Chosen | Sized | Evidence / verdict |
|---|---|---|---|---|---|
| 1a | Fight HP loss → run HP | Yes: the same pips, and the preview shows "lands → through" | Yes: soak trades slices for run HP; Brace | Yes: okay 2.9 / 4.9 / 7.7 pips per Router / Elite / final Rack of 30 (netrun_m1/tables.md) | **Strong.** |
| 1b | Run HP across the netrun → death or jack out | Yes: HP carries, and the final Rack's lineup is printed at launch | Yes: route, REST vs REWIRE, jack out below 9 HP | Partly: okay 84.0 % survival, novice 9.8 % (33 % with jack out). Good 82.5 % is **not above okay**. With jack out, good clears less (74.8 vs 80.4 %) | **One-way for skill.** Skill buys more fights (6.20 vs 5.39) instead of survival. The campaign sim models okay play only, so it is unverified whether those fights pay back. |
| 1c | Death → roster, Heat, tier access | Yes: +10+tier Heat ≈ one raid by itself (R = 13) | Yes: jack out avoids it | Yes: about 3.2 deaths per campaign (F_L okay). A veteran is ×1.21-1.31 of T1 vs a starting deck at ×1.69-2.92 | **Strong**, the best link in the game. Losing a veteran loses the build that makes high tiers survivable. Tier access is cheap to regain (Rank 3 by attempt ~3). |
| 2a | Fight rewards and stars → build | Partly: each challenge names its reward type | Yes: pick which challenge to chase | **No:** met rates (okay) are 25 / 11 / 3 / 0.5 %. Two of four are dead | **Weak lever.** The structure is right and the sizing is off. The GDD (§2.11) already flags it. |
| 2b | Build → power in later fights | Yes: the tier table shows the veteran gap | Yes: Elite Firmware, layer-4 Rack, WORKSHOP, Mainframe | Yes, for placeholder chips: 1 shot chip ≈ one tier step (B1, §6.1) | **Wired in the sim only via placeholders.** The real sim has no Firmware or Daemon hooks (§13.10). Cycles spent do not strengthen the deck in the campaign sim (§13.15). |
| 3a | Netrun → Heat → raid | Yes: R = 13 gained; Elites +2, final Rack +2..8, deaths +11..14 | Yes: route Elites or not, die or jack out | Yes: raids every ~2 attempts (10.7 raids / 21.8 attempts, F_L okay) | **Strong, maybe too strong.** Careful routing is strictly better (section 5). |
| 3b | Raid → Sites lost | Yes: every Site shows its projected outcome | Yes: sentries, ghost, response, HQ repair (fall at the next raid) | Yes: about 7 Sites lost and about 34 repairs per campaign under the adopted 14-Site plan | **Good.** M6's fall rule gives HQ repair a job. |
| 3c | Sites lost / home hit → INFECTED → Bugs in netruns | **Mixed:** Bugs are named after the Site, but home is hit in ~72-75 % of raids by structure and each home hit adds INFECTED | **Weak:** most INFECTED come from the home hit, which 2 sentries cannot cover (two sealed lines of distinct types) | Yes: one Bug ×1.29 per T1 normal fight (okay), and each INFECTED costs ~14 points of breach survival | **Partly a tax, not a consequence.** CLEAN (10) is an auto-spend in the sim. |
| 3d | INFECTED → Genome Core / CITY LOST | Yes: +25 % Core HP each (cap 2); the PLAN banner warns "1 more = CITY LOST" | Yes: CLEAN or a DOSE at SPREAD | Yes: breach 73 / 57 / 45 % at 0 / 1 / 2 INFECTED | **Strong** at the end of the game. **Double-counted?** No: the Bloom nudge was removed (Q2), so a netrun counts it once (Bug) and the breach once (Core HP). |
| 3e | DOSE: city vs operative | Yes: one object | Yes: carry up to 2 for the Bloom, or keep for SPREAD | Yes at T3-T4: HUNTED T4 needs 1.08 DOSEs on average. PURGE T3-T4 needs 1.3-2.5, above the carry cap of 2 | **A good cross-layer trade.** Caveat: the 2.5 need at PURGE T4 exceeds the carry cap, so a structural CAUGHT risk exists there (unverified magnitude). |
| 4 | Schematics → unlocks across campaigns | Not felt until the campaign ends | Yes: spend now (nodes, CLEAN) vs bank for an unlock | Unverified: 1,300-1,900 Schematics at the end in the old build; the v2 campaign sim ends near 33 (F_L `cSch`, clean income only) | **Unmeasured in v2.** Profile unlocks compete with in-campaign spending, but no v2 sim reports the leftover. |
| 5 | Raid → roster (stationing) | Yes | Yes: an operative on post gives up runs | Weakly: clean defense is 28 % of raids under the adopted plan, so +1 Rank on post is rare. Wounds are measured | **Present but small.** Rank is not a gate anyway. |

## 5. Cohesion answers

**One verb or many?** One verb, applied four ways. In combat you read printed incoming lines and sequence answers. In the raid you read printed lines (known beams, candidate sealed lines) and place typed answers. On the netrun map you read printed threats (the Adjuster flags, the final Rack's lineup and danger label, the Bloom gap). The campaign has a printed Heat cadence (13 gained → a raid) and band effects. This is a real strength: Pillar 4's "one way of reading" is earned. The re-learning cost is in the vocabulary inside each layer, not in the skill. Combat alone carries about 30 concepts, and two of them depend on the node type (Trigger reach; the Adjuster's presence).

**Run HP economy.** Okay play: 2.9 pips per Router, 4.9 per Elite, 7.7 at the final Rack, against 30 HP plus a REST of 9. That is about 8 Routers' worth, while a run is ~5.4 fights, so okay play survives 84 % and dies mostly at the final Rack (93 of 130 deaths). Good play loses 2.55 / 3.3 / 5.5 pips, but it routes into more fights (6.2) and survives 82.5 %, no better than okay. The novice loses 7.0 / 10.4 / 15.6 pips and dies in fights 2-4 (9.8 %; 33 % with jack out). This fits a ~15-minute netrun (5.4 fights × 4.8 turns) and gives about 3.2 deaths per campaign of ~22 attempts. That fits a 2-rookie roster with 15-Schematic recruits, and a death is about one raid of Heat. **Problem:** skill above okay does not show in survival or in clears. The game pays skill in extra fights (rewards), and no campaign sim measures whether those rewards matter. Until it does, "foresight is the currency of skill" is true inside a fight and unproven across a run.

**Heat as the spine.** Yes. Heat touches every layer. The netrun adds it (Elites, final Racks, Exploits, deaths) and is shaped by it (extra Elite at NOTICED, the Adjuster in 2 Routers in 3 at FLAGGED and every Router at HUNTED, Bloom pace). The raid is triggered by it (R = 13) and scaled by it (known beams, home hit 5-25). Clean defenses cool it (−5). HQ spends against it (COOL). Can it be ignored? Not really: R = 13 means a death alone queues a raid, and FLAGGED adds 11-18 % HP per normal fight. The flaw is that the only good answer is "take less Heat": careful routing dominates (12.4 % loss vs 19.0 % hungry, and faster). COOL is neutral (M6). The spine is load-bearing but one-directional: Heat is only ever a cost. Nothing in the game lets the player cash in high Heat for anything.

**Raid versus netrun time.** About 10.7 raids × ~5 min ≈ 55 min against ~22 attempts × ~15 min ≈ 5.5 h, so the raid takes about 14 % of the time. That share is right for a consequence layer. It does feel like a consequence: R counts the player's own Heat gains, and raids never interrupt a run. The cadence is high, though: one raid every ~2 attempts. Most raids end with a structural home hit plus an INFECTED card. Raids are frequent and their most common result is not a choice, which is what makes them feel like an interruption.

**Internal consistency:** see section 6.

**Fiction fit.** Strong and mechanical. Run HP is implant integrity, and death is bricking. Solace infects the city, and lost districts ride into your rig as Bugs named after them. DOSEs are stolen antidote samples, spent either to save a district or to outrun the Bloom. The Genome Core grows with the infection. The "Claims Adjuster" boss reads as insurance software. The one seam: the operative is the intruder, yet they defend a static tower against waves. The GDD explains it (the rig is the foothold), but the board reads as tower defense. That is a content and presentation cap.

**Onboarding load** (my count of distinct rules or objects a player must hold):
- Combat ~30: tower, 4 slice abilities, slice HP and breaking, 3 rings, shared rotation, SET step, lineup and climax, 5 unit kinds, widths and Halo, 3 defenses plus ward, growth, the wounds rule, Glitch disable, the Adjuster (cycle, range, lash, ward, kill), RAM, hand, 11 card verbs, Trigger reach (2 rules) and refund, soak, Brace, preview and rewind, 4 challenges.
- Netrun ~20: run HP, 9 node kinds, Bloom (gap, 4 bands, pace, DOSE), jack out (2 points), Cycles, assets (banked or unbanked), Firmware, Daemons, Bugs, MEND, the death rule.
- Campaign ~25: Site tiers, 3 Exploits with 2-4 effects each, 7 node kinds plus upgrades, 3 Site states and the fall rule, claim reach, Schematics, 5 Heat bands, MAJOR levels and re-arm, R and the backstop, Rank, stationing and wounds, recruits, CLEAN, COOL, repair, the 14-Site breach, the breach ladder (WARD and BILLING, cross toll, ward rests).
- Raid ~20: line types D/N/E, ROUTE and STREET, known, sealed A/B, hunter, hand, sentries, ghost and kit, HOLD/SHIFT/JAM, the one-beam shield, SPREAD, the INFECTED hand cap, 4 outcome tiers plus the separate "clean" test, BREACHED, CITY LOST.
- **Total ≈ 95.** Merge or cut candidates (no new content):
  1. The raid has two outcome systems: the tiers (BREACHED / DAMAGED / SITES LOST / HOLDS) and the separate clean test (no TAKEN, ≤ 2 DOWN). Make "clean" one of the tiers.
  2. Trigger reach by fight type → one rule keyed to a visible object: "while the Adjuster is on the board, Trigger reaches ring +1". It covers Elites and Racks, adds Adjuster Routers, and makes the exception readable on the board. A sim can measure it.
  3. Three step-modifying tools (Hold, Twist, SET) is a lot for one axis. Keep them, but teach SET as Hold's sibling.
  4. Each Exploit has 3-4 effects. Pick 2 each for the vertical.
  5. Jack out at 2 points → the layer-6 exit only, if a sim confirms the layer-4 exit is used little (3.4-3.7 % of runs for good and okay).

**Levers.**

| Lever | Written | Wired to a rule | Sized | Verdict |
|---|---|---|---|---|
| Tier scaling | Yes (§11.5 table, lever list) | Yes: wave density and climax per tier, the Adjuster frequency per band | Yes: starting deck ×1.69 / 1.91 / 2.92, veteran ×1.31 / 1.29 / 1.21 | **Live.** T4 sits at the band's low edge, and several levers are measured inert (step mix, +1 hit). Fine. |
| Rank and veteran growth | Yes (§5.3 rank table: socket, refit, passive, station card) | **No:** `rank_reward_data.gd` is wheel-shaped, the sim has no rank reward, and +1 HP is retired | No | **Dead lever.** Rank is neither a gate (Rank 3 by attempt ~3; the breach comes at ~22) nor a reward yet. §13.10 still lists "HP pip" among the port fields after it was retired. |
| Build diversity (slices, Firmware, Daemons, cards, classes, star types) | Yes (§6.4) | Partly: WORKSHOP slices, star reward types and the Elite Firmware offer are rules. The Waves sim has no Firmware or Daemon hook points (§13.10). The B1 placeholders exist on E11 | Placeholder only (B1) | **Written, partly wired.** It needs the hook points in the reference sim before the content pass, or the sizing rule (§6.1, measured under E11) is unverifiable under E12. |
| Campaign growth (nodes and upgrades, Exploits, defense deck, profile, ICE) | Yes (§11.5) | Yes: upgrades raise node effects; assets and station cards grow the defense deck | Partly: node upgrades and profile spend are unmeasured in v2; ICE 5/14/15/19/20 are reserved and inert | **Mostly live.** Profile spend vs in-campaign spend is unmeasured. |

## 6. Contradictions list

| # | Where | Sources | Which side should win |
|---|---|---|---|
| C1 | **Win-path arithmetic** | §4.1 "Minimum winning path (locked target): 8 runs"; §11.7 "Fast campaign: 8 runs"; §11.4 "fast 8-run path … 3.5 raids" vs §11.6 "a network of 14 owned Sites" (each needs a netrun clear, §3.1). The minimum is now about 15 runs | The 14-Site rule (M6 measured it as the fix for short campaigns). Rewrite the "locked" 8-run target, and re-run the fast-path Heat and raid numbers on a ~15-run path, or ask the designer to unlock the target. |
| C2 | Win condition | §1.3 "3 Exploits and a Rank 3 operative" omits the 14 Sites and the T3 launch (§11.6) | §11.6. |
| C3 | Clean-defense rate and city numbers | §7.3 and §11.7 "about 41 % of raids", "Sites lost … about 5", "repairs … about 19" vs campaign_m6/cfg9b_out.json: the adopted 14-Site plan (F_L1.60_sp50, the same row that gives the 17 % / 12 / 19 losses and ~22 attempts) shows clean **28 %**, Sites lost **7.0**, repairs **34**. The 41 % / 4.8 / 18-19 figures match the 9-Site F_S rows | The F_L rows (one source). It also matters for design: the clean reward (Schematics, −5 Heat, Rank on post) fires in ~1 raid of 4, not 2 of 5. |
| C4 | T3 Bug numbers | §7.4 "At T3 … survival 51.7 → 45.5 → 34.8 %" (heat_m2/task1.md: T3 at 8.28 pips, the pre-retune T3 lever) vs the adopted T3 (5.53 pips, §11.5) | Re-measure at the adopted T3. The current text describes today's T4-like tier. |
| C5 | Veteran ratio | §5.3 "under E12 the same build sits at ×1.3-1.6 of T1" vs §11.5 ×1.31 / 1.29 / 1.21 (after the retune) | §11.5. |
| C6 | Retired lever still listed | §11.5 veteran row "run HP 31 / 32 / 33" and §13.10 port fields "HP pip" vs DECISIONS round 4 item 5 "+1 run HP rank reward is retired" | Either state that the veteran rows include the retired +1 HP (and re-measure without it) or drop it. |
| C7 | ICE 7 and the Adjuster | §2.5 "Heat 50 and ICE 7 each raise that to 2 Routers in 3; with both, every Router"; §11.8 the same; §4.4 "ICE 7 moves the Adjuster rule one band earlier" (that reads as NOTICED → 2 in 3 and FLAGGED → every Router, so COOL stays 1 in 3) | Pick one wording. §2.5's is simpler. |
| C8 | DOSE source sentence | §7.4 "DOSEs are added after every 4th closed netrun, from and stars." (garbled) | Fix the text: "after every 4th closed netrun, and from star rewards". |
| C9 | M1 folder README | `docs/design/v2/netrun_m1/README.md` is a copy of the E12b README | Write an M1 README (the GDD cites the folder as "one source"). |
| C10 | Average raids | §11.7 "about 9 on average" vs F_L okay 10.7 raids (M6) | M6. |
| C11 | Prototype vocabulary | waves_e12 `play.py` draws "Jammer", "Ring", "shield" and the "CLEAN: take 0 HP" star (screenshot seed4.png) vs GDD Q5 names (Glitch, Halo, barrier) and "at most 1 pip" | The GDD. Prototype cosmetics; a port item. |

**Code drift (port items, not design contradictions)**, shipped code and config vs GDD v2:
- `solace_tide_rules.gd`: DECAY (vs SPREAD), REDEPLOY / DEPLOY / DIVERT / SACRIFICE / JAM_B responses, H7c unguarded fall at the close, cadence `solace_tide_raid_every = 3`, hand 4 + growth, home damage 29 / 43. All listed in §13.12.
- **Missing from §13.12:** `cycles_per_schematic = 10` (GDD 40), `rack_schematics_by_tier = 10/17/29/50` (GDD 22/38/66/112), `elite_heat = 1` (GDD +2), `heat_purchase_amount = 7` (GDD COOL −10), the M6 fall rule ("DOWN falls at the next raid unless repaired"; the code still has R-H DECAY plus the unguarded fall), clean = "no TAKEN and ≤ 2 DOWN" (the code's clean test is unverified), the 14-Site breach, the T3 launch, and the 3 ghost charges and third sentry for home variants.
- `rest_heal_pct = 35` (listed). `clean_defense_heat = 5` (listed as −5).
- The breach-ladder Bloom start 3000 is "to be re-run" (§4.3), still open.

## 7. The 5 changes that would most raise the score (ranked)

1. **Make the hungry route protect the network, not only the operative.** Layer: netrun → raid. GDD §4.2 (Elite reward), §6.3, §7.2 (defense deck). The rule: an Elite win (and the layer-4 Rack) offers a choice between its Firmware chip and a **typed defense card** from the existing asset set (Turret D GUARD, ICE Lock N JAM, Decoy E SHIFT), banked like an asset. Today careful play loses 12.4 % and finishes in 20.1 attempts, while hungry play loses 19.0 % in 22.1. The risk-for-reward trade is dominated, and its reward never reaches the raid. A third typed card in the hand is the lever M4 said the hand "rarely holds", so it also attacks the home-hit rate. Raises **A, T, K**. **Sim:** yes, campaign_m6 (careful / okay / hungry loss, home-hit rate). No new object: the asset cards exist.
2. **INFECTED comes from lost Sites only; a home hit costs integrity only.** Layer: raid → netrun. GDD §7.3 ("A home hit adds an INFECTED card tied to home"), §7.4. Home is hit in about 72-75 % of raids by structure (two sealed lines of distinct types against 2 sentries), so most Bugs and most CLEAN spending are a tax the player could not prevent. After the change, every Bug names a Site the player chose not to guard or repair, which makes link 3c felt and chosen. If CITY LOST then becomes too rare, compensate with home damage, not INFECTED. Raises **K, F, A**. **Sim:** yes (campaign_m6: CITY LOST and BREACHED split, Bugs per netrun, the CLEAN share of spending).
3. **One-source pass on the win path and the campaign numbers.** Layer: campaign. GDD §1.3, §4.1, §5.3, §7.3, §7.4, §11.4, §11.5, §11.7, §13.10, §13.12. Fix C1-C10 by retiring the "locked 8-run" target or reconciling it with 14 Sites. Re-run the fast-path Heat and raids on the real minimum path. Take every §11.7 city number from the F_L rows (clean 28 %, ~7 Sites lost, ~34 repairs). Re-measure the T3 Bug cost at the adopted T3. Complete the §13.12 port list (Cycles 40:1, Rack Schematics, Elite +2, COOL −10, the fall and clean rules, the 14-Site breach). Raises **L, T** (a player and a designer can trust the pacing). **Sim:** yes, for the fast path and T3 Bugs (campaign_m6, heat_m2 task1 at the adopted T3).
4. **Rank counts only clears at the operative's highest open tier (or a clean defense on post), and one rank reward gets wired.** Layer: roster / campaign. GDD §5.3, §5.4. Today Rank 3 arrives by attempt ~3, the breach at ~22, and the rank reward table has no wiring (`rank_reward_data.gd` is wheel-shaped; the sim has no rank reward). Under this rule Rank becomes a real gate, T2 and T3 runs become required steps rather than optional ones, and losing a veteran costs time as well as the build. Wire one placeholder (the extra Firmware socket = a second chip, which B1 can already size) so the lever is live. Raises **T, K, A**. **Sim:** yes (campaign_m6 has `rank3_at`, `rank_wait` and breach rank; B1 sizes a chip).
5. **Retune the star challenges so skill reaches the build, plus one Trigger rule keyed to the Adjuster.** Layer: combat → netrun. GDD §2.11, §2.7. Each challenge should be met by okay play 20-50 % of the time (today 25 / 11 / 3 / 0.5 %), so the extra fights good players take (6.2 vs 5.39) pay in named build axes. That turns "good ≈ okay survival" into "good builds faster". In the same pass, replace the node-type Trigger exemption with "while the Adjuster is on the board, Trigger reaches ring +1". It covers Elites and Racks as today, plus the Adjuster Routers, and makes one readable rule out of two. Raises **K, V, L**. **Sim:** yes. The E12b fight pools log challenges per fight, and the exemption is an `E_T2EX` knob (adding Adjuster Routers needs a small patch).

None of these adds a layer, a currency or content volume.

## 8. Unverified

- Breach-ladder Bloom (start 3000) and the PURGE T4 DOSE need (2.5) vs the carry cap of 2: the size of the forced CAUGHT risk.
- Whether good players' extra fights (6.2 vs 5.39 per run) pay back over a campaign: the campaign sim uses okay fight pools only.
- The 15-minute netrun time per real player: inferred from 5.4 fights × 4.8 turns, never timed in v2.
- The raid's ~5 minutes in v2 (no v2 raid UI timing).
- Profile unlock economy in v2 (Schematics left at campaign end; no v2 sim reports it).
- The F_L / F_S config meaning in cfg9b: inferred from the attempt counts and the GDD's own figures. The cfg9b input JSON is not in the folder, and `m6run.py` imports an `h.py` that sits in `campaign_m4/` only, so I did not re-run the campaign sim.
- The star challenge met rates (§2.11): quoted, not re-measured.
- The shipped Tide code's clean-defense test and fall timing against M6: I read the config and the rules header, not every branch.
- The COOL amount in the M6 sim (`COOL_AMT=7` default vs GDD −10; may be overridden per config).

### Numbers checked against sources

| # | Claim (GDD) | Source | Result |
|---|---|---|---|
| 1 | §2.10 Good Router 8.5 % (7.2 / 11.2); survival 82.5 / 88.4 %; okay 84.0 / 87.0 % | netrun_m1/tables.md Task 1 | **PASS** |
| 2 | §11.5 T3 5.53 pips ×1.91, veteran ×1.29, 80 % | heat_m2/task3_table_pick.md | **PASS** |
| 3 | §11.7 okay loss 17 %, careful 12 / hungry 19, ~22 attempts (median 20) | campaign_m6/cfg9b_out.json F_L1.60_sp50 (17.0 / 12.4 / 19.0; 21.8 / 20) | **PASS** |
| 4 | §7.3 / §11.7 clean 41 %, Sites lost ~5, repairs ~19 | the same F_L row: 28 %, 7.0, 34.4 | **FAIL** (from the 9-Site F_S rows) |
| 5 | §7.4 T3 Bug survival 51.7 → 45.5 → 34.8 % | heat_m2/task1.md (T3 at 8.28 pips = the pre-retune lever) | **FAIL** (stale tier) |
| 6 | §5.3 veteran ×1.3-1.6 of T1 | §11.5 / task3_table_pick ×1.21-1.31 | **FAIL** |
| 7 | §4.1 8-run minimum winning path | §11.6 14 owned Sites + §3.1 claim by netrun | **FAIL** (logical) |
| 8 | §13.12 port list covers config drift | campaign_config.tres (cycles 10, racks 10/17/29/50, elite_heat 1, COOL 7) | **FAIL** (incomplete) |
| 9 | E12b sim selftest PASS | ran `python sim.py --selftest` in waves_e12b | **PASS** (E10 / E11 / E12 sections, problems: none) |

Screenshot of the prototype board: `D:/rc_tmp/full_game_critic/v2_r6/seed4.png` (waves_e12 play.py, seed 4, turn 2).
