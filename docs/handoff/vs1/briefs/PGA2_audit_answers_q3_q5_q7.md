# PGA2: Power Growth Audit v2 answers Q3, Q5, Q7 (prototype first)

Browser prototype task (NOT Godot). The designer answered the audit's questions on 2026-12-02 (this repo's
`docs/DECISIONS.md`, entry "Power Growth Audit v2 answers"). The audit lives on the port branch; read it from git,
do not check that branch out: `git show 2f80e6784:docs/design/power_template/POWER_GROWTH_AUDIT_v2.md` (sections 0,
3 and 4) and `git show 2f80e6784:docs/design/power_template/AUDIT_v2_OBJECTS.md` (the per-object proposals; grep the
object ids below). Also `docs/handoff/vs1/briefs/COMMON.md`, export README "G2" to "G4" (implants are NETRUN only,
carried by one operative), `tools/proto_web/export/ENGINE_ORDER.md`, `docs/design/v2/TAG_READS.md`.
Budget: 210 minutes wall. Page version: next after the base. NO win-rate benches (B6). A replay set takes about
4 minutes, the export about 12: full export ONCE at the end, strictly ONE node process at a time. This checkout is
CRLF: run the export on an LF copy (`HTML=D:/rc_tmp/pga2/page_lf.html node tools/proto_web/export/export_proto.js`).

NOT in this drop (designer: "I want to review, so no action here yet"): Q1 (the 9 majors vs the signature) and Q2
(the minors W_RIG / W_TRIGGER / W_RELAY). Do not touch them. Q4 B and Q6 A mean no new signatures and no new weapons.

## Part A (Q7 A): remove the rejected scaffolding. No lever; must be invisible
Designer: "I don't want that anywhere." Delete the code and data behind `talentBoth` (C2 netrun faces), `gapC1`
(C1 / C3 doctrine openings) and `implantRaid` (C4 implant raid halves): the levers, their branches, their data rows
and export fields (`*_old` fields that exist only for them included), their fixtures (`c1_fixture.js`,
`c2_fixture.js`, `c4_fixture.js`: delete, or cut down to what still tests live rules; say which), and the three
names from every env line (`golden_port` README, export README, golden sources / headers). All three are 0
everywhere today, so EVERY golden must replay with 0 mismatches and no golden body may change (headers lose the
three keys only). List what was removed (lines, rows, fields). If a piece turns out to be shared with a live rule,
keep that piece and say so.

## Part B (Q5 A): the 9 name reads become tag reads. No lever; must be invisible
"Combos key on tags, not names." TWIN, U_KEY, BACKDOOR, GYROSTAB, LONGNUDGE, SNAPNUDGE, ROOTACCESS, SNARE, and
SHAPED / CLUSTERPACK (by a new AREA keyword on every area payload) stop reading card or object NAMES and read a tag
instead, as the audit's object rows propose. The tag sets must select exactly the objects the name lists select
today (prove it per object: old set = new set), so no golden changes. AREA joins the vocabulary and the tag export;
`TAG_READS.md` rows updated; `tag_reads_check.js` must fail if a name read comes back for these nine.

## Part C (Q3 A): six opening-bonus implants become one trigger each, lever `implTrig2` (CL, 1; 0 = the base page)
CORTEX, PLATED, EMITTER, THORNCOAT, DEEPWELL, DOSSIERCHIP stop granting a status at fight start; each gets ONE
trigger, as the audit's object rows propose. Ruled shapes: PLATED reaches the bench ("when a bench assist is used,
PLATING 1": the vocabulary's ON_ASSIST_USED becomes a NETRUN trigger) and DEEPWELL the street ("skip a reward, next
fight +2 energy": needs a street trigger, name it per the audit). IRONHIDE and HAIRTRIGGER stay as they are.
Each trigger: deterministic, exact forecast (preview = result), fires only while its carrier is the runner (G2
rule), numbers as levers beside the old bonus's value, rows tagged `new_1201`, old text kept in `text_old`. Where an
audit proposal cannot be built from existing rules, build the nearest thing and mark the reading "mine".

## Checks and output
Own worktree under `D:/rc_tmp/pga2` (branch `pga2` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/pga2/full.patch`. Goldens: campaign sets pinned `implTrig2: 0` in sources
AND generated files; `golden_port` and export README env lines gain `implTrig2:0` and lose the three removed names.
`replay_golden.js` 0 mismatches on all four sets (main is 118 files / 23396 steps); the previous commit's goldens
replay clean with `RC_LEVERS_CL='{implTrig2:0}'`; both fuzzers (`G3=1`, 10 x 300) clean with the lever on; EVERY
remaining fixture re-run after your last edit and exits 0 (known reds on the base, not yours: raid, raid_plan,
route); `sequence_check.json` violations 0; `tag_check.js` and `tag_reads_check.js` ok.
New `pga2_fixture.js`: with `implTrig2` 0 the page equals the base page on 60 seeded fights and 2 bot campaigns
(parts A and B are invisible); grep-proof that the three lever names are gone from the page and export; per name
read, old set = new set; each of the six implants: no status at fight start, the trigger fires exactly when its
line says and not otherwise, preview = result, only when its carrier runs; PLATED on an assist; DEEPWELL on a
skipped reward (and not on a taken one); save / load between trigger and payoff; determinism.
Docs: export README "PGA2", ENGINE_ORDER.md section AO, VS1_NEW_TONIGHT.md section "PGA2" (six rows: id | old |
new trigger | reading to confirm), `TAG_CENSUS.md` regenerated, TAG_READS rows.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 35 lines)
Part A: what was removed, anything kept and why. Part B: nine rows (object, tag read, set equal yes / no). Part C:
six rows (old bonus, new trigger, numbers). Readings to confirm; replay counts; patch path; not done.
