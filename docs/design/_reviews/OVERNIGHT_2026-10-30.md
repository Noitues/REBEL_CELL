# Overnight report, 2026-10-29 → 10-30 (game-v2)

Branch `game-v2` only; `main` untouched; nothing pushed. Every call below is logged in `docs/DECISIONS.md`.

## Where it stands
- **The v2 port is complete and playable:** Waves fights, the v2 netrun, the Bloom Tide raid, HQ, saves and the
  playtest profile all run on `game-v2`. The title's New campaign starts a v2 campaign.
- **Still running at the time of writing:** see "Merges after this draft" at the end.

## Merged on game-v2 (in order)
| Merge | What |
|---|---|
| 0ac51028 | S2: Waves fight scene |
| c4368bc6 | S6: Bloom Tide raid rules |
| d6776e2d | S3 + S4: Waves bot and forecast |
| 10ebcdf0 | S5: v2 netrun (config ships wheel until S10; v2 campaigns pick Waves) |
| a454d912 | S8: playtest `--game v2` profile |
| aaef885c | S7: v2 HQ and campaign flow |
| 1a2de54f | V1a: first end-to-end v2 build |
| 781602b7 | GDD: critic round 8 text fixes |
| 7e9997a8 | GDD: M10 package 1 |
| 5c1153dc | V1b: fight seams + critic round 9 review |
| 3caca306 | P1: M10 package 1 in the build |
| a60ff686 | V1c: v2 shell (loadout, tower, deck counters, raid countdown, DISPATCH, OVERVIEW, title) |
| 7dca40a7 | PB-V2-001 playtest findings |
| c17df864 | GDD: M11 package 2 |
| 4f94aec5 | V1d: playtest bugs (B1 blank netrun panel, B9 pause menu in fights, B11; the rest verified with tests) |
| 9795fdfb | P2: named wild Safehouse card, ghost / Core-raid warning on raid PLAN |
| deb3034a | Critic round 10 review |
| 9a5eac3d | V1e: raid fixes (CITY LOST header, ghost warning only when home falls, story raid teaches sentries, reasons, Heat by cause) |
| 522ba826 | V1f: fight / netrun fixes (player words, stars on loot, one-click chips, gentle first fight, fight→loot 11.4 s → 2.1 s) |
| ea68ab3c | Raid loss texts say the v2 CITY LOST line |
| a2948bd3 | T1: playtest harness sent every letter / digit key twice (and dropped Shift / Ctrl); fixed, with `tools/playtest/check_keys.py` |

**T1 matters for PB-V2-001:** the testers' "4" armed and played in one press and "z" undid twice, so the batch's
keyboard findings (and maybe some of "cards don't play") are partly harness artifacts. Mouse findings stand.

## Calls I made (all in DECISIONS)
- Router Adjuster share by band [1, 1, 2, 3, 3] (GDD 2.5).
- First raid is the story raid after netrun 1.
- Fight keys: Q / W / E for SET, Shift+1..6 for soak.
- **M10 package 1 adopted** (chip-free `Q5w_B`): wild Safehouse card, a Core raid at 50 on a failed retry, CITY LOST at
  5+ INFECTED, and COOL, the Proxy raid effect and dealt-first cut. Not adopted: star reveals, raid strength from Heat.
- **M11 package 2 adopted:** the four M11 bots are the measuring standard; the wild Safehouse card names its type at
  placement; raid PLAN warns when home falls without the ghost.
- Reverted the shared playbook.json that the PB-V2-001 judge rewrote with v2 lessons (copy at
  `D:/rc_tmp/pb_v2/playbook_v2_judged.json`). The judge needs a separate v2 playbook.
- Playtest design items (D-items) are held for you (triage-first).
- **From critic round 10:** the first (story) raid is drawn so two sentries change the outcome (50 seeds: 100 %, ghost
  needed 0 %; before 0 % / 100 %). Where the demo city owns too few Sites, its ROUTEs take a guard type the hand holds —
  a blunt fallback. And netrun 1, layer 1 never runs the Adjuster (config `adjuster_free_first_layers` /
  `adjuster_free_netruns`, both 1).
- V1d: a tide raid met mid-netrun now waits for the HQ (it used to blank the netrun page). Logged as open: a true
  mid-run raid needs the tide screen inside the netrun scene.

## Scores and measurements
- **Critic round 9** (build 1a2de54f): build 31/60, GDD on paper 40/60, ceiling 48. B1-B8 fixed since (V1b, V1c).
- **PB-V2-001** (4 Claude testers, build 1a2de54f, $4.09): no tester finished a netrun; enjoyment 2.8/10. P1 bugs went
  to V1d.
- **M10** (chip-free): okay 16.0 % loss (19.8 % with Godot fight costs), about 15.7 runs. Without the package the
  chip-free M9 rules lose 28.8 %.
- **Critic round 10** (build 9795fdfb, fresh critic, played): **35/60** (L6 K6 T5 V6 F6 A6), ceiling 46; 0 P1, 5 P2,
  10 P3. Every end-turn preview matched the result. V1e and V1f fixed the P2s and most P3s
  (`docs/design/_reviews/REVIEW_V2_R10.md`).
- **M11** (bots that finally differ): careful 10.2 %, okay 16.0 %, hungry 23.6 %, good 7.4 %. Ghost use carries most
  of the skill gap in raids.

## Questions for you
1. **Layer-4 jack-out below 12** (you cut it in M9): bringing it back cuts novice deaths by 22 points; with home hit
   12 / 20 / 26 / 44 / 48 okay loses 15.6 % in 16.6 runs.
2. **Hungry payoff:** no reward tried beat the extra raids from Elite +2 Heat. Keep hungry as the risky line, or try a
   bigger reward?
3. **Wild card:** I kept the sim's named-type rule (the build's any-type rule narrows the skill gap). Confirm.
4. PB-V2-001 design items D3 / D4 / D5 (see `docs/playtest/claude/PB-V2-001/_FINDINGS.md`).
5. Star weights; the turn rider; glitched SHIELD; Scorch through armor; whether a DOWN Site can be hit again; Cycles on
   jack out; per-tier danger cuts; whether a post ending should unstation the operative.
6. COOL −7 vs −10 is moot: COOL is cut.
7. Gentle first fight: only netrun 1, or the first N netruns?
8. Jack-in still takes about 21 s (target 10): the first city build (~6 s) and the cold scene load (~7.6 s). Fixing it
   means prewarming or threading the city in `scripts/city3d` (art-pass area). V1f also added a mesh cache there
   (performance only, no look change): the art-pass session should know.
9. The title shows version 0.9.0 (`project.godot`); agents may not edit it.

## Needs your hands
- Stray Godot processes the auto-mode classifier would not let agents kill: PID 9748 (V1d), PID 14236 (V1f).
- A failed critic worktree `agent-a7e0ab583fc31ee0c` and its branch: removal was refused. It holds one of the 5
  agent-worktree slots. The agent worktree tool also refused once with "protected checkout git metadata could not be
  resolved"; it worked again later.

## Machine
- Agents typed `python -` seven more times tonight (S2, S6 ×2, V1c ×2, M9, T1; 29 total); each stopped its own process.
- A `python -` hang under PID 8656 belongs to the art-pass session; left alone.

## Merges after this draft
(filled in at the end of the night)
