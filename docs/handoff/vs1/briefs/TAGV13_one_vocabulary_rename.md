# TAGV13: one tag vocabulary (tag template v1.3) on game-v2

Designer ruling 12-06 "7A": one vocabulary in both modes, raids included. Go-ahead for this drop 12-07: "Yes, run it".
Source of truth (read with `git show`, never check out): `claude/tag-template-9cb5a5` @ 6670c4457:
`docs/design/power_template/TAG_TEMPLATE.md` (family table), `ADDENDUM_v1_1` section 7,
`docs/design/power_template/data/tag_template.json` (each family carries `was`: the old word).

## The change (names only; behavior identical)
- GUARD -> REFLECT, CORRODE -> VIRUS, HUNT -> MARK, FUSE -> DELAY
- STEER -> AIM, SURGE -> HOT, MOMENTUM -> FOLLOW-UP, RIG -> REWIRE
- FLOW and INTEL become the ENERGY and DRAW pools (follow the template for how a pool differs from a family; if the
  page has no pool concept, rename the tag and flag it, do not invent a mechanic)
- HAYWIRE and DRAIN are added as tag words with no cards yet (data rows only, flagged as empty)
- Raid FACES stay unchanged. Raid tags that share a family word do change (one vocabulary).
- Follow the template's ids exactly (for example how FOLLOW-UP is spelled as an id); do not guess.

## Where
Old words appear in 114 files under `tools/proto_web`: the page `campaign_auto.html`, `export/data/*.json`
(tags.json first), `export/*.js`, `balance/`, `ops/`, `golden_sources/`, and the four replay sets
(`export/data/golden/{fights,campaigns,campaigns_layout,campaigns_gap0}`, `export/golden_port`).
Careful: several old words are also ordinary words or other ids (GUARD as a wedge / card name, RIG, FLOW, SURGE,
INTEL as a resource, STEER). Rename the TAG, not every string that matches. The 12-06 sheet says "GUARD on the guard
card": a card or wedge named GUARD keeps its name. List every place you chose NOT to rename.

## Required
1. `export/data/tags.json` gains a `legacy_map` (old word -> new id) so the port can read old saves and old goldens.
2. Regenerate the export and all four replay sets. Step counts must be unchanged (main 127 files / 24195 steps,
   layout 7 / 29110, gap0 7 / 23375, golden_port 107 / 14811) and every numeric / state field identical; the ONLY
   diffs allowed in goldens are the renamed words. Prove it: a script that maps old words to new in the old goldens
   and compares byte for byte with the new ones; report any file that differs otherwise.
3. Page version bumps (v80-1). No lever: this is a rename, not a rule.
4. All fixtures that passed on base still pass (boss4 needs `B4_SNAP=D:/rc_tmp/boss4/snap.json B4_SKIP_SEARCH=1`;
   raid, raid_plan, route are red on base and are not yours).

## Done when
- `D:/rc_tmp/tagv13/full.patch` applies clean on base with `git apply --check --index`.
- The four replay sets replay with 0 mismatches; the byte-compare of item 2 is clean or every exception is listed.
- A table old word -> new id -> count of places renamed -> places deliberately left.

## Stop when
3 h, or the byte-compare shows a behavior change you cannot explain: stop and report HANDOFF with what is left.
Do not commit, do not push; hand back the patch.
