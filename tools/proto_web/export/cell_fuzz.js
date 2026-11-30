#!/usr/bin/env node
/* V53 fuzz: N random-move campaigns x M moves on the page API (legal() ids only, plus doc:move on the cell screens), cellRule on.
   Reports throws, no-legal-move states and wedge / integrity mismatches.   node tools/proto_web/export/cell_fuzz.js [campaigns=10] [moves=300] [first seed=1] */
"use strict";
const path=require("path");
const X=require(path.join(__dirname,"..","balance","load.js"));
X.FCS.bot=1;
const N=+process.argv[2]||10,M=+process.argv[3]||300,S0=+process.argv[4]||1;
let throws=0,stuck=0,mism=0,total=0,picks=0,moved=0;
for(let k=0;k<N;k++){const seed=S0+k;let r=(seed*2654435761)>>>0;const rnd=()=>{r=(Math.imul(r,1664525)+1013904223)>>>0;return r/4294967296};
  const C=X.newCampaign(seed);X.setCUR(C);const old=X.DEV.LOG.post;
  for(let i=0;i<M&&C.screen!=="end";i++){let L;try{L=X.legal(C).filter(m=>m.id&&m.id!=="restart"&&m.id!=="new")}catch(e){throws++;console.log("THROW legal",seed,i,String(e.stack).split("\n").slice(0,3).join(" | "));break}
    if(X.CL.stickerFixed&&L.some(m=>/^tal:/.test(m.id))){mism++;console.log("MISMATCH tal move listed with stickerFixed 1",seed,i)}/* V58c */
    if(!L.length){stuck++;console.log("NO LEGAL MOVE",seed,i,C.screen);break}
    if(i===40||i===150){/* random moves rarely reach a milestone: claim a site, extract a hack, take some damage (state set directly, as the scenario builders do) */const s=C.city.sites.find(x=>x.tier===(i===40?1:2));if(s)s.state="claimed";if(i===150)C.hacks.push("KILL");C.hqHp=Math.max(1,C.hqHp-3)}
    /* bias: on the cell screens a pending pick is placed now and then, and a placed sticker is moved now and then */
    let id=L[Math.floor(rnd()*L.length)].id;
    try{const ok=X.doMove(C,id);total++;if(ok&&/^doc:pick/.test(id))picks++;if(ok&&/^doc:move/.test(id))moved++}catch(e){throws++;console.log("THROW",seed,i,id,String(e.stack).split("\n").slice(0,3).join(" | "));break}
    if(C.cellOn&&C.cell.rootDmg.length!==Math.max(0,Math.min(C.hqMax,C.hqMax-C.hqHp))){mism++;console.log("MISMATCH wedges",seed,i,id)}}
  console.log("seed",seed,"screen",C.screen,"moves",C.moves,"cell",JSON.stringify({ms:C.cell.ms.length,doc:Object.keys(C.cell.doc).length,dmg:C.cell.rootDmg.length}))}
console.log(`fuzz: ${N} campaigns, ${total} moves, throws ${throws}, no-legal-move ${stuck}, wedge mismatches ${mism}, picks ${picks}, moves ${moved}`);process.exit(throws||stuck||mism?1:0);
