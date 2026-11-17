# STATE — screens (Campaign B port, SC2: the five raid moments from art's B-107 raid plates) — 2026-11-17

| | |
|---|---|
| Session | SC2 fix-visual agent, Opus |
| Branch | port-b/sc2 from port-campaign-b be3afe7fb (not pushed) |
| Plates | art `docs/concepts/screens_b107/raid/raid_a..f*.png`, `raid_marks.png`, `stop_banner.png`, NOTES section 1 |

## Done (SC2)
- `scripts/ui/raid/b_raid_moments.gd` (BRaidMoments, layer `RaidMoments` over the raid view, rebuilt with it; reads
  `BRaidView.moments_data()` only): `StopBanner` (STOP n/m + `Stop_<id>` chips cur / next / end / fell / held, the
  route's words as tooltip), `Verdicts` (rules' round forecast: HOLDS / FALLS > next xN, `HqCrewOnly`, `HqForecast` "HQ
  safe" / "HQ -n", `Carried`), `HqTape` + Heat / credits chips, `RaidIncoming`, `SiteFell`, `HqStop`, `HqIn` (one -1 per
  unit in, last tick of an HQ-stop round), `ResultHeld` + `RouteCalledOff`, `TargetAcquired` (corp ink) + `Lost_<id>`,
  `ResultChips` (HQ -n, +n cr, HEAT a > b), `RoundBar` in playback (TickLabel ROUND n/m, TickBar, TickPrev / TickPlay 1x /
  TickFast 2x / TickNext / TickEnd; `BRaidView.round_bar(id)`).
- `b_raid_view.gd`: FIELD SUPPLY / RESUPPLY as glass with offer tiles (`SupplyTiles`, tiles carry meta move, refusals
  dim + red short word + sentence tooltip), brief "TO FIELD SUPPLY" / later stop "TO THE STOP", sticker primary button,
  no step panel in playback, the aftermath report (`FactsPanel`, art's seam) in the right column.
- `b_raid_board.gd`: v50 REPLACE SUPPORT tile (amber, ink edge, chip on every supporter slot the held weapon may take;
  hover: dashed amber pop-back arrow to the supporter's post).
- Names: FIELD SUPPLY (strings, BWords refusal, NAME_MAP row, `test_names_pass` SC2 test). City armory words unchanged.
- Tests: `tests/integration/test_sc2_raid_moments.gd` (fast); `test_b_raid_flow` looks for `StopBanner`.
- Captures: `tools/b_capture/b_sc2_capture.tscn` (windowed), sheets `D:/rc_tmp/port_b/sc2/sheet_*.jpg`.

---

# STATE — screens (Campaign B port, SC3: netrun room reward pages and the loss printout) — 2026-11-16

| | |
|---|---|
| Session | SC3 fix-visual agent, Opus |
| Branch | port-b/sc3 from port-campaign-b 443f31e8 (not pushed) |
| Plates | art A-150 (`docs/concepts/screens_b107/netrun_reward_a/b/c/d_mid/d_final.png`, `loss_printout.png`, NOTES "Plates added 2026-11-17") |

## Done (SC3b, 2026-11-17, branch port-b/sc3b from port-campaign-b be3afe7fb)
- Merged art `art/glyphs-hq` ea9337fbf (from the Godot art clone `D:/rc_art/godot_look`; not in `D:/rc_art/art-pass`).
  `BHqLook.icon`: an ink fill on a paper tile draws the silhouette alone; a light fill keeps the ink outline; both from
  a mipmapped copy (`glyph_mipmapped`; the `*.import` files are gitignored, so import flags cannot carry mipmaps).
  `test_sc1_hq_screens` asserts `missing_glyphs()` is empty.
- T11 campaign-loss dossier: `BEndScreen.is_dossier(c)` (result lost, end_kind hq) builds the folder as the plate's
  dossier: `BEndCityPhoto` (BEndSurvey subclass: the map view rendered off screen in a SubViewport, frozen to a still,
  lost sites crossed, HQ looped), FILED, sample log (ON SITE / DECEASED), memo CAMPAIGN SUMMARY (`dossier_facts`),
  HeatTrace, TARGET ACQUIRED, post-its, MAIN MENU / NEW CAMPAIGN (seed + 1). Look values: `b_end_look.tres` group
  "Dossier (T11)". Flow test `tests/unit/test_sc3b_end_dossier.gd`; capture `tools/b_capture/b_sc3b_capture.tscn`.
- A-155: reward card art field draws the fight hand's die-cut program sticker (no per-card art exists); over-cap chip
  row; the safety-net "clipping" was the SC3 capture shooting mid-typewriter (BRoomFx loss job): the capture now waits.
- A-157: STAY stands beside its station's box (left, else right), never above it.

## Done (SC3)
- `scripts/ui/b_reward/`: `BRewardScreen` (BView; BGame.VIEWS maps SCREEN_REWARD and SCREEN_EVENT to it), `BRewardCard`
  (the vinyl card tile, content text), `BLossPrintout` (the trace printout after a lost room), `BRewardLook` (tokens and
  painters art can replace). `b_offer_view.gd` keeps only the MAINFRAME shop (not this slice).
- Page kinds (`BRewardScreen.kind()`): router, elite, rack_mid, rack_final, terminal, lost. Picks are view state: a press
  selects (card lifts, lime keyline), CONTINUE / TAKE IT / GRID VIEW (Space) sends the selected picks as the session's
  moves, one input each; REROLL sends at once. `select_move(m)` selects as a press does (tests, mouse flow).
- Tests: `tests/integration/test_sc3_reward_screens.gd` (fast); `test_b_campaign_mouse` and `test_b_screens_flow` select
  the pick, then press CONTINUE.
- Captures: `tools/b_capture/b_sc3_capture.tscn` (windowed via `tools/run_windowed.py`), sheets `D:/rc_tmp/port_b/sc3/sheet_*.jpg`.

## Art seams (lane B batch 2; coordinator A-152 / A-153)
All on the shown `BRewardScreen` (`BGame.view` while the session screen is reward / event; under T2 it is built hidden
and shown when the move lands).
1. **The moment the page appears:** `signal page_shown(kind: StringName)`, once per offer, when the page is visible (built
   visible, or made visible when T2 lands). Art drives the page with `page_root()` (the page Control under the scrim) and
   `set_page_alpha(a)`. A-153: art scales the page up from the room at FIGHT -> REWARD (0.35-0.60 s); the page plays no
   entry animation of its own. Lost: `printout().set_reveal(k)` types the lines in (0 blank .. 1 all, stamp at 1) for
   T4's "bits rising from the bottom, typewritering into the page".
2. **Each reward item's screen position:** `item_rects() -> Dictionary` (global Rect2): `card:K`, `card:skip`, `imp:ID`,
   `imp:skip`, `uniq:K`, `uniq:skip`, `implant` / `upgrade2` / `heal` (TERMINAL panels), `credits_over`, `bank`, `heal`
   (rack), `continue` (the printout); landing rects `deck`, `credits`, `health`, `heat`.
   `reward_flights() -> Array[Dictionary]` (A-153): `{from: Vector2 global centre, to: "purse" | "deck"}` per reward
   being added: picked cards / unique cards / the TERMINAL upgrade -> deck; **implants -> deck** (no implant slot target
   exists on the page); over-cap / fast-win credits and a rack's bank -> purse; heals and skips get no entry.
   `signal picks_sent(moves, rects)` fires on CONTINUE just before the moves go (the page closes after the last).
   BGame's T4 (`_reward_flights`, merged A-153) asks after the last pick was applied: the page keeps what each CONTINUE
   sent (rects as they were) and answers with that once its offer is gone.
3. **Loss page typewriter:** art's `BRoomFx.loss_page` types every Label of the page on (visible_ratio), so the printout
   needs no driver; `set_reveal(k)` stays for a line-by-line type-on (the stamp lands at 1).

## Left / designer questions
See the SC3 RESULT (plate items left out).

---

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

## S8c (2026-11-16, branch port-b/s8c): the raid screen, four steps
- `scripts/ui/raid/b_raid_view.gd` `BRaidView` (extends BView) is BGame's view of SCREEN_BRIEF / SCREEN_RAID / SCREEN_AFTER.
  `step()`: brief (work order, defense slots, who fights + EVACUATE with the rules' refusal, credits to bring, DEPLOY),
  plan (shop with prices and refusals red before the press, crew with weapon tags to hold, LIFT, UNDO inside the round,
  RESTART RAID -> `BGame.restart`, SEND IT / CONTINUE), playback (the round's tick frames: < > PLAY >|, round facts,
  chains; DONE), after (facts panel `BRaidFacts.rows`, relic / talent picks, CONTINUE). Space = the pinned primary,
  Esc drops a held piece. View selections only (held piece, tick, seen round, credits to bring).
- **Placement adapter** `BRaidPlaceModel`: `pieces`, `slots(pid)` (lit while held), `targets`, `why(pid, cell)`,
  `move_for`, `lift_move`, `piece_at`, `radius`, `act_of(pid, at)` (the shot from a hovered slot: the same rules on a
  clone), `reach_cells`. v40: weapons dock (`dock:` / `undock:`), devices `dplace:` / `dpick:`, dockRule 0 places
  operatives (`place:` / `bench:`). SY4b (v42 route slots) should only touch this file.
- Stage `BRaidStage`: the raid grid laid on the 3D city round `CityConfig.views["raid"]`, CELL_LOTS lots per cell,
  camera fitted and clamped to `raid_fit_min / max`; `CityView3D` with `band_lock = RAID`, network layer hidden.
- Briefing preview: `gs.raid.make_raid()["s"]` (pure: the test checks the session digest does not change).
- Flow test `tests/integration/test_b_raid_flow.gd` (fast, 29 s, 0 orphans reported): golden seed 2 raid 1 (site) and
  raid 4 (the PURGE, a road raid on HQ; planning as the golden's bot set it, loaded at its first round so kills and
  chains happen), each loaded through the top bar's LOAD; restart raid. Checklist counts printed per raid.
- Captures: `tools/b_capture/b_raid_capture.tscn` (run_windowed, `--out=<dir>`).

### Seam nodes for art's raid look (`scripts/ui/raid/look/`)
`RaidCity` (CityView3D) + `RaidCityPicture` (its TextureRect), `RaidBoard` (BRaidBoard: `centers`, `polys`,
`cell_center(c)`, `rs`, `model`, `held`, `hover`, `ev`, `frame`; signals `cell_pressed(cell, button)`,
`hover_changed(cell)`), `WorkOrder` (BRaidWorkOrder: `rows`, `round_now`, `heat`, `target`; `rows_of(s)`),
`CrewPanel`, `StepPanel`, `RaidStrip`, `PrimaryBox` / `Primary`, `FactsPanel` / `Facts`, `Undo`, `RestartRaid`,
`TickLabel`, `TickPrev` / `TickNext` / `TickPlay` / `TickEnd`, buttons `Hold_<w|d|o>_<id>` and `Move_<move>`.
Colors: `BRaidLook` (role / class / unit colors, weapon tag) is the placeholder look art replaces.

### Missing rule APIs (not added: scripts/core is SY4's)
1. `slot_why(id, kind)` for the briefing's slot kinds: the cost check runs only on the press (the view pre-marks only
   "already that kind").
2. A named pure `brief_preview()` (the view calls `make_raid()`; pure today, proven by the digest check).
3. A raid forecast for the player is not shown (forecasts stay dev-only).

### Next
- Art's raid look on the seams; motion of the playback (units move between ticks: one jump per tick now, PLAY steps by
  `raid_move`'s duration).
- Units placed per frame cell with a small id offset; walls (`frame.walls`) and snipes not drawn yet.

## S8d (2026-11-16, branch port-b/s8d): raid polish + G3 playability
- **Launch (G3):** `tools/play_campaign_b.cmd` or `godot --path . res://scenes/b/b_game.tscn` (project.godot untouched;
  S10 swaps the main scene). How to play, keys, save / load, F2, known gaps: `docs/handoff/G3_PLAYTEST.md`.
- **Raid board:** playback draws the frame's walls (`frame.walls` hp over the round record's hp0: a bar across the
  road cell, "hp/hp0", struck when broken) and the tick's snipes (`ev.snipes`: dashed red line from the shooter unit
  to each post or DECOY hit, "-n" suppression). `BRaidLook.WALL`.
- **Raid on the city:** `BRaidStage.target_lot(cfg, plan, c, g)`: the rules' street grid ([col, row] stations, our HQ
  col 0, Corp HQ col TIERS + 1) laid from our HQ's lot to the Corp HQ's lot on the CityPlan (rows ROW_LOTS apart), the
  raid on its route's last station, moved to the nearest spot where the whole grid is on land (`on_land`). Presentation
  only (Campaign B sites have no city lots in the rules); falls back to `views["raid"]`. Cached per raid in the view.
- **HQ WORKSHOP** on the raid briefing and aftermath (`BRaidView.hq_requested` -> `BGame.open_hq`): the golden bot buys
  devices / inventory / depot / vault / weapon slots there; without it those moves had no control (13 dead ends).
- **Whole campaign by mouse:** `tests/integration/test_b_campaign_mouse.gd` (full tier, ~75 s): golden seed 2 title ->
  end screen through the on-screen controls (513 moves pressed, every fight's first move + first of each kind +
  every CONTINUE through the fight view, 2276 other fight moves straight to the session), 4 raids incl. the PURGE,
  0 dead ends, 0 orphans. The page bot's two pseudo-moves (slot kinds, raid planning) are injected.
- **Orphans:** BFightView, BHqScreen, BEndScreen and BMenuScreen bury removed nodes (`BView.bury` / `BView.clear`)
  instead of `queue_free` (30940 orphans in the campaign test before, 0 after).
- **Captures:** `tools/b_capture/b_g3_capture.tscn` (shop, raid playback with walls, HQ, menu, end won / lost) beside
  `b_capture` and `b_raid_capture`; sheet `D:/rc_tmp/port_b/s8d/g3_contact_sheet.jpg`.
- **Staged street (A-133):** b_street_view never calls `CityZoomSegment.pick_or_default` (it stages
  `BStreetStage.target_for`, the default target), so there is no per-refresh pick to cache. A per-site pick, when
  wanted, must be cached per street.
- **Left:** snipes did not occur in the captured golden raid (drawn, not yet seen in a capture); small raid grids are
  small in the raid frame (camera clamp `raid_fit_min`); art's raid look, motion of the playback.

## S8e (2026-11-16, branch port-b/s8e): v42 in the raid view, art's seam gaps (A-135), Deflect heat
- **v42:** the briefing board shows `BCampaignRaid.brief_preview()` (no make_raid in the view); every slot kind button
  carries `slot_why(id, kind)` before the press (already that kind = "now", or the credits it would cost); held street
  devices light their route slots through the adapter (weapon-held slots lit too, refused "weapon here"), a weapon is
  refused on a device's slot (`slot_piece`, the rules' sentence: `BWords.RAID_TEXT_CODES` has it now).
- **New seams (A-135 gaps, view side):**
  1. `BRaidView.crew_ids()` / `crew_id_of(op_id)`: raid op id -> campaign crew id, from the roster the rules hand over
     (`raid_crew()` order = RaidSetup's op numbering; callsign fallback). `RaidLookMarks.roster(..., crew_of)` matches by
     it (callsign only when no map is given).
  2. `WorkOrder.round_now` = the round the strip shows (playback: the round played back; plan: the round planned;
     brief: 0).
  3. Hold seam on the roster's gear tags: entries' weapons carry `pid` ("w:ID"; "" for an away operative's starters),
     `RaidCrewLook.gear_pressed(pid)` (press on a tag, `tag_at` / `tag_centre`), the skin connects it to
     `BRaidView.hold_gear(pid)` (planning only; the held one drops), as the `Hold_` buttons.
  4. `BRaidView.raid_corp()` = `BCampaignState.corp` lower case; the skin sets `corp` on RaidBoardLook,
     RaidWorkOrderLook and RaidFactsLook (`corp_id()`, falling back to `RaidLook.unit_corp`). Note: the content's corps
     are Halcyon / Meridian / Solace / Vantor / Orbis; the baked icons are halcyon / meridian / orbital / rebel / solace,
     so Vantor and Orbis fall back to Halcyon's icons (RaidVehicle.texture).
  5. `FactsPanel` meta `"facts"` = `BRaidFacts.data(after, crew)`: `result` (the make_result fields the aftermath record
     carries: killed, leaked, front, core, coreMax, rounds, tier, doctrine) plus one raw value per worded row. The raid
     state (and make_result itself) is gone at the aftermath (C.rs = null), so the record is the source.
- **Text:** the shop's lie low reads "DEFLECT HEAT" (b_map_view, b_hq_screen; ids `shop:heat` / `shopHeat` unchanged);
  strings.csv re-exported.
- **Tests:** test_b_raid_flow + `test_v42_route_slots_for_devices_and_weapons` (seed 2 raid 2 at its first round: device
  and weapon refused by each other's slot, gear-tag hold seam, crew ids) and seam asserts in the raid walks (slot_why on
  every slot button, round_now = strip round in every playback, corp, FactsPanel data).
- **Captures:** `b_raid_capture` shots 10-12 (v42 plan, device refused on a weapon's slot, weapon refused on the
  device's slot).

## RC1: the real city API for the views (designer 2026-11-16: "No staged streets ... we zoom to those exact building")
The staged-street run (A-132 / A-133 / A-141 staging, the 11-15 option 1) is withdrawn: netruns and raids use the real
lots and streets of the campaign's own city. `BCityMap` (scripts/core/b_city_map.gd; build it with
`BCitySource.map_for(c, city_seed, BCampaignSession.TIERS)`, cached per seed; design note
`docs/design/campaign_b/REAL_CITY.md`). Lots: +i east, +j south; `pos` values are lot points (CityPlan's grid).
- `site_place(id)` / `place_at(col, row)`: {key, col, row, kind (home / corp / site / junction), id, lot, cell (Rect2i),
  pos (center), door (street lot in front), bid ("i:j")}. The map view draws a site on its `cell` (our HQ and the
  Solace HQ: their HQ rects).
- `street_polyline(site_id, layers) -> PackedVector2Array`: the netrun street (lot centers, first layer first, ending at
  the site's door) for the street camera; `netrun_street` gives the lots.
- `room_lot(site_id, street: StreetState, node_id) -> {lot, cell, pos, street (the street lot in front), along (its index
  on the street), bid, building}`; `rooms(site_id, street)` gives all. The last layer's first room is the site's own
  building. The camera zooms to `cell` / `pos` (art: LOD as it zooms, the final street lighting).
- Raids (after the session wiring): `gspec.city = {origin: [i, j], cell_lots}`: raid cell (x, y) covers lots
  origin + (x, y) * cell_lots, cell_lots x cell_lots; the board is laid there (replaces `BRaidStage.target_lot`'s
  station projection in city mode).
- Session wrappers (the current netrun): `gs.room_lot(node_id)` and `gs.street_polyline()` (both empty in golden mode).
- **Drawn-building predicate (RC1b, A-142):** `BCityMap.drawn_building(cell_index) -> bool` (with
  `cell_index_at(lot)`): the cell's footprint is at least `b_city_config.room_min_lots` (1) lots and its roof as the 3D
  city draws it (`BCityMap.tops`, from `BCitySource.top_bu`: the highest extrusion top, BU) at least `room_min_bu`
  (6 BU). Every room (but the site's own building, the last room) passes it (`test_b_city_map`). Station siting does not
  use it yet.
- **City seed hand-off (RC1b):** `BCampaignState.city_seed` is the city the rules built; `BStreetView.city_seed()` /
  `BMapView.city_seed()` return it and their CityView3D is made on it (remade if the campaign changes cities).
  `CityPlan.b_campaign_seed` is still set by BGame for the other views.
- **Views (RC1b):** street: `BStreetStage.city_camera(cfg, poly, s, rooms, focus, viewport, safe, ground)` (iso pitch,
  yaw along the window's street stretch, fitted into `safe_rect()`), `city_room_rect`, `footprint`, `street_px`; the view
  exposes `cam`, `room_rect(id)`, `room_footprint(id)`, `safe_rect()`, `city_built()`. No staged target is ever set.
  **`BStreetView.zoom_to_lot(lot)` is left free for art/zoom-to-building (c35a3e9d0)**: art's zoom lands on
  `gs.room_lot(node).lot` / `.cell` and hands back to `_place()`'s framing (or replaces `cam`). Map: `CityBackdrop` is a
  CityView3D in city mode (`CityBackdropPicture` its picture), `cam`, `site_footprint(id)`, `route_lots()`; raid view
  BRIEF: `route_lots()`, `route_px`, layer `RaidRouteLine`.

## RC2: underground netrun rooms and the frame rule (designer 2026-11-16, DECISIONS "the real-city look is integrated, underground netrun rooms")
Design note and the before / after span table: `docs/design/campaign_b/REAL_CITY.md` "Underground rooms and the frame rule".
- **Rules API:** `room_lot` / `rooms` records gain `underground: bool`, `depth_bu` (below grade, BU; 0 above grade) and
  `height_bu` (the roof the 3D city draws, BU; 0 below grade); an underground room's `cell` is its footprint (1-2 lots a
  side) under open land, `bid` "u:i:j". Every node of every street on seeds 1-8 gets a room. `BCityMap.open_lot(lot)`,
  `frames(depth)` (the view's 3.5-layer frames), `frame_spans(site, street)` ({layers, above, below, span} per frame).
  Config: `b_city_config.tres` `underground_rooms`, `underground_lots`, `underground_depth_bu`, `underground_min_bu`,
  `frame_layers`, `frame_span_max_bu` (40; art picks the cap from the table), `room_search_steps` 5 -> 1.
- **View (function only):** `BStreetStage._marker_world` puts an underground room's marker halfway down its depth under
  its open lot (the camera frames it; it stays clickable through `room_rect`); `BStreetView` draws its footprint on the
  ground and a dashed shaft from the footprint to the marker; `BStreetView.is_underground(id)`.
- **Art seam:** the transparent-foreground cut over underground rooms only ("make the foreground in front of those
  sections transparent, but leave the areas without the underground solid"): read `gs.room_lot(id)` (`underground`,
  `cell`, `depth_bu`) or `BStreetView.is_underground(id)` / `room_footprint(id)`; the marker point is
  `BStreetStage._marker_world` (replace it with the room art's anchor); the shaft line in `BStreetView._draw_web` is
  placeholder. The cap `frame_span_max_bu` is data: art judges the empty area per frame and sets it.

## RC3: the netrun's straight street run, the contract art's plate view builds on (port-b/rc3)
Rules and table: `docs/design/campaign_b/REAL_CITY.md` RC3; code `scripts/core/b_street_run.gd` (BStreetRun) +
`BCityMap.street_run` / `run_of`. Art's draft as built, with A-147's amendments. `gs.street_run()` (BCampaignSession;
`{}` in golden mode or off the street) = `city.street_run(c.street.site_id, c.street)`:
- `cells`: Array[Vector2i], the run's street lots, start -> end (the end nearer the site's door); `dir`: Vector2i unit
  step along it; `frontage_side`: +1 / -1, the frontage lot of cell i is `cells[i] + frontage_side * Vector2i(-dir.y, dir.x)`.
- `frontage`: one entry per run lot in order: {lot, x_along_bu (i x lot_bu), width_bu (lot_bu), ground_z_bu (the
  building's ground, else the lot's), top_bu (drawn roof above that ground; 0 = no building), floors (roof / 1.8, at least
  1; 0 = no building), drawn, open_kind ("" | park | plaza | lawn), bid ("i:j" of the building, "" = none; extra),
  prism_key (the building's base prism key in CityModel.shared, -1 = none), base_y_bu (that prism's world y0, else
  ground_z_bu)}.
- `rooms`: one per node, by node id: {node, lot (frontage lot for a frontage room / basement / plaza; the run lot for a
  subway / utility room or a street fallback), x_along_bu (frontage axis, run index x lot_bu, underground too), place
  (frontage | underground | street = last resort, 0 on seeds 1-8 + 11), storey (frontage only, always < floors, 0 ..
  min(floors - 1, 7) from the layer index), under_kind ("" | basement | subway | utility | plaza; art maps it to a room
  kit), depth_bu, tier (-1 above grade; 0 under the road: subway / utility; 1 the lower drop: basement / plaza), cell
  (the run lot it stands by), slot_x_bu (reserved for art's slots within a tier: null)}.
- `links`: [[node, option], ...] by node id then option id. `near_side`: {lots (the non-street lots `near_side_lots` 2
  deep between camera and street), cells (Rect2i building cells on them, never a frontage building)}. `section`:
  {grade_bu (per run lot, the grade at the near curb: mean of the run lot's and its near neighbor's ground), near_lots
  (= near_side.lots)}; the view derives the cut extents. `run_id`: "i:j/dx:dy/side" (first lot, dir, side), `center_lot`:
  the run's middle lot (frame center).
- `room_lot(node)` keeps its fields (lot, cell, pos = the frontage lot / slot center, street, along, bid, building,
  underground, depth_bu, height_bu, anchor) plus place, storey, under_kind, tier, x_along_bu, run_cell, layer; the
  current street view and camera run unchanged on it (`street_polyline` is the run). View work: none in RC3 (art builds
  the plate view; the markers still sit at ROOM_LIFT_FLOORS, not at `storey`).
- Config (`b_city_config.tres`, group "The straight street run (RC3)"): straight_run, run_door_reach_lots 6,
  run_reach_steps 3, run_own_first false, run_underground_share 0.35, storey_bu 1.8, storey_max 7, under_street_depth_bu
  3.6, near_side_lots 2; frame_span_max_bu 40 -> 44.

## RC4: the netrun ends at its site; tall buildings take bottom-floor rooms (port-b/rc4)
Rules and table: `docs/design/campaign_b/REAL_CITY.md` RC4; code `scripts/core/b_street_run.gd` (`end_slot`, `own_of`,
`_end_room`, `is_tall`, `frame_bu`, `synth_web`) + `BCityMap.fronts_run` (the re-site lever, off). The RC3 contract keeps
its shape (same fields, same value sets). What changed in the values, for art's plate view:
- **The last room** (the last layer's one node, the site node) stands in the site's own building or a frontage building
  sharing a lot edge with it (a park site: also underground under its own / a neighbor's lot); the run ends there (its
  last lots, within the step reach of the last layer). The frontage side follows the site (it may hold fewer buildings
  than the other side). `room_lot(node)` carries `end` ("at" | "adjacent" | "across") on that room.
- **The HQ netrun's last room is the Solace HQ itself:** `place` frontage, `storey` 0, `lot` = the run's frontage lot
  facing the HQ grounds (within `run_end_hq_lots` 10 of the HQ rect; that lot's frontage entry is whatever stands there),
  `room_lot` `cell` = the HQ rect, `hq` true, `height_bu` 0 (the landmark is art's). Draw the HQ landmark as the room.
- **Tall buildings** (roof above `frame_span_max_bu` - 3.6 = 40.4 BU) now take rooms, on storeys 0 ..
  min(floors - 1, `tall_room_max_storey` 2) only (RC3 left them roomless). The frame rule counts such a room up to its
  storey's top (`room_lot` `frame_bu` = (storey + 1) x 1.8), not the roof: the tower runs off the top of the frame
  (designer: "just let it go off screen"). `frame_spans` reads `frame_bu`.
- Exceptions (documented, `test_b_run_end_at_site`): netruns whose site has no straight street of the walk's length
  beside it, or whose runs past the site cannot seat the fullest web; they keep RC3's pick (no `end`).
- Config (`b_city_config.tres`, group "The run ends at the site (RC4)"): run_end_at_site true, run_end_adjacent_lots 1,
  run_end_across true, run_end_hq_lots 10, run_end_across_lots 3, run_end_extend_lots 0, site_on_straight_run false,
  site_run_layers 8, tall_rooms true, tall_room_max_storey 2.

## SC1 (2026-11-16, branch port-b/sc1): the HQ workshop as three screens + STAY / GO (B-107 plates)
- `scripts/ui/b_hq/`: `BWorkshopScreen` (frame: GlassScrim over the map, HUD tape, HQ / WORKSHOP title, tabs RECRUIT /
  WEAPONS / TALENTS, ESC, door column CREW / MARKET / DEFENSE, the note line; `select_move(m)` = the click that picks what
  `m` needs), `BRecruitScreen`, `BWeaponsScreen` (STASH = the HQ station's shop, ARMORY <site> elsewhere), `BTalentsScreen`
  (HAS, LEVEL UP: PICK 1, DOSSIER per operative), `BHqLook` (placeholder tokens + class -> old-pass bust map: art seam).
- `BGame.open_workshop(tab)`; the map's doors (`DoorCrew`, `DoorMarket`, `OpenHq` = DEFENSE) replace its HQ WORKSHOP button
  and its recruit / armory / merge buttons; BHqScreen lost its recruit column. Map `AdvanceLayer`: STAY / GO stickers
  (`Move_advance_no|yes`, meta `at`), `go_why()`, keys G / S, dispatch line.
- Tests: `tests/integration/test_sc1_hq_screens.gd` (fast); test_b_campaign_mouse goes through the doors and tabs and
  asserts hires / slot buys on the workshop screens and the advance on the stickers. Captures:
  `tools/b_capture/b_sc1_capture.tscn`; sheets `D:/rc_tmp/port_b/sc1/sheet_*.jpg`.
- Designer questions: drag between slots and locker (no equip move), family filter chips, the RARE lock badge, the
  class busts (old-pass sets borrowed), what GO means beyond the station move (the rules: the operative's station).

## RC4b: sites on straight runs + stacked floors (port-b/rc4b)
Rules and table: `docs/design/campaign_b/REAL_CITY.md` RC4b. Contract shape unchanged; values, for art's plate view:
- **Stations moved** (`site_on_straight_run` true): every site building, door, netrun run and city raid cut differs from
  RC4 on most seeds (the same seed still lays the same city; saves restore it).
- **Every non-HQ netrun ends at its site** (135 / 135 on the sample, all "at"): the last room is the site's own building
  (a park site: under its own lot). The RC4 "exception" netruns (no `end`) no longer occur outside the HQ netrun.
- **Stacked floors:** a subway / utility room may be **tier 1** (`depth_bu` up to `underground_depth_bu` 9, clamped by the
  frame rule): the lower level under a street lot that also holds a tier 0 room (two rooms on one run lot, one under the
  other; 15 on the sample). A frontage building may hold two rooms of one layer on adjacent storeys (config allows it;
  none on the sample). `room_lot` carries `stacked` (+-n storeys, -1 below grade) on those rooms.
- **HQ netrun:** RC4's, unchanged (deferred to its own design pass).
- Config: site_on_straight_run true, run_stack_storeys 1, run_stack_under true, run_seat_real_web false (measured only).
