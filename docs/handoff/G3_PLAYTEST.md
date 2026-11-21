# G3 playtest: Campaign B (Godot port) — how to play

Raids are PROVISIONAL. No tutorial (by design). Text scale 1.0, mouse and keyboard.

## Start
- Plain `godot --path .` (or F5 in the editor) opens Campaign B: `project.godot` run/main_scene is
  `res://scenes/b/b_game.tscn` since G5a (the BGame swap).
- Double-click `tools/play_campaign_b.cmd` (same scene, the project folder from the script's own path), or
  `godot --path . res://scenes/b/b_game.tscn`.
- The old shell (`scenes/menu/title_scene.tscn`, the NetrunScene transit page) is still in the tree and launchable
  by path; its street route page was retired in G5a.
- Title: type a seed (the same seed gives the same city, crew rolls and fights) and press NEW CAMPAIGN, or CONTINUE
  to load the last save.

## Flow
Class pick (two operatives, START) -> map (pick an operative on the left, click a site to launch; right-click a site
to restation; HQ WORKSHOP opens the workshop / recruit / safehouse shop) -> street (click a lit room) -> fight ->
reward / MAINFRAME shop / TERMINAL event -> ... -> claim -> ADVANCE or STAY. At each Heat mark (25 / 50 / 75 / 100)
a raid: BRIEF (defense slots, evacuate, credits to bring, HQ WORKSHOP, DEPLOY) -> PLAN (shop, pick a weapon and dock
it on a lit slot, SEND IT) -> PLAYBACK (step the ticks or PLAY, DONE) -> AFTERMATH (facts, relic / talent picks,
HQ WORKSHOP, CONTINUE). The campaign ends on the Corp HQ fight (won) or when the HQ or the cell falls (lost).

## Keys
| Where | Key | Does |
|---|---|---|
| Anywhere | F2 | session log panel (the last 40 moves and answers, JSON) |
| Fight | 1-9 | play that program at the wedge under the mouse (aimed programs are held if the mouse is not on a legal wedge) |
| Fight | Tab / Shift+Tab | hover the next / previous legal wedge of the held program |
| Fight | Enter | play the held program at the hovered wedge |
| Fight | Space | COMMIT (end turn) |
| Fight | Z | undo (inside the turn) |
| Fight | Esc / right-click | drop the held program |
| Raid | Space | the pinned button (DEPLOY / SEND IT / DONE / CONTINUE) |
| Raid | Esc / right-click | drop the held piece |

## Save / load / restart
- Top bar: SAVE, LOAD (one slot, `user://campaign_b.save` =
  `%APPDATA%/Godot/app_userdata/REBEL_CELL/campaign_b.save`), RESTART FIGHT (inside a fight or a raid: replays the
  campaign from its seed to that fight's / raid's first move), MENU (new campaign, same seed again, restart, save,
  load, quit).
- A save is the seed plus every move: loading replays them, so a save always loads the same state.

## Known gaps (G3, updated 2026-11-21 at 7fba35560)
- G3 suite: green (3105 tests; every script passes in its shard or alone). Two legacy-shell reds retire with G5
  (DECISIONS G3FIX2 B/C, G5A; designer to confirm); the pass24 orbital HQ map test is pending.
- City look: the city does not yet match the approved night plate at the plate's own camera (flat mid-value ground and
  parks, no HQ beams or lit ring roads). A separate look project, raised by art with the designer.
- Solace corp identity (art slice 9) is held for the designer: the corp palette barely shows under the night grade.
- The strip between the highway deck and the first tower row is still open: DENSE4's fill rule is in the tree but
  switched off (on = 126.8 % of the plate's building count against the 120 % ceiling); designer to rule.
- Corp HQ fights and designs are stubbed (Solace included) until the HQ design pass.
- The map's 3D city takes a few seconds to appear the first time (bake).
- No raid forecast for the player (forecasts are dev-only).
- The F2 log is on screen only (no log file written).
- Captures of this build: D:/rc_tmp/port_b/g3/ (g3/, screens/, raid/ and the contact sheet).
