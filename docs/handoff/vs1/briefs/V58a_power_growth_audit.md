# V58a: power growth audit (designer K5 / T1, 2026-11-30)

Browser prototype data task (NOT Godot, no page rule change). Read `docs/handoff/vs1/briefs/COMMON.md` "Data" and
"Rules", and the designer's words in `docs/DECISIONS.md` (last section, K5, T1, T3, T4, K2). Source of truth for the
numbers: the export JSON under `tools/proto_web/export/data/` (cards, talents, talent wheel, implants, doctrine, bench
talents, weapons, operative classes) and, where a field is missing there, `tools/proto_web/campaign_auto.html` v57-1.
Budget: 60 minutes wall. Output is one document; no balance change, no new content.

## Designer's ask (verbatim)
"Can we also do a general power growth synergy evaluation and report on it. I want to review what each tag does, how it
interacts with other tags, how many elements utilize each tag, and where any gaps in those numbers exist."
"We need to find a clear identity for each power growth object, the bounds they should live in, and then revisit the
built pieces of all of them to ensure they meet that criteria. ... Major's are Multipliers and Minors are additions to
whatever the core talent is. Or we can have talents be big (major) and little (minor) rule breakers or changers."
"The bench effects need to be small 5-10% power gains vs the 50-100% power gains for active effect."

## Write `docs/design/v2/POWER_GROWTH_AUDIT.md`
Plain words, US English, tables not prose, every id shown with its player-facing name. Sections:
1. **Tags.** One row per tag (fight tags and raid tags separately): what it does in one line | count of cards |
   talents (signature / major / minor) | implants | doctrine | bench | weapons that use it | total. Counted by a
   committed script `tools/proto_web/balance/tag_census.js` (node, reads the export data, prints the table as
   markdown) so the table can be re-run.
2. **Tag x tag interactions.** A matrix: cell = number of elements that name both tags (or whose effect reads the
   other tag's state), with the 1-3 strongest named. Mark empty pairs.
3. **Gaps.** Tags with fewer than 3 elements in an object type; tags with no payoff (setup only) or no setup (payoff
   only); object types a tag never reaches; builds with no capstone. Ranked list, most useful to fill first.
4. **Object types.** One row each for card, signature talent, major talent, minor talent, implant, doctrine sticker,
   bench talent, weapon, weapon merge: identity today (one line) | measured size of effect today (min / median / max,
   as % of a reference operative's or deck's output where it can be computed from the numbers; say "not computable"
   otherwise) | how many a run sees (offers and owned at campaign end, from `balance/BASELINE.md` or `cover.js`
   output) | proposed bound.
5. **The two talent framings**, each applied to all current talents: (A) majors multiply, minors add; (B) majors are
   big rule breakers, minors small ones. For each: which current talents already fit, which would change and how
   (one line each), count of rewrites. No recommendation beyond a one-line "cheaper to reach" note.
6. **Outliers against the designer's bounds**: bench effects outside 5-10 %, active effects outside 50-100 %,
   implants per operative lifetime against 6-10 and per netrun against 1-3 (measured from bot runs on file).

## Done when
The document exists with all six sections filled from data (no "TBD"), `node tools/proto_web/balance/tag_census.js`
reproduces section 1, both committed (QUICK=1). No other file changes.

## Report (under 25 lines)
Tag count, the five largest gaps, the three worst outliers, which framing needs fewer rewrites, commits, what could
not be computed.
