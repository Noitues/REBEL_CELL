#!/usr/bin/env node
/* V53 fuzz: N random-move campaigns x M moves on the page API (legal() ids only, plus doc:move on the cell screens), cellRule on.
   Reports throws, no-legal-move states and wedge / integrity mismatches.   node tools/proto_web/export/cell_fuzz.js [campaigns=10] [moves=300] [first seed=1] */
"use strict";
const path=require("path");
const X=require(path.join(__dirname,"..","balance","load.js"));
X.FCS.bot=1;
const N=+process.argv[2]||10,M=+process.argv[3]||300,S0=+process.argv[4]||1;
const addB=(C,cls)=>{const o=structuredClone(C.crew[0]);o.id=C.oidN++;o.cs="Bn"+o.id;o.cls=cls;o.spot=null;delete o.wheel;o.tal=[];C.crew.push(o);if(C.ops&&!C.ops.includes(cls))C.ops.push(cls)};/* G3=1 (v70-1): two benched operatives of other classes join at move 30, and an assist: move is taken 30% of the time (the assist moves are reachable) */
const G3=!!process.env.G3;let asm=0;
let throws=0,stuck=0,mism=0,total=0,picks=0,moved=0,hol=0,mend=0;const G1C=!!process.env.G1C;/* G1C=1 (v68-3): wheel2 on; the first operative holds SECOND HOLSTER and a benched FIXER holds MENDER / BANKER / FAST LEARNER, so holster: and mend: moves are reachable */
for(let k=0;k<N;k++){const seed=S0+k;let r=(seed*2654435761)>>>0;const rnd=()=>{r=(Math.imul(r,1664525)+1013904223)>>>0;return r/4294967296};
  const C=X.newCampaign(seed);X.setCUR(C);const old=X.DEV.LOG.post;
  for(let i=0;i<M&&C.screen!=="end";i++){let L;try{L=X.legal(C).filter(m=>m.id&&m.id!=="restart"&&m.id!=="new")}catch(e){throws++;console.log("THROW legal",seed,i,String(e.stack).split("\n").slice(0,3).join(" | "));break}
    if(X.CL.stickerFixed&&L.some(m=>/^tal:/.test(m.id))){mism++;console.log("MISMATCH tal move listed with stickerFixed 1",seed,i)}/* V58c */
    if(!L.length){stuck++;console.log("NO LEGAL MOVE",seed,i,C.screen);break}
    if(i===40||i===150){/* random moves rarely reach a milestone: claim a site, extract a hack, take some damage (state set directly, as the scenario builders do) */const s=C.city.sites.find(x=>x.tier===(i===40?1:2));if(s)s.state="claimed";if(i===150)C.hacks.push("KILL");C.hqHp=Math.max(1,C.hqHp-3)}
    if(G1C&&i===60){const o0=C.crew[0];o0.wheel={core:"CQB",seg:["HOLSTER","","","","","","","",""],w2:1};o0.tal=["CQB","HOLSTER"];if(X.addOp&&C.crew.length<4){X.addOp(C,"FIXER",{...o0,cls:"FIXER",cs:"Mm",wheel:{core:"",seg:["MENDER","BANK","LEARN","","","","","",""],w2:1},tal:["MENDER","BANK","LEARN"],offers:[],xp:0});const m=C.crew[C.crew.length-1];if(!C.bench.includes(m.id))C.bench.push(m.id)}}
    if(G1C&&(i===160||i===230)&&C.cellOn){C.hqHp=Math.max(1,C.hqMax-3);X.cellSync(C);C.cell.mq=Math.min(2,C.cell.rootDmg.length)}
    /* bias: on the cell screens a pending pick is placed now and then, and a placed sticker is moved now and then */
    let id=L[Math.floor(rnd()*L.length)].id;if(G1C&&rnd()<0.3){const q=L.filter(m=>/^(holster|mend):/.test(m.id));if(q.length)id=q[Math.floor(rnd()*q.length)].id}
    if(G3&&i===30){addB(C,["HACKER","GUNNER","FIXER","SAPPER"][seed%4]);addB(C,["SAPPER","FIXER","GUNNER","HACKER"][seed%4])}
    if(G3&&rnd()<0.3){const q=L.filter(m=>/^assist:/.test(m.id));if(q.length)id=q[Math.floor(rnd()*q.length)].id}
    try{const ok=X.doMove(C,id);total++;if(ok&&/^assist:/.test(id))asm++;if(ok&&/^doc:pick/.test(id))picks++;if(ok&&/^doc:move/.test(id))moved++;if(ok&&/^holster:/.test(id))hol++;if(ok&&/^mend:/.test(id))mend++}catch(e){throws++;console.log("THROW",seed,i,id,String(e.stack).split("\n").slice(0,3).join(" | "));break}
    if(C.cellOn&&C.cell.rootDmg.length!==Math.max(0,Math.min(C.hqMax,C.hqMax-C.hqHp))){mism++;console.log("MISMATCH wedges",seed,i,id)}}
  console.log("seed",seed,"screen",C.screen,"moves",C.moves,"cell",JSON.stringify({ms:C.cell.ms.length,doc:Object.keys(C.cell.doc).length,dmg:C.cell.rootDmg.length}))}
console.log(`fuzz: ${N} campaigns, ${total} moves, throws ${throws}, no-legal-move ${stuck}, wedge mismatches ${mism}, picks ${picks}, moves ${moved}${G1C?`, holster ${hol}, mend ${mend}`:""}${G3?`, assists ${asm}`:""}`);process.exit(throws||stuck||mism?1:0);
