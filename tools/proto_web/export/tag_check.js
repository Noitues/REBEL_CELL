#!/usr/bin/env node
/* TS-A: tag_check. Exit non-zero on
     1. a value outside the closed vocabulary of data/tags.json (every tag field of every row),
     2. an object type carrying an axis the `carries` matrix does not give it, or missing one it must carry,
     3. a row with ops and no `hook` (or a hook word outside data/hooks.json).
   Run by export_proto.js (check(OUTS)) and alone:  node tools/proto_web/export/tag_check.js [dataDir]
   Reported, not failed (the gap drops must drive these to zero): ORPHAN tags, objects with no build, UNANSWERED enemy behaviors (balance/tag_census.js). */
"use strict";
const fs = require("fs"), path = require("path");
const TD = require("./tags_derive.js");

/* tag field -> the vocabulary list of tags.json axes it draws from ("*" scalar, "[]" array) */
const FIELD_AXIS = {
  object_type: ["object_type", "*"], scope: ["scope", "*"], rarity5: ["rarity5", "*"], grower_tier: ["tier", "*"], class: ["class", "*"], family: ["family", "[]"], card_kind: ["card_kind", "*"], keywords: ["keywords", "[]"],
  card_target: ["card_target", "*"], lifetime: ["lifetime", "*"], origin: ["origin", "*"], enters: ["enters", "*"], fire_pattern: ["fire_pattern", "[]"], damage_type: ["damage_type", "*?"], damage_tags: ["damage_tags", "[]"],
  delivery: ["delivery", "*"], range_band: ["range_band", "*"], strong_vs: ["strong_vs", "[]"], applies: ["applies", "[]"], applies_to: ["applies_to", "[]"], campaign_tag: ["campaign_tag", "*"],
  state_id: ["state_id", "*?"], state_holder: ["holder", "*"], answered_by_family: ["family", "[]"], answered_by_damage_type: ["damage_type", "[]"], answered_by_damage_tag: ["damage_tags", "[]"],
};
const TAG_FIELDS = Object.keys(FIELD_AXIS);
const MAX_ARRAY = { family: 2 };

/* row sets: [label, rows(D)] ; relics are keyed by id, assets are asset_rows, enemies are rows */
const ROWSETS = [
  ["cards.json cards", D => D["cards.json"].cards], ["junk.json junk", D => D["junk.json"].junk], ["uniques.json uniques", D => D["uniques.json"].uniques], ["implants.json implants", D => D["implants.json"].implants],
  ["weapons.json weapons", D => D["weapons.json"].weapons], ["mods.json mods", D => D["mods.json"].mods], ["devices.json devices", D => D["devices.json"].devices], ["traits.json traits", D => D["traits.json"].traits],
  ["traits.json synergies", D => D["traits.json"].synergies], ["chains.json chains", D => D["chains.json"].chains], ["talents.json talents", D => D["talents.json"].talents], ["talent_wheel.json talents", D => D["talent_wheel.json"].talents],
  ["cell_doctrine.json rows", D => D["cell_doctrine.json"].rows], ["classes.json classes", D => D["classes.json"].classes], ["campaign.json relics", D => Object.keys(D["campaign.json"].relics).sort().map(k => Object.assign({ id: k }, D["campaign.json"].relics[k]))],
  ["emplacements.json asset_rows", D => D["emplacements.json"].asset_rows], ["statuses.json statuses", D => D["statuses.json"].statuses], ["raid_counter.json counters", D => D["raid_counter.json"].counters],
];

function check(D) {
  const errors = [], warnings = [];
  const T = D["tags.json"], H = D["hooks.json"];
  if (!T || !H) return { errors: ["tags.json / hooks.json missing"], warnings };
  const vocab = ax => { const v = T.axes[ax]; return Array.isArray(v) ? v : null; };
  const checkValue = (where, field, v) => {
    const [ax, mode] = FIELD_AXIS[field]; const list = vocab(ax);
    if (!list) { errors.push(where + ": no vocabulary list for axis " + ax); return; }
    if (mode === "[]") {
      if (!Array.isArray(v)) { errors.push(where + "." + field + ": array expected, got " + JSON.stringify(v)); return; }
      for (const x of v) if (!list.includes(x)) errors.push(where + "." + field + ": value " + JSON.stringify(x) + " is not in the vocabulary " + ax);
      if (new Set(v).size !== v.length) errors.push(where + "." + field + ": duplicate values " + JSON.stringify(v));
      if (MAX_ARRAY[field] && v.length > MAX_ARRAY[field]) errors.push(where + "." + field + ": more than " + MAX_ARRAY[field] + " values " + JSON.stringify(v));
    } else {
      if (v === null && mode === "*?") return;
      if (typeof v !== "string" || !list.includes(v)) errors.push(where + "." + field + ": value " + JSON.stringify(v) + " is not in the vocabulary " + ax);
    }
  };
  /* 1 + 2: values and the carries matrix */
  let nRows = 0;
  for (const [label, get] of ROWSETS) {
    let rows; try { rows = get(D); } catch (e) { errors.push(label + ": rows missing"); continue; }
    if (!Array.isArray(rows)) { errors.push(label + ": rows missing"); continue; }
    for (const r of rows) {
      nRows++;
      const id = label + " " + (r.id != null ? r.id : r.proto_id != null ? r.proto_id : "?");
      if (label === "statuses.json statuses" || label === "raid_counter.json counters") { for (const f of TAG_FIELDS) if (f in r) checkValue(id, f, r[f]); if (label === "statuses.json statuses" && !("state_id" in r)) errors.push(id + ": state_id missing"); if (label === "statuses.json statuses" && !("state_holder" in r)) errors.push(id + ": state_holder missing"); if (label.startsWith("raid_counter")) for (const f of ["answered_by_family", "answered_by_damage_type", "answered_by_damage_tag"]) if (!(f in r)) errors.push(id + ": " + f + " missing"); continue; }
      const ot = r.object_type;
      if (!ot) { errors.push(id + ": no object_type"); continue; }
      if (!T.carries[ot]) { errors.push(id + ": object_type " + ot + " has no carries row"); continue; }
      const c = T.carries[ot], allowed = new Set([...c.must, ...c.optional, "id"]);
      checkValue(id, "object_type", ot);
      for (const f of c.must) { if (f === "id") continue; if (!(f in r)) errors.push(id + ": " + ot + " must carry " + f); }
      for (const f of TAG_FIELDS) if (f in r && !allowed.has(f)) errors.push(id + ": " + ot + " carries " + f + " which the carries matrix does not give it");
      for (const f of TAG_FIELDS) if (f in r && f !== "object_type" && !(f.startsWith("answered_by") )) checkValue(id, f, r[f]);
      if ("scope" in r && !c.scope.includes(r.scope)) errors.push(id + ": scope " + r.scope + " is not allowed for " + ot + " (" + c.scope.join(", ") + ")");
    }
  }
  /* enemies.json */
  const E = D["enemies.json"];
  if (!E || !Array.isArray(E.rows)) errors.push("enemies.json: rows missing");
  else for (const e of E.rows) {
    const w = "enemies.json " + e.id;
    if (!T.axes.enemy_body.includes(e.body)) errors.push(w + ".body: " + JSON.stringify(e.body) + " not in enemy_body");
    for (const p of Object.keys(T.axes.enemy_behavior)) if (p in e && !T.axes.enemy_behavior[p].includes(e[p])) errors.push(w + "." + p + ": " + JSON.stringify(e[p]) + " not in the " + p + " values");
    for (const f of ["armor", "shield", "hp"]) if (!Number.isInteger(e[f])) errors.push(w + "." + f + ": integer expected");
    for (const f of Object.keys(e)) if (!E.schema.includes(f)) errors.push(w + ": field " + f + " is not in the schema list");
  }
  for (const f of ["assists.json", "boss_abilities.json"]) { const X = D[f]; if (!X || !Array.isArray(X.schema) || !Array.isArray(X.rows)) errors.push(f + ": schema / rows missing"); else if (X.rows.length) for (const r of X.rows) for (const k of Object.keys(r)) if (!X.schema.includes(k)) errors.push(f + " " + r.id + ": field " + k + " not in the schema"); }
  {const X = D["boss_abilities.json"]; if (X && Array.isArray(X.rows)) for (const r of X.rows) { const w = "boss_abilities.json " + r.id;
    for (const f of ["target_state", "segment_state"]) if (r[f] !== undefined && (!Array.isArray(r[f]) || r[f].some(v => !T.axes.state_id.includes(v)))) errors.push(w + "." + f + " " + JSON.stringify(r[f]) + " not state_id words");
    if (r.punishes_family !== undefined && (!Array.isArray(r.punishes_family) || r.punishes_family.some(v => !T.axes.family.includes(v)))) errors.push(w + ".punishes_family " + JSON.stringify(r.punishes_family) + " not families");
    if (r.damage_type !== null && r.damage_type !== undefined && !T.axes.damage_type.includes(r.damage_type)) errors.push(w + ".damage_type not in damage_type");
    if (r.switched_off_by !== undefined && r.switched_off_by !== null && !/^[A-E]3$/.test(r.switched_off_by)) errors.push(w + ".switched_off_by must be a tier 3 site id");
    if (r.hook !== undefined) { const h = r.hook, tg = new Set(H.triggers.map(x => x.id)), fl = new Set(H.filters.map(x => x.id)), sc = new Set(H.scalers.map(x => x.id)), vb = new Set(H.verbs.map(x => x.id));
      if (!tg.has(h.trigger) || h.filters.some(x => !fl.has(x)) || !vb.has(h.verb) || (h.scaler !== null && !sc.has(h.scaler))) errors.push(w + ".hook not in hooks.json words " + JSON.stringify(h)); } } }
  /* 3: hooks */
  const trig = new Set(H.triggers.map(x => x.id)), fil = new Set(H.filters.map(x => x.id)), sca = new Set(H.scalers.map(x => x.id)), ver = new Set(H.verbs.map(x => x.id));
  const checkHook = (where, h) => {
    if (!h || typeof h !== "object") { errors.push(where + ": ops row without hook"); return; }
    if (!trig.has(h.trigger)) errors.push(where + ".hook.trigger " + JSON.stringify(h.trigger) + " not in hooks.json");
    if (!Array.isArray(h.filters) || h.filters.some(x => !fil.has(x))) errors.push(where + ".hook.filters " + JSON.stringify(h.filters) + " not in hooks.json");
    if (!ver.has(h.verb)) errors.push(where + ".hook.verb " + JSON.stringify(h.verb) + " not in hooks.json");
    if (h.scaler !== null && !sca.has(h.scaler)) errors.push(where + ".hook.scaler " + JSON.stringify(h.scaler) + " not in hooks.json");
    if (Object.keys(h).sort().join() !== "filters,scaler,trigger,verb") errors.push(where + ".hook: keys must be trigger, filters, verb, scaler");
  };
  let nOps = 0, nHooked = 0;
  for (const { file, id, row } of TD.allOpsRows(D)) {
    const w = file + " " + id;
    if (file === "emplacements.json") { if (TD.primarySlot(row)) { nOps++; const h = (D[file].hooks || {})[id]; if (h) nHooked++; checkHook(w, h); } continue; }
    if (TD.primarySlot(row)) { nOps++; if (row.hook) nHooked++; checkHook(w, row.hook); }
    else if (row.hook !== null && row.hook !== undefined) errors.push(w + ": hook on a row with no ops");
  }
  const V = D["ops_vocabulary.json"];
  if (V) { for (const k of Object.keys(V.ops)) if (!("template_word" in V.ops[k])) errors.push("ops_vocabulary.json op " + k + ": template_word missing"); else if (V.ops[k].template_word !== null && !ver.has(V.ops[k].template_word)) errors.push("ops_vocabulary.json op " + k + ": template_word " + V.ops[k].template_word + " not a verb"); }
  return { errors, warnings, stats: { rows: nRows, ops_rows: nOps, hooked: nHooked } };
}

function loadData(dir) {
  const D = {}; for (const f of fs.readdirSync(dir)) if (f.endsWith(".json")) D[f] = JSON.parse(fs.readFileSync(path.join(dir, f), "utf8")); return D;
}
module.exports = { check, FIELD_AXIS, TAG_FIELDS, ROWSETS };
if (require.main === module) {
  const dir = process.argv[2] || path.join(__dirname, "data");
  const r = check(loadData(dir));
  if (r.errors.length) { console.log("tag_check: " + r.errors.length + " problems"); for (const e of r.errors.slice(0, 80)) console.log("  " + e); process.exit(1); }
  console.log("tag_check: ok (" + r.stats.rows + " tagged rows, " + r.stats.ops_rows + " rows with ops, " + r.stats.hooked + " hooked)");
}
