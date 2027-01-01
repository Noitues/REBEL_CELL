# Campaign B port: art candidates and the picks the designer must make

Written 2026-11-14 with `PORT_SPEC.md`. Purpose: the port session and the designer choose, screen by screen,
which of the parallel art passes becomes the final art vision. **Nothing here is decided.** Each section ends
with the question to put to the designer; the port session shows him the actual sheets side by side and logs
his answer in `docs/DECISIONS.md` and the art mailbox before any art is wired.

**How this review was made, and its limit.** From the art session's own records: `DIRECTION_REVIEW.md` (the
designer's ART CALLs 46 to 53), `combat_redesign/locked/CLOSURE.md`, `HANDOFF_PACKAGE/BUILD_MERGE_GUIDE.md`,
`MAILBOX.md`, branch heads and folder listings. The images themselves were not opened in this pass. Treat
the "fit" column as a reading of what each pass was built for, not as a visual judgment.

**The main finding.** Every combat and raid art pass was made for games that are now retired: the combat
boards for Shifting Waves (a tower with rings of waves), the raid plates for the Infected Tide. Campaign B's
fight is a 12-segment Takeover wheel with pointers and a corp plan; its raid is an autobattler on street
paths with pieces on claimed sites. So for those two screens the choice is not "which plate to copy" but
"which STYLE SYSTEM to carry over, and who lays out the new screen in it". The city, street, HQ, backdrop,
end-screen and transition work is about places and flow, and carries over largely as is.

## 1. Where the art lives

| Place | What | State |
|---|---|---|
| `D:/rc_art/art-pass` (branch `art-pass`, head `d58d491d`, 2026-11-06) | All concepts under `docs/concepts/` (about 4 GB: never merge this branch; port by format), `docs/ART_BIBLE.md` (1,611 lines, newer than game-v2's copy), `DIRECTION_REVIEW.md` (the log of every designer art call) | Idle since 11-06. Session to wake: "HANDOFF_ARTPASS resume", cwd `D:/rc_art/art-pass`. |
| branch `art-pass-wip-2026-11` (`9bb35556`) | Archive of work in progress: combat_e10_design r1-r3, tide_raid A-H concepts and P1-P3 plates / motion, route_map_graph, cohesion, netrun_cel | Archive only. |
| tags `art-m13-final`, `art-pass-concepts-final`, `art-concepts-r43` | Older milestones. The M13 pass was judged underwhelming by the designer. | History; not candidates. |
| `origin/art/w1-foundation` .. `w10-visual-qa`, `wf-kit-followups` | The first (v0.9) art waves on the old game | Superseded; a source for UI kit pieces only. |
| game-v2 itself | Already merged look work: `art-look*`, the look toolbox 2-8, `art-merge-089/090/095`, `city-a2-*`, `a100-lot`, `raid-tide-look-seam`, `art/jackin-prewarm` | **This is the look the port starts with.** |
| `D:/rc_art/godot_lint`, `godot_look_tide`, `godot_look_traffic`, `godot_look_hqnet`, `godot_look_lod`, `godot_look_hqport`, `godot_look_toolbox_5` | Godot look branches NOT in game-v2 (section 2) | Waiting on designer approvals or paused. |

Ownership (standing rulings): the art-pass session owns the look inside Godot (materials, shaders, lighting,
camera). Build owns systems, data, UI structure, tests and merges. Art formats are ported as they are
(for example `city_A2.json`); build does not keep an old format beside them. Every difference between an art
plate and the game goes to the designer for a decision.

## 2. Godot look branches not yet in game-v2

From `BUILD_MERGE_GUIDE.md` (art-pass, updated 2026-11-01). Merge order as the guide states it.

| Branch (head) | Content | Tests | Designer approval |
|---|---|---|---|
| City chain: `art/city-lint` 78fbe945, `art/city-layout-p0` 6ea2d710, `art/city-layout-p1` 8a817aad, `art/city-test-fixes` a76b09b6, `art/tide-r41` 6cb8bd29, `art/tide-r42` bbdc20ae, `art/tide-r43` e2c9976c | City layout realism (CityLint, corridors, street hierarchy, height field, waterfront), park and apron dressing, raid-mode grade | r43: full suite 4,080 tests, 0 failing (on its own base) | The r43 city look is accepted by art-pass; the designer has seen `final_proposed` but **not signed it off**. A-115: rebase onto game-v2 after his approval. |
| `art/tide-traffic-corp` 5df3d8ae | Corp-colored traffic, behind `traffic_corp_colour_on` (default off) | targeted only | Adopted by the designer 2026-10-30; his look at the last tune is unknown. |
| `art/netrun-zoom` b72ea35b (rounds 4-7b) | Netrun zoom rules: staged street (road widened about 3x, nodes on visible floors), sign flicker, city-view target highlight; behind `zoom_rules_on` (default off) | 145 targeted, 0 failing | Stage-street rule ruled in principle (ART CALL 48); the result awaits his review. Round 2 failed the squint test against the golden plate. |
| `art/hq-netrun` 52a44372 (round 3) | The Solace HQ netrun set piece (`CityHqNet`), behind `hq_on` (default off) | 144 targeted, 0 failing | Not reviewed by the designer. |
| `art/solace-garden` 628ba8dd, `art/look-toolbox-9` 11a95116 | Paused work in progress (culture garden slices 1-3 untested; perf budget module 18) | none | n/a |
| `art/zoom-lod-sheets` 38f75b23 | Lab tool | n/a | Do not merge. |

These matter to the port because Campaign B leans on the city more than v2 did: claimed sites are visible
territory, raids run on the real streets, and a street is an 8-node route. The city chain changes street
geometry, which changes the raid layouts cut from it (PORT_SPEC section 7). **Decide the city chain before
S6 cuts layouts from the city**, or S6 does it twice.

## 3. Screen by screen

### 3.1 City / campaign map
- **A. game-v2 as merged** (r6 cel and ink look, `art_look` on). In the game today.
- **B. A plus the city chain to r43** (section 2). More believable streets, parks, waterfront, raid-mode grade.
- Reference bar: `docs/concepts/golden_plates/city_a2_night.png` / `city_a2_day.png` (ART CALL 46: the golden
  plates are the bar for detail and polish). The designer has not approved the plates as a set.
- New needs from Campaign B (no art exists): site states (corp, claimed, contested, lost), tier marks, the
  Heat track with four raid marks, HQ integrity.
- **Ask the designer:** approve r43 (`final_proposed`) as the city look, yes or no? If yes, the chain is
  rebased onto the port branch first.

### 3.2 Netrun street (the 8-node route)
- **A. game-v2 street view** (`street_route_*`, room kit).
- **B. `art/netrun-zoom` b72ea35b**: the staged street. ART CALL 46 settled the principle: one continuous cel
  look from the city down to the street; the street carries its district's colors. ART CALL 49 item 4: "The
  netrun street is a street of connected node rooms. Select a room and zoom into it."
- Concepts: `docs/concepts/netrun_cel/` (v1, v2, `zoom_rules/` with LOD sheets), bar plate
  `golden_plates/street_overview.png`.
- Fit: good. Campaign B's street is exactly "connected node rooms"; it needs branching (two lanes in places)
  and six node kinds, which the concepts do not yet show.
- **Ask the designer:** review netrun-zoom round 7b on the real game camera; accept the staged street?

### 3.3 Fight screen (the Takeover wheel) — needs a new layout
- **A. E10** (`docs/concepts/combat_e10_design/final`): the approved Shifting Waves plate ("as a whole it
  meets the visuals we want", with micro-details to improve).
- **B. Combat redesign, locked family** (`docs/concepts/combat_redesign/locked/`: `final/` board, `hover/`,
  `effects/`, `backdrop/`, `transitions/`, `GODOT_PORT_SPEC.md`, `ART_BIBLE_COMBAT_DRAFT.md`). ART CALL 53
  picks: spinner = xerox flat inks with a linocut key line and scissor-cut halo; cards = WPAP style with a
  color per type band; corp skins = color plus material; three layers (player punk, corp enamel, system HUD).
  Closed 2026-11-06 after two independent reviews (S1 0, S2 1). Not signed off: effects still on the round-1
  board; three open questions (slot-0 hover lift, end of transition T6, FOCUS brightness).
- **C. The prototype's own fight screen** as the LAYOUT reference (what must be on screen and where: 12
  segments, pointers, plan strip, forecast, statuses, walls / seals), with no style claim.
- Fit: A and B draw a tower with wave rings, sector digits, HOLD / SEND IT, Spin 1-3 cards: none of that
  exists in Takeover. What carries over from B is the style system: the spinner rendering, the card frame
  system, the corp skins, the HUD layer rules, the hover and effect grammar (HOT / COLD / FAR, cause colors),
  the flash limits. Its Godot port spec is for the wrong board.
- **Recommendation:** B's style system on C's layout, as a new art-pass brief: "Takeover board in the locked
  family" (segments instead of sectors, ownership as the two enamel / punk materials, pointers, plan strip,
  walls and seals as physical pieces, the forecast as the HUD layer). One board plate plus the five states
  the prototype shows, then the designer reviews before any Godot work.
- **Ask the designer:** (1) carry the locked family (ART CALL 53) over to the Takeover board? (2) answer or
  drop the three open questions, since two of them concern a board that no longer ships.

### 3.4 Fight backdrop
- Picked: **the cutaway room** (ART CALL 47: "Some light procedural generation work to define the interiors,
  then we just toss that up"). Concepts: `docs/concepts/combat_backdrop/`, `combat_redesign/locked/backdrop/`;
  kit experiments under `D:/rc_scratch/cutaway_kit_v3*` (scratch, not in git).
- Fit: unchanged by Campaign B; the room type can follow the node kind.
- **Ask the designer:** confirm the cutaway still stands.

### 3.5 Raid screen — needs a new design
- **A. Tide raid concepts** (`docs/concepts/tide_raid/`: A live nav, B ctOS profiler, C war table, D circuit
  board, E jack in, F rebel tag, H heads; P1-P3 plates, motion, interaction on the wip branch) and the older
  `round18_raid_grid`, `round19-23_raid_ui` / `raid_world`. All for retired raid rules.
- **B. The raid visual vision** (designer 2026-10-26, standing): a living, Google-Maps-like city at a
  semi-isometric 3D camera; no wall-of-text panels (hard fail); art-pass owns the raid look.
- **C. The prototype V31 / V32 raid presentation** as the layout and flow reference: four steps, street-map
  look, role colors, range overlays, animated playback with chain callouts, pinned action bar. Not reviewed by
  the designer yet.
- Fit: A's "live nav" and "war table" directions are the nearest relatives of an autobattler on streets and
  are worth showing him again as style references; none can be copied. B is the binding direction. C says
  what information the screen must carry (PORT_SPEC section 7 checklist).
- **Recommendation:** do not start raid art until the designer has judged the raid on C. Then one art-pass
  brief: B's camera and living city, C's four steps and overlays, with the readability checklist as the
  review gate.
- **Ask the designer:** (1) play a raid on Version 34 and rule on the raid itself; (2) 3D city camera (B) or
  a flat street map (C) for the raid in Godot?

### 3.6 HQ
- **A. game-v2 HQ** (Solace HQ scene A-078, PBR / glass shaders, in game-v2).
- **B. `art/hq-netrun` 52a44372** for the final HQ assault street (behind `hq_on`).
- Concepts: `docs/concepts/hq_styles/`, `golden_plates/hq_*_overview.png`, `round42-43_hq_*`.
- New needs: recruit, weapon inventory and manual merges, talents; HQ integrity shown as damage to the place.
- **Ask the designer:** review hq-netrun round 3; is the HQ assault a special street (ART CALL 49 item 11) in
  Campaign B too?

### 3.7 Cards, implants, uniques, operatives, weapons
- Cards: the WPAP card system (ART CALL 53) is the only current candidate; it was built for 11 Waves cards and
  must scale to about 173 cards with + and ++ tiers, 12 build tags, 3 rarities, and uniques.
- Implants (52), uniques (14), weapons, emplacements, raid units: no art. Icon systems needed.
- Operatives: `docs/concepts/round38-39_portraits`; character briefs under `docs/art_briefs/characters`.
- **Ask the designer:** WPAP confirmed for the full card set? Portrait style for persistent operatives?

### 3.8 End screens and transitions
- End screens: **D1, the corp file-folder memo** (ART CALL 47), `docs/concepts/solace_endscreens/`. Fits.
- Transitions: the designer's own 12-step list (ART CALL 49), storyboard v2 in
  `docs/concepts/transitions/v2/`. Steps 5 and 6 (the wheel flies in, rings arrive as binary bits; combat
  dissolves into bits) assume the old board and need a redraw; steps about the "raid view" assume the Tide.
- **Ask the designer:** re-issue the transition list for the Campaign B flow (city, street, room, fight,
  raid, HQ, dossier).

### 3.9 Corps
- One corp at a time, Solace first (standing ruling); Meridian hibernated. Corp skins: color plus material.
  The prototype has no corp identity in its content names. The name map (PORT_SPEC S0) must settle whether
  Campaign B's wheels, plans and raid doctrines are Solace content or generic.

## 4. Suggested order for the designer's art session with the port session

1. City: r43 yes / no (it gates raid layouts).
2. Raid: play Version 34, rule on the raid, then camera choice.
3. Fight board: carry the locked family over; brief art-pass for the Takeover board.
4. Street: netrun-zoom review.
5. Cards and icon systems.
6. HQ, end screens, transitions.

Each answer becomes: a `DECISIONS.md` entry, a B-entry in `docs/handoff/netrun_art/MAILBOX_TO_ART.md`, and
(for approved looks) an update to `ART_BIBLE.md` / `STYLE_GUIDE.md` on the port branch.
