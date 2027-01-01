# Art slices FX2-A..E: three options per effect family

Rules: docs/process/agent_rules/common.md, then the area file for your batch (combat.md for A-C and E, city.md for D).
Each batch: own worktree D:/rc_art/fx2_<b> on branch art/fx2-<b>, based on art/fx1 after FX1b. Round tag: FX2-<B>.
Read: docs/handoff/art_fx1/ANIMATION_PHILOSOPHY.md (approved), FAMILIES.md (your families and events),
triage/*.md (the ideas per event), the FX1a/FX1b kit (scripts/ui/kit/fx/, content/config/fx/), designer notes in
DECISIONS "FX1b".
Owns: scripts/ui/kit/fx/families/<family>.gd (one file per family; options as variants A/B/C selected by config),
content/config/fx/families/<family>.tres, tools/art_pipeline/fx_lab/families/, tests for your families.
Not: FxKit core, FxDrawKit, VfxTier, fx_combat.tres, other batches' families, screens / b_fight_* / raid views (lab and
throwaway seam patches only). If the core needs a hook, report it; do not edit it.

## Per family
1. Three options that differ in a real way (material, timing shape, debris, colour use), each within the approved
   tier caps and the event's time budget, deterministic from a seed, skippable.
2. Shown on 1-2 representative events from FAMILIES.md, on the real screen piece where possible (fight wheel, raid
   city, notebook, HUD), else the lab.
3. Captures to D:/rc_tmp/critic/fx/fx2/<family>/: <family>_<A|B|C>.gif (<= 3 s, real speed) and
   <family>_<A|B|C>_strip.png (8 frames), plus <family>_compare.png (the three strips stacked, labelled). Look at them.
4. A 3-line note per option in <family>_notes.md (what it is, tier, ms).

Done when: every family in your batch has three options captured; QUICK `python tools/dev/check.py pre --base
7bd64f0f0` green; tests (deterministic per seed, budget held) green with -j 1; schema smoke + validate_content green;
tree clean; one commit per family.
Godot: windowed captures under D:/rc_tmp/critic/godot_slot3.lock (five batches share it: hold it only while
capturing); at most one headless Godot of yours at a time; tests at -j 1.
Stop when: 3 h, or 30 min without progress -> HANDOFF.
Report: RESULT block, 12 lines or fewer, with each family's compare sheet path.
