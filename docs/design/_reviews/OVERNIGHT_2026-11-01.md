# Overnight 2026-11-01 → 11-02: layered bot playtesters

Designer: "I want to wake up to a working playtester bot set of layers that have completed something, preferably a full
campaign. Bonus if you can also have the readability bots built and their evaluations done. Feel free to make changes
as a result of the playtest feedback." Batch API cap $50 for the night. All work on game-v2; nothing pushed.

Contract: docs/design/bots/BOT_CONTRACT.md (workers per screen → managers → campaign bot; bots in GDScript in-engine,
Python for sweeps / reports / Batch API; LLMs only answer readability quizzes).

## Merged tonight (game-v2)
| Commit | What |
|---|---|
| aa673ab0 + PF1 tile | PF1: no Perfects in v2 tester tools; Perfects tile dropped from the stats screen |
| f6e1fb7f | RA1: the story raid fires after any netrun (cause: the V1j site gate silently dropped it) |
| e438441c | BOT1: first campaign bot through game moves + win-rate report |
| 791cf06a | HQ DOSE row: no null callable (BOT1 log spam) |
| e96ccb3e | EW1: event choices with a wheel resolve at once (BOT1 dead end; coordinator call) |
| 657772bc | RB1: raid bot layer + 810-raid sweep |
| da3d008c | RD1: raid depth levers, all default off |
| 453d67c6 | RQ1: readability quizzes (Batch API) |
| f9c60cb2 | RF1: readability fixes from the quizzes |
| 4136c070 | BOT2: layered bots, 12 full campaigns |
| 21956de5 | PERF1: loot hitch 5.6 s → 0.38 s, HQ fit guard, test scene-switch leak |
| 5026ca5e | BOT3: strong profile, campaign timeline, `--set` what-ifs |

## BOT1 (first campaign bot)
| policy | campaigns | netrun completion | fight win | HP lost / fight |
|---|---|---|---|---|
| novice | 26 (25 lost) | 13% | 80% | 8.2 |
| greedy | 10 (all capped at 15 min, ~8 netruns) | 75% | 96% | 4.5 |
Skill separates sharply: v2 is winnable by a planner, not by a tester who doesn't plan turns. Novice dies at Server
Racks (31% vs greedy 88%). No preview != result in 1,200+ fights.

## RB1 (raid bots, 810 story raids)
Bots: novice 70% clean, greedy 90%, search 94%. Search beats greedy by only +0.7: PLAN has one right answer (sentry on
the home gate), RESPONSE is nearly no choice (greedy HOLDs 223/270), Heat barely matters, the story raid only threatens
HOME. No bugs. → RD1 measures levers (default off) to give the raid real choices.

## RD1 (raid depth levers, 1,728 bot raids; all merged DEFAULT OFF)
None of four levers makes PLAN a search problem (search - greedy at most +1.33). Cause: the information structure —
everything is visible at PLAN, sealed A is revealed before RESPONSE, sealed B is a fixed rule of A, so the HOLD preview
already shows the whole outcome table. Report: docs/design/_reviews/RD1_2026-11-01.md.

| lever | search-greedy | RESPONSE spread | greedy HOLD | clean novice / greedy / search |
|---|---|---|---|---|
| base | +0.92 | 5.56 | 74% | 56 / 86 / 90% |
| L2 a Site takes 2 hits per raid (the GDD §3.3 rule the code never applied) | +1.25 (+3.5/+4.0 on 2 Sites low/mid Heat) | 10.10 | 29% | 8 / 72 / 81% |
| L1 ghost uses a sentry slot | +1.08 | 5.71 | 79% | 61 / 69 / 76% |
| L3 beam at lower Heat | +1.33 | 4.99 | 89% | 53 / 71 / 79% |
| L4 clean needs 0 DOWN | -0.74 | 5.82 | 61% | 0 / 44 / 39% |

**Designer decisions:**
1. Turn on L2 (`solace_tide_site_hits_per_raid = 2`)? It is the GDD's own rule and the only lever that makes RESPONSE a
   choice; the cost is a novice falling to 8% clean raids.
2. For PLAN to be a real decision, the raid's information has to change (e.g. RESPONSE before the REVEAL). That is a
   beat change, not built.

## RQ1 (readability quizzes: 225 questions on 112 seeded screenshots, ~$4.1)
A model sees only the screenshot and answers a question the game knows the answer to; a script grades it. Opus
re-asked on Sonnet's misses separates "the screen misleads" from "the model is weak".

| screen | Haiku | Sonnet |
|---|---|---|
| overall | 81% | 80% |
| HQ, loot, rest, rewards, event | 100% | 100% |
| route | 94% | 100% |
| raid RESPONSE | 100% | 93% |
| fight (all) | 74% | 74% |
| fight: HP lost if END TURN now | 37% | 43% |
| fight: HP after a card | 59% | 56% |
| run end: why it ended | 87% | 62% |
| raid PLAN: where can a guard go | 25% | 0% |

Screen-limited (Opus wrong too): a COMPLETED netrun shows a "JACKED OUT" sticker (read as "you left"); a locked raid
PLAN still says "Pick a card, then a district... Up to 2 guards"; a card's own effect has no number on the still
screen; the END TURN HP loss is misread. → RF1 fixes these and re-quizzes them.

## RF1 (readability fixes, re-quizzed on 2 seeds, $0.10)
- Completed netrun: the sticker reads COMPLETED (no "JACKED OUT" on a finished run).
- Locked raid PLAN: "No district can take a guard now. Only the ghost changes this."
- END TURN button: a second line "lose N HP" / "no HP lost" from the same preview (models read the next-turn row's
  "(-n)" as this turn's loss).
- Hand cards print "END TURN: HP n" (or "n .. m" over targets) from the existing hover forecast.

| question (same items) | Haiku | Sonnet |
|---|---|---|
| why the run ended | 2 → 2 / 2 | 1 → 2 / 2 |
| raid PLAN guard count | 0 → 2 / 2 | 0 → 2 / 2 |
| HP lost if END TURN now | 2 → 8 / 8 | 4 → 8 / 8 |
| HP after a card | 4 → 7 / 8 | 4 → 7 / 8 |
Small sample (capture is slow while bots run): direction, not percentages. One miss left: a multi-target card shows only
a range on its face. Words/numbers only, no restyle — art-pass may want to review the END TURN second line and the card
face line.

## BOT2 (layered bots; first full campaigns) — merged 4136c070
Layers per the contract: registry (novice / greedy / lookahead), fight / screen / raid workers, netrun / campaign / fight
/ raid managers, entry points run_fight / run_netrun / run_campaign, sweep.py, per-process save folders. Deterministic
(one move digest per seed + profile). Fixed two BOT1 bugs (re-planned turn 1, kept the first fight's rules).

**Full campaigns: 12 ran to the game's own end — 6 greedy, 6 novice — all LOST** (the tide raid takes the home server).
None won; the breach netrun was never reached. 0 preview != result, 0 dead ends in ~15,000 moves.

| | novice | greedy |
|---|---|---|
| fight win | 79% | 93% |
| rack fights | 21% | 73% |
| netrun completion | 12% | 65% |
| netruns per campaign | 8.3 | 14.0 |
| raids won / lost | 37 / 6 | 28 / 21 |
Greedy Heat by netruns completed: 13 → 31 (1) → 55 (3) → 71 (5) → 100 (9+). A greedy bot that only farmed patrols won
28/28 raids but never progressed; one that chased the breach lost 21 of 49 raids. → BOT3 asks whether a strong bot can
win at all, and if not, which constraint binds.

Also found: each loot take costs ~1 s of main-thread work (a hitch for players too); HQ's map fit awaits a frame after
leaving the tree. → PERF1.

## PERF1 (loot hitch, HQ fit)
- Cause: a loot take that ends a layer remakes the netrun scene, and the new route page rebuilt the whole street
  (frontage + dressing ~85-90%, street data the rest). Now the street data and built dressing are shared per run and
  re-mounted. Look and words unchanged.
- Same seed, headless: 5.6 s → 0.38 s per take under load; netrun wall clock 197 s → 77 s.
- Not met: the 100 ms target. ~0.2-0.3 s remains, mostly the next layer's pose/occlusion record (~190 ms). Possible next
  step: precompute it while the fight runs (thread safety of NetrunPoseBuilder unknown; not done).
- HQ map fit and `_place_hq` no longer touch a missing tree after the scene leaves. Two new fast-tier tests.
- Merged 21956de5. At the merge: a deferred fight scene change (under a cover) read the switching flag when it ran, not
  when asked, so a headless test that re-enabled switching got a WavesScene mounted on the root, which ate the next
  test's clicks (test_pt_p1_hq_clicks, order-dependent, on the base too). The flag is now captured when asked.

## BOT3 (can a strong bot win?) — report docs/design/_reviews/BOT3_2026-11-02.md
**Yes, barely: `strong` won 1 of 10 campaigns** (seed 4: breach completed at netrun 14, Heat 94-96, HOME 50/50); 5 lost
to raids, 4 still alive at the 40 min cap (Heat 100, undecided). Greedy 0 of 3. 7 of 10 strong campaigns held all 3
Exploits at some point; 3 breach netruns launched, 1 completed.

`strong` = RB1 search raid workers, greedy fights on routers + budgeted lookahead on elite / rack / core
(`WavesBot.look_node_budget`, default 0 = old behavior, with a test), an HQ worker that plans toward the breach.

**Binding constraint:** Tier 3 netruns (they gate Rank 3, so the breach). Completion T1 78%, T2 64%, **T3 33%**; 4.8
deaths per campaign. The death penalty is ~57 of the ~98 Heat a campaign ends on, and from netrun ~9.6 every raid starts
at Heat 75+ (HOME hit 44-48), which the Schematics economy cannot repay: the lost campaigns met their last raid with
0-35 Schematics, HOME 35-40. No good campaign was lost before its 8th raid.

**What-if** (tool-side `--set`, defaults unchanged): HUNTED / PURGE home hits 44/48 → 30/34. The two seeds that lost were
alive at the cap with 3 Exploits and a Rank 3 operative, but neither won: the raid loss goes away and T3 / breach survival
is the next wall. Two seeds, direction only.

Other findings: the bot has a thin build (no boosts / hires), so "T3 is too hard" vs "the bot builds badly" is open;
seed 10 sent its only Rank 3 operative to a T1 Site and lost the breach (needs a hire rule in the bot); budgeted
lookahead barely beat greedy on racks (77% vs 73%). 0 preview != result / dead ends in ~29,500 moves.

## Decisions for the designer
1. RD1 L2: a Site takes 2 hits per raid (GDD §3.3, never applied)? Gives RESPONSE a real choice; novice clean raids drop
   to 8%.
2. Raid PLAN is solved by the preview; making it a choice needs an information change (e.g. RESPONSE before REVEAL).
3. EW1: event wheels resolve at once (`event_wheel_instant`, coordinator call). Keep?
4. Campaign balance (BOT3): T3 survival + death Heat bind. Levers seen: home-hit damage at high Heat, death Heat penalty,
   T3 difficulty. Want a bot with a real build first, to separate balance from bot skill?
5. Multi-target cards show only a range on their face (RF1 leftover).
6. The codex is still v1 text.
7. gate.py parity profiles on v2 (PF1's question).
8. Art-pass may want to review RF1's END TURN second line and the card-face "END TURN: HP n" line.
9. PERF1: ~0.3 s per take remains (pose/occlusion record); precompute it during the fight?

Batch API spend for the night: ~$4.2 of $50.
