# RW2 — raid glyphs for the two C6b weapons: POD (Micro-Missile Pod) and ORBIT (Strike Marker)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: e0e7c8fc1 (origin/port-campaign-b; RW1 merged as 5d276a8bb)   Branch: art/rw2   Worktree: D:/rc_art/rw2
Ask: build 2026-12-02 (prototype game-v2 21d854ab2, port sync SY33 running in parallel; spec in that brief:
docs/handoff/playtest/briefs/SY33.md) under the standing ruling "engage the art pass for any new art you need for those
new items". Machines only, no people, no red.

## Weapons (id | name | look | what it does)
- POD | Micro-Missile Pod | box launcher with a 3-cell honeycomb face, three small missile noses showing | a salvo of 3
  small missiles, each on a different unit (nearest first)
- ORBIT | Strike Marker | handheld laser designator / marker dish pointing up, a dotted line to the sky | marks a cell; a
  strike lands there 3 ticks later. The device BEACON keeps its own look: ORBIT must not reuse or resemble it.

## How (extend RW1's grammar; never redraw existing art)
1. Extend RW1's committed generator tools/art_pipeline/raid/glyphs_c6.py (or a sibling glyphs_c6b.py) to write
   assets/raid/glyphs/raid_pod.png and raid_orbit.png (256 px white-on-transparent silhouette, drawn in game by RaidGlyphs
   with the dark outline) and add them to the manifest. Existing glyph files byte-identical.
2. Each must be told apart at 1x from every existing raid glyph, closest suspects: raid_rail, raid_gauss, raid_emp,
   raid_prism, and the BEACON device glyph. No words or numbers on glyphs.
3. Colours: if the shelf/board colours weapons per key (BRaidLook.weapon_color / raid_look.tres), pick from Palette tokens,
   no red, not BEACON's colour.
4. Do NOT edit content/config/raid_look.tres: SY33 adds placeholder rows for POD / ORBIT there at the same time. List the
   exact lines build should swap (weapon_glyphs POD / ORBIT, colours) in the handoff.
5. Strike marker on the marked cell: build draws it in grease pen (fits the standing "grease pen for paths and marks").
   Keep it grease pen; no sticker. Only say in the handoff if the pen mark would clash with the ORBIT glyph.
6. Extend tests/unit/test_rw1_raid_weapon_looks.gd so the two new files exist and are in the manifest (keys POD / ORBIT
   may not be in content yet on this base: test the files, not the content rows).

## Done when
- Sheet D:/rc_tmp/critic/rw2/rw2_sheet.png: POD and ORBIT at 1x (shelf sticker and board size) and 3x beside raid_rail,
  raid_gauss, raid_emp, raid_prism and the BEACON device glyph. (PIL sheet like tools/art_pipeline/raid/rw1_sheet.py; no
  in-raid capture needed: the keys are not in content on this base.)
- test_rw1_raid_weapon_looks + test_raid_look pass via `python tools/run_tests.py -j 1 --select <name>`;
  `python tools/dev/check.py pre --base e0e7c8fc1` (QUICK) green.
- Handoff docs/handoff/art_rw2/RW2_HANDOFF.md: files, the raid_look.tres lines for build, NEEDS. `QUICK=1 git commit`.

## Stop when
75 min, or 30 min without progress → report HANDOFF. Report: RESULT block of common.md, ≤ 12 lines, with the sheet path.
