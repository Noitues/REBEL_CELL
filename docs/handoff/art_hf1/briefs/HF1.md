# HF1 — HQ fight (Solace HQ boss, AUTOCLAVE first): design plan + mock-up renders

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: new worktree D:/rc_art/hf1, branch art/hf1 from art/nw4 (NW4 design + key frames: docs/handoff/art_nw4/NW4_DESIGN.md,
boards D:/rc_tmp/critic/nw4/). Ruling / reading: art-pass docs/DECISIONS.md entries "Queued: design plan + mock-up renders
for the HQ fight (HF1)" and "... redesign from planning (NW3 -> NW4)" (the quality bar the designer asked for).
Owns: docs/handoff/art_hf1/*, tools/b_capture/hf1/*. Not: game views, kits, rules.

What the fight is: docs/design/campaign_b/HQ_BOSSES.md (AUTOCLAVE section + the shared core: tier 3 sites switch abilities
off, one wheel in three phases, bench assists, retry raid, exact forecast), docs/GDD.md §8 (Solace: Continuum implant
subscription, bricked implants; corp identity through color and material), the port's boss panel (scripts/ui/b/
boss1_panel.gd and the Autoclave panel pictograms art/vp1-pictos 080f942d5). Today's look: run the port's fight capture
if one exists, else describe from code. Themes: DESIGN_PILLARS, ART_BIBLE, STYLE_GUIDE §5, APPROVED_PLATES, the 3D city.

Deliver:
1. docs/handoff/art_hf1/HF1_DESIGN.md: theme reading; 2 directions for the HQ fight's look (the arena/backdrop as a view of
   the Solace HQ in the real city, the boss's presence without people, the wheel staging); per AUTOCLAVE mechanic
   (barrier, cleanse pass, quarantine outline, seal, sealed-wedge repair, phase change 1->2->3, the forecast "readable
   three turns ahead", bench assist, win/lose) its static read + its animated beats with timings; the quality bar and
   Godot techniques; cost. Keep it to what the rules say: no new mechanics.
2. Key-frame renders in Godot 1280x720: recommended direction: the fight at rest in each phase (3 frames), and 4 key frames
   each for barrier cleanse, quarantine outline -> seal, phase change, one bench assist. Lighter board for the other
   direction (phase 1 at rest + 1 mechanic). Sheets D:/rc_tmp/critic/hf1/hf1_dirA.png, hf1_dirB.png.
3. ≤ 7 designer questions in plain words with defaults (first: confirm "HQ fight" = the corp HQ boss fight).
No people (no hands, eyes, faces, skulls), red only for the Prism beam, US spelling, mouse + keyboard. Solace only.

## Done when / Stop when
Doc + both boards exist and are committed. Windowed only via tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock
(noclobber, own tag, remove only if yours). QUICK `python tools/dev/check.py pre --base 432a0c8f9` green;
`QUICK=1 git commit`. Never run python with cwd D:/rc_tmp. Stop at 3 h or 45 min without progress -> HANDOFF.
Report: RESULT block <= 12 lines.
