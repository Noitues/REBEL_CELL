# NW1 — netrun combat wheel: tell wedge types apart + per-type action animations (concept mock-ups)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md (if absent: screens.md)
Base: 432a0c8f9 (origin/port-campaign-b). Capture-only code; do NOT edit game views, kits, FX families, content or core.
Designer 2026-12-01, verbatim: "can you develop some concepts for distinguishing the type of wedges on the netrun combat
wheel? Right now its just a letter, and that letter dictates the whole behavior of it. In addition it would be nice to
have unique animations for the wedge types...for instance a Turret wedge doing a damage attack doesn't do the rotate
slam, but instead lifts and fires bullets around the wheel at the target."

## What exists (Takeover wheel)
- Types (content/b/protocol/b_protocol_*.tres; core scripts/core/takeover_effects/): T TURRET (2 dmg to each corp
  neighbour), N NODE (1 dmg to neighbours), R RELAY (+2 integrity to your neighbours), C CACHE (draw 2 payloads),
  F FIREWALL (neighbours take 1 less, +1 integrity), I ICE (tough, +1 to itself), S SPAWNER (+1 energy), ◆ CORE (1 dmg to
  every corp segment). Corp side runs the protocol versions (volley, trace, repair, lockout, scrub, infect, reinforce,
  override).
- Drawing: scripts/ui/b/b_fight_view.gd:1482-1518 (hp number, type word, pictogram from deface_seg_glyph.gd).
  Wedge COLOUR = OWNERSHIP (ours / sealed / corp, content/config/deface_look.tres): type must NOT be told by hue.
- Animation: scripts/ui/b/b_fight_play.gd (beat kinds :22-47, `_fx3c_start` :533-587 picks the FX family);
  every attack today is ImpactPunch (scripts/ui/kit/fx/families/impact_punch.gd, `orbit_ram`: lift, swing round the
  hub, ram) — the "rotate slam" the designer means. Lab: tools/art_pipeline/fx_lab/ (plays FX on the real BFightView);
  captures tools/b_capture/psa1_capture.gd. Motion rulings: docs/STYLE_GUIDE.md §5 (ANIM-*) stay binding; FX docs
  docs/handoff/art_fx1/ (ANIMATION_PHILOSOPHY.md, FAMILIES.md). No approved combat plate; direction notes
  docs/design/campaign_b/ART_CANDIDATES.md §3.3 (punk vinyl vs corp enamel).

## Directions (one agent each)
- W1 TOPPERS: each wedge carries a raised die-cut prop sticker standing on it whose SILHOUETTE is the type (turret gun,
  node antenna mast, relay dish, cache crate, firewall brick stack, ICE crystal, spawner hatch, core gem). Ownership
  material/colour unchanged underneath. Animations act through the prop: TURRET lifts off the wedge, swivels and fires
  a burst of tracer rounds that travel around the wheel rim to the target (no slam); NODE pulses a short zap to its
  neighbours; RELAY dish throws a mending arc; CACHE crate pops open and cards fly to the hand; FIREWALL bricks stack up
  between it and its neighbours; ICE frost creeps over the crystal; SPAWNER hatch pops and spits an energy pip; CORE
  gem flares and fires at every corp wedge.
- W2 PROFILE + PATTERN: the wedge's own shape and surface tell the type: outer-edge profile per type (turret
  battlement notches, firewall crenels, ICE jagged crystal edge, relay wave, node antenna spikes, cache box tab, spawner
  gear teeth, core double rim) plus a zine fill pattern per type (stripes, brick, frost, halftone, circuit trace) printed
  over the ownership colour. Animations use the shape: TURRET's notches open and it fires rounds around the rim;
  FIREWALL crenels rise into a wall; ICE edge grows spikes; RELAY wave ripples healing to neighbours; etc.
For both: keep the pictogram + hp number readable; no red added (red is reserved); no people; stickers never holo;
animations fit the existing beat timings (psa1_* seconds) and read in under ~0.6 s each.

## Deliver
1. Static sheet: all 8 types, ours and corp, at 1x on the real wheel (a full wheel with a mixed layout) and at 3x.
2. Action filmstrips: for each of the 8 types, its "fire" action in 8-10 frames, plus TURRET vs today's slam side by side.
   One short animated capture (GIF or MP4 via Movie Maker) of the TURRET attack and two other types.
3. Notes docs/handoff/art_nw1/NW1<X>_NOTES.md: how each type is told apart at 1x without hue, which FX families it
   would add or reuse, NEEDS.

## Done when
Sheet D:/rc_tmp/critic/nw1/<w1|w2>/nw1<x>_sheet.png + filmstrips + animated capture; raw frames there. Windowed only via
tools/run_windowed.py holding D:/rc_tmp/critic/godot_slot3.lock (take with noclobber + your own tag; remove only if it
holds your tag; other agents share the slot). QUICK `python tools/dev/check.py pre --base 432a0c8f9` green.
`QUICK=1 git commit`.

## Stop when
2 h, or 1 h without progress → HANDOFF. Report: RESULT block of common.md, ≤ 12 lines, with PNG/GIF paths.
