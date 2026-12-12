# RAID_R2 — raid look round 2: concept A + grafts (critic-moderated)

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: raid_r2. Follows RAID_R1 (fw1 6200b304f
tools/art_pipeline/raid/raid_r1_*; art-pass c7608c254 RAID_IDEAS.md R1; sheet D:/rc_tmp/critic/raid_r1/sheet.png).
Critic R1 (fresh judge, 2026-12-12): A war room 7 (best: style 8), B blueprint 7, C street art 5, D collage 7.
Same brief rules as RAID_R1.md (spec, standing rules, theme rule, must-reads, no people, ideas only).

Base = concept A (dark real city, grease-pen perches, taped paper panel). Graft:
- from B: the corp side in blueprint ink: cyan / ink reach hexes, threat ring stamps, a LEAKED rubber stamp when intel is
  pulled, CONFIDENTIAL stamp on the corp wave card. No black redaction bars (they read as bugs);
- from D: numbered perch polaroids only for the 1-2 perches in focus (the one hovered / being placed), one string each;
  the 3D block stays the hero;
- from C: uncovered roads painted on the road surface as a bright hazard / spray hatch.
Fixes:
1. Stakes physical: 5 intel-pull pips as a torn / cracked meter on the HQ card; on a pull: paper tears, screen shake, a
   stamp slams (corp LEAKED) — not only a red vignette and a small -8.
2. Contrast: thicker routes with chevrons, a bold reach fill per perch, a threat tag on each road, larger stack tokens
   with one clear shape per type (the wheel's type icons and family colours; stickers, no outline).
3. Clutter: one pinned recap (merge the wave strip and the unlabelled box), next-wave units large in the right panel,
   no fake data.
Base image: use a real city view if one exists (search D:/rc_tmp for raid / city captures from port-campaign-b, e.g.
raid_*, city_*, hq_* pngs, and docs/concepts golden plates in art-pass); else keep the stand-in, say which.

Items:
1. Three variants of A+grafts (A1 / A2 / A3), each plan + resolve frame at 1920x1080, differing in one real choice each
   (e.g. where the HQ / intel meter lives: panel vs on the block; polaroid on vs off; corp blueprint layer strength).
2. Sheet D:/rc_tmp/critic/raid_r2/sheet.png; RAID_IDEAS.md R2 section (what changed per fix).

Owns: fw1 tools/art_pipeline/raid/raid_r2_* (new, may import raid_r1_*), art-pass RAID_IDEAS.md (R2 section). Not: kit
refs, DECISIONS, STANDING_RULES, CARD_LOCK, wv1, D:/Godot/rebel_cell (read only). No Godot window, no suite, no installs,
no paid image tools. Existing worktrees only; explicit paths.

## Done when
Items 1-2, commits (`QUICK=1 git commit`, explicit paths). Python only via script files, never with cwd D:/rc_tmp.

## Stop when
120 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, one line per variant, base image used.
