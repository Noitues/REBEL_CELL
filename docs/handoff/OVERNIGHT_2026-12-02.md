# MORNING REPORT 2026-12-02 (port coordinator) - read first

## 1. What to open
- Sheets (sent to you as files too):
  - D:/rc_tmp/captures/av1/sheet.png: every growth screen in the build (wheel, fight talents + bench assists, raid talent
    panels, doctrine pick, implant carrier, SUPPLY LINES, EARLY WARNING, HQ prices, HQ picker).
  - D:/rc_tmp/captures/vp1/sheet.png: your 3A / 4A (icon + one line rows, one Scrap Swarm icon), before | after.
  - D:/rc_tmp/captures/rv1/sheet.png: raid legend for the new units and states, status pips, the red Prism beam.
  - D:/rc_tmp/captures/ev1/sheet.png: data event page, card rarity tags, tier 3 unique line.
  - D:/rc_tmp/critic/rw2/rw2_sheet.png: art's icons for the Micro-Missile Pod and the Strike Marker.
  - D:/rc_tmp/critic/cy8/cy8_sheet.png and cy8b_sheet.png: art's city look fixes (NOT merged, wait for you).
- Doc: docs/design/power_template/POWER_GROWTH_AUDIT_v2.md (335 objects, 89 gaps, 7 questions).
- Play: the Autoclave in Godot: `cd D:\Godot\rebel_cell\.claude\worktrees\port-campaign-b; godot --path . -- --boss1=boss1-block-ok-h3`
  (or F3 > BOSS1 (dev)).

## 2. Done / not done against the plan
- Done: BOSS1b sync (Autoclave is the campaign HQ fight, ON as the prototype ships it; boss loss -> Heat 100 retry raid with one more, bigger wave; save format 14) + the opening-check boss row fix (cb5af6df9), G4 sync (assists netrun-only, two free implants per netrun), cheaper implants (24-36), BOT1 (bots answer every
  new choice; 6/6 seeded campaigns finish), RV1 (raid legend, state pips, Prism beam red), HQB1 (Autoclave as the
  campaign HQ fight behind a setting, default OFF), C8 sync (rarity table, events as data), EV1 (event page, rarity tags),
  C6b sync (Micro-Missile Pod, Strike Marker) with art's icons, Power Growth Audit v2 (docs), city element census MATCH.
- Not done / parked: TR1 traffic at the jack-in zoom (parked on port-b/tr1: the camera sees the road edge-on; your call,
  item 3); art's city look fixes wait for your OK; Autoclave loss + Heat 100 retry raid (the prototype's BOSS1b is
  landed and is mirrored: SY34 1002fcf18, the port setting retired).
- Caveats: the bots still pass fights and raids with dev wins (no real play); the RV1 sheet lacks OVERRIDE / FORTIFIER /
  RELAY frames; event option labels are English data, not translatable yet.
- port-campaign-b: fast tier at f0b5291d5 had 3 bookkeeping reds from C6b (tag census +2 weapons, two Strike Marker / Pod fields live only behind their lever), fixed and re-run green; full fast tier before that at cb7f3f1b8: 2773 tests, 0 failing. Nothing pushed, nothing merged into main.

## 3. Decisions (defaults are live; unanswered = defaults stay)
1. Autoclave as the campaign HQ fight: the prototype's BOSS1b (loss + Heat 100 retry raid) landed with it ON by default; the port mirrors it (SY34).
   A keep ON | B turn OFF (default: A, as the prototype ships it).
2. Art city look (CY8): map lighting lifted to the plate's brightness (blacks a bit milky), hills dark rock with ridges.
   A approve as is | B approve with less softening on the map | C hold (default: hold until you look).
3. Jack-in street (the road is seen edge-on, so road and traffic show as a line): A lighten the rock layers under the
   street | B tilt the jack-in camera down so the road shows from above | C accept the rock cut face as the street
   foreground (art puts its own default to you; port default: B, which is the only one that makes traffic visible).
4. Rarity odds, events and pools (C8) and the two new weapons (C6b) are the prototype's overnight defaults: A keep |
   B list changes (default A; numbers are untuned by your ruling).
5. Power Growth Audit v2: its own 7 questions, defaults `1B 2A 3A 4B 5A 6A 7A` (taken on the evening of 12-03).
Answer format: `1A 2C 3B 4A 5 default`.

## 4. Next
Play the Bloom prototype (game-v2 97388c102, page v75-1: Dev tools > Scenarios; the port waits for your play, as with the Autoclave) and the Ward / Triage when it lands; then whatever you rule on
the audit (each change through the prototype first, then the port), then the balance pass once you call the content
complete. Then the release gate: full suite once and the merge into main, on your word.

---
# Overnight 2026-12-01 -> 12-02 (port coordinator)

Designer 2026-12-01 evening: "Execute that roadmap above as much as you can tonight without me. I will review in the morning".
Goal: close the port's catch-up list and move the roadmap items that need no new design, so the morning review is play + rulings only.
Deliverable at 08:00: port-campaign-b green on the fast tier, synced to the newest prototype drop; one labeled capture sheet of tonight's
screens; morning report at the top of this file (what landed, defaults taken as a sheet, what is next).
In scope (port, one build agent at a time): BOT1 (bots play the new moves: doctrine picks, MENDER, SECOND HOLSTER, netrun assists) ->
RV1 (raid view: wave preview text for the six unit states and four units, implant chips on raid cards, PRISM beam red per the ruling,
HAGGLER / raid-notice captures) -> HQB1 (Autoclave as the campaign's HQ fight behind a new lever, default OFF until the designer plays it)
-> each prototype drop as it lands (C8 rarity / events / pools next). Relayed (other sessions' lanes): prototype = C8, the two missing
weapons, Autoclave loss + Heat 100 retry raid, next HQ boss prototypes; art = the open city plate-parity check; tag-template session =
Power Growth Audit rework on the template once C8 lands.
Out of scope: balance tuning or win-rate benches (designer: not until the content is in), the /root wheel redesign (parked), the HQ look
pick (designer's), pushing, merging into main, the full suite.
Stop rules: a slice red 2 attempts -> park it with a HANDOFF, continue with the next; any limit hit (memory, disk, refusal) -> stop that
lane; never sit idle while a drop is waiting.
Resources: one build agent at a time; one windowed Godot; D: only; solvers only via tools/run_solver.py.
Decisions: take the default, log as "OVERNIGHT default, designer to confirm" in DECISIONS.
- 00:07 Power Growth Audit v2 merged (docs only, 3f5d0f2b6): POWER_GROWTH_AUDIT_v2.md, 335 objects, 89 gaps, 7 questions (defaults 1B 2A 3A 4B 5A 6A 7A). BOT1 running. Art census CEN1 running.
- 00:14 Art census CEN1 on 1253de009: MATCH (0 below floor; 27 drops 11-20 % from the PTN1 sprawl removal; look-flags: neon_blade at district pose -27 to -67 %, hq_neon_orbital seed 7 map -17 %). RF1 re-pin of test_city_pg2 legitimate. Grade / lighting / rock hills / zoom road visual plate check running in art next. Report D:/rc_tmp/critic/cen1/CEN1_REPORT.md.
- 00:17 BOT1 merged 624485ead: BCampaignBot answers the new choices; 6/6 seeded campaigns finish (fights / raids passed by dev moves as the pilot always did, so no real play). RV1 launched.
- 00:26 Art visual plate check CEN2: PARTIAL. Map grade off vs intent (1-5 % darker, lower contrast; title view MATCH); zoom road possibly too dark (low confidence, cameras differ); rock hills not verified. No city change; art re-runs with a hills pan and a fixed zoom after RV1's captures. Sheet D:/rc_tmp/critic/cen2/cen2_sheet.png.
- 01:06 RV1 merged 360a56c21 (raid legend, state pips, PRISM red, capture sheet partial: OVERRIDE / FORTIFIER / RELAY frames missing). Art CEN2 re-check running. HQB1 launched.
- 01:22 Art CEN3 city re-check: hills closer (bare slopes) but rock not dark; map grade OFF (slightly darker / flatter, not lit); zoom road OFF (near-black asphalt, no fast traffic at that zoom). Census stays MATCH. Look fixes offered to art-pass as their slice (lanes A-041), before / after sheet for the morning; port takes the traffic-at-zoom need if art sends it. Sheet D:/rc_tmp/critic/cen3/cen3_sheet.png.
- 01:38 HQB1 merged 8f96f58e5: bossHq (default 0, port-only config b_port_config.tres) makes the campaign HQ fight the Autoclave with held = claimed tier 3 sites; boss pool of one; save format 12. TR1 (traffic at the jack-in zoom) launched; art CY8 (city look fixes) running on its branch.
- 02:00 Art CY8 on art/cy8-city-look d2b2c94ef (NOT merged, waits for the designer): map grade lifted to plate luma (reads a bit milky, flagged), hills dark rock with ridge relief; zoom road NOT fixed (another node paints the jack-in road band; TR1 asked to name it). Sheet D:/rc_tmp/critic/cy8/cy8_sheet.png. C8 landed (game-v2 1cfbd6986); SY32 queued after TR1.
- 02:07 TR1 PARKED on port-b/tr1 c0cf4a95d (not merged): cause found (stage hid the street-car layer; street cars never ran on the staged strip; the netrun section EARTH block lids the road band, so neither asphalt nor cars show). Moving lanes built + rule tests, but cars not visible yet: waits on art fixing the earth vs road order. SY32 (C8) launched.
- 02:20 Art CY8B: the jack-in road band is painted by the netrun kit under-layer strata (netrun_module_kit.gd:1213), not the section earth; the zoom road and TR1's lanes are a ground plane seen edge-on by the level jack-in camera, so they can only show as a line. Designer call in the morning (art puts it with a default): lift the strata look / tilt the jack-in camera down / accept the rock cut face. TR1 held until then. Sheet D:/rc_tmp/critic/cy8/cy8b_sheet.png.
- 03:10 SY32 (C8) merged cb7f3f1b8; fast tier at cb7f3f1b8: 2773 tests, 0 failing. EV1 (event page + rarity frames) launched.
- 03:30 EV1 merged d65e9b0e0 (data event page, rarity tags, tier 3 unique line). C6b landed (game-v2 21d854ab2); SY33 launched.
- 04:40 SY33 (C6b) merged 6133f0cc3, art RW2 glyphs merged f0b5291d5; fast tier 3 bookkeeping reds fixed (census +2, not-yet-live fields). Morning report written at the top.
- 05:23 BOSS1b landed (game-v2 a099d8d4d: boss1Camp 1, loss -> Heat 100 retry raid); SY34 launched (retires the port-only bossHq).
- 06:48 SY34 (BOSS1b) merged 1002fcf18; fast tier 2802 tests: 2 reds fixed (version pin; the opening check's boss row now builds the AUTOCLAVE like the page, cb5af6df9), affected tests re-run green.
- 07:40 BOSS2 THE BLOOM landed in the prototype (game-v2 97388c102, page v75-1), not ported: waits for the designer to play it. BOSS3 (THE WARD: TRIAGE) running there. Final fast tier started on 091d161df.
