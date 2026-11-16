# STATE — screens part 2 (Campaign B port, slice S8b: HQ workshop + recruit, end screen, menu) — 2026-11-15

| | |
|---|---|
| Session | S8b fix-visual agent, Opus (parallel with S8a) |
| Branch | `port-b/s8b` from `port-campaign-b` 2f0316ad (not pushed) |
| Brief | `D:/rc_tmp/port_b/briefs/S8b_hq_end.md` |

## Screen contract (for S8a's flow)
Every S8b screen is a self-contained scene under `scenes/b/` whose root script takes the session by a call and talks
back only by signals (Signal Up, Call Down; no screen changes a session).

| Scene | Script / class | Call down | Signals up |
|---|---|---|---|
| `res://scenes/b/b_hq.tscn` | `scripts/ui/b_hq/b_hq_screen.gd` `BHqScreen` | `setup(session)`, `show_result(move, r)`, `refresh()` | `intent(move: String)`, `closed()` |
| `res://scenes/b/b_end.tscn` | `scripts/ui/b_end/b_end_screen.gd` `BEndScreen` | `setup(session)` | `new_campaign(seed: int)`, `closed()` (`intent` declared, never emitted) |
| `res://scenes/b/b_menu.tscn` | `scripts/ui/b_menu/b_menu_screen.gd` `BMenuScreen` | `setup(session or null)`, `save_path` | `new_campaign(seed: int)`, `loaded(session)`, `closed()` (resume), `quit_requested()` (`intent` declared, never emitted) |

How the flow mounts them:
- **HQ:** instance, `setup(gs)`, connect `intent` to `func(m): var r = gs.move(m); hq.show_result(m, r)` (plus whatever
  the flow does after any move, e.g. a raid that `maybe_raid` opened: check `gs.c.screen` and switch screens), and
  `closed` to going back. Open it from the map (and from the raid aftermath for the talent picks); the workshop moves
  (`ws:*`) are legal on `BCampaignSession.WS_SCREENS`; on other screens the header says the workshop is shut and the
  rules refuse with `wrong_screen` in words. Recruits (`recruit:CLASS`) and the city services (`shop:heat`, `shop:net`,
  `shop:remove:CARDID`, `shop:upgrade:CARDID`) are map moves; talents (`talent:OPID@I`) are aftermath moves.
- **End:** when `gs.c.screen == "end"`: instance, `setup(gs)`; `new_campaign(seed)` -> `BCampaignSession.new_campaign(seed)`
  and the class pick; `closed` -> the main menu.
- **Menu:** `setup(gs)` in game (pause) or `setup(null)` at the title. `loaded(session)` replaces the flow's session
  (a loaded save, or `gs.restart()` = the current fight / raid from its first move) and the flow re-mounts the screen of
  `session.c.screen`; `new_campaign(seed)` as above; `closed` resumes; `quit_requested` quits. Save / load write one slot,
  `user://campaign_b.save` (`save_path`).
- Refusal words: `BHqWhy.text(r)` (`scripts/ui/b_hq/b_hq_why.gd`) turns any `{ok: false, why, rule, ...}` into a
  sentence through tr; S8a may reuse it for its own refusals (or keep its own; no other file depends on it).
- Each screen keeps a `buttons` Dictionary (move id or control id -> Button) for the flow tests and for key binding.

## Done (S8b)
- HQ workshop + recruit (`BHqScreen`): HQ integrity as numbers and as a placeholder building whose windows go dark
  (`BHqIntegrityArt.set_integrity`, the art seam), credits, Heat; repair, inventory, depot, Vault, device stars, a
  weapon slot per operative, the weapon order (weapon + stars), lie low, safety net, card removal / upgrade with prices;
  the crew (class, level, xp, station, traits, talents, weapons carried: starters + kept with stars, talent offers
  picked at the aftermath); recruit offers with the price. Every refused buy is red with its reason before it is
  pressed (`ws_why` / `shop_why`) and the answer after it is pressed is shown in words.
- End screen (`BEndScreen`): won / lost (boss, cell, hq) headline on a manila folder placeholder (ART: D1 file-folder
  memo), facts: seed, corp, moves, refused moves, restarts, fights, sites claimed + names, hacks, HQ integrity, raids by
  outcome, HQ damage, Heat, operatives lost, crew left; seed box, NEW CAMPAIGN, SAME SEED AGAIN, MAIN MENU.
- Menu (`BMenuScreen`): seed shown, NEW CAMPAIGN, RESTART THE CAMPAIGN (same seed), RESTART THIS FIGHT / RAID (only
  inside one), SAVE, LOAD (refusals in BCampaignSave's words: older / newer / foreign / broken / no longer replays; no
  save found), RESUME, QUIT.
- Tests: `test_s8b_hq_flow`, `test_s8b_end_flow`, `test_s8b_menu_flow` (fast tier).

## Missing rule APIs (not added, per the brief)
1. **Manual weapon merges between raids:** the campaign has no HQ merge move; merges exist only inside raid planning
   (`RaidPlan` merge on `BRaidState`). The HQ shows each operative's carried weapons (starters + `keep`) read only.
2. **`recruit_why(cls)`:** no pure query for a recruit; the HQ pre-checks credits against `recruit_cost()` for the red
   state and shows the rules' answer after the press.

## Open
- Strings: the new tr / TextDb.mark literals are picked up by `tools/export_text.gd` (checked: a re-export lists them).
  `strings.csv` is NOT committed here: at base 2f0316ad it was already ~860 rows behind the code, so a re-export adds
  944 rows, most of them not S8b's and sure to clash with S8a. Re-export once after S8a and S8b are merged.
- Captures: `D:/rc_tmp/port_b/s8b/s8b_contact_sheet.png` (HQ on the map and after a raid, menu at the title and in a
  fight, end won and lost; 1280 x 720, run_windowed). The capture scene was a temporary file, not committed
  (`D:/rc_tmp/port_b/s8b/cap/s8b_capture.gd`).
- Art: the HQ place, the dossier folder (ART CALL 47 D1) and the menu are placeholders in style-guide tokens.
