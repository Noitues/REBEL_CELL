# STATE — screens (Campaign B port, slice S8a: screens part 1) — 2026-11-15

| | |
|---|---|
| Session | S8a fix-visual agent, Opus |
| Branch / commit | port-b/s8a from port-campaign-b a9c9ef2b (sha in the RESULT; not pushed) |
| Reason | context at the 60 % mark: HANDOFF with the street rebuild on art's seams left (see Next) |

## Done (S8a)
- `scenes/b/b_game.tscn` + `scripts/ui/b/`: BGame (root, session owner, refusal line, menu SAVE / LOAD / RESTART FIGHT /
  LOG [F2] / MENU, dev move line), BView (base: `signal intent(move)`, `refresh(gs)`, placeholder palette, red-reason
  move buttons), views: title, ops (class pick), map, street, fight, offer (reward / MAINFRAME / TERMINAL), pending
  (S8b screens). BWords = every refusal / node / site word.
- TakeoverSession `target_why`, `preview_targets` (+ `test_takeover_view_api`).
- Flow: `tests/integration/test_b_screens_flow.gd`, driver `tests/helpers/b_flow_driver.gd` (forecast-greedy bot).
- Captures: `tools/b_capture/b_capture.tscn` (run through `tools/run_windowed.py ... -- res://tools/b_capture/b_capture.tscn
  -- --out=<dir> --seed=7`); sheet `D:/rc_tmp/port_b/s8a/s8a_contact_sheet.jpg`.

## Pattern for S8b
- A screen = `extends BView` in `scripts/ui/b/`, mapped from its `BCampaignState.SCREEN_*` in `BGame.VIEWS`; it builds in
  `_rebuild()` from `gs`, emits move ids only; refusals come back worded by BWords (add codes there, re-export text).
- Flow test: drive through the view (button meta `move`, view input methods), never `gs.move` directly.

## Left / known
- Raid (brief / raid / after), recruit, HQ workshop, end screens: S8b (pending view now).
- Fight: corp wall bars and the player's walls are not drawn; dir cards use SPIN +1 / -1 buttons; Tab cycling of legal
  wedges not built; no motion (sticker peel / slap / dissolve) — art / motion pass.
- Map: the 3D city takes a few seconds to appear on first open (bake); placeholder site boxes.
- Main scene still the old title (project.godot is not ours to touch); S10 swaps it.

## Next (resume here)
1. port-campaign-b 2e5e40c2 (art's staged street, route-click fix, raid-zoom) is MERGED into port-b/s8a and imported.
   Rebuild `scripts/ui/b/b_street_view.gd` on that branch's seams instead of the placeholder room web: read
   `scripts/city3d/city_zoom_*.gd` (stage, street, plan, rules, target) and `scripts/ui/street_route_view.gd` with
   `python tools/batch/context_slice.py --deps`; keep the view contract (`next_ids()`, `click_room(id)` -> `go:ID`,
   hover = next room only) so `test_b_screens_flow` stays green. Binding (art A-127 zoom-window note): the staged
   segment grows with a pitch of 2 lots or less (16 lots for an 8-layer street, 20 for a 10-layer HQ street); only the
   current room and its options count toward the 6-room limit.
2. Re-capture (`tools/b_capture/b_capture.tscn` via run_windowed) and rebuild the contact sheet.
3. S8b screens are built in parallel as standalone scenes: mount them with `BGame.mount_screen(screen, PackedScene)`
   (contract setup(session) + intent(move), closed(), new_campaign(seed); test
   `test_s8b_mount_point_takes_a_standalone_screen`). Do not build them here.
