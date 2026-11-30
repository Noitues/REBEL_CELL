#!/usr/bin/env node
/* V52 raid bots table (port PRS1 bot knobs): site raids with a short crew (1 and 2 operatives), with and without raid bots, all four Heat columns,
   and the curve bot_count 0 / 1 / 2 x bot_level 1 / 2. Same scenario raids as `bench.js site` (raids 800 + 37 k, five role lines); a scenario campaign is
   switched to the V52 rules (rosterOn) only here, so the bots stand in. held % = nothing fell at any stop of the route (fell empty, site not lost).
     node tools/proto_web/balance/bots.js [--seeds N] [--curve N] [--out file.md]    (defaults: 10 seeds per cell, 30 per curve cell) */
"use strict";
const path=require("path"),fs=require("fs");
const a=process.argv.slice(2);const arg=(k,d)=>{const i=a.indexOf(k);return i>=0?a[i+1]:d};
const SKIP=!!process.env.SKIPTOP;const SEEDS=+arg("--seeds",10),CURVE=+arg("--curve",30),OUT=arg("--out","");
const X=require(path.join(__dirname,"load.js"));X.FCS.bot=1;
const ROLES=["SHRED","SNIPE","BOMBARD","REDIRECT","SUPPORT"];
function spec(ht,n,k){const sp=X.AM.rrefSpec(ROLES[k%5],"ok",ht);return{kind:"raid",seed:800+37*k,heat:ht,doctrine:"STANDARD",site:{target:"B2",claimNeighbors:["A2"],defender:1,supporters:n-1},...JSON.parse(JSON.stringify(sp))}}
function raid(ht,n,k,cnt,lv){X.CL.botCount=cnt;X.CL.botLevel=lv;const C=X.DEV.scenarioBuild(spec(ht,n,k));C.rosterOn=1;C.bench=[];/* the cell is the short crew: operatives that would sit out of this raid are benched so the bots fill the empty active places */{const fight=new Set(C.crew.filter(o=>{const st=X.stOf(C,o);return st==="B2"||(n>1&&st==="A2")}).map(o=>o.id));for(const o of C.crew.slice().sort((x,y)=>y.id-x.id))if(!fight.has(o.id)&&C.crew.length-C.bench.length>n)C.bench.push(o.id)}if(!X.doMove0(C,"deploy:0"))return null;let g=0;
  while(g++<10){X.CMA_BOT.raid(C);if(C.screen==="raid"&&C.rs&&C.rs.result)X.doMove0(C,"continue");if(C.screen==="brief"){if(!X.doMove0(C,"deploy:0"))break}else break}
  const r=C.raids[C.raids.length-1];if(!r)return null;return{held:!(r.fell&&r.fell.length)&&!(r.site&&r.site.lost),bots:r.crew.filter(x=>/^BOT-/.test(x)).length}}
function cell(ht,n,cnt,lv,N){let h=0,t=0,b=0;for(let k=0;k<N;k++){const r=raid(ht,n,k,cnt,lv);if(!r)continue;t++;if(r.held)h++;b+=r.bots}return{h,t,pct:t?Math.round(100*h/t):0,bots:t?+(b/t).toFixed(2):0}}
const HT=[25,50,75,100];let md="# Raid bots (build "+X.BUILD_ID+"): site raids, crew OK, short crew\n\n";
md+="## With and without bots ("+SEEDS+" raids per cell: seeds x the five role lines; default bots count 2, level 1, GUNNER, PISTOL x1)\n\n| crew | bots | "+HT.map(h=>"Heat "+h).join(" | ")+" |\n|---|---|"+HT.map(()=>"---").join("|")+"|\n";
for(const n of (SKIP?[]:[1,2]))for(const cnt of [0,2]){md+="| "+n+" operative"+(n>1?"s":"")+" | "+(cnt?"2 x L1 (fill "+Math.min(2,4-n)+")":"none")+" | "+HT.map(h=>{const c=cell(h,n,cnt,1,SEEDS);return c.h+"/"+c.t+" ("+c.pct+"%)"}).join(" | ")+" |\n"}
md+="\n## Curve: bot_count x bot_level, crew 1 operative ("+CURVE+" raids per cell; held / n, mean bots in the raid)\n\n| bot_count | bot_level | "+HT.map(h=>"Heat "+h).join(" | ")+" |\n|---|---|"+HT.map(()=>"---").join("|")+"|\n";
const LVS=(process.env.BOTLV||"1,2").split(",").map(Number),CNTS=(process.env.BOTCNT||"0,1,2").split(",").map(Number);if(process.env.CREW3){md+="| 3 operatives (reference) | none | "+HT.map(h=>{const c=cell(h,3,0,1,CURVE);return c.h+"/"+c.t+" ("+c.pct+"%)"}).join(" | ")+" |\n"}
for(const cnt of CNTS)for(const lv of (cnt?LVS:[1])){md+="| "+cnt+" | "+(cnt?lv:"-")+" | "+HT.map(h=>{const c=cell(h,1,cnt,lv,CURVE);return c.h+"/"+c.t+" ("+c.pct+"%) b"+c.bots}).join(" | ")+" |\n"}
console.log(md);if(OUT)fs.writeFileSync(OUT,md);
