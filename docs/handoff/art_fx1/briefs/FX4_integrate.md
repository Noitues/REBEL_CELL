# Art slice FX4: integrate the five family batches, fix the punch list, produce the review media

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Worktree: D:/rc_art/fx4 (branch art/fx4, from art/fx1). Round tag: FX4
Inputs: branches art/fx2-a .. art/fx2-e (finalized, FX3), VERDICTS.md (winners + the "Integration punch list"),
FAMILIES.md, manifests D:/rc_tmp/critic/fx/fx3/manifest_{a,b,c,d,e}.tsv.
Owns: everything under scripts/ui/kit/fx/**, content/config/fx/**, tools/art_pipeline/fx_lab/**, the fx tests, the
FX3 seam patches (merge them into one docs/handoff/art_fx1/FX_seams.patch), scripts/ui/fx/vfx_tier.gd (minimal).
Not: screens / views / scripts/core / scripts/state (patches only).

## Items (one commit each)
- FX4.1 Merge art/fx2-a..e into art/fx4. Resolve the DECISIONS append conflicts (keep every entry).
- FX4.2 One set of shared family classes: FxFamilyData (B), FxFamilyOptions (A, C, E: same name, different
  shapes), FxFamilyEvents (E), FxFamPrims / FxFamPlayer (B), world_fx_* (D): settle on one data class + one player
  + one prims file (keep world_fx_* for 3D), port every family to it; no .tres whose script carries family code
  (exit leaks). Tests updated, all family tests pass in ONE process.
- FX4.3 Core hook FxKit.plan_event(e, ctx) and a family-kind play hook in FxPlayer; drop every use_config swap and
  draw-signal hack. Fix FxPlayer shake blanking the FX layer for a frame at contact; restore stamp shake.
- FX4.4 Punch-list fixes in VERDICTS.md (pen ring tail hidden; faint glyphs / whisper raid effects readable above
  the 2D chips; of_card at = to + poly; hp before/after on hit beats for number_pop; K_SPIN reads the ratchet curve).
- FX4.5 One seam patch for build covering every event, checked to apply cleanly on port-campaign-b's current head
  (fetch it), with a list of events that need a resolver hook build must add (crew_death, seal/BULWARK/FIREWALL stops,
  countdowns, etc.).
- FX4.6 Review media: for every event in the five manifests (plus the FX1b set), re-capture any whose family code
  changed in FX4 and any "lab" event that the merged seam patch can now show on the real piece (apply the patch in a
  throwaway state, capture, revert). Encode each clip as MP4 (H.264, <= 640 px wide, <= 3 s, ~0.3 MB) plus a poster
  PNG, to D:/rc_tmp/critic/fx/review/<family>/<event>.mp4 / .png, and one D:/rc_tmp/critic/fx/review/index.json:
  [{family, event, area (combat/raid/campaign), tier, ms, real_or_lab, one_line, mp4, png}]. Total under 120 MB.
  ffmpeg is NOT on PATH: write animated WebP instead (.webp, via a Python script file with Pillow from the PNG
  frames, 640 px wide, ~0.3-0.6 MB each), and use .webp wherever this item says .mp4.
- FX4.7 DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 7bd64f0f0` green; all fx family tests green in one process
(-j 1); schema smoke + validate_content green; FX_seams.patch applies on port-campaign-b head (git apply --check);
index.json lists every event with an existing mp4 + png; tree clean.
Godot: one windowed under godot_slot3.lock; one headless of yours; tests -j 1.
Stop when: 4 h, or 40 min without progress -> HANDOFF with what is left.
Report: RESULT block, 12 lines or fewer, with the event count and index.json path.
