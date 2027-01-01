# REBEL_CELL game v2: full-game cohesion review, round v2_r8

Reviewer: fresh critic, no earlier reviews read. Source: worktree `rebel-cell-combat-critic-91c106`, branch `game-v2`,
commit 003c5cd5. Read: `docs/GDD.md` (all, cold first), `docs/DECISIONS.md` (2026-10-28 on, plus the open-questions
heading), sims `waves_e12b`, `waves_tadj`, `netrun_m1`, `campaign_m8`, `campaign_m9`. I re-ran nothing that writes. I ran
the existing `campaign_m9/tab9.py` on `cfg9a_out.json` and `cfg9b_out.json` to read the tables, plus one reader script of my
own under `D:/rc_tmp/gdd_v2/r8/`.

Scope respected: content is thin on purpose. I do not score it down. I judge structure and the levers.

---

## 1. Verdict

**35 / 60. Overall ceiling 49. The rules cap it, not the content.**

The fight is the best part of the game. It is a real foresight puzzle: everything is printed, the preview equals the
result, and SET plus Trigger reach gives the third turn a job. The fiction is strong. Run HP is the implant, the Bloom
is the infection, DOSEs are stolen antidote, and lost districts turn into cards in your own deck.

The campaign does not yet carry that skill anywhere. In the adopted M9 package (`cfg9b_out.json`, config `R_B_rack80`):

- Good fight play loses **9.9 %** of campaigns and okay play loses **10.0 %**. Fight skill is worth 0.1 points.
- Careful play loses **11.8 %**, okay 10.0 %, hungry 11.7 %. How much risk you take does not decide how much you lose.
- **CITY LOST is 0.0 %** in every mode. One of the two loss conditions is dead.
- Every campaign loss is BREACHED, which is decided in the raid. The raid is about 14 % of play time.
- A failed breach cannot lose the campaign. The final boss has no campaign stake beyond time.

So the chain from "I read the waves well" to "my city survived" is cut. The structure has every link drawn. The links
just carry almost no signal. That, plus a heavy concept load (about 85 named concepts), is what holds the score near 35.

---

## 2. Scores

| Letter | Score | Ceiling | What caps it |
|---|---|---|---|
| L: loop clarity | 6 | 8 | Rules: four layers, each with its own currency and meter (run HP, Bloom gap, Heat, home integrity). Presentation untested. |
| K: stakes chain | 5 | 8 | Rules: fight skill does not reach campaign loss (good 9.9 vs okay 10.0 %); CITY LOST 0.0 %; Bugs ride in about 1 run in 8; a failed breach costs nothing lasting. |
| T: tension curve | 6 | 8 | Rules: good per-fight and per-run curves (climax, final Rack, jack out), and Heat escalates the raid. But loss arrives as one lumpy raid roll; careful play loses more than okay. |
| V: variety without re-learning | 6 | 8 | Rules: fight and raid share "printed threat, answer, exact preview", but the raid grammar (types, sealed lines, gates, responses) is a second game to learn. Content (thin by ruling) is not counted. Many levers are measured inert. |
| F: fiction fit | 7 | 9 | Presentation: the fiction maps onto rules almost everywhere. The tower-and-rings fight is abstract next to it; nothing is shown in play yet. |
| A: agency across layers | 5 | 8 | Rules: the trades exist (carry DOSE vs keep it, station vs run, soak HP vs slices, jack out), but most are slack in the numbers: a dominant rank pick, about 6 DOSEs and 69 Schematics left unspent, careful about equal to hungry. |
| **Total** | **35** | **49** | |

Anchors: Slay the Spire about 44, Into the Breach about 46, Monster Train about 38. This design today plays below Monster
Train because its layers are not yet joined, not because any single layer is weak. The fight alone would score in the
low 40s.

---

## 3. Cold map (written after the GDD only, before DECISIONS or the sims)

**Verbs.**
- Fight: read the printed rings; turn the tower, bend the waves (Shove, Pull, Twist, Scorch), Trigger an outer unit into an
  inner one, set next turn's step, Brace, mark soak.
- Netrun: pick a route on a 7-layer map while the Bloom front closes in. Spend DOSEs to push it back. Jack out at layer 6.
- Raid: read the printed lines. Place 2 typed sentries, pick one response, watch an exact result.
- HQ: spend Schematics on nodes, repairs, CLEAN, COOL and recruits. Station operatives.

**Currencies and meters.** Run HP 30, RAM 4 per turn, Cycles (run), Schematics (campaign), Heat 0-100, home integrity 50,
Bloom gap, DOSE, INFECTED, Rank 0-3, Exploits 3, stars.

**Intended chain.** Fight skill keeps run HP. Run HP keeps the operative alive. A clear claims a Site, raises Rank and banks
Schematics. A death adds 10 + tier Heat and costs tier access. Heat brings raids (every 13 gained, plus MAJOR levels),
makes netruns harder (Elites, the Adjuster, Bloom pace) and makes home hits bigger. The raid turns Sites DOWN and TAKEN.
TAKEN makes INFECTED, which rides into the next netrun as Bug cards, grows the Genome Core and can trigger CITY LOST. Home
damage can trigger BREACHED. Stars pay DOSEs and defense cards back into the raid. Win: 3 Exploits, a Rank 3 operative, an
owned T3 Site, then the breach ladder.

**First suspicions (cold).**
- Both loss conditions live in the raid. The fight can only lose the campaign through Heat.
- The GDD itself says (§11.7) the re-tune erased careful < okay < hungry and good > okay.
- Many levers are marked inert in the text: Safehouse and Proxy Relay raid effects, the socket, the 2-beam card, COOL, the
  step mix, pre-grown waves.
- The concept count is high: Bloom, Heat and Tide are three separate pressure meters.
- Stale numbers likely: raids per campaign appear as 7.6, 9.35 and "every 13 Heat"; deaths 1.7; jack-out lift 33 % next to
  25.6 %; fastest win 8 next to 10.

The sims confirmed every one of these suspicions.

---

## 4. Stakes chain (numbers from the docs and the sims)

Source for the campaign rows: `campaign_m9/cfg9b_out.json`, config `R_B_rack80` (the adopted pick: home hit
8 / 15 / 20 / 36 / 44, Racks 16 / 26 / 42 / 74), 1000 campaigns per mode, 50 % Cycle spend.

| Link | Number | Source | Reading |
|---|---|---|---|
| Fight skill → HP | Router loss: good 8.5 %, okay 9.7 %, novice 23.4 % of run HP (with Hold) | GDD §2.10, netrun_m1 tables.md | Real but small at the top: greedy to lookahead-2 is 1.5 points (gap_ch `G_minus_L2` 1.52), lookahead-2 to -3 is 2.5 |
| HP → survival | Okay netrun survival 85 % without jack out, about 91 % with it (no Hold) | combat9b.json | Deaths are rare: 0.90 per okay campaign (0.75 good) |
| Death → Heat | +10 + tier per death | GDD §4.2 | About 12 Heat per campaign from deaths for okay play, against final Heat 84 |
| Heat → raids | 6.66 raids per okay campaign (careful 4.76, hungry 6.94) | cfg9b | Routing does change raid count by about 2 |
| Raids → home | Home hit in 47 % of raids, 3.14 hits per okay campaign | cfg9b | Hits are big late: 36 at HUNTED, 44 at PURGE against home 50 |
| Raids → Sites | 2.42 Sites lost per okay campaign; clean 24 % of raids | cfg9b | |
| Sites → INFECTED → Bugs | Peak INFECTED 0.67; Bug cards ride in 0.13 per run | cfg9b `peak_inf`, `bugs_run` | The Q2 chain fires in about 1 run in 8 |
| INFECTED → CITY LOST | 0.0 % in every mode | cfg9b | Dead loss condition |
| INFECTED → Core HP | +25 % per card, cap 2; breach 60 / 38 / 22 % at 0 / 1 / 2 | combat9b `breach_onerule` | Real, but most breaches start at 0 INFECTED |
| Breach failure → loss | None. Two failures spend the Exploits, which become re-take runs | GDD §11.6, DECISIONS M8 flag 4 | The final boss cannot lose you the game |
| Fight skill → raid | Stars pay DOSE / defense card / other at 2 : 2 : 4; 2.69 star cards per okay campaign, 1.0 dealt | cfg9b | Good and okay earn the same (2.78 vs 2.69) |
| **Net: skill → loss** | **good 9.9 %, okay 10.0 %** | cfg9b | **0.1 points** |
| **Net: risk → loss** | **careful 11.8 %, okay 10.0 %, hungry 11.7 %** | cfg9b | **Order is not monotone** |

Before the re-tune the chain did work. In `cfg9a_out.json` `BASE_Y` (the M8 rules): good 7.8 %, okay 12.7 %, careful 11.1 %,
hungry 14.5 %. The M9 changes raised home hits so that the raid alone sets loss, and the raid does not care how you
fought or routed.

---

## 5. Cohesion questions

### 5.1 One verb or many
The fight and the raid share one verb on paper: "read what is printed, place an answer, see the exact result". That is the
best structural idea in the document (Pillar 4). In practice they are two grammars.
- The fight is positional and continuous: sectors, steps, widths, ring depth.
- The raid is typed and discrete: D / N / E types, ROUTE vs STREET, sealed A and B, the hunter, the home gate, three
  responses.
- The netrun is a third verb: route choice against a moving front, with a different number (the gap in thousandths of a
  layer).

Nothing learned in the fight transfers to the raid except "trust the preview". Score impact: V and L.

### 5.2 Run HP economy
This is sound. Run HP 30, REST 9, about 5 fights, and about 80 % of a fight's loss lands on the climax. The final Rack is
the run's real exam (good 62, okay 93 of their roughly 116 / 130 deaths per 1000 runs happen there). Jack out at layer 6
gives a readable exit.

Two problems:
- The §2.10 table and the §11.5 tier table predate the Hold cut. M9 says per-fight loss is now ×0.79-0.80. Okay Routers
  drop from 9.7 % to about 7.7 %, below the 8-15 % okay band. Nobody has re-run the table.
- In `combat9b.json`, cutting Hold (×0.79 per fight) leaves no-jack netrun survival at exactly 85.3 % both ways, while
  layer-6 leavers triple (3.8 → 10.8 %). Cheaper fights should mean fewer players under 9 HP at layer 6, not more. Flag
  (§8).

The deeper issue: a thinner deck being 20 % safer suggests that adding cards hurts. Card offers are the main fight reward.
Nobody has modelled whether taking a card is net positive (§13.15 says the sims never let Cycles buy deck power).

### 5.3 Heat as the spine
Heat is wired to everything: raid cadence (13 gained), MAJOR raids, home-hit size (8 → 44), Elite count, Adjuster
frequency, Bloom pace and clean-defense pay. That is a good spine on paper.

But the spine does not turn player choice into risk. Hungry play ends at Heat 86.6, careful at 68.0. Hungry gets 2.2 more
raids. Yet hungry loses 11.7 % and careful 11.8 %. Heat changes the size of a lottery, not who wins it. The likely cause is
that loss is set by a few big HUNTED / PURGE home hits that both styles reach late. Careful also banks fewer Schematics
(end 81 vs hungry 57; careful's Rack income is 211 vs okay's 302), so it repairs less.

### 5.4 Raid vs netrun time
A netrun is about 15 minutes. A raid is about 5. Okay play runs 14.4 netruns and 6.66 raids, about 216 against 33 minutes.
So the raid is **about 13 % of play time and 100 % of the loss condition** (BREACHED 10.0 of 10.0; CITY LOST 0). The GDD
says "raids cause about 83 % of campaign loss" (§11.7, an M8 figure). Under M9 it is all of it.

That share is not wrong in itself. Into the Breach puts all loss in one grid. But here the layer where the player spends
86 % of the time and builds all their skill can only push loss through Heat, and the sims show it does not.

### 5.5 Internal consistency
About 20 contradictions (§6). Most are stale numbers after M9: deaths, raids per campaign, the jack-out lift, the Hold-era
fight tables, and the fastest win. Two are dead file references: `waves_e12b/census.md` and `waves_e12b/play.py` do not
exist. One is a sim default that disagrees with the GDD tier table, which a porter could copy by mistake.

### 5.6 Fiction fit
Strong.
- Implant integrity as run HP turns the pitch into the death rule.
- The Bloom is the infection chasing you.
- INFECTED cards are lost districts in your own deck, and Bug cards are named after them.
- DOSEs are antidote, and keeping them home or carrying them is a moral-economic trade.
- The Claims Adjuster as boss and raids as corporate hold music are good jokes that fit the tone.

Weak spots:
- The fight's tower and rings are abstract next to everything else. "Your rig is a foothold and security converges on
  it" works in text but has no Solace identity yet. That is deferred to the enemy pass, which is fine.
- DISPATCH and the story beats have no rules hook beyond "a beat may trigger a story raid".

### 5.7 Onboarding load (concept count)
I counted named concepts a player must hold, not content items:
- **Fight, about 30:** tower, slices (4 kinds), slice HP states, broken slice, 3 rings, the printed rotation, SET, units (5
  kinds), width, Halo, growth, wounds, plain / barrier / armor, the Adjuster (cycle, range, lash, ward), RAM, 10 card
  verbs, Trigger reach (keyed to the Adjuster), kill refund, Brace, soak, Glitch disable, Scorch marks, stars (4
  challenges), MEND.
- **Netrun, about 15:** 8 node kinds, Bloom gap, 4 Bloom bands, pace, DOSE carry, jack out, Cycles, Firmware, Daemons,
  WORKSHOP slices, Rack banking, assets, death.
- **Campaign, about 22:** Sites, tiers, 6 node kinds, upgrades, OK / DOWN / TAKEN, the fall rule, reclaim vs re-take,
  3 Exploits with 2-4 effects each, Heat bands, MAJOR levels, re-arm, cadence R, the backstop, Schematics, Rank, the
  rank-up choice, stationing, post, wound, recruit, CLEAN, COOL, repair.
- **Raid, about 18:** D / N / E types, ROUTE / STREET, known beams, sealed A / B, the hunter, hand 5, sentries, home gate,
  ghost and kit charges, HOLD / SHIFT / JAM, SPREAD, INFECTED, DOSE, Bug, 4 outcome tiers, clean, CITY LOST.

**Total: about 85.** Slay the Spire's first act asks for about 30. Three pressure meters (Bloom gap, Heat, home integrity)
plus run HP is one meter too many. The Bloom and Heat both say "the corporation is closing in". Heat already multiplies the
Bloom, so the Bloom is a second gauge for the same idea.

### 5.8 Levers
The lever tables (§6.4, §11.5, §5.3) are present and mostly wired. That is the point of the content ruling, and it holds.
But several wired levers are measured inert or dominated:
- **Rank-up choice:** refit is picked about 3.0 times per campaign, the socket 0.00 (cfg9b `pick_socket`). That is one
  real option, not a choice.
- **Safehouse and Proxy Relay raid effects:** inert (GDD §3.2).
- **COOL:** about neutral (§11.7).
- **DOSE trade:** about 6 DOSEs are left unspent at the end of an okay campaign (`dose_end` 5.97) and peak INFECTED is 0.67,
  so "keep it home or carry it" rarely binds. The campaign sim also never carries DOSEs into netruns, so that side of the
  trade is unmeasured.
- **Schematics:** 69 left unspent at the end of an okay campaign, so HQ spending is not tight.
- **Rank as a gate:** the GDD says it never binds (§11.7). The sim records `rank_wait` 1.86 attempts per campaign and a
  `rank_wait_share` of 37.6, which reads as binding sometimes (§8).
- **Inert fight levers:** the step mix, pre-grown waves and climax width 5 (§11.5).

---

## 6. Contradictions

GDD vs GDD
1. **Raids per campaign:** §1.3 / §7.1 give the cadence (13 gained); §11.4 says an average of 9.35 (M2); §11.7 says about 7.6
   (M8). The M9 sim gives 6.66 for okay play (cfg9b). There are three numbers and none is current.
2. **Deaths:** §11.7 says "about 1.7 per campaign". M9 (cfg9b) gives 0.90 okay and 0.75 good. §11.7 also says raids cause
   "about 83 %" of loss, but under M9 every loss is BREACHED.
3. **Jack-out lift:** §2.10's table ("With jack out (HP below 9)") and §4.2's "lifts novice survival from 10 % to 33 %" use
   two exit points. §4.2's own note says one point gives novice 25.6 % (combat9b `novice_jack_6`). §13.5 repeats "33 % with
   jack out".
4. **Fight numbers after the Hold cut:** §2.7 says per-fight loss is now ×0.79-0.80. §2.10 (Router 8.5 / 9.7 / 23.4 %, "every
   card on at least 10 %") and the §11.5 tier table still show the Hold-era values.
5. **Fastest win:** §4.1 says "a careful rush wins in exactly 8 about half the time" (M7). §11.7 says "the fastest win is 10
   runs" (M9). cfg9b `win_min` is 10 in every mode.
6. **Rank levers:** §13.10 says the port adds an "HP pip" field. §13.12 says the run HP rank reward is retired, and §5.3 does
   not list it.
7. **Veteran run HP:** §11.5 veteran rows use run HP 31 / 32 / 33 (the retired +1 HP rank reward), but run HP is 30 (§2.10).
8. **Bloom table:** §4.3 says the 2 / 4 INFECTED columns "now equal the 0 column", then prints different values
   (T3 0.44 / 0.84 / 0.84).
9. **Elite / Rack Trigger exemption:** §13.5 still says "Elite and Racks keep ring +1 reach" as a node rule. §2.7 says the
   one rule is "while the Adjuster is on the board". They behave the same, but the wording disagrees.
10. **Outcome tier names:** §7.3 ranks DAMAGED above SITES LOST and also says "a home hit still counts as clean", so a
    DAMAGED raid can be clean. The names collide.
11. **§2.11 text:** two bullets are fused on one line ("…good players already survive about 89 % with jack out.) - **The
    four challenges…"). "The hard-play half of the challenges" is undefined. In a fight with no Adjuster there are only
    3 eligible challenges, so "draws 3 from the four" means nothing there.
12. **§11.6:** "a Rank 3 operative and and it launches".
13. **Rank binding:** §11.7 and §13.16 say Rank 3 never binds the breach. §5.3 says it is the breach gate. The sim shows
    waits (see the next list, item 6).

GDD vs sims and the repo
1. **§2 intro:** "`census.md` has the skill-tier measurements" and "`play.py` is the prototype" for `waves_e12b/`. Neither
   file exists there (they exist in `waves_e12/` and `waves_e11/`).
2. **§11.5 tier table vs `waves_tadj/sim.py` `TIER_TABLE`:** the GDD says T3 = every wave 2 units, width 5, and T4 = 3 units,
   width 5. The sim defaults are T3 = 3 units, width 5, and T4 = 3 units, width 6. A port that copies the sim gets the old
   T3 / T4. (§4.2 also says the breach waves are "T4 at the full ring", which matches the sim default, not the §11.5 T4.)
3. **§11.5 starting-deck steps** (T3 ×1.91, T4 ×2.92) vs `netrun_m1/tables.md` Task 2 (T3 ×2.87, T4 ×4.28). The GDD values come
   from the later M2 retune. tables.md is not marked superseded.
4. **§7.4 / §11.7 "CITY LOST 2.1 → 0.2 %"** is the SPREAD lever alone (cfg9a `C4_spread`). The adopted package gives 0.0 %
   (cfg9b), so the GDD understates how dead the condition is.
5. **DECISIONS M9 says "selftest9 PASS, 24 checks".** `selftest9_full_run1.txt` (with the M8 chain) records a FAIL on "(1) no
   lever: only the first owned Site of each line is a placement". Only `selftest9_skip8.txt` (selftest8 skipped, with
   reworded check text) shows PASS. No file shows the full chain passing on the final code.
6. **§11.7 "Rank 3 never binds"** vs cfg9b `rank_wait` 1.86 attempts and `rank_wait_share` 37.6 (okay). From
   `campaign.py` line 135, `rank_wait` counts attempts where all 3 Exploits and the tier plan are done but Rank is under 3.
   That is binding.
7. **The prototype still uses the old names:** the e12b gap tables still show "Firewall" and "Hold" as cards. This is listed
   in §13.12, but the GDD's reference implementation is not the rules as written.

---

## 7. The 5 changes that would most raise the score (ranked)

### 1. Make foresight the currency between layers: stars decrypt the raid (K +2, A +1, L +1)
Today the fight earns things that do not separate good from okay play. Let each star earned since the last raid buy
**one reveal**: in PLAN, it shows which candidate a sealed line will be (A first, then B, then the hunter's Site). That is
Pillar 1 ("foresight is the currency of skill") carried across the layer gap with no new object, since stars and sealed
lines already exist. Fold the star reward-type table into this (keep MEND and one build type), which cuts onboarding too.
- **Touches:** §1.2 (Pillar 1: the sealed lines stop being the one hidden draw for a skilled player), §2.11, §7.2 steps 2
  and 4, §7.3, §11.7.
- **Target:** good loses at least 3 points less than okay (for example 7 % vs 10 %), with okay at 10-15 %. At least 1
  reveal in 60 % of raids for good play and 35 % for okay.

### 2. One live city-loss rule, or none (K +1, L +1)
CITY LOST is 0.0 % in every mode, and peak INFECTED is 0.67. Either make it reachable or cut it.
- **Option A:** CITY LOST when INFECTED held at a raid's close reaches a small fixed count (for example 3), with DOSEs no
  longer counting as healthy.
- **Option B:** cut it. INFECTED then costs only through Bugs and Core HP, and §1.3 has one loss line.

Either way, tighten DOSE supply so the carry-or-keep trade binds (DOSEs every 4th netrun is too many when about 6 are
unspent at the end). The campaign sim must also model DOSE carry and the Bloom, or this trade stays unmeasured.
- **Touches:** §1.3, §4.3 (DOSE), §7.2 (defense deck), §7.3, §7.4, §11.7.
- **Target (option A):** CITY LOST 2-4 % of okay campaigns; DOSEs left at the end ≤ 2; a DOSE carried in at least 30 % of
  T3+ netruns. **Target (option B):** concept count −2, and Bugs ride in at least 25 % of runs after a lost Site.

### 3. Turn Heat into earned risk: careful < okay < hungry again (T +1, A +1)
Raids are lumpy because home-hit size is set by the Heat band at launch, which every style reaches late. Key the raid's
strength to what queued it. A raid fired by R Heat gained gets its known-beam count or hunter from the Heat gained since
the last raid (Elites and Racks are the gains), not from the absolute band. In return, give hungry play a measurable
payoff the careful player cannot get. The cheapest is that the hungry route's extra Elite reward is the reveal from
change 1, or a defense card dealt first.
- **Touches:** §4.4 (band table, raid column), §7.1, §7.2 (known beams), §7.3 (home hit), §11.4, §11.7.
- **Target:** careful ≤ okay − 2 and okay ≤ hungry − 2 loss points, and hungry wins at least 1 run sooner on average than
  careful (today 13.8 vs 12.7, the wrong way).

### 4. Give the breach a campaign stake (T +1, K +1)
A failed breach costs only time and, after two failures, the Exploits. The climax of the whole game cannot lose it.
Rule: a failed breach queues a **Core retaliation raid** at once, at the PURGE home hit (44) or at least HUNTED (36). The
Genome Core answering your attempt fits the fiction. Breach survival (60 / 38 / 22 % at 0 / 1 / 2 INFECTED) then matters,
and so does CLEAN before the breach.
- **Touches:** §1.3 (loss line), §4.2 (breach), §7.1 (story and retaliation raids), §11.6, §11.7.
- **Target:** at least 20 % of campaign losses come through a failed breach; total okay loss stays 10-15 %; median length
  stays 12-15 runs.

### 5. Cut the concept count and the dominated levers (L +1, V +1, A +1)
- **Merge the Bloom gap into Heat:** the netrun front's start gap and pace come from Heat band and tier only, as now. Show it
  as Heat's own in-run face, with one name and one meter, not a second gauge with thousandths of a layer.
- **Rank-up choice:** refit is the only pick (socket 0.00). Make the socket hold a chip that is offered at the same rank-up,
  or drop the menu to the two options that move outcomes.
- **Exploits:** one effect per layer each (today Intel carries 4).
- **Safehouse and Proxy Relay:** each gets an effect that moves loss by at least 1 point, or loses its raid line.
- **Touches:** §3.2, §4.3, §4.4, §5.3, §11.6, §11.7.
- **Target:** concept count from about 85 to about 65 or fewer. Each rank pick taken 20-50 % of the time by the role
  policies. Every node raid effect moves okay loss by at least 1 point.

(Not ranked, but due before the next critic round: fix the §6 contradictions. Re-run the §2.10 and §11.5 tables without
Hold. Restore a passing full selftest9 file.)

---

## 8. Unverified claims

1. **Hold-cut netrun survival:** `combat9b.json` gives no-jack survival 85.3 % with and without Hold, although per-fight loss
   is ×0.79-0.80. Layer-6 leavers go 3.8 → 10.8 %. That is the opposite of what cheaper fights predict. The composer pools
   for the no-Hold case may be mis-keyed (`spec_n` maps N- to `nh1`, which has n = 20). The GDD's ×0.79 and the M9 campaign's
   `C4_hold` (okay loss 12.7 → 5.5 %) rest on these pools.
2. **selftest9:** no output file shows the full chain (selftest8 included) passing on the final M9 code (§6, second list, item 5).
3. **The "good" campaign mode is greedy × `GOOD_F` per node** (0.74-0.91, `campaign.py` line 18), not lookahead-2 play. That
   is fair as a model. But "good ≈ okay" assumes good play has no raid-side skill, which nobody has modelled.
4. **Cycle spend sets loss more than skill does:** `R_B` at 25 / 75 % spend gives 4.3 / 12.2 % okay loss (cfg9b). The
   adopted `R_B_rack80` pick has no spend rows ("Not run", DECISIONS M9 item 8). The sim never lets Cycles buy deck power
   (§13.15), so "spend more, lose more" is a model artifact. It still swamps every player-skill lever.
5. **Card offers may be net negative:** cutting one card (Hold) made fights ×0.79. Swapping Hold for a Nudge gave ×0.90-0.97.
   Nobody has measured whether taking a fight's card offer helps or hurts.
6. **The DOSE carry trade and Bloom deaths (CAUGHT)** are absent from the campaign sim (no Bloom or carry in
   `campaign_m9/campaign.py`). §4.3's DOSE needs (T3 HUNTED 0.44, T4 1.08) come from a separate model.
7. **§4.1 "careful rush wins in exactly 8 about half the time"** is M7, under rules since replaced.
8. **The §11.4 Heat trajectory** (average ends about 88, 39 % reach 100) comes from the M2 Heat model. M9 gives okay final
   Heat 84.1 and careful 68.0. Nobody has re-measured the share that reaches 100 under M9.
9. **The skill ceiling:** lookahead-3 beats lookahead-2 by 2.52 points (se 1.05, n 70; seed blocks −0.3 to +6.7). The best
   tier still misses its 0-3 % band. Nobody has measured the best tier on full netruns.
10. **Build layer under E12:** the Firmware and Daemon sizing (§6.1, §6.2) is B1 under E11. The §11.5 veteran is B1
    placeholders. REFIT_F 0.89 is derived from B1, not measured on the E12 sim.
11. **The HQ ladder's Bloom** (start gap 3000) is "to be re-run" (§4.3).
12. **Presentation, onboarding, fiction and the 15-minute netrun / 5-minute raid timings** are not playtested. The
    prototype `play.py` is not in the reference folder.
13. **`hit_hist`** in the campaign outputs is undocumented in `tab9.py`. I did not use it.
