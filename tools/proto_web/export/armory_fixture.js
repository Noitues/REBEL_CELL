#!/usr/bin/env node
/* Slice SY4d (Campaign B port, prototype v44): page probes of the city armory and the raid's Armory / Resupply shop,
   read from the page WITHOUT changing it (the raid digest does not carry the shop contents, the reroll block or the
   city armory).
     node tools/proto_web/export/armory_fixture.js [out dir, default tests/fixtures/b_campaign]
   Writes armory.json. The campaign goldens are replayed from move 0 (the page's bots at the pseudo-moves, as
   replay_golden.js does). Two kinds of probe, keyed by golden file and move index `at` (taken BEFORE move `at`):
   - `shops`: on the raid screen, every time a new planning round opens (and right after the raid bot), the raid's
     round, the weapon / device / mod shops, the round-3 rare offer's weapon, isResupply and canReroll.
   - `maps`: on the city map (no advance pending), the first time each (raids so far, stations and their operatives)
     is seen: every armory station with its operatives, offers and prices, and `cases`: armory moves applied to a COPY
     of the campaign through the page's own move entry (doMove0), alone or in a pair, some on a crafted copy (`craft`:
     extra credits, a full stock, a full locker): {moves, res: [{ok, why}], after: {credits, keep {op id: keep},
     siteStock, armSold}}. The Godot test replays the same goldens and applies the same moves. */
"use strict";
const fs = require("fs"), path = require("path"), VM = require("vm");
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_campaign");
let src = fs.readFileSync(path.join(HERE, "replay_golden.js"), "utf8").replace(/^#!.*\n/, "").replace(/const GOLD=[\s\S]*$/, "module.exports={loadPage,startRun,digestOf,canon};");
const M = { exports: {} };
new Function("require", "module", "__dirname", "process", src)(require, M, HERE, process);
const RG = M.exports;
const CG = path.join(HERE, "data", "golden", "campaigns");
const J = (c, expr) => JSON.parse(VM.runInContext("JSON.stringify(" + expr + ")", c));
/* the probe of one map state: stations, offers, and the cases on copies */
const PROBE_MAP = `(function(){const C=CMA.C;const out={credits:C.credits,stations:[],cases:[]};
  const sts=armStations(C);
  for(const S of sts){const of=armOffers(C,S.id);out.stations.push({id:S.id,ops:S.ops.map(o=>o.id),w:of.w,d:of.d,
    wp:of.w.map(k=>k==null?0:AM.armWpnCost(of.lv,k)),dp:of.d.map(k=>AM.armDevCost(of.lv,k)),sold:of.sold})}
  const snap=K=>{const keep={};for(const o of K.crew)keep[o.id]=AM.clone(o.keep||[]);return{credits:K.credits,keep,siteStock:AM.clone(K.siteStock||{}),armSold:AM.clone(K.armSold||{})}};
  const run=(moves,craft)=>{const K=AM.clone(C);if(craft){K.credits+=craft.credits||0;if(craft.stock)(K.siteStock=K.siteStock||{})[craft.stock.st]=craft.stock.k.slice();
      if(craft.spares){const o=K.crew.find(q=>q.id===craft.spares.op);for(let j=0;j<craft.spares.n;j++)o.keep.push({k:craft.spares.k,st:1,mod:null,lk:1,eq:0})}
      if(craft.equipped){const o=K.crew.find(q=>q.id===craft.equipped.op);for(let j=0;j<craft.equipped.n;j++)o.keep.push({k:craft.equipped.k,st:1,mod:null,lk:1,eq:1})}}
    const res=[];for(const m of moves){const why=whyNot(K,m);const ok=!!doMove0(K,m);res.push({ok,why:ok?null:why})}
    out.cases.push({moves,craft:craft||null,res,after:snap(K)})};
  const all=["HQ",...claimedIds(C)];
  for(const S of sts){const of=armOffers(C,S.id);const op0=S.ops[0].id;
    of.w.forEach((k,i)=>{for(const o of S.ops.slice(0,2))run(["arm:w:"+S.id+":"+i+"@"+o.id])});
    of.d.forEach((k,i)=>run(["arm:d:"+S.id+":"+i]));
    run(["arm:w:"+S.id+":0@"+op0,"arm:w:"+S.id+":0@"+op0]);
    run(["arm:d:"+S.id+":0","arm:d:"+S.id+":1","arm:d:"+S.id+":0"],{credits:60});
    run(["arm:w:"+S.id+":9@"+op0,"arm:d:"+S.id+":9","arm:w:"+S.id+":0","arm:w:"+S.id+":0@99"]);
    const dk=of.d[0],wk=of.w.find(Boolean);
    if(dk)run(["arm:d:"+S.id+":1"],{credits:60,stock:{st:S.id,k:Array(CL.siteStockMax).fill(dk)}});
    if(wk){run(["arm:w:"+S.id+":0@"+op0,"arm:w:"+S.id+":1@"+op0],{credits:60,spares:{op:op0,k:wk,n:CL.lockerMax-1}});
      run(["arm:w:"+S.id+":0@"+op0,"arm:w:"+S.id+":1@"+op0,"arm:w:"+S.id+":2@"+op0],{credits:90,equipped:{op:op0,k:wk,n:4}})}
    run(["arm:w:"+S.id+":0@"+op0],{credits:-C.credits})}
  for(const id of all)if(!sts.some(S=>S.id===id))run(["arm:w:"+id+":0@1","arm:d:"+id+":0"]);
  run(["arm:d:Z9:0","arm:x:HQ:0","arm:w:HQ:0@"]);
  return JSON.stringify(out)})()`;
const PROBE_SHOP = `(function(){const s=CMA.C.rs;return JSON.stringify({round:s.round,phase:s.phase,shop:s.shop,dshop:s.dshop,mshop:s.mshop,
  auction:s.auction?s.auction.wpn:null,resupply:AM.isResupply(s),canReroll:AM.canReroll(s),freeRR:s.freeRR||0,credits:s.credits})})()`;
const files = [];
let nMaps = 0, nCases = 0, nShops = 0, nOk = 0, nBuyW = 0, nBuyD = 0;
const rules = {};
for (const f of fs.readdirSync(CG).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(CG, f), "utf8"));
  const c = RG.loadPage(); if (g.levers) VM.runInContext("Object.assign(CL," + JSON.stringify(g.levers) + ")", c); /* V55: honor the golden header levers (as replay_golden.js) */ c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed);
  const maps = [], shops = []; const seen = new Set(); let lastShop = null;
  const shopProbe = (at, why) => { const C = c.CMA.C; if (C.screen !== "raid" || !C.rs || C.rs.result || C.rs.phase !== "plan") return;
    const key = C.rs.round + "|" + why; if (lastShop === key) return; lastShop = key; shops.push({ at, why, ...JSON.parse(VM.runInContext(PROBE_SHOP, c)) }) };
  for (let i = 0; i < g.moves.length; i++) {
    const C = c.CMA.C;
    if (C.screen === "map" && !C.adv) { const key = C.raids.length + "|" + J(c, "armStations(CMA.C).map(S=>S.id+':'+S.ops.map(o=>o.id).join('.'))").join(",");
      if (!seen.has(key)) { seen.add(key); const p = JSON.parse(VM.runInContext(PROBE_MAP, c)); if (p.stations.length || seen.size === 1) maps.push({ at: i, ...p }) } }
    const m = g.moves[i];
    if (m === "bot:brief_slots") { VM.runInContext("botSlots(CMA.C)", c); continue }
    if (m === "bot:raid_setup") { const B = c.AM.BOT, s = c.CMA.C.rs; B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) }
      shopProbe(i + 1, "bot"); continue }
    const r = c.CMA.move(m); if (r && r.ok === false) throw new Error(f + ": move " + i + " refused: " + m);
    shopProbe(i + 1, "move");
  }
  for (const p of maps) for (const k of p.cases) { nCases++; for (const x of k.res) { if (x.ok) nOk++; else { const w = String(x.why).split(/[:(]/)[0].slice(0, 40); rules[w] = (rules[w] || 0) + 1 } }
    k.moves.forEach((m, j) => { if (k.res[j].ok) { if (m.startsWith("arm:w")) nBuyW++; else nBuyD++ } }) }
  nMaps += maps.length; nShops += shops.length;
  files.push({ file: f, maps, shops });
}
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "armory.json"), JSON.stringify({ about: "city armory and raid Armory / Resupply probes of slice SY4d (prototype v44), written by tools/proto_web/export/armory_fixture.js; do not edit", files }) + "\n");
console.log("wrote", nMaps, "map probes,", nCases, "cases (", nOk, "legal moves:", nBuyW, "weapon,", nBuyD, "device ),", nShops, "shop probes");
console.log("refusals:", JSON.stringify(rules));
