# OVERNIGHT 2026-12-10 (port coordinator, local_675ea8e1)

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
