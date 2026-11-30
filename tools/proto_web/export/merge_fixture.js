#!/usr/bin/env node
/* Slice SY6 (Campaign B port, prototype v46): page probes of the city weapon merges (lever mergeAnytime), read from the
   page WITHOUT changing it (no golden covers the rule: the prototype checks it with node assertions only).
     node tools/proto_web/export/merge_fixture.js [out dir, default tests/fixtures/b_campaign]
   Writes merge.json. The campaign goldens are replayed from move 0 (the page's bots at the pseudo-moves, as
   replay_golden.js does). On the city map (no advance pending), the first time each (raids so far, crew weapons) is seen,
   `cases`: merge moves (`lmerge:OPID:KEY:STAR`, the buy-and-merge `arm:w:STATION:I@OPID:m`) applied to a COPY of the
   campaign through the page's own move entry (doMove0), some on a crafted copy (`craft`: extra credits, locker copies
   with or without mods, carry copies, a starter's star, the lever off): {moves, craft, res: [{ok, why}], after: {credits,
   keep {op id: keep}, sst, smod, carry, armSold}}, plus `legal` = lkMoves ids of the uncrafted state. The Godot test
   replays the same goldens and applies the same moves. */
"use strict";
const fs = require("fs"), path = require("path"), VM = require("vm");
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_campaign");
let src = fs.readFileSync(path.join(HERE, "replay_golden.js"), "utf8").replace(/^#!.*\n/, "").replace(/const GOLD=[\s\S]*$/, "module.exports={loadPage,startRun,digestOf,canon};");
const M = { exports: {} };
new Function("require", "module", "__dirname", "process", src)(require, M, HERE, process);
const RG = M.exports;
const CG = path.join(HERE, "data", "golden", "campaigns");
const PROBE = `(function(){const C=CMA.C;const out={legal:lkMoves(C).map(m=>m.id),cases:[]};
  const MK=AM.MODK||Object.keys(AM.MODS||{});const N=AM.mergeN({kit:C.kit});
  const snap=K=>{const keep={},sst={},smod={};for(const o of K.crew){keep[o.id]=AM.clone(o.keep||[]);sst[o.id]=AM.clone(o.sst||null);smod[o.id]=AM.clone(o.smod||null)}
    return{credits:K.credits,keep,sst,smod,carry:AM.clone(K.carry||[]),armSold:AM.clone(K.armSold||{})}};
  const run=(moves,craft)=>{const K=AM.clone(C);const sv=CL.mergeAnytime;
    if(craft){K.credits+=craft.credits||0;if(craft.off)CL.mergeAnytime=0;
      for(const e of craft.lk||[]){const o=K.crew.find(q=>q.id===e.op);if(!o.keep)o.keep=[];for(let j=0;j<e.n;j++)o.keep.push({k:e.k,st:e.st||1,mod:e.mod||null,lk:1,eq:e.eq?1:0})}
      for(const e of craft.carry||[]){if(!K.carry)K.carry=[];for(let j=0;j<e.n;j++)K.carry.push({k:e.k,st:e.st||1})}
      if(craft.sst){const o=K.crew.find(q=>q.id===craft.sst.op);o.sst=(o.sst||[]).slice();o.sst[craft.sst.i]=craft.sst.st;if(craft.sst.mod){o.smod=(o.smod||[]).slice();o.smod[craft.sst.i]=craft.sst.mod}}}
    const res=[];try{for(const m of moves){const why=whyNot(K,m);const ok=!!doMove0(K,m);res.push({ok,why:ok?null:why})}}finally{CL.mergeAnytime=sv}
    out.cases.push({moves,craft:craft||null,res,after:snap(K)})};
  const ops=C.crew.slice().sort((a,b)=>a.id-b.id);
  for(const o of ops){const seen=[];const add=(k,st)=>{const key=k+":"+st;if(!seen.includes(key))seen.push(key)};
    for(const e of o.keep||[])if(e.lk)add(e.k,e.st);(o.starters||[]).forEach((k,j)=>add(k,(o.sst||[])[j]||1));for(const w of C.carry||[])add(w.k,w.st);
    for(const key of seen){const [k,st]=key.split(":");run(["lmerge:"+o.id+":"+k+":"+st])}
    const s0=(o.starters||[])[0],wk=AM.WK.find(k=>k!==s0)||s0,m0=MK[0]||null,m1=MK[1]||m0;
    if(s0){run(["lmerge:"+o.id+":"+s0+":1"],{lk:[{op:o.id,k:s0,n:N-1}]});
      run(["lmerge:"+o.id+":"+s0+":1"],{lk:[{op:o.id,k:s0,n:1,mod:m0},{op:o.id,k:s0,n:N-2,eq:1,mod:m1}]});
      run(["lmerge:"+o.id+":"+s0+":3"],{sst:{op:o.id,i:0,st:3},lk:[{op:o.id,k:s0,st:3,n:N-1}],credits:-C.credits});
      run(["lmerge:"+o.id+":"+s0+":3"],{sst:{op:o.id,i:0,st:3,mod:m1},lk:[{op:o.id,k:s0,st:3,n:N-1,mod:m0}],credits:40});
      run(["lmerge:"+o.id+":"+s0+":4","lmerge:"+o.id+":"+s0+":0"],{sst:{op:o.id,i:0,st:4}});
      run(["lmerge:"+o.id+":"+s0+":1"],{lk:[{op:o.id,k:s0,n:N-1}],off:true})}
    run(["lmerge:"+o.id+":"+wk+":1"],{lk:[{op:o.id,k:wk,n:N-1},{op:o.id,k:wk,n:1,eq:1,mod:m0}]});
    run(["lmerge:"+o.id+":"+wk+":1","lmerge:"+o.id+":"+wk+":2"],{lk:[{op:o.id,k:wk,n:N*2-1}],carry:[{k:wk,n:N}]});
    run(["lmerge:"+o.id+":"+wk+":1"],{carry:[{k:wk,n:N}]});
    run(["lmerge:"+o.id+":"+wk+":1"],{carry:[{k:wk,n:N-1}],lk:[{op:o.id,k:wk,n:1,mod:m0}]});
    run(["lmerge:"+o.id+":"+wk+":2"],{lk:[{op:o.id,k:wk,st:2,n:N}]})}
  const o1=ops[0];
  if(o1)run(["lmerge:99:"+AM.WK[0]+":1","lmerge:"+o1.id+":NOPE:1","lmerge:"+o1.id+":x","lmerge:"+o1.id+":"+AM.WPN[AM.WK[0]].n.toLowerCase()+":1"]);
  for(const S of armStations(C)){const of=armOffers(C,S.id);
    of.w.forEach((k,i)=>{if(k==null)return;for(const o of S.ops.slice(0,2)){run(["arm:w:"+S.id+":"+i+"@"+o.id+":m"]);
      run(["arm:w:"+S.id+":"+i+"@"+o.id+":m"],{credits:40,lk:[{op:o.id,k,n:N-1}]});
      run(["arm:w:"+S.id+":"+i+"@"+o.id+":m","arm:w:"+S.id+":"+i+"@"+o.id+":m"],{credits:40,lk:[{op:o.id,k,n:Math.max(N-1,CL.lockerMax),mod:MK[0]||null}]});
      run(["arm:w:"+S.id+":"+i+"@"+o.id+":m"],{lk:[{op:o.id,k,n:N-1}],credits:-C.credits});
      run(["arm:w:"+S.id+":"+i+"@"+o.id+":m"],{lk:[{op:o.id,k,n:N-1}],credits:40,off:true})}});
    run(["arm:d:"+S.id+":0@"+S.ops[0].id+":m"],{credits:40})}
  return JSON.stringify(out)})()`;
const files = [];
let nMaps = 0, nCases = 0, nOk = 0, nMerge = 0, nBuy = 0;
const rules = {};
for (const f of fs.readdirSync(CG).filter(x => x.endsWith(".json")).sort()) {
  const g = JSON.parse(fs.readFileSync(path.join(CG, f), "utf8"));
  const c = RG.loadPage(); if (g.levers) VM.runInContext("Object.assign(CL," + JSON.stringify(g.levers) + ")", c); /* V55: honor the golden header levers (as replay_golden.js) */ c.CMA.dev.exact(true); c.CMA.newCampaign(g.seed);
  const maps = []; const seen = new Set();
  for (let i = 0; i < g.moves.length; i++) {
    const C = c.CMA.C;
    if (C.screen === "map" && !C.adv) {
      const key = JSON.stringify(JSON.parse(VM.runInContext("JSON.stringify([CMA.C.raids.length,CMA.C.crew.map(o=>[o.id,o.starters,o.sst||null,(o.keep||[]).map(e=>e.k+e.st+(e.eq?'e':'s'))]),(CMA.C.carry||[]).map(w=>w.k+w.st)])", c)));
      if (!seen.has(key)) { seen.add(key); maps.push({ at: i, ...JSON.parse(VM.runInContext(PROBE, c)) }) } }
    const m = g.moves[i];
    if (m === "bot:brief_slots") { VM.runInContext("botSlots(CMA.C)", c); continue }
    if (m === "bot:raid_setup") { const B = c.AM.BOT, s = c.CMA.C.rs; B.talents(s); B.auction(s); B.draft(s); B.devDraft(s); B.talents(s); B.setup(s); if (B.late(s)) { B.talents(s); B.setup(s) } continue }
    const r = c.CMA.move(m); if (r && r.ok === false) throw new Error(f + ": move " + i + " refused: " + m);
  }
  for (const p of maps) for (const k of p.cases) { nCases++; k.moves.forEach((m, j) => { const x = k.res[j]; if (x.ok) { nOk++; if (m.startsWith("arm:")) nBuy++; else nMerge++ } else { const w = String(x.why).split(/[:(]/)[0].slice(0, 40); rules[w] = (rules[w] || 0) + 1 } }) }
  nMaps += maps.length;
  files.push({ file: f, maps });
}
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "merge.json"), JSON.stringify({ about: "city weapon merge probes of slice SY6 (prototype v46, mergeAnytime), written by tools/proto_web/export/merge_fixture.js; do not edit", files }) + "\n");
console.log("wrote", nMaps, "map probes,", nCases, "cases (", nOk, "legal moves:", nMerge, "merges,", nBuy, "buy-and-merge )");
console.log("refusals:", JSON.stringify(rules));
