# Roadmap: browser prototypes to a lightweight full game (designer 2026-11-05)

Designer: "Switch to browser prototypes, we need a good game before we spend millions of tokens on art and content."

Godot prototypes (P1-P4) took 3-5 h each (rules, solver, view, harness, tests, shots, quiz, testers). From now on,
gameplay is found in single-page browser prototypes in `tools/proto_web/`, played by the designer through a private
claude.ai link, with every lever live on the page. No Godot, tests, solvers, quizzes or LLM testers in this phase.
The designer's feel is the only gate.

1. **Combat lab** (`tools/proto_web/combat_lab.html`, artifact NBuHLZ2dZMZLN237pAtpvr): one lane-and-wheel
   engine; ideas as presets: P1 fixed tower, P2 slice (approximation), P3 lane wheel, P4 hybrid, NEW Salvage
   (kills pay energy, gun momentum, enemies start closer), NEW Twin rings (gun ring and shield ring turn apart).
   Designer plays, picks a direction, and names what feels wrong; iterate same day.
2. **Raid lab** (`tools/proto_web/raid_lab.html`): same approach, flat map with icons, the raid as a few clear choices.
   One city-graph engine (our Sites vs corp Sites, typed D / N / E lines, GUARD / SHIFT / JAM placed by click, exact
   forecast per sealed-line case); ideas as presets: v2 Tide (simplified), All visible (pure triage), NEW Siege
   (lines walk one Site per turn, spread, repairs), NEW Funnel (one wall that stops every line of its type, bends herd
   lines onto it).
3. **Lightweight full game**: stitched in the browser: city map, a run of fights, Heat, raid on our HQ, rewards,
   the next run; a 15-20 minute loop, placeholder shapes.
4. **Godot port** of the settled design only; art and content after that.

Paused: Godot prototype builds, the game-v2 port, solvers, critic and bot runs, art (art-pass already paused).
Preset numbers were set by a quick greedy bot only so no preset is trivially won or lost; they are starting points,
not tuning.

## Update 2026-11-05 evening: back to the original vision
Designer: none of the raid lab ideas work; the original vision was an autobattler mashed up with tower defense for
raids (place drafted operatives and defense cards against waves), combat as infiltrating map nodes (corp keys,
raid-defense nodes, shutting off raid sources), and a campaign that is a battlefield crawl to the corp HQ, all
feeling like a guerrilla war. First whole-loop build: `tools/proto_web/night_war.html` (artifact
Gf58spNvAU9omgLP5x6ei7): city map with nightly orders (infiltrate, sabotage, recruit, lie low), raids on a clock fed
by the factories within 3 links, and one battle field used both ways (raid = hold the left; infiltration = push right
to the Core before the alarm). The combat and raid labs are superseded unless the designer wants pieces from them.

## Update 2026-11-05 late: two distinct modes, the spinner stays
Designer: the spinner is the game's founding tactical element and is not negotiable; combat and raid stay two
separate, distinct modes. Night War now runs infiltration as the spinner (the combat lab engine, generated into the
page by `tools/proto_web/build_spin.py` from `combat_lab.html`, so rule changes in the lab carry over by re-running
it), with the squad's operatives supplying the spinner deck and the district type setting the waves; raids stay
the tower-defense autobattler. The spinner rules dropdown picks any combat lab idea inside the war (default Salvage).

## Update 2026-11-05 night: war pressure (WEB3)
Bot campaigns showed the war could not be lost (no Hideout raid, no deaths, sabotage always right, a retake loop on one
district). Night War now presses: raids grow (+1 trooper per 3 raids), every 4th raid hits the Hideout with every
unsabotaged factory (wounded operatives defend it), a held district is left alone next raid, a lost raid kills the downed,
takes the district fortified and aims the next raid at the front district nearest home; sabotage costs Heat +2, hides an
operative until the raid and cannot repeat on a factory two raids running. All keys are in CFG (raidGrow, hideoutEvery,
deepAfterLoss, heldImmune, fortStep, lostRaidKills, woundedDefendHideout, sabotageHeat, sabotageAway, sabotageCooldown).
Bot (10 seeds, loss 0.3/0.5): before won 9-10/10, 0 deaths, 27-31 nights; after won 7/10, 3-4 deaths, about 21 nights.
