# PZ2D: real-street netrun: rows band, overview markers, tower dim, perf (designer answers 2026-11-28 on PZ2C)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md and rules.md
Record: DECISIONS "2026-11-28 Designer answers on the PZ2C sheet" (1A, 2A, 3A "but not too much", 4A), "PZ2C", "PZ2B",
"2026-11-28 Designer: the netrun is the final stretch of real street before the target". State: docs/handoff/STATE_city_pz2.md.
Branch port-b/pz2a at 589863930, merged onto the current port-campaign-b (sha in the prompt).

Owns: room placement on the final stretch (rows band; legacy goldens under proto_replay), CityNetrunLot / framing, the overview room
      markers, a tower dim pass, the lot build (perf), tests, goldens, captures.
Not:  the final look match to the plate (goes to art-pass after this), PCN1 cine beats, combat.

Items
1. (1A) A column's rooms sit within a band of storeys near the street (config, default: street level up to N storeys) plus at most one
   underground level; row order kept (PNB1 non-crossing on 240 seeds). Focus framing: the focus room is at least the plate's room size
   (>= 120 px wide at 1080p) on every seed of a 30-seed sample; report min / median.
2. (2A) Overview: each room carries a readable marker (a small sticker / pen box sized for the overview, not scaled with the room), so all
   columns read even when rooms are ~40 px.
3. (3A, light) Towers above the band: a mild darken / desaturate (config, default about 20-30 %) so the rooms lead; the city must still
   read as the city. Side-by-side before / after.
4. Perf: jack-in to settled within base + 10 % (now +13 %): merge window panes per material, or similar; fix the ~100-300 instance-buffer
   errors per run; BStreetMotion must not move the camera under the lot.
5. Flag zr_pz2_on stays off by default; goldens, jump starts, bots green.
DECISIONS entry "PZ2D".

Checks: QUICK=1 commits + run_tests --select over test_pz2a_lot, test_pz2b_final_stretch, test_pz2c_lot_framing and every test you touch
plus test_pz1_zoom, test_pcn1_jack, test_js1_jump_starts, test_street_golden, test_campaign_golden, test_plu1_room_life,
test_city_zoom_rules, test_b_street_run_side; no full suite. One windowed Godot at a time (wait for art-pass's with tools/dev/wait_for.py,
cap 20 min); perf_flow_probe --pz2 on vs off on a quiet machine.
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/pz2d/pz2d_sheet.png on seeds 7, 11, 5: plate | overview with markers | focus cols 1-2 |
focus cols 3-4 | tower dim off vs on (one seed); commit(s) on port-b/pz2a.
Stop when: 3 h or low context -> commit, STATE, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
