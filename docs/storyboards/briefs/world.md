# Group "world": one city, never left
Read `HELPER.md`, the last section of `../PROGRAM.md` (four rulings; they win over all else), `../plates/README.md` with every picture, `../city_mesh.md`, `../SHARED.md`, `../transitions/poses.md`, `../FLOW.md`; then the code: `scripts/ui/city_view/`, `scripts/ui/city_meshes/` (branch claude/helper-cityraid), `scripts/ui/transition/`, `scripts/ui/raid_board/raid_board_stage.gd` and mesher, `scripts/netrun_art/` (the street of a run, `StreetR2*`), `scripts/city3d/` (HQ compound, Solace), `scripts/ui/netrun_scene.gd`, `scripts/run_manager` and `Fx`.

**The task.** The designer: "Every transition should be cut-less, so we zoom in and out of real city streets and buildings with no cut aways to load something else. Even from the title screen, raids, netruns." Today title, city, street, room, fight, HQ and raid are separate scenes with separate cities: the city and the raid use the browser's real city; the street of a run and the fight's backdrop are generated apart from it. You make them ONE place.

**Stage 1 (design with proof, then stop):**
1. An inventory: each place, what geometry and light it uses, scale, origin, memory, build time; what clashes.
2. The hardest join first, proven with a film: from the city view down to the street in front of a real site, one take, no swap that can be seen. The street of a run must stand at the site, on the browser city's real footprints, and be as good as `plates/street_decision.jpg`. Find out whether StreetR2's facades, signs, props and wet road can be put on the real blocks along the site's real street, and what the run's rooms need from it (a run has about 8 steps: how many houses, how long a street). Say honestly what does not fit.
3. The levels of detail by height (masses, raid houses, street facades, room) and how each hands over while it is seen (cityraid's light front is a good pattern).
4. A plan for `World`: a node that lives as long as the program, holds camera, light and meshes, and to which title, city, run, fight, raid and HQ attach as layers; how today's scenes move over one by one with the game working after each step; what of `Fx.cross` goes.
5. Budget: memory, build on threads, frame time (aim: a mid-range graphics card at 1080p, 60 fps; say what cannot be measured here).
Files: `../WORLD.md`, films on your films branch, a sheet beside the plates. Under 300 words to the orchestrator.

**Stage 2:** build the node and move the edges over, first city to street and back. Other groups give you their camera paths; you own the ground under them.
