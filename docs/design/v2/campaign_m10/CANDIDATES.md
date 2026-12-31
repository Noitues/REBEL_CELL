# REBEL_CELL game v2: candidate changes to raise the critic score

Built from REVIEW_V2_R1..R8 (`docs/design/_reviews/`), `docs/DECISIONS.md` (2026-10-28 on, through the port S5 merge),
and GDD §11.7 / §13. Read-only inventory. Branch `game-v2`, head 10ebcdf0.

Score history (total /60): R1 34, R2 35, R3 35, R4 36, R5 38, R6 37, R7 38, R8 35. Ceiling 46-49.
Letters: L loop clarity, K stakes chain, T tension curve, V variety, F fiction fit, A agency across layers.
Rounds column: R2(3) means round 2, its ranked change number 3. "port" = an open question from a port slice, not a critic.
Cost: S = config or text, M = one rule plus a sim run, L = several rules or a content pass.
Measured effect cites the sim folder under `docs/design/v2/` or the DECISIONS entry (M1..M9 = campaign sims, N1 = netrun,
B1 = build hooks, E12b = third-turn sim). Status words: adopted, partly, rejected, open.

## Table

### Combat (Shifting Waves)

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| CB1 | Third printed turn matters (E12) | Router Trigger reaches ring +2 only; player sets next turn's step at END TURN; Router climax width at most 3. | R1(5), R2(5) | V, T, L | adopted (DECISIONS "E12 adopted", waves_e12b) | Lookahead-3 beats lookahead-2 by +2.52 pts (se 1.05, n 70); E11 gap was 0.0. Okay-to-good Router gap shrank +4.0 to +1.5. Seed blocks -0.3 to +6.7 (thin). | §2.1, §2.7, §13.5 | done (M) |
| CB2 | Per-tier combat table | T1-T4 pull named knobs (climax units/width, wave units, Adjuster HP). | R1(3) | T, K, L | adopted (N1, M2 retune); ported in S3/S4 | Veteran x1.31 / x1.29 / x1.21 of T1 at T2/T3/T4, 81/80/87 % survival. Starting decks x1.69 / x1.91 / x2.92. T4 at low edge of band. | §2.10, §11.5, §13.13 | done (M) |
| CB3 | Heat 50 / ICE 7 become an Adjuster lever | Adjuster runs 2 Routers in 3 instead of inert "units enter grown +1". | R1(3) | T, K | adopted (N1) | Greedy +11-18 % HP per normal fight by tier. Port bug fixed in S5 merge: base share [1,1,2,3,3]. | §2.5, §4.4 | done |
| CB4 | One Trigger reach rule | Replace the Elite/Rack node-type exemption with one rule. | R3(4), R6(5), R7(4) | L, V | partly: adopted as "ring +1 while the Adjuster is on the board" (M7/M9). R3 form (drop exemption + late REST) rejected. | Without the exemption okay survival is 71 %; REST 40 % adds only 1-2 pts. The Adjuster rule cut T4 Router loss 43 % (M7), the biggest easer, and forced the M8/M9 retunes. R7's "retune the boss climax instead" not done. | §2.7, §13.5 | done |
| CB5 | Fold Hold into SET | Cut the Hold card; SET 0 does its job. | R7(4) | L, V | adopted (M9) | Per-fight loss x0.79-0.80. R8 unverified: netrun survival stays 85.3 % with and without Hold (suspect pools). | §2.7, §2.10 | done |
| CB6 | Star challenges met 20-50 % | Retune thresholds so okay play meets each; "take 0 HP" becomes at most 1 pip. | R4(2), R6(5) | K, V | adopted (M7) | Met 28-43 % by okay play (was 25/11/3/0.5 %). | §2.11 | done |
| CB7 | Star reward MEND (+2 run HP) | A challenge can pay run HP, at most once per fight. | R4(2) | K, T, A | partly: kept as a minor reward (M3) | +0.1-0.4 pts survival only. | §2.11, §6.4 | done |
| CB8 | Star rewards lean to raid-facing types | Stars pay DOSE / defense card / other at 2:2:4. | R7(2) | A, K, T | adopted (M9); ported S1b | Near-neutral alone. | §2.11 | done |
| CB9 | Build hooks in the sim (Firmware, Daemon, rank) | Placeholder hook points so tier and build can be measured. | R1 unverified, R2(4), R4(5) | T, K, A | partly: B1 placeholders measured; S1b ships `WavesBuild` hooks; no chips | Veteran closes tier steps under E11; under E12 a veteran feels tiers x1.2-1.3. +1 run HP per rank nearly inert (at most 0.6 pts). No real chips yet. | §6, §13.3, §13.10 | L (content) |
| CB10 | Good-player skill ceiling | Raise good survival (82.5 % without jack out, 88.4 % with; target near 100) and open the okay-good gap. | R2(5), R3 note | V, T, K | open (GDD §13.5) | Okay-to-good Router gap +1.5 pts. Novice 10 % (25.6 % with the one jack-out point). | §2.10, §13.5 | M |
| CB11 | Soften the final Rack Adjuster | Remove it, or add a guaranteed REST before the final Rack. | R3(4) | L, T | rejected for now (designer: it is the boss; jack out is the exit) | Removing it: lookahead-2 89 % but greedy 79 %. Late REST unmeasured. | §2.10, §4.2 | M |
| CB12 | Turn rider | Keep the -1 on the biggest landing after Nudge/Spin as a printed rule, or drop (config 0). | port S1a | V, L | open (designer) | Every GDD §2.10 band was measured with it on. | §2.3-2.7 | S |
| CB13 | Glitched SHIELD blocks 0 | Should a glitched SHIELD still block 1 like other slices? | port S1a | L, V | open (designer) | none | §2.3 | S |
| CB14 | Scorch through armor and barrier | Burn ignores armor and barrier (ported from sim); GDD says only "ignores the ward". | port S1a | L | open (GDD wording) | Fixtures match the sim. | §2.5, §2.7 | S |
| CB15 | Star reward weights for the easy half | Easy challenges (broken slices, clean) draw DOSE/card/other 2:2:4, or uniform over small types. | port S1b | K, A | open (config only) | M9 sim: hard half 2:2:4, easy half uniform. | §2.11 | S |

### Netrun

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| NR1 | Extraction at the layer-4 Rack | Jack out after the layer-4 Rack keeps build and haul, no clear, no Rank. | R1(1) | K, A, T | adopted, then replaced by NR2 (N1) | Novice 11 to 23 % at a 9-HP threshold. | §4.2 | done |
| NR2 | Jack out at the risk point + printed final Rack | Exit after layer 6; final Rack lineup printed from launch with a LOW/MID/HIGH label. Layer-4 point later cut. | R2(1), R7(4) | K, A, T, L | adopted (N1b, M1, M9: one point after layer 6) | M1: survival/clear good 88/75, okay 87/80, novice 33/8. M9 single point: novice 33.8 to 25.6 %. Label-driven exit rejected (novice 45-47 %). | §2.10, §4.2 | done |
| NR3 | Count a lost Site once in the netrun | Cap the INFECTED Bloom offset; retune Bloom to Waves. | R1(2) | T, K | adopted (bloom_n1), superseded by NR4 | Pace 400 per node + 210 per turn; typical path closes 42 % of the T1 gap (target 50). | §4.3, §7.4 | done |
| NR4 | INFECTED rides in as Bug cards | Each INFECTED (cap 2) adds the ICE 11 Bug card to the next netrun; Bloom nudge removed; Core +25 % kept. | R2(3), R3(3) | K, F, T, L | adopted (designer "Q2"; reverses R-D) | T1 okay: one Bug x1.29 per fight, two x1.32. T3 survival 52 / 46 / 35 % at 0/1/2 Bugs. Unmanaged: about +0.7 deaths per campaign. | §4.3, §7.4 | done |
| NR5 | Budget the breach as a netrun | 7-fight ladder, ward rests heal 30 %, mini-boss Rack, Core. | R4(4) | T, K, L | adopted (M3, M5, M8) | 73/57/45 % (M5); current 60/38/22 % at 0/1/2 INFECTED (M8). Each INFECTED costs about 14 pts. | §4.2, §11.6 | done |
| NR6 | Failed breach has a campaign stake | A failed breach queues a Core retaliation raid (at least HUNTED 36, or PURGE 44). | R8(4) | T, K | open | none. Target: at least 20 % of losses via breach; okay loss stays 10-15 %; median 12-15 runs. | §1.3, §4.2, §7.1 | M |
| NR7 | Breach launches from an owned T3 Site | Makes T3 part of the win path. | R5(3) | L, K, T | adopted (M5) | Rank 3 waits about 1.7 attempts (M9). | §4.1, §4.2 | done |
| NR8 | Elite / L4 Rack reward feeds the network | Win offers a chip or a typed defense card (D GUARD, N JAM, E SHIFT), dealt first into the next raid. | R5(2), R6(1), R7(2) | A, T, K | adopted (M5 chip, M9 card); port S5 offers cards only, no chips | Near-neutral (M9). Hungry still wins nothing measurable; the card is taken about once per campaign. | §4.2, §6.3, §7.2 | done |
| NR9 | Fold the Bloom gap into Heat | One meter: the front's start gap and pace become Heat's in-run face. | R2 (cap on L), R8(5) | L, V | open | none | §4.3, §4.4 | M |
| NR10 | HQ ladder Bloom re-run | Re-run the breach ladder's start gap (3000) under Waves. | R5, R6 unverified | T, K | open (GDD §13.1) | none | §4.3 | M |
| NR11 | Cycles on jack out | Unspent Cycles convert at 40:1 like a close, or stay behind. | port S5 | A | open (S5 and coordinator kept: they stay behind) | none | §4.2 | S |
| NR12 | Per-tier final Rack danger cuts | Cuts [39, 43] are T1 terciles; a T4 Rack reads HIGH almost always. | port S5 | L, T | open (listed for post-port analysis) | T3 median 44, T4 51 | §4.2 | S |
| NR13 | Event combat modifiers reach Waves | Event fights are plain Routers on Waves today. | port S5 | K | open (S7 / S9) | none | §4.2 | M |

### Heat

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| HT1 | Clean defense lowers Heat | Clean defense gives -5 Heat; Heat gained inside a raid never queues a MAJOR level. | R2(2), R3(1) | T, A, K | adopted (designer Q1) | With HT3: final Heat 88 at run 24 vs 100. | §4.4, §7.3 | done |
| HT2 | Raids follow Heat gained | Raid queued every R=13 Heat gained; MAJOR crossings queue early; 5-netrun backstop. | R3(2) | K, A, L, T | adopted (designer Q3; heat_m2) | R13: fast path 3.5 raids, average 9.35 (M2); 6.7 under M9. | §7.1, §11.4 | done |
| HT3 | Heat stays steerable | Rack Heat from the final Rack only; a MAJOR level re-arms 10 below. | R3(1) | T, A, K | adopted (designer Q4) | Average campaign ends near 88; 39 % touch 100, late. | §4.4, §11.4 | done |
| HT4 | One Heat band table, HUNTED effect, Elite +2 | Fold MINOR/ongoing/Bloom/Tide scaling into 5 rows; Adjuster in every Router at HUNTED; Elite Heat +2. | R4(3), R5(5) | L, A, T | adopted | Elite +2: careful 8.3 vs hungry 13.0 raids (heat_m2). | §4.4 | done |
| HT5 | Raid strength from Heat gained, not the band | A raid fired by R gained Heat takes its known beams / hunter from the Heat gained since the last raid; hungry play gets a payoff (reveal or first-dealt card). | R8(3) | T, A | open | none. Target: careful <= okay - 2, okay <= hungry - 2; hungry wins at least 1 run sooner (today 13.8 vs 12.7, the wrong way). | §4.4, §7.1-7.3 | M |
| HT6 | Fixed raid hand, INFECTED hand cap | Hand fixed at 5 (Heat scales the attack, not the answers); at most 2 INFECTED dealt. | R4(3), R5(4) | T, K | adopted | none isolated | §7.2 | done |
| HT7 | Home hit monotone by band | Home hit 5/10/13/25/25, then 29/35 at top, now 8/15/20/36/44. | R5(4) | T | adopted (M5, M8, M9) | A PURGE hit of 43 decided the campaign (okay lost 48 %); 25 gave about 15 %. | §7.3 | done |
| HT8 | COOL matters | COOL is neutral or a net loss at Heat 75; made cheaper (-10 for 25 + 5 per purchase). | R5, R6, R7 notes | A, T | partly (M6) | About neutral. | §4.4 | S |
| HT9 | Bug-card deaths into the Heat model | Feed Bug-caused deaths into the campaign Heat model. | GDD §13.14 | T | open | none | §11.4 | S |

### Raid (Infected Tide)

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| RD1 | Clean defense reachable | Clean = no Site newly TAKEN and at most 1 newly DOWN; one fall rule (a DOWN Site falls at the next raid's start). | R5(1) | K, A, T | adopted (M5, M6, M8) | Clean 2 to 8 % (M5), 41 % at <= 2 DOWN (M6), 24 % now (M9, <= 1 DOWN). | §7.3, §11.7 | done |
| RD2 | Home hit answerable (type print + home gate) | PLAN prints the 3 candidate ROUTE types; a typed sentry before home guards home. | R5(1), R7(1) | K, T, A | adopted, "type" version (M9) | Literal one-line gate inert. Home hit 72 to 47 %. Sealed B as a STREET (34 %) not adopted. | §7.2, §7.3 | done |
| RD3 | Home hit costs integrity only | INFECTED comes from lost Sites and SPREAD only. | R6(2) | K, F, A | adopted (designer "1-5") | Raised easiness (M7); CITY LOST to 0. | §7.3, §7.4 | done |
| RD4 | CITY LOST reachable, or cut | Option A: lose when INFECTED held at a raid close reaches about 3, DOSEs not counting as healthy. Option B: cut it. | R8(2) | K, L | open | CITY LOST 0.0 % in every mode (cfg9b); peak INFECTED 0.67. Target A: 2-4 %, DOSEs left at end <= 2, a DOSE carried in 30 % of T3+ netruns. | §1.3, §7.4, §11.7 | M |
| RD5 | SPREAD only spends DOSEs | Drop SPREAD's extra INFECTED. | R7(4) | L, K | adopted (M9) | CITY LOST 2.1 to 0.2 %. | §7.4 | done |
| RD6 | Raid merges | One fall rule, DECAY to SPREAD, REDEPLOY+DIVERT to SHIFT, SACRIFICE cut, DEPLOY / JAM_B / patrols cut. | R3(5), R5(5) | L, V | adopted (designer Q5, round 5) | Ported S6: parity 150/150 raids. | §7.2, §3.3 | done |
| RD7 | Raid dealt by fights | Elite/L4 Rack cards dealt first; stars lean raid-facing. | R6(1), R7(2) | A, K | adopted (M9) | Near-neutral (see NR8). | §7.2 | done |
| RD8 | Node raid effects | Firewall Relay blocks the first beam of its type; Safehouse always deals its card; Proxy Relay -1 on a home hit; home variants one effect each. | R4(5), R7(5) | F, A, T | partly: all adopted (M9, S6); only the Firewall Relay moves loss | Safehouse and Proxy Relay inert. R8: give each at least 1 pt of effect or drop its raid line. | §3.2, §7.2 | S |
| RD9 | Stars decrypt the raid | Each star since the last raid buys one reveal of a sealed line in PLAN (A, then B, then the hunter's Site). Fold the star reward table in (keep MEND and one build type). | R8(1) | K, A, L | open | none. Target: good loses at least 3 pts less than okay; a reveal in 60 % (good) / 35 % (okay) of raids. | §1.2, §2.11, §7.2-7.3, §11.7 | M |
| RD10 | DOSE economy | DOSE price 15 to 60 to 100 Cycles; Mainframe no longer sells DOSEs; DOSE is one object; tighten supply (every 4th netrun is too many). | R2 note, R4(3), R5(5), R8(2) | A, K | partly: price and one-object adopted; supply open | About 6 DOSEs unspent at campaign end (cfg9b). Carry trade unmeasured in the campaign sim. | §4.3, §7.4, §6.4 | M |
| RD11 | Raid oracle re-measure at home 50 | Re-measure the Tide oracle with home 50 and damage 5-43. | R2, R4(1) | T, K | adopted (M3 raid model, S6 parity) | PURGE 43 to 25 landed okay loss near 15 % (M3). | §7.3, §13.9 | done |
| RD12 | Site hit again while DOWN | Falls at once (GDD §3.3 last sentence) or not; the code hits a Site at most once per raid so it never fires. | port S6 | L | open (designer) | none | §3.3 | S |
| RD13 | Measure raid time | Raid about 5 min; no v2 UI timing. | R6, R7 unverified | L | open (after port) | none | §11.7 | S |

### HQ and roster

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| HQ1 | Raid touches the roster | Stationed operative stays on post, +1 Rank per clean defense, wounded if its Site falls. | R1(4) | A, K, F | adopted (R1 call); wound reworked in M9 | Wounds fire 0.05-0.09 per campaign (nearly dead). Port S6: no wounded state yet (S7). | §3.3, §5.3, §5.4 | M |
| HQ2 | Rank is a real stake | Rank counts clears at the operative's highest open tier plus clean defenses on post. | R5(3), R6(4) | T, K, A | adopted (M7) | Rank 3 at about attempt 10; waits 1.7 attempts (binds mildly). R8 notes GDD still says "never binds". | §5.3, §5.4 | done |
| HQ3 | Rank-up choice | At Rank 2/3 choose a socket, a SHIELD to BULWARK refit, or a 2-beam GUARD station card. | R7(3) | A, K, L | adopted (M9) | Only the refit moves loss (about 1.5 pts); socket 0.00. | §5.3 | done |
| HQ4 | Fix the rank menu | Socket holds a chip offered at the same rank-up, or cut the menu to options that move outcomes. | R8(5) | A, L | open | Target: each pick taken 20-50 % of the time. | §5.3 | S |
| HQ5 | Revive dead levers | Retire +1 HP rank reward; ghost 3 kit charges; relay nest 3rd sentry; sockets as capacity. | R4(5) | A, L | adopted (R4, M7) | +1 HP at most 0.6 pts; sockets as capacity change nothing (M8). | §3.2, §5.3 | done |
| HQ6 | One effect per layer per Exploit | Intel carries 4 effects today. | R7(4), R8(5) | L, V | open (in R7's package; M9 did not do it) | none | §6.6, §11.6 | S |
| HQ7 | Profile unlock economy | Check unlock prices against Schematics income. | R6, R7 unverified | A | open (unmeasured) | none | §3.2 | M |

### Campaign and breach

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| CP1 | Close the campaign loop in one sim | Draw netruns by tier and rank; play raids through the Tide model; report BREACHED and CITY LOST for careful/okay/hungry. | R4(1), R5(2) | T, K | adopted (M3-M9) | M9 (current): okay 10.0 %, careful 11.8, hungry 11.7, good 9.9; 13.6 runs; fastest win 10. | §11.4, §11.7 | done |
| CP2 | Pacing target and the 14-Site breach | Retire the "locked 8-run" target; 14-Site breach dropped; 8 is a floor, about 15 average. | R6(3) | L, T | adopted (designer 2026-10-29) | M6 with 14 Sites: about 22 attempts; without: about 14. | §4.1, §11.7 | done |
| CP3 | Economy | Cycles 40:1; Racks 16/26/42/74; Elite chips. | R4, R5(2) | T, K | adopted (M4, M5, M9, C1 config) | Okay loses 7/11/19 % at 25/50/75 % spend (M5). | §11.7 | done |
| CP4 | Good-play pools in the campaign sim | Run lookahead-2 pools; good should lose at least 3 pts less than okay. | R7(2) | K, A | partly: good mode = greedy x GOOD_F (R8: not lookahead) | good 9.9 vs okay 10.0 (0.1 pts). | §11.7 | M |
| CP5 | Model Cycles buying deck power | The sim never lets Cycles buy power, so spend-more-lose-more is an artifact. | R8 U4, GDD §13.15 | K, A | open | R_B at 25 / 75 % spend: okay loses 4.3 / 12.2 %. | §13.15 | M |
| CP6 | Model DOSE carry and Bloom in the campaign sim | Needed to measure carry-or-keep. | R8(2) | K, A | open | none | §4.3, §7.4 | M |
| CP7 | Hungry-only reward | A reward only a hungry route earns (Elite chips buff every route). | R5, R6, R7, R8 | A, T | open (GDD §13.16) | Hungry gains nothing measurable (M5, M7, M9). | §13.16 | M |
| CP8 | Fix GDD one-source contradictions | R8 §6 lists 13 GDD-vs-GDD and 7 GDD-vs-sim conflicts; rerun §2.10/§11.5 without Hold; restore a passing full selftest9 file. | R8 (unranked) | L | open | none | §1.3, §2.10, §4.2, §11.5-11.7, §13.5, §13.10 | S |
| CP9 | Port slice S9 for R8 adoptions | Paper rounds stopped after R8; whatever is adopted lands as S9 (config and content). | DECISIONS R8 item 5 | all | open (nothing adopted yet) | none | n/a | M |

### Onboarding and concept count

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| OB1 | One vocabulary (Q5) | Ring to Halo, Firewall card to Scorch, Adjuster strike to lash, Jammer to Glitch, shield pips to barrier; ICE means only the ladder. | R3(5) | L, V | adopted (designer) | Concepts about 95 (R3) to about 85 (R8) despite additions. | §2, §7.2 | done |
| OB2 | DOSE one object | One card in the defense deck; Mainframe no longer sells it. | R1 note, R5(5) | L | adopted in GDD; code still keeps `BloomState.doses_held` apart (§13.12) | none | §4.3, §7.4 | S |
| OB3 | Naming and cuts | Reclaim vs re-take; PATCH to MEND/repair; Bug named after its Site; MINOR levels folded; patrols cut. | R1 note, R5(5) | L | adopted | about 100 to 90 concepts (R5 estimate) | §2.11, §4.2, §4.4 | done |
| OB4 | Cut concept count to about 65 | Merge Bloom into Heat (NR9), one effect per Exploit (HQ6), fix rank menu (HQ4), drop inert node effects (RD8). | R8(5) | L, V, A | open | Target: about 85 to 65 or fewer. | §3.2, §4.3, §5.3, §11.6 | L |
| OB5 | Tie raid D/N/E to combat glyphs | Draw each raid line type with a combat defense glyph so type-matching reads in one alphabet. | R3(5) | V, L | open (not in the Q5 adoption) | none; a playtester batch could test it. | §7.2 | M |
| OB6 | Fiction framing and implant bricking | Intruder defends the foothold; run HP is implant integrity and bricking is the death rule (played). | R1, R2, R3 | F | adopted (text) | n/a. R4 says the intruder-defends-a-foothold gap still lags. | §1, §2.10 | done |
| OB7 | Solace unit identity | Medical identity for Solace units; Adjuster and Core as Waves bosses. | R4-R7 (F cap) | F | open, parked (content; enemy design pass, GDD §13.2) | none | §2.3, App. A | L |

### Presentation

| id | name | what it changes | rounds | letters | status | measured effect | GDD | cost |
|---|---|---|---|---|---|---|---|---|
| PR1 | Heat per node on the map; stationing findable | Show Heat cost per node and where stationing happens. | R1, R6, R7 (PB-SOL-1 C-01, C-10) | L | open | 5 of 5 playtesters could not read the city (C-01, old wheel build). | §4.4, §5.4 | M |
| PR2 | Show "Heat gained since last raid" | The count that makes the R=13 cadence felt. | R5 unverified | L, A | open (UI check) | none | §7.1 | S |
| PR3 | Playable proof of v2 | R8: nothing shown in play yet; the fight alone would score low 40s. | R8 | F, L | partly: Waves lab (S2), netrun UI (S5) exist | none | n/a | M |
| PR4 | Board density | Prototype shot reads clearly but dense. | R7 | V | open | none | §2 | S |

Row count: 15 combat + 13 netrun + 9 Heat + 13 raid + 7 HQ + 9 campaign + 7 onboarding + 4 presentation = 77.

## (a) Letters that stayed capped, and what each review said capped them

| Letter | Scores R1..R8 | Ceiling | What the reviews said |
|---|---|---|---|
| L | 6 6 6 6 6 6 6 6 | 8 | Concept count (about 94, 95, 100, 90, 90, 85) and name collisions in R1-R5. Four layers with four meters (run HP, Bloom gap, Heat, home integrity) in every round. Contradicting numbers inside the GDD (R6, R8). Presentation untested (city unreadable, PB-SOL-1). Flat for eight rounds though each round cut some concepts and added others. |
| K | 5 6 6 6 6 6 6 5 | 8 | R1: no retreat, roster link one-way, INFECTED triple-counted. R2-R3: INFECTED reached the netrun only as a nudge; build hooks unmeasured. R4: build link placeholder, raid outcomes assumed. R5-R7: clean defense unreachable, Bugs a tax, good = okay survival. R8: fight skill worth 0.1 pts, CITY LOST 0.0 %, failed breach costs nothing lasting. One cause repeats: combat skill does not reach campaign outcome. |
| T | 5 5 5 5 6 6 6 6 | 7-8 | R1: no tier table, Bloom cliff, death spiral. R2-R3: Heat a one-way ratchet, then pegged at 100. R4: no proof the campaign can be lost. R5-R7: careful beats hungry (a solved state); clean rate low so raids are a tax. R8: loss is one lumpy raid roll; hungry wins later than careful. |
| V | 7 6 6 6 7 6 7 6 | 7-8 | The raid's D/N/E grammar is a second game with no combat analogue (R1, R3, R4, R5, R7, R8). Trigger had two reach rules (R3, R6, R7). Many levers measured inert (R8). Content thinness is excluded by the critic scope. |
| F | 6 6 6 7 7 7 7 7 | 8-9 | Strong. The cap is content (Solace unit identity, enemy design pass) and, in R1-R3, implant bricking told but not played (fixed by R4). R8: the tower-and-rings fight is abstract next to the fiction; nothing shown in play. |
| A | 5 6 6 6 6 6 6 5 | 8 | The trades exist but are slack or dominated: DOSE carry dead at T1-T2 (R2-R4), careful beats hungry (R5-R8), Elite rewards never reached the network (R6), node types had no raid effect (R7), dominant rank pick and unspent DOSEs / Schematics (R8). |

K, T and A repeat "the stake or choice exists on paper but the numbers carry no signal". L and V repeat "too many concepts".
Total ceiling stayed 46-49 in every round.

## (b) Contradictions between reviews

1. **Jack out location.** R1 wanted extraction at the layer-4 Rack only. R2 added the layer-6 point. R7 wanted one point (layer 6) and cut the layer-4 one. Adopted: layer 6 only (M9). R7 reversed R1's proposal.
2. **Trigger reach rule.** R3(4): drop the exemption and add a late REST (measured: okay 71 %, rejected). R6(5): key reach to "while the Adjuster is on the board". R7(4): one reach rule for all fights and retune the boss climax, which conflicts with R6's Adjuster conditioning. R6's form was adopted (M7) and was the biggest easer, forcing the M8/M9 retunes.
3. **Heat too high vs fine.** R3 said Heat pegs at 100. R4 said Heat "climbs well" (end 88) after the fix. R7 called the Heat-banded home hit a tax. R8(3) asks to key raid strength to Heat gained, which reverses the monotone-by-band home hit that R4/R5 asked for and M5-M9 built.
4. **Clean defense.** R2 and R3 wanted it to lower Heat (adopted). R5 wanted it reachable (adopted). R7 said clean is 15 % and raids a tax. R8 stops caring about clean and cares that loss ignores skill. Each fix became the next round's problem.
5. **INFECTED sources.** R1 and R2 wanted INFECTED counted once and ridden into the netrun (adopted). R6(2) cut home-hit INFECTED. R7(4) cut SPREAD's extra INFECTED. Together these made CITY LOST 0.0 %. R8(2) then asks to make CITY LOST reachable or cut it.
6. **Rank.** R5 and R6 wanted Rank to bind. R7 said Rank never binds and its reward is inert, and asked for a rank-up choice. R8 says the choice is also inert (refit always wins, socket 0.00) and asks to trim it. R7(3) added a concept; R8(5) removes it.
7. **Concept count vs additions.** R3, R5, R8 ask to cut concepts. R7(5) adds node raid effects, and R8 wants them dropped or made to matter. Several adopted fixes in R4-R7 (home gate, rank choice, Elite card) each added a rule.
8. **Hungry vs careful.** R4 and R5: careful beats hungry because the build is unmodelled. R6 and R7: add a hungry reward. The M9 re-tune erased careful < okay < hungry (11.8 / 10.0 / 11.7). R8 wants it back through Heat-gained raid strength. No round has produced a measurable hungry payoff.
9. **Is the campaign loseable?** R4: no v2 measurement shows it can be lost. R5-R6 saw 17-19 % loss. M7 measured 0 % (too easy). R8: 10 % loss, independent of skill. The cap moved from "cannot lose" to "loses without cause".
10. **Fight skill.** R4 and R6 flagged good = okay survival. R7(2) asked for good pools and defense cards. After M9, R8 finds good 9.9 vs okay 10.0: the same flaw after four rounds.
11. **R8 score drop (35).** R8 scored K and A at 5 for the same links R7 scored 6, because the M9 re-tune flattened the signals R5-R7 credited.
12. **Unverified claims on both sides.** R8 suspects the no-Hold pools; the M9 note says the planner spends the margin on Elites. Not resolved; the port's bots (S3) are to re-check.
