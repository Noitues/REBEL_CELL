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

## Known gaps (G3)
- Placeholder look on the map (site boxes over the city), the raid board (marks over the 3D city) and the rooms of
  the street; no motion (units jump a cell per tick in the raid playback; no sticker peel / slap in fights).
- The map's 3D city takes a few seconds to appear the first time (bake); entering the staged street takes ~3 s once.
- The raid board sits on the raided place of the city (the campaign's street grid laid from our HQ toward the Corp HQ,
  moved inland when it would stand in the water): the city place is a presentation choice, not a rule; a small raid
  grid is small in the frame.
- No raid forecast for the player (forecasts are dev-only); the briefing's slot kinds show their cost refusal only
  on the press.
- The F2 log is on screen only (no log file written).
