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
