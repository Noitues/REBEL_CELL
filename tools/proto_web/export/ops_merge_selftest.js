/* Self-test of ops_merge.js (slice S1b): the merge passes on the exported data, and fails on a lever change the texts
   did not follow (staleness), an unknown op, an unknown param and a missing ops entry. Run:
     node tools/proto_web/export/ops_merge_selftest.js      -> prints PASS or exits 1 */
"use strict";
const fs = require("fs"), path = require("path");
const { mergeOps, FILES } = require("./ops_merge.js");
const DATA = path.join(__dirname, "data");
const fresh = () => { const D = {}; for (const f of FILES) D[f] = JSON.parse(fs.readFileSync(path.join(DATA, f), "utf8")); return D; };
let bad = 0;
function expectFail(name, mutate, needle) {
  const D = fresh(); const undo = mutate(D);
  try { mergeOps(D); console.log("FAIL", name, "(merge passed)"); bad++; }
  catch (e) { if (!String(e.message).includes(needle)) { console.log("FAIL", name, "wrong error:", String(e.message).slice(0, 200)); bad++; } else console.log("ok  ", name); }
  finally { if (undo) undo(); }
}
try { mergeOps(fresh()); console.log("ok   clean merge"); } catch (e) { console.log("FAIL clean merge:", e.message.slice(0, 400)); bad++; }
expectFail("stale lever (stExposedPct 50 -> 40)", D => { D["levers.json"].levers.find(r => r.id === "stExposedPct").default = 40; }, "STALE status EXPOSED");
expectFail("stale card number (uChainCap 8 -> 9)", D => { D["levers.json"].levers.find(r => r.id === "uChainCap").default = 9; }, "STALE card U_CHAIN");
const OPS = path.join(__dirname, "ops", "junk.ops.json"); const keep = fs.readFileSync(OPS, "utf8");
expectFail("unknown op", () => { fs.writeFileSync(OPS, keep.replace('"op": "play_lock"', '"op": "play_lockX"')); return () => fs.writeFileSync(OPS, keep); }, "unknown op");
expectFail("unknown param", () => { fs.writeFileSync(OPS, keep.replace('"except_tag": "answer"', '"except_tagX": "answer"')); return () => fs.writeFileSync(OPS, keep); }, "unknown param except_tagX");
expectFail("missing ops entry", () => { fs.writeFileSync(OPS, keep.replace('"DEADCODE": {', '"DEADCODEX": {')); return () => fs.writeFileSync(OPS, keep); }, "junk DEADCODE: no ops entry");
if (fs.readFileSync(OPS, "utf8") !== keep) { fs.writeFileSync(OPS, keep); console.log("FAIL restore"); bad++; }
console.log(bad ? "SELFTEST FAILED " + bad : "PASS"); process.exit(bad ? 1 : 0);
