# REVIEW v2_r9: the first playable v2 build (V1 gate)

Build: `game-v2` @ 1a2de54f (V1a merged; the M10 rules package is in the GDD, NOT in the build).
Critic: fresh, no earlier reviews read. Shots: `D:/rc_tmp/gdd_v2/r9_shots/` (`steps/` = the scripted v2 route run
windowed through `run_windowed.py`; `play/` = my own black-box play from the title, 2 Router fights).

**VERDICT:** The Shifting Waves fight survives the port and is the strongest thing in the build (printed waves, the
Trigger path arrows and exact end-turn numbers really do make "read three turns out" playable), but the shell around it
still speaks v1 in four places that lie to the player (loadout, deck count, raid countdown, card toast), and the fight's
own input and preview seams let a careful first-time player lose 60 % of run HP in fight 1 without seeing why.

## 1. Score

Two columns: the build as played, and the GDD as designed (judged on paper, M10 included). Content thinness is not
scored down.

| Letter | Build | GDD | Ceiling | What caps it (rules / content / presentation) |
|---|---|---|---|---|
| **L** loop clarity | 5 | 7 | 8 | Presentation: the HQ never says what the next raid waits for (the gauge says "RAID AT 25", the rule is "after netrun 1, then every 13 Heat"); VIEW LOADOUT shows the v1 wheel deck; the route window shows only the next rooms, not the 7-layer map. |
| **K** stakes chain | 5 | 7 | 8 | Run HP carry-over is felt hard (30 → 12 → 6 in two fights). Not felt: the cost of soaking (slices broken now, climax lands on bare slices later: the preview shows this turn only); the Bloom at T1 (front 5.0 → 4.1 in two fights, never a factor). Rules + presentation. |
| **T** tension curve | 5 | 6 | 8 | Fight-level curve is good (quiet turns 1-2, climax spike). Netrun-level: one bad Router at layer 1 leaves no exit until layer 6 (only one next room was offered after fight 1, at 12/30). Rules (§4.2 single jack-out point) + presentation. |
| **V** variety | 6 | 7 | 8 | Fight = spatial sequencing, raid = typed sentry placement, route = risk pick; one shared "read the printed line" grammar. Content cap (one class, few units). |
| **F** fiction fit | 5 | 7 | 8 | Implant integrity = run HP and the rig tower read well on paper; in the build v1 leftovers break it (JOLT / BRUTE SPIN / wheel slices in the loadout, a Halcyon ticker on the title, an L1 Router called "Clinic Gate", which the GDD reserves for the breach ladder). Presentation. |
| **A** agency across layers | 5 | 6 | 8 | DOSE carry vs city, stationing vs running, Elite chip vs defense card are in the rules; in the build the launch never showed an operative or DOSE choice (JACK IN went straight in with Breaker 1). Unverified whether a click on the second card picks the runner. Presentation + content. |
| **Total** | **31 / 60** | **40 / 60** | **48** | Overall ceiling 48: rules-capped at T (single late exit, novice spiral) and K (soak's future cost); everything else is presentation or content. |

Anchors: Slay the Spire ~44, Into the Breach ~46, Monster Train ~38. The paper design sits between Monster Train and
Spire. The build sits below Monster Train because of seams, not design.

## 2. Cold map (written after the GDD only; full text `r9_shots/cold_map.md`)

- **Loop:** HQ (pick Site + operative) → netrun (~15 min, 7 layers, ~5 fights, the Bloom chases) → HQ; Heat accrues;
  raid on 13 Heat gained / MAJOR crossing / 5-run backstop / story → Infected Tide (typed sentries vs D/N/E lines from
  the Genome Core) → HQ step (repair, CLEAN) → repeat. Win: 3 Exploits + a Rank 3 operative + a breach from T3. Loss:
  home 0, or 5+ INFECTED at a raid close.
- **Fight:** 6-slice tower; rings NOW / +1 / +2 × 6 sectors; one shared printed rotation (3 steps shown); 4 waves +
  climax; hand 5, 4 RAM; turn-tower cards, wave-bending cards (Shove / Pull / Twist / Scorch / Trigger), Strike, Brace;
  SET next step; soak trades run HP for slice HP; exact preview and rewind within a turn.
- **Cold risks:** (1) cognitive load (3 rings × 6 sectors × shared rotation + SET + Twist + Trigger reach + ward +
  glitch + scorch), with "no raw numbers" fighting first reads; (2) the raid is a second full rules system; (3) many
  measured-inert levers; (4) 15 min per netrun with ~5 fights of ~5 turns is tight for a 3-ring read; (5) the GDD mixes
  rules and telemetry; (6) a long win path.
- **After play:** (1) confirmed, but the in-build fix is cheap (the preview already holds the numbers); (2) the raid
  screen explains itself better than the fight does (PLAN text, odds bar "12 of 12 DAMAGED", LOCKED line:
  `steps/step_R1/plan.png`); (4) fights did last 5 turns; real minutes not measurable through the harness.

## 3. What the PLAYABLE build adds or loses versus the paper GDD

**Adds (real gains over paper):**
- The Trigger is legible: arming it draws yellow path arrows from the fired unit through whatever it hits
  (`play/0176_f2_trig_a.png`, `play/0178_f2_trig_b.png`), and the readout gives "dealt 6, run HP -0" before you commit.
  This is the best moment in the build: it is the Into the Breach "push the enemy into the enemy" read.
- Unit hover gives the exact fate ("packet w2 HP 6/6 hit 2 growth +0 / lands T+2 for 1", `play/0039_hover_unit.png`).
- The end-turn preview lists every soak / SET combination with exact HP and slice cost (`play/0065_pick_soak.png`), and
  clicking a line selects it. Preview equals result held in everything I checked.
- Display A reads: cream HP pips, red hit chevrons, a cyan barrier bracket (Glitch), a steel armor cap (Payload).
- The raid PLAN panel is the clearest screen in the game.

**Loses (paper promises the build does not keep):**
- **Onboarding:** none in the v2 path. The title still offers the v1 TUTORIAL; the HQ, route window and fight have no
  first-time hint beyond key labels. A first fight goes straight to a 3-ring board.
- **Legibility:** fates are hover-only (GDD §9.2: every unit shows its fate); ring names (NOW / +1 / +2) are not on the
  board; tower slice names are truncated to four letters (REPA, SHIE, BURS, TURR); challenges are raw ids
  ("broken_slices -> defense_card", `play/0037_fight1_t1.png`); target chips are "payload@5" or two identical
  "Brace burst" buttons (`play/0057_brace_click.png`).
- **The soak trap:** the preview prices soak only this turn. In fight 1 I took "soak bur,shi | HP -0 | slices -5" on
  turn 2 (sensible by the numbers shown), which broke the slices the climax then landed on: turn 4 previewed HP -15
  with four slices dead (`play/0088_fight1_t4.png`). 30 → 12 run HP in one Router (60 %, GDD "bad" band is 12-25 %).
  The cost was real but invisible at the moment of choice. This is the single biggest legibility hole and it is
  pillar 1 ("exact result before you commit") failing one turn out.
- **Pacing:** fights ran 5 turns (both of mine, and the bot's 4 in `steps.json` N5), as the GDD says. Real minutes are
  unverified: the harness is far slower than a person. The bot fight (seed 11) cost 0 HP; my two cost 18 and 6.
- **Input friction:** see bugs B2-B5. Net effect: in two fights I made three misplays that were input, not judgement.

## 4. Bug / friction list

| # | Sev | Where | What | Repro / shot |
|---|---|---|---|---|
| B1 | High | VIEW LOADOUT in a v2 netrun | Shows the v1 wheel: "DECK // 10 CARDS" JOLT ×3, BRUTE SPIN, FINE TUNE, MIRROR FLIP, OVERDRIVE, and a SPINNER tab with OVFL / SHIM / BLCK slices and a sub-tick map. The Waves deck (13 + picks) and tower are not viewable anywhere. | Title → New campaign → JACK IN → any node → VIEW LOADOUT. `play/0162_loadout2.png`, `play/0165_loadout_spinner.png` |
| B2 | High | Waves hand, number keys | A no-target card (Spin 3) plays at once on its number key; the hand re-indexes and the card that slides into that slot is armed. Once it armed Strike (an Enter would have fired it), once an unplayable Trigger ("Not playable now."). | Have Spin 3 in slot 3, press 3. `play/0046_armed_spin3.png`, `play/0209_f2t5_spin.png` |
| B3 | High | Card hover / armed readout | The readout shows the card's own instant result ("Spin 3 +3 / RAM left 3 run HP -0 dealt 0") while the end-turn list keeps the old number; after playing it the end turn read HP -5. GDD §9.2: "Card hover shows the end-turn result." A first-timer reads "-0" as "this card saves me". | Turn 2 of fight 1: hover Spin 3 (-0) then play it (end turn -5). `play/0044_hover_spin3.png` vs `play/0046_armed_spin3.png` |
| B4 | Med | Target chips | Clicking a target chip ("Brace repair") highlights it; Enter then played Brace on a different slice: end-turn HP stayed -12. Keyboard Tab to the slice + Enter worked (-12 → -8). Possibly the posted-click harness limit (doc 05 §1); confirm with a real mouse. | `play/0109_t4_braced.png`, `play/0111_t4_braced2.png`, then `play/0131_t4_brace_bursbr.png` |
| B5 | Med | Undo | One Z press undid two plays (Brace and Nudge; RAM 1/4 → 3/4). Possibly harness key handling; confirm on hardware. | `play/0111_t4_braced2.png` → `play/0118_t4_undo.png` |
| B6 | Med | HQ / route heat gauge | "RAID AT 25 · 25 AWAY" on a fresh v2 campaign whose first raid is the story raid after netrun 1, then one every 13 Heat gained. The countdown counts to MAJOR only (`heat_gauge.gd` RAID_NEXT). The one number that tells the player when the city gets hit is wrong. | `play/0011_hq0.png`, `steps/step_H2/after_launch.png` |
| B7 | Med | Fight reward | Toast "Taken: , added to your deck." (empty name); DECK counter "10 +1 = 11" and top bar CARDS 10, but the v2 deck is 13. | Win a fight, pick a card. `play/0155_card_pick.png`, `play/0160_loadout.png` |
| B8 | Med | First fight entry | The DISPATCH banner covers the fight header (RAM / RUN HP / TURN) for its whole duration. | `steps/step_N2/fight_open.png` |
| B9 | Low | Route window | "The Adjuster runs: L1N1, L1N2" (internal node ids); the room cards and their info panel carry no Adjuster flag (GDD §2.5: flagged on the map). | `play/0020_route.png`, `play/0034_pick1.png` |
| B10 | Low | Route window | "Z flips OVERVIEW" did nothing; GRID VIEW opens the city grid, not the netrun map. The player never sees the 7-layer map ahead, only the next 1-3 rooms. | `play/0023_overview.png`, `play/0026_gridview.png` |
| B11 | Low | Fight | Raw ids in challenges and targets (B-legibility above); slice names truncated; the "> no soak / soak bur,rep" list is a lab readout, not a player panel. | `play/0037_fight1_t1.png` |
| B12 | Low | Title / setup | v0.9.0 label, the v1 TUTORIAL entry, gamepad glyphs (A / B / Y) on a mouse-and-keyboard scope, a Halcyon ticker. | `play/0003_title.png` |
| B13 | Low | Naming | An L1 Router is "Clinic Gate"; the GDD uses Clinic Gate for the breach ladder's first rung (§4.2). | `play/0034_pick1.png` |
| B14 | Info | HQ after a DAMAGED raid | RAIDS counter stays 0 (it may count raids held; unlabeled). Breakers still R0 after the scripted netrun (the steps route may not close a netrun; unverified). | `steps/step_H2/after_launch.png` |

## 5. Contradictions (GDD vs build; which side should win)

| GDD | Build | Win |
|---|---|---|
| §9.2 card hover shows the end-turn result | hover shows the card's instant result only (B3) | GDD |
| §9.2 every unit shows its fate | fate on hover only; on-board bezel arcs and diamonds exist but no "T+k / N" | GDD, cheaply: print the hero digits on ring NOW units only |
| §2.12 no raw numbers except hover and hero digits | side panel is raw text (soak list, ids) | GDD, but keep the numbers: move them onto the wheel |
| §7.1 raids: story after netrun 1, then every 13 Heat gained | heat gauge counts to MAJOR 25 (B6) | GDD |
| §7.3 CITY LOST at 5+ INFECTED (M10) | raid strip "CITY LOST at 9" (`steps/step_R1/plan.png`) | GDD (pending slice; expected) |
| §7.2 hand of 5 incl. station card (M10: wild) | 5 cards dealt; Safehouse wild card not in build | GDD (pending) |
| §4.2 the final Rack's lineup is printed on the map from launch | only "FINAL RACK: LOW danger" text | GDD |
| §2.5 the Adjuster is flagged on the netrun map | text list of internal ids (B9) | GDD |
| §1.3 / §5.4 HQ: pick a Site and an operative | JACK IN launched Breaker 1 directly (selection may exist; unverified) | GDD: make the pick explicit at launch with the DOSE carry |
| §9.5 number keys pick cards | some cards fire on the key (B2) | GDD: a key arms, Enter plays, always |
| §9.5 Z rewinds | Z = undo one play, Shift+Z / REWIND = turn; route window says "Z flips OVERVIEW" (two meanings) | Build's split is fine; fix the route-window Z |
| §5.1 / A.1 deck 13 | loadout and counters show 10 (B1, B7) | GDD |

GDD-internal (paper) contradictions noticed while reading: §4.2 jack-out "the layer-4 point is cut" but §13.5 still
quotes "33 % with the old two points" next to current numbers (history mixed with rules); §2.10 table still cites the
14-card Hold deck while §2.7 says Hold is cut (flagged in-text, but every table needs the ×0.8 caveat to be read
right); §11.4 "Raids (M2 ... superseded: M9 measures 6.7)" in the middle of a rules sentence.

## 6. The 5 changes that would most raise the score (ranked)

None adds a layer, a currency or content volume.

1. **Price soak one turn out (fight, §2.8, §2.9; K +1, T +1, L +1).** On each soak line and on the slice hover, add
   the projected cost of the slices it breaks against the units already printed for the next two landings ("breaks
   SHIELD: climax lands +4 on it"). The engine already resolves the printed future; this is the preview pillar applied
   one turn out. Target (sim + black box): novice Router loss inside the 12-25 % band (my first Router: 60 %); soak
   chosen on turns 1-2 drops without raising okay-tier loss (WavesBot census A/B).
2. **Make the hover/armed readout the end-turn result (fight, §9.2; L +1, A +0.5).** Hover or arm a card / target →
   the end-turn line shows the HP and slices after END TURN with that play, and the tower ghost shows which slices
   break. Target: a preview-parity flow test (hover readout == end-turn preview after play) for every card kind;
   black-box testers stop reporting "the card said 0".
3. **Close the v1 seams on v2 screens (shell, §4.4, §7.1, §5.1; L +1, F +1).** VIEW LOADOUT shows the Waves deck and
   tower; the deck counters read the Waves deck; the toast names the card; the heat gauge counts down to the next raid
   by the v2 rule ("RAID: after this run" / "13 Heat gained: 6 to go"); remove the v1 TUTORIAL and gamepad glyphs from
   the v2 title. Target: a v2 screen sweep with zero wheel strings (grep of the strings each v2 scene renders), and a
   novice tester who can state when the next raid comes.
4. **Show the netrun ahead (route window, §4.2, §2.5; A +1, T +0.5).** The 7-layer map with Room kinds, Adjuster
   flags on their rooms, REST / Mainframe placement and the final Rack's printed lineup, on the OVERVIEW key the
   panel already advertises. Route choice is the netrun's only agency between fights and the GDD already promises
   it. Target: testers cite the Adjuster or a REST when picking rooms; the "L1N1" text is gone.
5. **Stable hand input (fight, §9.5; L +0.5, A +0.5).** Fixed card slots (a played card leaves a gap until the next
   draw, or the hand shifts but nothing re-arms), a number key always arms and Enter always plays, target chips named
   by position ("SHIELD, left / lands 4"), Enter commits the highlighted chip whether it was clicked or tabbed, one Z
   = one play. Target: a keyboard-only scripted fight with 0 unintended plays; B2, B4, B5 each pinned by a flow test.

## 7. Unverified

- Real-time pacing (minutes per fight / netrun / raid): the harness is not human speed. Turn counts (5 per fight)
  are verified.
- B4 and B5 may be posted-input artifacts (doc 05 §1); confirm on a real mouse and keyboard before filing.
- Whether the HQ lets the player choose the runner or carry DOSEs at launch (I saw no prompt; I did not click the
  second operative card).
- Rank after a completed netrun, Bug cards from INFECTED, the HQ step's repair / CLEAN pages, REST, Mainframe, final
  Rack and jack out: not reached in my two-fight session; the scripted route shows a raid (DAMAGED, home 50 → 35,
  +8 Schematics) and a relaunch only.
- The Bloom at T2+ (at T1 the front moved 5.0 → 4.5 → 4.1 over two fights, matching 400 + 210 per turn minus layers).
- Whether the Elite / Rack lineups and Adjuster fights behave as §2.5 / §2.10 say (no Adjuster fight seen).
- All GDD campaign-loss and survival numbers (sim-only; nothing in a v2 build can check them yet).
