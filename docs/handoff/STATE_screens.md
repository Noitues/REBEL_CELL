# STATE — screens (Campaign B port, slice S8a: screens part 1) — 2026-11-15

| | |
|---|---|
| Session | S8a fix-visual agent, Opus |
| Branch / commit | port-b/s8a from port-campaign-b a9c9ef2b (sha in the RESULT; not pushed) |
| Reason | slice done (see RESULT); this file is the pattern note for S8b |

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
- Street: placeholder room web until `art/netrun-zoom-port` lands (seams: `RoomWeb`, `room_rect(id)`, `go:ID`).
- Map: the 3D city takes a few seconds to appear on first open (bake); placeholder site boxes.
- Main scene still the old title (project.godot is not ours to touch); S10 swaps it.
