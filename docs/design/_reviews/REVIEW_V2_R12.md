# REVIEW V2 R12 (build game-v2 @ 3517f50c)

**Model note:** this round ran on Sonnet 5.5 (medium effort), as did R11 (33/60); R10 (35/60) ran on Opus. A cost-capped, partial play: two netruns lost, one raid played in the demo state. See "Unverified".
(Process slip: one grep over the repo printed a line of REVIEW_V2_R10 (a note on the raid header's CITY LOST threshold). I did not use it; in this build the header reads "CITY LOST at 5", so that item is fixed or was never true here.)

## Score (my reading of the letters; the brief does not define them)
L = Legibility, K = Knowledge/foresight (can you read what is coming), T = Tension/stakes, V = Variety/build depth, F = Flow/pacing/input, A = Agency (do choices matter).

| | Score | Ceiling | Capped by |
|---|---|---|---|
| L | 6 | 8 | presentation (board crowding, abbreviations, naming leaks) |
| K | 8 | 9 | rules (kept: printed fates, end-turn preview rows, hover) |
| T | 6 | 8 | rules (hand variance dominates a fight, see F1) |
| V | 4 | 5 | content (thin by design; not scored down further) |
| F | 5 | 8 | presentation (several two-step arm/pick presses, naming friction) |
| A | 6 | 8 | rules (raid PLAN and RESPONSE can collapse to one correct click) |
| **Total** | **35 / 60** | **~44** | |

Anchors: StS about 44, ItB about 46, MT about 38. This is at R10 level (35) and 2 above R11 (33); the motion pass and the shorter jack-in are visible and helped F; no rules progress moved K or A.

## Verdict
The build is a coherent, playable loop: title -> New campaign -> HQ -> jack in (about 10-12 s, covered by a loading cover, matches the claim) -> route window -> Waves fights -> loot -> event -> elite -> FLATLINED -> HQ -> raid screen (PLAN, FORECAST, RESPONSE, AFTERMATH). Its strongest idea is real: everything incoming is printed and every end turn is previewed, including the soak variants and the three SET variants. Its weakest point is the fight's variance: the same T1 Router cost 26 of 30 HP when the opening hand had no damage card and I ended turns without playing, and 0 HP with a trivial "Strike or Trigger the first target" routine. A first-time player who draws a gunless hand sees a loss of about 7 HP at turn 1 with no answer (F1). The raid screens are the best-read part of the game.

## Cold map (from the GDD only, written before playing)
Three nested layers. Netrun: 7-layer map, Waves fights on a 6-slice tower with 3 rings, 4 RAM, hand 5, cards turn the tower (Nudge/Spin) or bend waves (Shove/Pull/Twist/Scorch/Trigger/Strike/Brace). One shared printed step moves every ring each end turn; SET chooses next turn's step (acts two turns out). Run HP 30 carries across fights, REST heals 9, jack out at layer 4 (<12 HP) and layer 6 (<9). Campaign: City Grid with 32 Sites, Heat bands, Exploits x3 then the Genome Core. Raid: Tide, card-planned sentries on live Sites, SHIFT/JAM/HOLD response, outcome tiers HOLDS / SITES LOST / DAMAGED / BREACHED, INFECTED cards (5 = CITY LOST), DOSE, CLEAN. Expected loop: run for Racks/Elites to earn Schematics and GUARD cards, defend the city, repeat about 15 runs.

## What the PLAYABLE build adds or loses versus the GDD
- **Adds:** the hover line ("Payload (PAY) w2 HP 8/8 hit 3 growth +0 / lands T+1 for 6") plus an arc and "lands T+k for N" tooltip is the best single piece of UI; the Trigger preview draws the arrow path and says "run HP -2 / END TURN after this: ..." before commit (shots trigger_preview.png). The event screen shows costs as chips (event_kiosk.png) and counts HP/Cycles up on resolution. The raid PLAN shows "12 of 12 DAMAGED -> 12 of 12 HOLDS" the moment a guard is placed (raid_plan.png, raid_plan_guarded.png): excellent "preview = result".
- **Motion pass, as seen:** card play: the tower visibly turns, a "-1" RAM floater rises, the played card leaves its slot (0012/0013 caught mid-motion). END TURN: the rings visibly step, landings show red flashes, and VICTORY / DEFEAT stamps read (victory_4hp.png, defeat_elite.png). Route travel shows a marker moving along the link (0088). Loot counts up. These read; they were checked with still frames only, so timing and feel are unverified.
- **Onboarding (by design none):** not scored. In-game legibility of soak, SET and the end-turn preview: see Friction.
- **Pacing in minutes (measured):** jack-in 10-12 s; a fight 5-6 turns, about 2-3 min by hand, 30 s by script; a netrun to the first elite about 6-7 min. Both of my runs ended before layer 4, so the 15-minute claim is unverified.
- **Input friction:** action mode listing names every room "Clinic Gate" (all three layer-1 rooms, and the overview), so a button list cannot tell them apart (tool and in-game naming, see B3).

## Where the build differs from the GDD (contradictions)
1. **C1 Fight length:** GDD "normal fight about 5 turns (4.8 measured)"; both normal fights I played were 6 turns (final turn counter 6, the HUD said TURN 6). Possibly my slow play; the lineup strip shows 4 waves + the climax counted as the fourth.
2. **C2 "Waves left"** reads 2 on turn 1 and 0 for the last two turns while the rings still hold a full wave; the number looks like waves not yet entered ring +2, not "waves remaining" (GDD 2.1 says "Waves remaining").
3. **C3 Layer 1 are "Clinic Gate" rooms.** GDD 4.2: layer 1 are Routers (Fights). The map and the confirm button call them Clinic Gate; the Clinic Gate is the breach ladder's entry in GDD 4.2. In the route window the key legend says FIGHT / ELITE / SHOP / RACK / REST (no "Mainframe", no "Event"), the overview says "Mainframe" and "Event": three names for one thing.
4. **C4 Loot banner "OURS NOW"** (loot_ours_now.png) appears after clearing only the first of 7 nodes ("CLINIC GATE 1 OF 7"); the Site is not ours until the run completes (GDD 3.1). Misleading.
5. **C5 First-fight Adjuster:** "R1: the Adjuster never runs a layer-1 Router at T1" holds (no ADJ on layer 1 in either map). OK.
6. **C6 Layer 2 reroute:** from the Event node on layer 2 the only forward edge is an ADJUSTER Elite (map 2). GDD 4.2: each node has 1-2 edges and "layers 3-6 have about one Elite each" - in map 2 layer 3 already starts with an Elite, so a cautious route is forced into an Elite at 27 HP (see F3).
7. **C7 SET:** GDD says the printed step is the default; the default chip highlighted was +1 on turn 1, +0 on a later turn, +2 on the elite's turn 1 while the "THIS END +1" label stayed, and the "THEN +x" text did not match the highlighted chip. "SET NEXT" read to me as "the step for next turn", so I did not understand it acts two turns out until I read the GDD. The three summary rows ("no soak | SET +0 / +2") hide the printed one as a default row, which helps.

## Bug / friction list (with shots)
- **F1 (High, rules/legibility) Gunless opening hand = about 7 HP forecast with no answer.** Fight 1, turn 1 hand: Nudge, Pull, Scorch, Shove, Spin2. End-turn preview said "next turn HP -7 (total -7)" and nothing in the hand changed it (fight_t1_start.png). Rewind cannot change the draw. Over the fight I lost 26 HP when I stopped playing (my fault on the last three turns), but the first three turns already projected 17 HP (57 % of run HP) at T1. A routine that always plays Strike/Trigger lost 0 HP on the next fight (stars: 3). The gap between a bad hand and a decent one is bigger than any decision I could make. Target: at T1 normal fights the HP loss spread (best 10 percent vs worst 10 percent hands) under 3x.
- **F2 (Medium, presentation) Turn 2 rings are crowded.** By turn 2 three rings hold about 12 pips-wide units and the arcs, chevrons and diamonds overlap near the tower (fight_t2_crowded.png). Hover is required for every decision, and the board does not show which units are in which ring without it.
- **F3 (Medium, rules/map) Forced elite at 27/30 HP.** map 2 (overview_map2.png): Event at L2 links only to an Elite at L3. The elite killed my script-play (defeat_elite.png). Not a bug, but the route window offers no hint that a gentle-looking Event leads to a forced Elite except by reading the overview. Target: the route window marks "next node: Elite" on the confirm button.
- **F4 (Low, presentation) Slice labels** are 4-letter truncations (BURS, SHIE, TURR, REPA) and Brace lists slices "1..6" while the preview text says "s0 Repair, s2 Shield": two numbering schemes (1-6 vs sector 0-5). I braced "slice 6 REPAIR" to cover "s0 Repair".
- **F5 (Low, presentation) Played-card ghost slot.** After a play the card slot shows a faint "1 -" / "4 -" stub until the end of the fight (shots after 0012). It looks like a disabled button (the action list shows `1_0 button "1 -" [cannot press]`).
- **F6 (Low, rules/UI) Event "Take the scan (+2 Heat)"** shows a cost chip and no reward chip (event_kiosk.png), so it reads as a trap; "Walk on" is a strictly better option with no stated upside. If a hidden benefit exists, the chip is missing.
- **F7 (Low) Raid RESPONSE labels:** "SHIFT beam 1 x2" and "x4" with "HOLD: 1 more choices change nothing" (grammar) (raid_response.png); the cause list says "Heat limit +5" (aftermath) and I could not tell what it meant.
- **F8 (Info) Raid collapses to one click** in the demo state: with a guard on the single home-gate Site, every outcome was HOLDS 12/12, and RESPONSE offered three rows that all showed "12 HOLDS"; no real choice at the last step (raid_response.png). This was a three-Site demo city, so it may be thinner than a real one.
- **F9 (Low) Death flow is clean** (flatlined.png): the Heat +11, banked Schematics kept, Cycles lost is stated; HQ shows the flatlined operative; with none alive the HQ button says hire a rookie free. This is good.
- **F10 (Info, tool) Action-mode names:** three rooms all "room Clinic Gate"; two Strike targets differ only by "(#1)"; district sentries on the raid map were not listed as actions at all (I had to use one raw click).

## The five changes that would most raise the score
1. **Make the opening hand answerable (GDD 2.2 draw, 2.7).** A turn-1 hand with no gun, no Trigger, no Brace costs about 7 HP at T1 with no response. Guarantee one damage-or-Brace card in the opening hand of a fight (draw rule or deck-order), or give the first turn a free mulligan. Target: worst 10 percent of T1 normal fights lose under 2x the median HP.
2. **Name things once (GDD 4.2, 9.2).** Layer 1 rooms "Fight" not "Clinic Gate"; "Mainframe" or "Shop" but not both; legend = rooms on the map; remove "OURS NOW" before the run is done. Target: zero strings in the route window that differ between legend, overview and confirm button.
3. **Declutter rings after turn 1 (GDD 2.12).** Draw only the unit arcs of ring NOW and +1 at full opacity, ring +2 muted; one numbering scheme for slices (sector 0-5 everywhere). Target: a first-time reader names the landing slices of this turn without hovering (to be tested with a naive tester).
4. **Make SET honest (GDD 2.7).** One line: "This end +1. SET changes the step that applies on the turn after next", the highlighted chip always equals what the printed step is, and the "THEN" text equals the chip. Target: a tester states, unaided, when the chosen step shows up.
5. **Give the raid RESPONSE a real fork (GDD 7.2).** When every row shows the same outcome, hide the rows and show one "NOTHING TO DECIDE: COMMIT" line; otherwise let HOLD/SHIFT/JAM differ in Heat and risk so the last step is a decision. Target: at least 40 percent of RESPONSE screens show two different outcome tiers across rows, measured on the sim's raids.

## Unverified
- Anything past netrun layer 3: REST, Mainframe, final Rack, jack out, layer-4 jack-out (<12 HP), second netrun, the story raid reached by zooming out from a netrun, the home hits 13/20/26/44/48, the Elite GUARD card reward (my one Elite fight was lost), the retired wheel combat (I saw no wheel anywhere).
- The motion judgment is from still frames only; timing, easing and whether it feels slow on repeat plays are unjudged.
- The raid was the `--demo-v2=raid` demo (3 claimed Sites), not a raid reached by play.
- "END TURN that loses the fight asks twice" (GDD 2.12): my action-mode end turn at 4 HP was not stopped by a confirm; whether the real click path asks is unverified (the action path may bypass it).
- The HP numbers: my second elite and first fight outcomes depend on my own scripted/blind play, not a skilled player.
- I did not read DECISIONS.md from 2026-10-28 in detail.

Shots: D:/rc_tmp/gdd_v2/r12_shots/ (fight_t1_start, fight_t2_crowded, trigger_preview, victory_4hp, loot_ours_now, route_window, overview_t1_map, overview_map2, event_kiosk, elite_adjuster, defeat_elite, flatlined, hq_after_flatline, raid_plan, raid_plan_guarded, raid_response, raid_aftermath). Sessions: D:/rc_tmp/gdd_v2/r12_sess and r12_sess3.
