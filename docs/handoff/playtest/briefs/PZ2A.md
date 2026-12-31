# PZ2A: quick result: the netrun lot built into the real city (PZ2 slices S0-S2 + a first look pass)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Record: docs/handoff/playtest/briefs/PZ2_PLAN.md (option c, slices S0-S8); DECISIONS "2026-11-28 Designer review of the PZ1 zoom" item 1
and "2026-11-28 Designer answers: cell-wide layers, ARCHIVE access, PZ2 direction" (quick results first; the polish LOD is one more layer
of the procedural LOD shown only past a zoom level; camera, framing, color, detail and polish follow today's diorama look).
Base: port-campaign-b (sha in the prompt).

Owns: new NetrunLotFrame / NetrunLotSlice / CityNetrunLot (scripts/city3d), the prism-hide bit, a capture tool, tests; read-only use
      of netrun_module_kit / netrun_diorama_bridge / b_street_stage.
Not:  the game path (flag zr_pz2_on stays false), PCN1 / PZ1 beats, pen / stickers, wall dissolve (later slices).

Items
1. S0: NetrunLotFrame (stage metres <-> world BU at the run's first lot; head / look axes; 1 BU = 1.667 m). Round-trip test; room
   centres within 0.1 m of their slice rects.
2. S1: NetrunLotSlice.from_run builds the bridge input from the REAL frontage prisms (front_edge, footprint, height) and the run's rooms
   (plate_room / under_slot), then reuses the bridge's dress / strata / lane passes. Every room inside a slice building or the under
   band; PNB1 non-crossing order holds; PLU1 census green; 240 seeds.
3. S2: CityNetrunLot puts that content into the city world under the frame; the replaced frontage prisms hidden by a per-instance bit
   (no chunk rebuild). The kit appears only past the NETRUN zoom band (the "one more LOD layer" ruling): a band-weight fade.
4. First look pass (enough to judge): park the city camera with the diorama's framing (its near-elevation, the plate's composition);
   bring the diorama's key light / room lights / glow / exposure for that band as a band-eased environment profile. No wall dissolve,
   no pen yet.
5. Perf note: perf_flow_probe street_idle and street_settle with the flag on vs off (no target yet; report).
DECISIONS entry "PZ2A".

Checks: QUICK=1 commits + run_tests --select over every test you add plus test_pz1_zoom, test_pcn1_jack, test_netrun_diorama_bridge,
test_plu1_room_life, test_pnb1 / street tests you touch, test_city_zoom_rules; no full suite. Captures via run_windowed, one windowed
Godot at a time (wait for art-pass's with tools/dev/wait_for.py, cap 20 min).
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/pz2a/pz2a_sheet.png on two seeds: (left) today's plate, (middle) the parked city with the
flag off, (right) the parked city with the lot built in, same framing; plus a 6-frame strip of the camera crossing the band where the
kit fades in. Commit(s) on port-b/pz2a.
Stop when: 3 h or low context -> commit, STATE docs/handoff/STATE_city_pz2.md, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
