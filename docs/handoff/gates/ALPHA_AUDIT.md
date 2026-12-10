PARTIAL: BLOCKER 5 / MUST 12 / SHOULD 7 / LATER 3 (port-campaign-b 48ddd78f3, Solace, text 1.0, mouse + keyboard)

# ALPHA AUDIT: what stands between port-campaign-b and an alpha-ready Solace vertical slice

Brief: `docs/handoff/playtest/briefs/ALPHA_AUDIT.md` (designer 2026-12-09). Auditor: vertical play, review only, no code touched.
Worktree `D:/rc_tmp/alpha_audit/wt` at 48ddd78f3. Every capture was made through `tools/run_windowed.py` (blackbox harness
`tools/playtest/blackbox.py --raw-input`, `tools/b_capture`), one window at a time.

**Why PARTIAL.** The new campaign with `--fw` was played from the title through the class pick, the city map, the jack-in, a
street and its first four-wedge fight (lost; the safety net sent the operative home), the HQ notebooks, the workshop and save /
load. The rest was reached through jump starts (`raid_incoming`, `netrun_boss`, `campaign_boss`) and the S8a capture pack
(reward, stash). The `dev:win` move could not be used: its line sits in the dev log panel below the 720 px frame (see S7), so no
fight was won and the HQ boss was not fought.
**Not visited:** the four-wedge reward after a WIN, the shop (mainframe), the netrun-complete reward (HQ9), HQ boss phases 2-3,
the boss retry raid, the VICTORY end screen, a raid with real placements.

## 1. Contact sheet

- Overview (22 screens, file names in each tile): `D:/rc_tmp/alpha_audit/sheets/ALPHA_AUDIT_screens.png`
- Per-step sheets: `D:/rc_tmp/alpha_audit/sheets/s01_options.png` to `s14_reward_terminal.png`
- Raw sessions: `D:/rc_tmp/alpha_audit/s1` (no `--fw` by mistake = the shipped default), `s2` (`--fw` campaign), `s3` (raid
  jump), `s4` (netrun_boss jump), `s5` (campaign_boss jump), `cap2` (b_capture pack, Takeover). Each session has `shots/`,
  `actions.log` and `godot.log`.

## 2. Checklist

Format: what the player sees, where, evidence, size, owner lane.

### BLOCKER (stops an alpha tester)

- **B1 The shipped game plays Takeover in every street fight; four-wedge exists only behind the dev flag `--fw`.**
  Street room fights. `content/config/fw_seam_config.tres:7` `netrun_fight = "takeover"`; `scripts/ui/b/b_game.gd:35-36,177`
  (flag read from user args only). A start without the flag opens the 12-segment Takeover wheel:
  `D:/rc_tmp/alpha_audit/s1/shots/0029.png`; with it, the four-wedge wheel: `s2/shots/0021.png`. S, port (+ designer go).
- **B2 Two combat games in one campaign.** With `--fw` on, the last room of every street (the rack, `T_BOSS`) and the Corp HQ
  boss are still Takeover: other wheel, other hand (stickers vs cards), other HUD, other words. A tester learns four-wedge and
  then meets a different game at every street's end. `scripts/core/fw_street_adapter.gd:61-63` (bosses stay Takeover);
  `s4/shots/0003.png` (rack, `--fw`), `s5/shots/0002.png` (HQ boss, `--fw`). L, designer (rule call) then port.
- **B3 An exported Windows build would lose the four-wedge art (and maybe not start fights).** `scripts/ui/fw/fw_kit.gd:7`
  `KIT_DIR := "res://tools/fw_lab/kit"`, read as raw files (`fw_kit.gd:28,51,108,123,228`, `fw_card_tex.gd:184`
  `Image.load_from_file(ProjectSettings.globalize_path(...))`), while the Windows preset has
  `exclude_filter="tests/*, tools/*, docs/*, saves/*"` (`export_presets.cfg:11`); `globalize_path` of `res://` is not a real
  file inside a .pck either. The editor is `4.7.2.stable.mono`, but only `%APPDATA%/Godot/export_templates/4.7.2.stable`
  (non-mono) is installed. `application/icon=""`. Not exported (brief). M, port.
- **B4 The first raid can end the whole campaign.** `raid_incoming` jump, Heat 25, the planner's default pieces only (my one
  MINE stayed "IN HAND"): round 1 leaked everything, CORE 0/8, the after-action report reads LEAKED 28, HQ DAMAGE 20 (20 > 0),
  and the end screen says THE CELL'S HQ WAS OVERRUN, campaign over. `s3/shots/0015.png`, `0027_a02_continue_0.png`,
  `0029_a03_continue_0.png`. A first-time tester who does not understand placement loses the run at the first raid with no second
  chance. Needs a check with a sensible placement before any tuning call. M, prototype (balance bench) + designer.
- **B5 Nothing teaches the four-wedge fight.** No tutorial (dropped, by design), and the fight carries no rule text: which
  wedges are mine, JAMMED, the `x2` pointers, the mute badges, the numbers on the rim, the cards (hover only enlarges the art, no
  words: `s2/shots/0022.png`). The only explainer is a 4-line legend in small type at the top right (`s2/shots/0021.png`). The
  crude player lost the first normal fight in 6 turns (`sheets/s08_turns.png`, `s09_fightend.png`). M, designer (form) then port.

### MUST (alpha quality)

- **M1 No sound at all.** `scripts/autoload/audio_director.gd` (old game's procedural SFX / music) is autoloaded, but nothing
  calls it: no `play_sfx` / `play_music` / `AudioStreamPlayer` anywhere else in `scripts/` or `scenes/`. The Audio tab still
  shows three volume sliders (`s1/shots/0009.png`). M, port (hooks) + art-pass / designer (sounds).
- **M2 No autosave.** The campaign is written only by MENU > SAVE (`b_game.gd:436`; callers: the jump start and
  `b_menu_screen.gd:143`). A crash or a window close loses the run. S, port.
- **M3 No session log a tester can send.** The log is a dev-only panel (F2 then F4) of raw JSON rows, clipped at 720 px
  (`s4/shots/0005.png`; `b_game.gd:930-936`); nothing is written to disk. The save (`user://campaign_b.save`, 4.6 KB, seed +
  inputs, replays) is the closest artifact, with no button to export it. S, port.
- **M4 Two health numbers.** The fight shows OPERATIVE 15 while the HUD shows INTEGRITY 27/27; after the loss the HUD reads 14/27
  (`s2/shots/0021.png`, `0042_after.png`). GL1 says Integrity everywhere. S, port (+ designer if the fight HP is a separate pool).
- **M5 The options screen is the old game's.** Controls tab lists Waves bindings (Nudge ring outer / inner, Respin, Rewind,
  Cycle target, Nudge wheel) and pad glyphs; Accessibility shows an old-wheel Heat glitch preview, "Assist mode: +1 free nudge",
  spoken-line subtitles (no voice exists), and the deferred text-scale slider (`s1/shots/0008.png`, `0010.png`). S, port.
- **M6 HQ boss shows a dev panel to the player.** "DEV: SITES HELD (a held site switches its ability off)" with checkboxes
  A3-E3 beside AUTOCLAVE PHASE 1 (`s5/shots/0002.png`). PORT_SPEC 18.1 wants the map to show which site switches which ability.
  S, port.
- **M7 Fights sit on black.** Four-wedge, the rack and the HQ boss draw no room / street / HQ behind the wheel
  (`s2/shots/0021.png`, `s4/shots/0003.png`, `s5/shots/0002.png`); NR13 asked for the 3D room on the right. M, art-pass + port.
- **M8 Raid placement gives no feedback.** With MINE picked ("IN HAND"), a click on the grid did nothing and nothing said why
  (`s3/shots/0006.png`, `0007.png`). The planner also leads with unexplained words: slot cost, supply, CREDITS TO BRING,
  FREE CELLS 23/24 (`s3/shots/0003_raidplan.png`, `0005.png`). M, port.
- **M9 Raid end is a plain text bar.** "THE RAID IS OVER" in a thin panel on the blueprint before the report
  (`s3/shots/0015.png`). S, port / art-pass.
- **M10 Implant text is cut off.** Post-its end in "..." on the class pick and the stash ("THE FIRST STICKER EACH TURN THAT...",
  "STICKER HITS DEAL +1 ON MARKED..."), so the effect cannot be read (`s1/shots/0015.png`, `cap2/10_terminal.png`). S, port.
- **M11 HQ8 / HQ9 half done.** The workshop still has a TALENTS tab whose DOSSIER is a wall of ~40 talents in tiny type
  (`s2/shots/0051.png`); RECRUIT is still an HQ tab and shows "NO OFFER / every class is in the cell" at crew 1/6
  (`s2/shots/0050.png`). M, port (+ designer for HQ9's netrun-complete reward).
- **M12 Script errors in the log.** The S8a capture pack run logged 45x `Lambda capture at index 1 was freed. Passed "null"
  instead.` and 82 ObjectDB leaks at exit (`D:/rc_tmp/alpha_audit/cap2/cap.log` L15, L199). The interactive sessions logged
  none. S, port.

### SHOULD

- **S1 Street map lost its pen.** In the `--fw` campaign the street showed no room outlines or paths, ~15 s after landing
  (`s2/shots/0017.png`, `0018.png`), while the default run drew NR19's outlines (`s1/shots/0025.png`). Recheck, could be timing.
  S, port.
- **S2 Room hover card opens at the top right**, far from the hovered room (`s2/shots/0019.png`). S, port.
- **S3 Title dead items.** CAMPAIGN SLOTS, CODEX, STATS are greyed with no reason (`s1/shots/0005_title2.png`). S, port.
- **S4 Workshop weapon cards are dense text** (`s2/shots/0049.png`). S, art-pass.
- **S5 Crew cap.** HUD and roster say CREW n/6, HQ7 asked for 4 slots (`s2/shots/0018.png`). S, designer.
- **S6 Fight header and forecast legend in small caps** ("NORMAL . TURN 1 . CORP WEDGES 6 / SIGNATURE VIRUS", the 4-line legend)
  (`s2/shots/0021.png`). S, art-pass.
- **S7 Playtest tooling cannot play Campaign B.** `scripts/ui/kit/game_moves.gd:16-17` lists no Campaign B screen ("none yet"),
  so black-box testers see "loading" on every screen; `tools/b_capture` stops under `--fw`
  (`b_capture.gd:126`, `'outcome'` on Nil, `D:/rc_tmp/alpha_audit/cap/cap.log`); the `dev:win` line is below the 720 px frame.
  M, port (tools).

### LATER

- **L1 S10 swap leftovers** (item 3g). S, port.
- **L2 Linux / macOS presets** exist but are untested. S, port.
- **L3 Options: text scale, pad glyphs, color-blind tabs** are deferred-tier items on the screen; hide them until that tier. S,
  port.

## 3. Roadmap items

| Item | State | Evidence |
|---|---|---|
| a. 2026-11-24 designer playtest notes | PARTIAL | 124 ids in `DESIGNER_PT_2026-11-24.md`; a tag scan of scripts / tests / content (`D:/rc_tmp/alpha_audit/ids.py`) finds code or test tags for 110. Seen in play: CY3 (pick 1 of 3 operatives with an implant, `s1/0015`), CY4 (hover pen "Jack In", `s1/0019`), CY5 (jack-in zoom, `sheets/s03_jackin.png`), NR1 / NR19 (branching street with pen outlines, `s1/0025`), NR7 / NR8 / NR9 (no mini-map, GO or CITY button), CY8 / NB1 / NB2 (ROSTER and ARCHIVE notebooks, `s2/0057`), RW4-RW6 (reward notebook with hacker's log, `cap2/08_reward.png`), ST2 (stash box, `cap2/10_terminal.png`). Not done: HQ8 (TALENTS tab and DOSSIER wall remain), HQ9 (RECRUIT still at HQ), no tags for NR20, CB17, RW18, RW19, HQ10. Every CB / FC / PN item lives on the Takeover screen, which the four-wedge street fight replaces. |
| b. Raids playable and readable (PORT_SPEC 7) | PARTIAL | Playable end to end (`sheets/s12_raid.png`, `s13_raid_end.png`). Checklist: paths and stops drawn: yes; waves as a picture (icon x8, x11): yes; one primary action per step (TO FIELD SUPPLY, SEND IT, DONE, CONTINUE): yes; result as facts (held, killed, leaked, core, sites lost, HQ damage, no grade): yes (`s3/0027`); ranges on pick: not verified (placement failed, M8); no wall of text: the planner's word rows fail it (M8); chain callouts in playback: not seen. First raid lethal (B4). The designer's own raid playtest is still pending (MILESTONES S10 note). |
| c. Save / load / restart from a seed, a log a tester can send | PARTIAL | Seed field on OVERTHROW (`s1/0012`); MENU has SAVE, LOAD, RESTART THE CAMPAIGN (SAME SEED), NEW CAMPAIGN; save + load worked (`s2/0060-0062`, `campaign_b.save` 4644 B). No autosave (M2); no sendable session log (M3). |
| d. Windows export preset, build starts outside the editor | PARTIAL (at risk) | `export_presets.cfg` preset 0 "Windows Desktop", embed_pck, `build/windows/rebel_cell.exe`. Risks: four-wedge kit under excluded `tools/` and loaded as raw files (B3); mono editor without mono templates; no icon; four-wedge off without a command-line flag (B1). Not exported (brief). |
| e. Settings screen; first-time guidance | PARTIAL / MISSING | Options exist (5 tabs, saved to profile) but are the old game's (M5). First-time guidance: MISSING (B5); the only hints are the map's "Hover a site." and the room hover cards. |
| f. Audio | MISSING | AudioDirector autoload, zero callers (M1). |
| g. Swap leftovers (PORT_SPEC 6 S10) | PARTIAL | G5b deleted the Waves / Tide / old wheel scripts and tests (`tests/unit` has no wave / tide scripts). Left: `scripts/data/tide_look_data.gd`, `content/config/tide_look.tres`, `tools/proto_combat`, `proto_slice`, `proto_hybrid`, `proto_lanewheel` with their 5 `test_proto_*` scripts, Waves / Tide words in `raid_route.gd`, `bloom_rules.gd`, `b_campaign_raid.gd`, `palette.gd`, `ui_motion`. Takeover stays the default street fight and the boss fight (B1, B2). MILESTONES S10 still `[~]`. |
| h. HQ boss vs PORT_SPEC 18 | PARTIAL | Met today: AUTOCLAVE (`boss1_camp = 1` in `content/config/b_campaign_config.tres:12`) on the Takeover wheel (`s5/0002`). 18.1 tier 3 sites switch abilities: in the rules (`takeover_boss1.gd:114`), shown only through a DEV panel, not on the map (M6). 18.2 three phases: phase 1 seen, 2-3 not reached. 18.3 bench assists: in code (`bench_assist.gd`), none visible on the boss screen (crew 1). 18.4 lost boss starts a Heat 100 retry raid: in code (`boss_retry.gd`), not played. 18.6 a set of bosses picked at random: pool is `[boss1]` only (THE BLOOM behind a lever; TRIAGE, INFORMED CONSENT, HELIX not built). Not four-wedge (B2). |

## 4. Proposed order of slices (one agent at a time)

1. **Designer call, then FW-ON:** four-wedge as the shipped street fight (B1), and a ruling on the rack and the HQ boss (B2:
   port them to four-wedge, or reskin Takeover to match).
2. **EXPORT1:** move the four-wedge kit into imported `res://` content or the include filter and load through `load()`; mono
   templates; icon; export once and start the .exe outside the editor (B3).
3. **SAVE2:** autosave at every screen change, plus a session log file in `user://` and a menu item that opens its folder (M2, M3).
4. **Raid check:** replay `raid_incoming` with sensible placements on the balance bench; designer call on first-raid lethality
   (B4); then placement feedback and the planner's words (M8, M9).
5. **Guidance:** designer picks the form for the four-wedge fight and the raid planner (B5), then build it.
6. **Integrity:** one health number across fight and HUD (M4).
7. **HQ boss surface:** remove the DEV panel, show the site to ability links on the map, backdrop (M6, M7).
8. **Options for Campaign B** (M5, L3), title dead items (S3).
9. **Audio minimum:** hook the existing AudioDirector to card play, SEND IT, hits, raid and map music (M1).
10. **Text cuts and HQ8 / HQ9** (M10, M11), small UI items (S1, S2, S4, S6).
11. **Tooling:** GameMoves for Campaign B, b_capture under `--fw`, a reachable dev line (S7), the lambda-capture error (M12).
12. **S10 leftovers** (L1).
