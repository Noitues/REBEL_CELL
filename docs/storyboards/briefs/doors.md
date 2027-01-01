# Group "doors": into and out of the game, and the shared pieces
Read `HELPER.md` first. Edges A1 (launch to title), A2 (title to new campaign), A4 (continue to city), A5 (continue into a run), P1 (pause), P2 (pause to title), P3 (resume into any mode), P4 (quit), H7 (case file to title). Every session starts and ends on these; most are hard cuts.
You also design and build, first of all, the two shared pieces that every other group will use; write their interface down in `../SHARED.md` and send it early:
1. a camera path from pose to pose (position, tilt, height, lens) with named eases, that any press ends at once, headless-safe, honouring reduce motion; made for the 3D city views of the game (CityIsoCamera and the raid stage's camera; look, but do not change `scripts/ui/raid_board`);
2. a layer that survives a scene change and carries what crosses an edge (a place's block, a person's photo, the Heat line), and hides the load in haze, paper or the dive's collapse; it fits `RunManager.change_scene` and `Fx`.
The city view is being redesigned by the group "city"; take its poses when they come (`../transitions/poses.md`), until then use a slant of 135, 40 as a stand-in.
Files: `scripts/ui/title_scene.gd`, `scripts/ui/kit/pause_menu.gd`, `scripts/autoload/run_manager.gd` (scene changes only), `scripts/autoload/fx.gd`. Saves: never risk one; resume must be exact.
