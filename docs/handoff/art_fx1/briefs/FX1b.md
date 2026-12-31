# Art slice FX1b: approved philosophy into the kit + designer fixes on attack, shatter, card play

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Worktree: D:/rc_art/fx1 (branch art/fx1, head = FX1a + this brief). Round tag: FX1b
Approved: docs/handoff/art_fx1/ANIMATION_PHILOSOPHY.md (designer 2026-11-28; answers 1B 2A-no-boil 3A 4A 5A 6A 7A).
Designer on the FX1a GIFs (D:/rc_tmp/critic/fx/fx1a/), verbatim:
"1. Attack: I like the new FX1a but drop the line showing movement. I like the wedge slamming into the other, the small
effects from that 2. Shatter: So the effect is good in FX1a, but its wrong shape and scale. I want the whole wedge to
gain a glassy overlay that you then shatter in half and the pieces dissolve into bits quickly 3. Card Play: FX1a looks
good, in that I want the sticker to slap down, but instead of turning into the aim target as it fades, I want it to fade
into bits. The idea is that stickers are the hacker executing a piece of code and the sticker should manifest into the
bits that are the code"
Owns / Not: as FX1a.md, plus scripts/ui/fx/vfx_tier.gd for the cap change only (a shared file: keep the change minimal
and list it in the report; if tests outside the kit pin the old caps, update them and say which).

## Items (one commit each)
- FX1b.1 One source of caps: FxKit tiers map to VfxTier (Whisper T1, Beat T2, Punch T3, Moment T4); raise VfxTier's
  shake / hit-stop caps to the approved table (T3 4-8 px, 50-80 ms; T4 10-14 px, up to 120 ms, screen-wide allowed);
  fx_combat.tres keeps timings but reads caps from VfxTier. Drawn strokes: draw on at 12 fps with an imperfect line,
  then hold still (no boil). Tests updated.
- FX1b.2 Attack: remove the motion / speed line; keep the wedge slam into the target and its small impact effects.
- FX1b.3 Shatter: the WHOLE wedge gets a glassy overlay (glass sheen, edge highlight), then it cracks and splits in
  half along a seeded line, the two halves part, and the pieces dissolve quickly into bits (bits = the corp's holo
  shards for corp walls / seals, paper and ink for ours, per philosophy 4A). Within the 0.4 s budget.
- FX1b.4 Card play: the sticker slaps down (keep), then dissolves into bits: 0 / 1 code glyphs in the cell's colour
  that stream to where the program acts (the target wedge, or the hub for untargeted), instead of morphing into the
  aim target. The bits are the code the hacker runs. Within 0.3 s (bits may overlap into the next beat by
  psa1_overlap).
- FX1b.5 Recapture the three as GIFs + strips (today | FX1a | FX1b) to D:/rc_tmp/critic/fx/fx1b/, looked at; seams patch
  updated; DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 7bd64f0f0` green; test_fx1a_kit (and any renamed) green;
schema smoke + validate_content green; GIFs exist and you looked at the strips; tree clean.
Stop when: 2.5 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 10 lines or fewer, with GIF paths and the VfxTier change.
