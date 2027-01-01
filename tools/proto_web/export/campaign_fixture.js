#!/usr/bin/env node
/* Slice S7 part 2 (Campaign B port): the campaign-raid fixtures of the 3 full-campaign goldens, read from the page WITHOUT changing it
   (AM.newState is wrapped on the loaded copy only; hook_proof.js unaffected).
     node tools/proto_web/export/campaign_fixture.js [out dir, default tests/fixtures/b_campaign]
   Writes campaign_raids.json: for every raid of every campaign golden (moves replayed from move 0, the page's own bots run at the two
   pseudo-moves as replay_golden.js does):
   - brief: the move index after which the briefing opened, and `rctx` = the raid context beginRaid built (route, slots, gspec, ...);
   - slots_bot: the slot kinds after `bot:brief_slots` (the page's botSlots: the bot's choice the port injects), and `rctx_deploy`;
   - deploy: the move, the newState arguments {seed, opt} of the deploy, and `start` = the raid state right after it, the campaign credits;
   - bots: for every `bot:raid_setup`, `before` = the raid state the bot starts from (what the port must equal) and `after` = the state the
     AMR_BOT leaves (what the port injects);
   - after: the page's aftermath record (C.after), the crew's raid carry-over fields and the Quartermaster carry list. */
"use strict";
const fs = require("fs"), path = require("path"), VM = require("vm");
const cgLayout = require("./cg_layout.js");
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_campaign");
let src = fs.readFileSync(path.join(HERE, "replay_golden.js"), "utf8").replace(/^#!.*\n/, "").replace(/const GOLD=[\s\S]*$/, "module.exports={loadPage,startRun,digestOf,canon};");
const M = { exports: {} };
new Function("require", "module", "__dirname", "process", src)(require, M, HERE, process);
const RG = M.exports;
function plain(v) {
  if (v === null || v === undefined) return null;
  if (typeof v === "function") return undefined;
  if (Array.isArray(v)) return v.map(x => { const y = plain(x); return y === undefined ? null : y });
  if (typeof v === "object") { const r = {}; for (const k of Object.keys(v).sort()) { if (k === "gk") continue; const y = plain(v[k]); if (y !== undefined) r[k] = y } return r }
  if (typeof v === "number" && !Number.isFinite(v)) return null;
  return v;
}
const withGen = (rs, AMx) => { const st = plain(rs); if (!st.gspec.layout) { const cg = !!rs.gspec.cg, L = cg ? cgLayout(AMx, rs.gspec) : AMx.__export.genLayout(rs.gspec); st.gspec.generated = plain({ id: L.id, name: L.name, W: L.W, H: L.H, hq: L.hq, paths: L.paths.map(p => ({ cells: p.cells })), sites: L.sites || [], noBuild: cg ? L.noBuild : [], spur: cg ? L.spur : [] }) } return st };
const crewRaid = C => C.crew.map(o => plain({ id: o.id, cs: o.cs, lv: o.lv, xp: o.xp, tal: o.tal, traits: o.traits, offers: o.offers || [], home: o.home === undefined ? null : o.home, sst: o.sst || null, smod: o.smod || null, keep: o.keep || null }));
/* SY11: env CG_DIR = another golden folder under data/golden (V56: campaigns_layout, the gridSource 0 set) */
const CG = path.join(HERE, "data", "golden", process.env.CG_DIR || "campaigns");
const out = [];
for (const f of fs.readdirSync(CG).filter(x => x.endsWith(".json") && x !== "index.json").sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(CG, f), "utf8"));
  const c = RG.loadPage(); if (g.levers) VM.runInContext("Object.assign(CL," + JSON.stringify(g.levers) + ")", c); /* V55: honor the golden header levers (as replay_golden.js) */ c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed);
  const AM = c.AM, orig = AM.newState; let last = null;
  AM.newState = function (seed, opt) { const s = orig.call(this, seed, opt); last = { seed, opt: plain(JSON.parse(JSON.stringify(opt || {}))) }; return s };
  let cur = null, raidNo = 0;
  for (let i = 0; i < g.moves.length; i++) {
    const m = g.moves[i], C = c.CMA.C, sc0 = C.screen;
    if (m === "bot:brief_slots") { VM.runInContext("botSlots(CMA.C)", c); cur.slots_bot = (C.rctx.slots || []).map(x => ({ id: x.id, kind: x.kind })); continue }
    if (m === "bot:raid_setup") { const B = AM.BOT, s = C.rs; const before = withGen(s, AM); B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) }
      cur.bots.push({ at: i, before, after: withGen(C.rs, AM) }); continue }
    if (sc0 === "brief" && /^deploy(:|$)/.test(m)) { cur.rctx_deploy = plain(C.rctx); last = null }
    const r = c.CMA.move(m); if (r && r.ok === false) throw new Error(f + ": move " + i + " refused: " + m);
    if (sc0 === "brief" && /^deploy(:|$)/.test(m)) cur.deploy = { at: i, move: m, seed: last ? last.seed : null, opt: last ? last.opt : null, start: withGen(C.rs, AM), credits: C.credits, rctx: plain(C.rctx) };
    if (sc0 === "brief" && C.screen !== "brief" && C.screen !== "raid") cur.ended_at_brief = { at: i, move: m, screen: C.screen };
    if (sc0 !== "after" && C.screen === "after") cur.after = { at: i, rec: plain(C.after), crew: crewRaid(C), carry: plain(C.carry || []) };
    if (sc0 !== "brief" && C.screen === "brief") { raidNo++; cur = { file: f, raid: raidNo, brief: { at: i, move: m, rctx: plain(C.rctx) }, slots_bot: null, bots: [] }; out.push(cur) }
  }
}
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "campaign_raids.json"), JSON.stringify({ about: "campaign raids of the 3 full-campaign goldens (slice S7 part 2), written by tools/proto_web/export/campaign_fixture.js; do not edit", raids: out }) + "\n");
console.log("wrote", out.length, "campaign raids to", path.join(OUT, "campaign_raids.json"));
