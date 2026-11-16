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

## S8a2 (2026-11-16, branch port-b/s8a2)
- Street on art's staged street: `b_street_view.gd` hosts `StreetCity` (CityView3D, zoom rules + layers on) under the
  street camera of `BStreetStage` (pure: pitch 2 lots, segment 16 / 20 lots, 3.5-layer window, counted rooms = current +
  options, ring states); `RoomWeb` draws placeholder rooms + links + legend + `WholeStreet`. Contract unchanged
  (`next_ids()`, `click_room(id)`, `set_hover(id)`, `room_rect(id)`, `city_built()`). Test `test_b_street_stage`.
- Fight: Tab / Shift+Tab `cycle_hover`, Enter plays at the hover (wall bars are art's Deface look, merged).
- S8b mounted: end screen via `mounts`, HQ overlay `BGame.open_hq` (map button `OpenHq`), menu overlay `BGame.open_menu`
  (top bar MENU). BHqWhy.text delegates to BWords.why (one wording).
- Captures wait (capped) for the map's and the street's 3D city.

## Next (resume here)
1. Room art on the staged street (art: room interiors / die-cut stickers per kind) replaces the placeholder rooms in
   `RoomWeb`; per-street segments (a real frame per site via CityZoomFrame.best) if art wants them.
2. Motion pass: camera slide between layers, sticker peel / slap on the fight.
3. Raid screens (brief / raid / aftermath) still show the pending view; mount them like the end screen when built.

## Orphans (S8a2, coordinator ask)
- Every S8a view rebuild queue_free'd its children; a run of moves without a frame (flow tests, a replayed save) left
  them all as orphans (162k in the seeded flow test after the Deface merge). Now `BView.bury` parks removed nodes and
  `BGame.apply_intent` / `new_campaign` free them (`BView.free_buried`) before the next move: 49 orphans in that test,
  0 in test_takeover_view_api. test_b_screens_flow is still slow (337 s, 204 s of it the seeded campaign): it was
  ~100 s on port-b/s8a2 before the Deface merge, so the fight view's rebuild cost is in art's share.
