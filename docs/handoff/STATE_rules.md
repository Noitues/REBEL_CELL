# STATE_rules: S0b / S0b2 export gaps (branch port-b/s0b, base port-campaign-b 9d1d0a6e)

Status: DONE (S0b2 finished the S0b work). Briefs: D:/rc_tmp/port_b/briefs/S0b_export_gaps.md, S0b2_export_gaps_finish.md.

Proven (logs in D:/rc_tmp/port_b/s0b2_*.log):
- Page changes (AM.__export hooks, __XP switch) change no behavior: replay_golden_legacy.js (old digest, 83 goldens exported at 9d1d0a6e) = 0 mismatches over 3227 steps.
- New export (digest with player_walls, last_fight, aftermath, chains): replay_golden.js 99 files / 15741 steps / 0 mismatches. Two export runs byte-identical (136 data files).
- Coverage: 349 fight tags, 349 covered (12 scripted fights in golden_sources/scripted_fights.json); 86 raid tags covered.
- RNG audit over 3 bot campaigns (602k draws): one stream beyond the ten, the raid doctrine pick (doctrineOf, seed raidSeed^0x3C6EF372); rng.json now has 11 streams, draw_order, audit.

Regenerate: see tools/proto_web/export/README.md. Prototype notes for the port: see the RESULT of S0b2.
