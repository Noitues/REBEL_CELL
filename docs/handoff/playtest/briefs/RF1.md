# RF1: fast-tier reds on port-campaign-b (17 scripts, each fails alone)

Rules: docs/process/agent_rules/common.md, then rules.md (rule reds) and screens.md (view reds)
Base: port-campaign-b (sha in the launch prompt; includes SY17). Branch port-b/rf1.
Found: `python tools/run_tests.py -j 3 --tier fast` at 02e79c137, log D:/rc_tmp/tmp/fast_1201 and the run output
the coordinator quotes below. The diff-selected precommits of the last syncs never selected these.
Owns: the failing tests and the code they point at. Not: generated content (fix through import_b / the export),
the prototype, art kit look values without evidence (see group C).

First re-run the 17 on the launch sha (some may be fixed by SY17). Then per group find the commit that turned each red
(`git log` on the test + the code it reads; candidates: SY12..SY17 syncs, PT5a, PK1, PT5b, art/ptt8, earlier art merges).
A. Rules / golden reds (sync fallout):
   - test_takeover_setup (2): cfg.hpBonus 32 != 24 etc. vs the page goldens.
   - test_prp1_pointer_empower golden digest; test_prs1_start_reward_bots start pick golden.
   - test_sy12_gap1129 "row 4 unchanged" 16 != 5 (V59a tier 2 levers).
   - test_raid_locker: Nil 'keep' access.
   - test_proto_rng: a stream sample count 13 != 11.
   Fix the code if the port diverged from the page; re-pin a golden / digest only when the change is a meant sync change,
   naming the sync in the test comment and in DECISIONS.
B. View reds: test_phb4_dock_tabs (a CloseSticker sits above the tab dock: PT5a close sticker on ARCHIVE / ROSTER) and
   test_pna1_notebooks (roster book open / back). Keep the PT5a close control; fix layering / the flow so both hold.
C. City reds: test_city_house (roof rim 0.08 vs 0; A-222 rims OFF), test_city_look_a208 (4 pinned recipe values),
   test_city_shape_kit, test_facade_rules, test_city_pg2 (hash), test_city_underground, test_s8r_rooms_real_storeys (2),
   test_critic_raid_r5 (shader sampler error), test_no_bare_id_sort (bare sort in scripts/city3d/city_prism_grid.gd and one
   more). If an approved art merge changed a value on purpose (its DECISIONS / A-NNN entry says so), re-pin the test to it
   and cite the entry; if not, restore the approved value. Bare sorts: use IdSort. Simplest fix wins (designer:
   "don't overthink minor reds").
Done when: the fast tier is green on your branch (`python tools/run_tests.py -j 3 --tier fast --out D:/rc_tmp/tmp/rf1`),
and `check.py pre --base <launch sha>` is green.
Stop when: 2 h or 150k context -> HANDOFF with what is left, per group.
Report: the RESULT block of common.md, <= 15 lines, with the red-turning commit per group.
