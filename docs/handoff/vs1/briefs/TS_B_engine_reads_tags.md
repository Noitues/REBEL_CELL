# TS-B: the engine reads tags, not names (drop B)

Browser prototype task (NOT Godot). Page v59-2 -> `v60-1`. Read `docs/design/v2/TAG_SCHEMA_PLAN.md` ("Drop B",
"Port answers"), `tools/proto_web/export/README.md` section "TS-A", `tools/proto_web/export/tags_derive.js`,
`docs/design/v2/TAG_CENSUS.md` and `docs/handoff/vs1/briefs/COMMON.md`. Template for reference only:
`git show claude/tag-template-9cb5a5:docs/design/power_template/TAG_TEMPLATE.md` (principle 2: "payoffs name a tag,
not a card"; section 2E "Delayed charges on both sides"). Budget: 150 minutes wall. No tuning, no new content.

## 1. Inventory first (write it before changing anything)
`docs/design/v2/TAG_READS.md`: every place the page decides something by a NAME of another object: card or unique
names in payoffs and partner lists, weapon type names in trait synergies and mods, role names in raid counters and
doctrine rolls, status names where the template has a state, bot valuations keyed by names. One row each: where
(function), what it reads today, the tag read that replaces it (`family`, `damage_tags`, `fire_pattern`, `card_kind`,
`keywords`, `state_id`, `body` / behavior), and whether the tag read selects exactly the same set of objects today
(SAME) or a different set (DIFF: list the objects that enter or leave).

## 2. One source for the tags
The derivation tables of `tags_derive.js` that the engine now needs (fight tag -> family, raid role -> family,
weapon type -> fire_pattern / damage_tags, status -> state_id) move into the page as plain data tables; the exporter
reads them from the page so the export and the engine cannot disagree. The exported data must come out byte-identical
to HEAD for every file except `levers.json`, `export_info.json` and files a lever legitimately changes (say which).

## 3. Lever `tagHooks` (CL, 1; 0 = name reads, v59-2 exactly)
At 1, every SAME row of the inventory reads the tag. DIFF rows stay on the name read at both lever values and are
listed in the report for a ruling: do not switch them. Partner lists stay as hint text for the player and the bots.

## 4. Lever `chargeState` (CL, 1; 0 = v59-2 exactly)
Every delayed charge the player sets (TIME BOMB, SLOW BURN and the other DELAY cards, SAPPER charges) is one state
`CHARGED` on the wedge with `turns`, `value`, `owner`, and two engine hook points `charge.set` and `charge.detonate`
(template triggers ON_CHARGE_SET / ON_DETONATE), in `ops` and ENGINE_ORDER.md. Results must not change: same damage,
same turn, same order. Corp-owned charges are not added (the Bloom boss is not built); `owner` exists so they can be.
If any card cannot be expressed without changing a result, leave it on the old path and list it.

## Checks and output
Work in your own worktree under `D:/rc_tmp/tsb` (branch `ts-b` off the base sha in the prompt); do not commit, do not
switch the game-v2 worktree's branch; `git add -N` new files; `git diff HEAD --binary > D:/rc_tmp/tsb/full.patch`.
Target: NO golden changes at the new defaults (both levers are meant to be result-neutral). `replay_golden.js`
0 mismatches on main, `data/golden/campaigns_layout`, `data/golden/campaigns_gap0` (`RC_LEVERS_CL='{gap1129:0}'`) and
`golden_port` (README env line; add `tagHooks:0,chargeState:0` to it), run at the defaults AND again with
`RC_LEVERS_CL` forcing `tagHooks:0,chargeState:0` on the main set. If a golden would have to change, stop on that
item, keep it on the old path, and report it. `cell_fuzz.js 10 300`, `wheel_fuzz.js 10 300` clean; `tag_check.js`
exit 0; `sequence_check.json` violations 0. Also fix the leftover from V59b: the fight-screen hint text shows the
turn-1 counter including `t2Ctr`; it must show the real turn-1 value (text only, exact forecast rule).
Export README "TS-B" section; ENGINE_ORDER.md section V.

## Report (under 40 lines)
Inventory counts (SAME / DIFF), every DIFF row with the objects that would enter or leave, cards left off the
CHARGED state and why, levers, replay counts at both lever settings, files whose export bytes changed, patch path,
not done.
