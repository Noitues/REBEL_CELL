VERDICT: 35/60 (L6 K6 T5 V6 F6 A6), ceiling 46. Findings: P1 0, P2 5, P3 10, plus 1 tooling P2. The fight is the best thing in the build. The first raid teaches one button. The screens around the fight still speak in dev text and show two wrong numbers.

# Critic round v2_r10: the v2 build after the playtest fixes and rules packages 1 and 2

Build: `game-v2` 9795fdfb, checkout D:/rc_tmp/r10_wt (detached, read-only). I am a fresh critic and read no earlier REVIEW_V2_R* files.

How I played it:
- **Black-box from the title:** New campaign (Solace, 2 Breakers), HQ, JACK IN, the route window and OVERVIEW, one Router fight with the Adjuster played by hand for 5 turns, the loot and card pick, then back to the route window. Session: D:/rc_tmp/gdd_v2/r10_bb.
- **The story raid:** `--demo-v2=raid` through PLAN, ghost, FORECAST, LAUNCH, resolve and AFTERMATH. Session: D:/rc_tmp/gdd_v2/r10_bb2.
- **Headless:** `v2_steps.tscn`, where all 8 steps RAN (H1, N1-N5, R1, H2). Facts are in D:/rc_tmp/gdd_v2/r10_shots/steps/steps.json.

Screenshots are in D:/rc_tmp/gdd_v2/r10_shots/. The 1280x720 originals are under r10_bb/shots and r10_bb2/shots.

I did not play: REST, Mainframe, Elite, the layer-4 or final Rack, jack out, death, a Bug card in hand, the wild Safehouse naming dialog (the demo has no Safehouse), the HQ step by hand (headless H2 passed), or a second netrun.

## Cold map (written after reading the GDD, before playing)

- **Fight:** a 6-slice tower sits at the center, with three wave rings around it (NOW, +1, +2). Every ring steps in and turns by one shared printed step. You turn the tower, Trigger an outer unit into an inner one, set next turn's step, Brace, and soak. You get 4 RAM and a 5-card hand, and a fight is a 4-wave printed lineup ending in a climax. HP is run HP (30) and carries between fights. The preview equals the result, and rewind is free within the turn.
- **Netrun:** 7 layers. Elites cost +2 Heat, the layer-4 Rack is optional, there is a Mainframe and a REST, and the final Rack's lineup is printed from launch. The Bloom front chases you between nodes, and DOSEs push it back. Jack out is offered after layer 6 below 9 HP. Death costs the operative and 10 + tier Heat.
- **Campaign:** a 32-Site City Grid with claims, nodes and Heat bands. A raid comes every 13 Heat gained, or at a MAJOR level or the 5-run backstop.
- **Raid:** typed D/N/E lines run from the Core to home. You place 2 sentries from a 5-card hand. The home gate is the last owned Site before home. The ghost costs +5 Heat. Then RESPONSE (HOLD, SHIFT or JAM), then resolve. Sites go DOWN, then TAKEN. A TAKEN Site becomes an INFECTED card, and that card rides into netruns as a Bug.
- **Win and loss:** you win with 3 Exploits plus a Rank 3 breach from T3. You lose at home 0, or with 5 INFECTED at a raid's close.
- **What I expected to be hard:** reading three rings at once, the density of numbers, and the raid's sealed lines.

## Scores

| | Score | Ceiling | What caps it |
|---|---|---|---|
| **L Loop clarity** | 6 | 8 | **Presentation.** The loop is wired and announced: "STORY RAID after this netrun" sits in the top bar from the HQ on, and OVERVIEW shows the whole netrun with ADJ flags and the final Rack lineup. Around the fight the words fail. Challenges show raw ids, the loot sheet drops the star reward, the raid header gives the wrong CITY LOST number, and RESPONSE never appeared. |
| **K Stakes chain** | 6 | 8 | **Rules.** HP carry is felt at once: I lost 14 of 30 run HP in the first Router. The Site name on the DOWN marker ("Continuum Billing Farm") ties the raid to the map. But the first raid's stakes are fixed in advance: every outcome is DAMAGED unless you ghost. So the first link from raid to campaign is "press ghost". |
| **T Tension curve** | 5 | 7 | **Rules.** A fight builds well to its climax: next-turn previews of HP -7, then HP -8. The first exposures are flat, though. The first fight cost a careful newcomer 47 % of run HP (novice band, Adjuster on L1 node 2). The story raid is LOCKED, so it has no tension once you find the ghost. |
| **V Variety without re-learning** | 6 | 7 | **Rules (structural).** Both modes read "printed incoming, typed answers, exact result". They show it two different ways, though: a list of end-turn options in the fight, and outcome columns in the raid. Neither uses the other's glyphs. |
| **F Fiction fit** | 6 | 8 | **Content and presentation.** Run HP as implant integrity, "Clinic Gate", "Continuum Billing Farm" and the hold-music raid all fit. The fight itself is abstract ("PAY", "PAC", "BURS", "SHIE"), the title says v0.9.0, and the setup page still lists 7 parked v1 classes. |
| **A Agency across layers** | 6 | 8 | **Rules.** Fight agency is real. Trigger collisions turned -7 into -6 on turn 1 and -9 into -6 on turn 4, and soak and SET each show their own result. The end-turn list enumerates the soak × SET options with exact HP, so that choice becomes a menu pick. Raid agency on the first raid is one binary choice. |
| **Total** | **35 / 60** | **46** | |

Anchors: Slay the Spire about 44, Into the Breach about 46, Monster Train about 38.
- **Into the Breach:** this build matches it in the core promise, a fully printed enemy turn with an exact preview. It loses on how that promise is drawn. Into the Breach shows the threat on the tile with one arrow and one number. Here the board plus a text column of 4-8 option lines does the same job.
- **Slay the Spire:** in StS a first fight is gentle (a Cultist or Jaw Worm) and loses perhaps 10-20 % of HP. Here the first room can be a boss-warded fight.
- **Monster Train:** like MT, the build has a layered board and a climax-heavy fight. It lacks MT's readable unit cards.

## What the PLAYABLE build adds or loses versus the paper GDD

**Adds:**
- **The preview contract holds in play.** Every end-turn readout I checked matched what landed:
  - turn 1: -0 predicted, 30 stayed 30;
  - turn 2: -4, 30→26;
  - turn 3: -1, 26→25;
  - turn 4: Trigger now -5, 25→20;
  - turn 4 end: -1, 20→19;
  - turn 5: -3, 19→16.
  This is the strongest evidence of pillar 4 so far (shots end_turn_option_list.png, fight_turn3_lash.png, fight_end.png).
- **The Trigger preview is excellent.** Yellow arrows show each sector's path, the units it consumes disappear, and the panel gives "dealt 6, kill refund +1 RAM, run HP -0" (trigger_preview.png). It does GDD 9.2's "a Trigger shows its full path" better than the paper describes.
- **OVERVIEW (Z) solves route planning.** It shows all 7 layers, ADJ flags, kinds and the final Rack lineup on one panel (overview.png).
- **The raid forecast is exact and readable as an odds bar.** "12 of 12 DAMAGED" becomes "12 of 12 HOLDS" with the ghost (raid_plan.png, raid_ghost_holds.png).

**Loses:**
- **Onboarding.**
  - No tutorial (V1c removed the v1 one).
  - Turn 1 starts with two waves already on the board (rings +1 and +2) and "WAVES LEFT 2" against a 4-wave strip, with no ring labels. GDD 2.1's NOW / +1 / +2 are never named on screen.
  - Sectors are named only by number in the target chips ("Payload, sector 4"), and the board draws no sector numbers.
  - The first fight can carry the Adjuster: L1 room 2 here, and 2 of the 3 L1 rooms on this map were flagged.
- **Legibility.**
  - GDD 2.12 says "no raw numbers except on hover". The right column is all raw numbers in dev format: "no soak | printed | HP -0 dealt 3 kills 0 slices --1".
  - Slice names are cut to 4 letters (REPA, BURS, SHIE, TURR).
  - Cards are text tiles in the fight but full stickers on the loot page.
- **Pacing in minutes** (desktop wall-clock with the harness, so add a human's reading time):
  - title to the setup page: about 20 s of loading;
  - JACK IN to the route window: about 35 s ("routing ... building street_t1_a");
  - fight to loot: about 14 s, mostly a near-black screen (fight_to_loot_black.png);
  - one 5-turn fight by hand: 4-6 minutes for a newcomer who reads the previews.
  At 5-6 fights plus loads, a first netrun is about 25-35 minutes, against the 15-minute target (GDD 4.2, 11.7). An experienced player would take perhaps 15-20.
- **Input friction.**
  - A target chip needs two clicks (focus, then play), with no hint that a second click plays.
  - Clicking the board during a Trigger preview does nothing, because the preview hides the units you would click.
  - The keyboard path works (number key, Tab, Enter), but pressing the same number twice plays the card at its first target. Through the black-box harness that fired a Trigger into my own tower for -4 HP from a single "4" (bug_trigger_hover_autoplay.png). See T1 below for why that is most likely the harness, not the game.

Turn log of fight 1, for the record:
- **Turn 1:** a Trigger of a +2 Payload into a +1 Packet, kill refund. HP 30 stays 30, and the predicted next-turn loss drops from -7 to -6.
- **Turn 2:** Nudge -1 and a Trigger. Predicted -4, landed 30→26.
- **Turn 3:** Strike on the Adjuster for 1 (armored). Predicted -1, landed 26→25.
- **Turn 4:** a Trigger of the climax Payload. -5 now (25→20), then -1 at end of turn (20→19).
- **Turn 5:** predicted -3, landed 19→16. WON with *2 stars.

## Bugs and friction

Severity is P1 (blocks), P2 (misleads or hurts the decision) or P3 (polish).

- **P2 raid PLAN header: CITY LOST threshold wrong on v2.** It shows "CITY LOST at 9" (healthy + 1), and the tooltip says "INFECTED cards outnumber the healthy ones (DOSE counts as healthy)". The v2 rule is 5 INFECTED, and DOSEs do not count (GDD 7.3, P1 `city_lost_infected_at` 5). The meter's cell count uses the old rule too. Source: `scripts/ui/raid/tide_raid_screen.gd` lines 349, 360-362. Repro: `--demo-v2=raid`, then read the header. Shot: raid_plan.png.
- **P2 raid PLAN: the ghost warning fires on any home damage and says "HOME falls".**
  - `tide_raid_flow.gd` `ghost_warning()` shows it whenever `min_home(rows) < home`. On the story raid the forecast is 12 of 12 DAMAGED (home takes 15, home does not fall), yet it reads "HOME falls with this plan. The ghost blocks it: 1 kit charge, +5 Heat".
  - DECISIONS (M11) says the warning shows when the forecast says home falls.
  - As built, it pushes the ghost (+5 Heat, 1 of 2 charges) on every raid with a ROUTE hit.
  - Shot: raid_plan.png.
- **P2 fight: challenges show internal ids.** "[ ] broken_slices -> dose", "[ ] adjuster -> other", "[ ] clean -> dose". A newcomer cannot tell that "clean" means "take at most 1 pip" or that "other" might be MEND. Shot: fight_turn1.png.
- **P2 loot: the star reward is not shown.** The fight ended "WON *2" with the broken_slices challenge met and a DOSE named as its reward. The loot sheet lists only "CYCLES +21 TAKEN" and "CARD PICK 1 OF 3", and the DOSE counter top right still reads 0 on the route window. Either the DOSE is banked silently or it is lost; unverified which. Shots: fight_end.png, loot_no_star.png.
- **P2 first raid: no decision space but the ghost.** The story raid is "LOCKED: every outcome is DAMAGED". A GUARD on the beam's T1 gets "changes no outcome", and only the ghost changes the result (to 12 of 12 HOLDS). This is the raid's first lesson, and it teaches "press ghost". It is rules, not a code bug: the story raid's minimum hit of 15 and 3 ROUTE candidates against 2 sentries. Shots: raid_plan.png, raid_guard_no_outcome.png, raid_ghost_holds.png.
- **P3 raid: the useless-sentry reason is wrong.** "changes no outcome: another guard already covers it" appears with no other guard placed. The `same` reason fires whenever the outcome is unchanged, including on a locked forecast (`tide_raid_flow.gd` line 830). Shot: raid_guard_no_outcome.png.
- **P3 raid: RESPONSE was not offered.** PLAN, FORECAST, LAUNCH went straight to resolve, and the hand's cards still read "held for response". This may be by design for a LOCKED forecast, but GDD 7.2 step 5 always offers HOLD / SHIFT / JAM. Unverified on an unlocked raid. Shots: raid_forecast.png, raid_resolve.png.
- **P3 room card offers "maybe a Firmware chip".** No Waves chips ship (S5, S7). Source: `netrun_scene.gd` line 2502 `REWARD_FIRMWARE_MAYBE`. Shot: room_card_firmware.png.
- **P3 fight readout format.** "slices --1" has a double minus (shot bug_trigger_hover_autoplay.png). The option lines are dev strings ("no soak | SET +2 | HP -0 dealt 3 kills 0 slices -0"). Beyond 4 options the list scrolls under END TURN (end_turn_option_list.png).
- **P3 two-click target chips with no hint.** Clicking the board during a preview does nothing.
- **P3 the final Rack lineup text reads "W1 worm x3, packet x1".** Here "xN" is width, but it reads as a count, which contradicts "a wave has 2 units". Shot: overview.png.
- **P3 fight→loot transition:** about 14 s of near-black screen with only the top bar. Shot: fight_to_loot_black.png.
- **P3 slice names cut to 4 letters** (REPA, BURS, SHIE, TURR) on the tower (fight_turn1.png). The loot page's "DECK 13 +1 = 14" handwriting reads as "74" (card_offer.png).
- **P3 v1 leftovers in the v2 shell.**
  - The title shows "v0.9.0" (title_v090.png).
  - The setup page lists 7 parked v1 classes at 60 Schematics (GDD 3.4 says classes cost 80) and 4 parked corporations (setup.png).
  - The L1 rooms are named "Clinic Gate", which GDD 4.2 uses for the breach ladder's first room.
- **P3 raid wording.** "SEALED B: hits Continuum Billing Farm, Continuum Billing Farm shield gone" (raid_resolve.png) repeats the Site name and names a shield the player never placed. The aftermath gives "Heat +0 for the whole raid" without the ghost +5 / clean -5 breakdown (raid_aftermath.png).
- **P2 (tooling, not the game) T1:** `blackbox.py key` posts WM_KEYDOWN and then a separate WM_CHAR. The game appears to see a number key twice, so "4" arms and then plays the card on its first target (it cost 4 HP here). "z" never undid anything, in the fight or the route window; the on-screen UNDO button works. Any PB-V2 playtester finding about keys "playing by themselves" or "undo not working" may be this harness. Repro: black-box session r10_bb, actions.log lines for shots 0021 and 0024.

## Contradictions (GDD vs build)

1. **CITY LOST:** GDD 7.3 says 5 INFECTED and DOSEs do not count. The raid header shows healthy + 1 with "DOSE counts" (P2 above).
2. **Ghost warning:** DECISIONS M11 and P2 say "when home falls". The build fires it on any home damage.
3. **No raw numbers:** GDD 2.12 forbids raw numbers except on hover and the lands → through digits. The fight's right column is all numbers.
4. **Card hover:** GDD 9.2 says card hover shows the end-turn result. A targeted card shows "Pick a target (2)" until armed, then each chip's result on hover.
5. **RESPONSE:** GDD 7.2 always has a RESPONSE step. None appeared on the story raid.
6. **Firmware:** the reward text promises Firmware that does not exist, and GDD 4.2 / 6.3 Firmware drops are not live.
7. **Room names:** GDD 4.2 says layer 1 is all Routers. The build names them "Clinic Gate", a breach-ladder term.
8. **Doc 05 §14 is stale.** It says the SET step and soak have "No key yet". The build has Q / W / E and Shift+1..6, and the fight shows "SET NEXT [Q W E]".
9. **Adjuster share (unverified):** GDD 2.5 says 1 Router in 3 at COOL, and the config has [1, 1, 2, 3, 3]. This map flagged 4 of 7 Routers (L1 2 of 3, L2 1 of 2, L3 1 of 1, L6 0 of 1). One map is not evidence (binomial p ≈ 0.17), but the first-room Adjuster is what a newcomer meets.
10. **Terminals:** GDD 4.2 says Terminals fill about 25 % of the non-fight nodes. This map had none (overview.png). One map, so unverified.

## The 5 changes that would most raise the score (ranked)

1. **Make the first raid a lesson in sentries, not the ghost** (GDD 7.1 story raid, 7.2 PLAN and RESPONSE, 7.3 "a story raid hits for at least 15").
   - Let the story raid draw its ROUTE candidates so that 2 sentries can cover them: 2 candidate types, or the home gate counting for the story raid.
   - Always show RESPONSE.
   - Target: on the story raid, a sentry placement changes the forecast tier in at least 80 % of seeds, and the ghost is needed in at most 20 %. Raises K, T and A.
2. **A gentle first fight** (GDD 2.5 Adjuster rule, 4.2 guarantees).
   - Netrun 1, layer 1 never runs the Adjuster.
   - Name the rings (NOW / +1 / +2) and draw sector numbers on the board.
   - Target: the novice bot's first-fight loss is at most 20 % of run HP (today a careful human lost 47 %), and a naive tester can say which ring lands this turn. Raises T and L.
3. **Put the fight's words in board language** (GDD 2.11, 2.12, 9.2).
   - Challenges in player words with the reward type ("Take at most 1 pip → DOSE").
   - End-turn options as glyph rows (HP diamonds, slice pips) instead of "no soak | printed | HP -0 …".
   - Star rewards on the loot sheet.
   - Full slice names.
   - Target: no internal ids on the fight or loot screens (text audit), and a naive tester can name what each star paid. Raises L and F.
4. **Fix the two wrong raid numbers and make the ghost warning honest** (GDD 7.2 PLAN, 7.3).
   - The CITY LOST header reads `city_lost_infected_at` (5).
   - The ghost warning shows only when some outcome is BREACHED, or on a Core raid.
   - The aftermath shows the Heat breakdown (ghost +5, clean -5).
   - Target: the warning appears on no more raids than have BREACHED in their forecast, and the header equals config in a flow test. Raises L and K.
5. **Cut the dead time to hit the 15-minute netrun** (GDD 4.2 pacing, 11.7).
   - Jack-in under 10 s, fight→loot under 3 s.
   - One-click target chips: hover previews, click plays. Clicking a unit on the board plays it even while previewed.
   - Target: a scripted 6-fight T1 netrun spends at most 60 s total on loads, and a returning human finishes a netrun in at most 18 minutes. Raises L and A.

## Unverified claims

- Whether the DOSE star reward was banked: the loot page doesn't show it.
- Whether RESPONSE is skipped only on LOCKED forecasts.
- The Adjuster share above 1 in 3 at COOL, and the missing Terminals: one map only.
- Whether the number-key double play and the dead Z key are the harness (T1) or the game. The code (`waves_fight.gd` `press_slot`: the same key again plays) explains the double play if the window gets two key events.
- Everything past the first fight on the netrun: REST, Mainframe, Elite, Racks, jack out, Bloom bands.
- The wild Safehouse naming dialog and the Bug card in hand: neither was present in what I played.
- The HQ step by hand: the headless H2 step only shows it closes and the next netrun launches.
