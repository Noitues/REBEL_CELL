# OVERNIGHT 2026-12-10 (port coordinator, local_675ea8e1)

## MORNING REPORT (08:25, read first)

**Open first:** the playtest build `D:/rc_tmp/fwmerge/wt` (port head 28c85ad28; four-wedge is the default fight).
Captures from tonight:
- Raid planner, refused click + NOT DOCKED mark: `D:/rc_tmp/raidux1b/planner.png`; the SEND question: `D:/rc_tmp/raidux1b/planner_send.png`
- HQ boss site tapes on the map: `D:/rc_tmp/bossui1/shots/map.png`; boss screen ON/OFF lines: `D:/rc_tmp/bossui1/shots/boss.png`
- New options screen: `D:/rc_tmp/opts1/opts1_Video.png`, `opts1_Controls.png`, `opts1_Effects.png`, `opts1_title.png`
- Implant post-its in full: `D:/rc_tmp/polish1/shots/02_class_pick.png`; street hover card beside its room: `04b_street_hover.png`

**Done (alpha audit item -> result):**
- B1 four-wedge is the shipped fight (FWB32, before midnight); JUMPFIX made jump starts and dev:win/lose work on it.
- B3 Windows export keeps the four-wedge art (EXPORT1): a 287 MB release build exported and loaded the kit. Not played end to end.
- B4 first raid: survivable with a sensible placement (RAIDCHK); losses come from undocked weapons.
- M2 autosave after every move, crash-safe write (SAVE2). M3 session log in user://logs, menu OPEN LOG FOLDER.
- M5 / L3 / S3 Campaign B options screen; deferred-tier rows and dead title items gone (OPTS1).
- M6 HQ boss dev checkboxes only in dev mode; map shows which site switches which boss ability (BOSSUI1).
- M8 raid planner says why a placement is refused, marks undocked weapons, SEND IT asks once (RAIDUX1).
- M10 implant text whole; M12 the 45 freed-lambda errors gone; S2 hover card beside its room (POLISH1).
- FWB33 implant tags under the die; FWB34 24 v24 perks in four-wedge runs.
- Test health: fast tier 3113 tests, 4 failing, all 4 older than tonight (FORM card icon, a city camera framing, a layout
  golden, a pointer digest). The 118 reds after the four-wedge switch were fixed (RED1 + coordinator).

**Not done:** B2 (rack + HQ boss still Takeover: waiting on the four-wedge session's export), B5 guided first fight (same
export), M1 audio, M4 two health numbers, M7 fights on black (art), M9 raid end bar, M11 HQ8/HQ9, S7 playtest tooling
(brief TOOLS1 queued). Running now: FWB35, NF14 talent segment fill (variant B).

**Defaults taken overnight (answer as `1A 2A ...`; no answer = the default stands):**
1. Raid docking. The planner nudges (mark + SEND question), no rule change. A (default): keep the nudge. B: weapons are
   dealt already docked on their best socket.
2. Leaked units counted again at the HQ stop (a lost site often becomes a lost run). A (default): keep, it is the
   prototype's rule. B: count each leak once (prototype session changes it, port follows).
3. The 24 new v24 perks' rarity / price: A (default): uncommon / 32 credits placeholders. B: you give numbers.
4. Export templates: A (default): copy the installed 4.7.2 templates folder to the name the editor wants (local, no
   download). B: download the mono templates.
5. Options removed beyond the audit: map legend, skin, language, resolve speed, system log. A (default): stay removed.
   B: bring back map legend (and/or skin).
6. HQ boss ability tapes use the ability's name (no icons exist). A (default): ask art-pass for 5 small pictograms.
   B: words are fine.
7. Talent wheel fill: A (default): variant B, the zoomed-and-cropped icon (your words). B: variant A, whole icon inside.

**Recommended next:** play the build for 20 minutes on a fresh campaign up to the first raid: the four-wedge fight, the
autosave (quit and Continue), the raid planner's new feedback and the boss tapes. Then the big remaining blocker is the
four-wedge session's export of the rack, the guided first fight and AUTOCLAVE (its draft waits on six of your answers:
docs/design/v2/FOUR_WEDGE_BOSS_GUIDED_DRAFT.md); audio (M1) and the two-health-numbers question (M4) are next after that.


Designer, heading to bed 2026-12-10 ~00:xx: "keep rolling on the roadmap". Not confirmed in one word (left); scope =
the alpha audit list (docs/handoff/gates/ALPHA_AUDIT.md) and the 2026-12-09 rulings already given.

Goal: close alpha blockers and musts that need no new designer ruling, on port-campaign-b.
Deliverable at 08:00: this file's morning report (top) + the playtest build D:/rc_tmp/fwmerge/wt at the port head.
In scope (order): RAIDCHK (3A, running) -> FWB33 (implant tags off the die) -> FWB34 (24 v24 perks import) -> EXPORT1
(Windows build keeps the four-wedge art, B3) -> SAVE2 (autosave + tester session log, M2 M3) -> HQ boss dev panel off
(M6) -> options screen for Campaign B (M5, L3) -> implant text cuts (M10) -> lambda-capture errors (M12) -> tooling
(S7). Four-wedge exports for the rack / guided fight are imported when they land (2A / 4B).
Out of scope: new designs, other corps, tuning (raid lethality is measured, not tuned), audio sounds, the HQ boss
rebuild before its export, merges into main, pushes.
Stop rules: any step stalled 2 h -> report its top 3 gaps and move on; any limit hit (memory, disk, refusal) -> stop that
lane; never sit idle.
Resources: one build agent at a time; one windowed Godot via tools/run_windowed.py; D: only.
Decisions: take the default, log it as "OVERNIGHT default, designer to confirm" in DECISIONS.

## Heartbeat
- 00:xx: RAIDCHK running (base 086db3f74). FWB32 merged (four-wedge shipped).
- 01:19: RAIDCHK merged (3b43316a4): first raid survivable with a sensible placement; loss = undocked weapons + weak pistols. Defaults logged (planner nudges docking; no rule change). JUMPFIX launched (jump starts / dev:win crash under the four-wedge default, flow driver on raid screens).
- 01:47: JUMPFIX merged (7c7f2c735): jump starts + dev:win/lose under four-wedge, F5 = dev:win, flow driver plays raids, b_capture reaches 14_raid_board. FWB33 launched.
- 01:55: FWB33 merged (018257993): implant trigger tags under the die. FWB34 launched (24 v24 perks import, game-v2 00e08a9fb).
- 02:39: FWB34 merged (c1a23c547): 24 v24 perks offered in four-wedge runs (rarity uncommon / 32 credits placeholders). Found test_sc3_reward_screens red since FWB32 (Takeover moves under the four-wedge default); fast tier running to sweep for more.
- 03:07: fast tier at c1a23c547: 3091 tests, 118 failing in 37 scripts (log D:/rc_tmp/tmp/fast1210.log). RED1 launched (triage NEW vs OLD, fix).
- 05:00 RED1 merged 9c194e18f (31 NEW + 2 OLD reds fixed; coordinator fixed one more fwb32 save test; fwb 281/281; 4 OLD reds left: card_icons FORM, pz2c lot framing, pv1 layout w2, prp1 digest). Playtest build updated. EXPORT1 launched.
- 05:35 EXPORT1 merged 755c1f0bb: kit at assets/fw/kit ships in the pck; release export 287 MB OK with non-mono templates (copy export_templates/4.7.2.stable to 4.7.2.stable.mono or set custom_template); export-only compile fix in city_zoom_street; no icon (none exists). Exported game not played end to end. SAVE2 launched.
- 05:49 SAVE2 merged b2c57d5bf: autosave after every move (atomic temp+rename), session log user://logs/session_<date>_<seed>.log (10 kept), menu OPEN LOG FOLDER. RAIDUX1 launched.
- 07:03 RAIDUX1 merged a35dca405 + coordinator follow-up f8576d498 (sticker one line, icon visible; sc2 raid test answers SEND). BOSSUI1 merged 2362fd683 (dev toggles dev-only, site->ability tapes on map; art ask: 5 ability pictograms). OPTS1 launched.
- 07:20 OPTS1 merged 4d78f77db + e705cb614 (B options: VIDEO/AUDIO/CONTROLS list/EFFECTS; dropped text scale, color-blind, pad, subtitles, assist, glitch preview, resolve speed, skin, map legend, system log, language; title dead items removed). POLISH1 launched (M10, M12, S1, S2).
- 08:20 POLISH1 merged 450d86083 (implant post-its whole, 45 freed-lambda + 32 card-view errors gone, hover card beside room; S1 not reproduced; ObjectDB leaks 83 unattributed). Fast tier at 450d86083: 3113 tests, 8 failing; 4 OLD + 4 NEW (raid IdSort, 2 screens-flow save tests vs autosave, title order-dependent on the default slot) -> NEW fixed in 28c85ad28. Playtest build at 28c85ad28. NF14 landed (art a4880023): FWB35 launched (variant B = designer's words). TOOLS1 queued.
- 08:37 FWB35 merged 7a3d47930 (NF14 variant B fill on the 15 v24 talents; other 58 keep icon squares; matches sheet_b). Playtest build updated. TOOLS1 launched.
- 09:39 TOOLS1 merged 3046d0df0 (MovesB: GameMoves on every Campaign B screen; seeded bot plays title -> end through moves only; b_capture --play-fights to the end screen). Not covered: doctrine picks, crew bench/sell, bench assists, weapon merges, workshop tab contents. Found: headless frames on the four-wedge view print 'Parameter t is null' engine errors. Overnight list done; idle until the designer answers or a four-wedge export lands.
- 10:00 FWERR1 merged 2d44e8a72 (headless card bake skipped viewport readback; bot test awaits frames). Playtest build updated. Waiting on the designer's 7 defaults and the four-wedge exports.
