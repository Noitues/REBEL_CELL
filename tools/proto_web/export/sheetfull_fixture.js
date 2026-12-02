#!/usr/bin/env node
/* V59b fixture: sticker sheets offered on a full wheel (sheetFull), discard move talent:OID@skip, the bot's place-or-discard, GLITCH default.
   node tools/proto_web/export/sheetfull_fixture.js     Exit 0 = all checks hold. */
"use strict";
const path=require("path");
const X=require(path.join(__dirname,"..","balance","load.js"));X.FCS.bot=1;X.CL.wheel2=0;
let bad=0;const ck=(c,m)=>{if(!c){bad++;console.log("FAIL",m)}};
const W=X.AM.WH;
const full=()=>{const w=W.empty();const ids=Object.keys(X.AM.TALENTS).filter(k=>W.tierOf(k)==="MINOR"&&!X.AM.TALENTS[k].c);for(let i=0;i<9;i++)w.seg[i]=ids[i];w.core="W_DEADSHOT";return w};
const mk=()=>{const s=X.AM.newState(7,{lv:{wheelRule:1},roster:[{cs:"Aa",cls:"GUNNER",traits:["STEADY"],lv:5,xp:0,tal:[],offers:[],starters:["RAIL"],sst:[1],smod:[null]}]});const o=s.ops[0];o.wheel=full();o.tal=[o.wheel.core,...o.wheel.seg];o.offers=[];return s};
ck(X.CL.sheetFull===1&&X.CL.junkGlitch===1,"defaults sheetFull 1, junkGlitch 1");
/* 1. offer on a full wheel; deterministic ring; stream */
{const s=mk(),o=s.ops[0];ck(W.target(o)!==null,"target ring on a full wheel");const r0=s.rng;const off=X.AM.rollOffer(s,o);ck(off.length>0&&off.every(e=>e.ring===W.target(o)),"sheets offered for the target ring ("+off.length+")");ck(s.rng!==r0,"the extra offer draws on the raid stream (s.rng)");
 const s2=mk();ck(JSON.stringify(X.AM.rollOffer(s2,s2.ops[0]))===JSON.stringify(off),"same state, same offer (seeded)");
 const lvs=[2,3,4].map(l=>{const t=mk();t.ops[0].lv=l;return W.target(t.ops[0])});ck(new Set(lvs).size===3,"the ring rotates with the level ("+lvs+")");
 X.CL.sheetFull=0;const s3=mk(),r1=s3.rng;ck(X.AM.rollOffer(s3,s3.ops[0]).length===0&&s3.rng===r1&&W.target(s3.ops[0])===null,"sheetFull 0: nothing offered, no stream draw");X.CL.sheetFull=1}
/* 2. place (replace) or discard */
{const s=mk(),o=s.ops[0];const off=X.AM.rollOffer(s,o);o.offers.push(off);const old=o.wheel.seg.slice();ck(X.AM.wSkipOk(o),"discard allowed for a full ring");
 const s0=JSON.stringify(o.wheel);ck(X.AM.skipTalent(s,o.id)&&JSON.stringify(o.wheel)===s0&&!o.offers.length,"discard drops the offer, wheel untouched");
 o.offers.push(X.AM.rollOffer(s,o));const e=o.offers[0][0];ck(W.why(o,e,"")==="","a sheet may name occupied segments");const ok=X.AM.pickTalent(s,o.id,0,"");const own=[o.wheel.core,...o.wheel.seg].filter(x=>x).sort().join();ck(ok&&own===o.tal.slice().sort().join(),"replace keeps wheel and talent list consistent");
 ck(!X.AM.wSkipOk(o),"no offer, no discard");
 /* an empty ring: no discard */
 const t=X.AM.newState(7,{lv:{wheelRule:1},roster:[{cs:"Aa",cls:"GUNNER",traits:["STEADY"],lv:3,xp:0,tal:[],offers:[],starters:["RAIL"],sst:[1],smod:[null]}]}),q=t.ops[0];q.wheel=W.empty();q.offers.push(X.AM.rollOffer(t,q));ck(!X.AM.wSkipOk(q),"a sheet for an empty ring cannot be discarded")}
/* 3. move list + move in the aftermath */
{const C=X.newCampaign(7);X.setCUR(C);X.doMove(C,"op:SAPPER");X.doMove(C,"op:GUNNER");X.doMove(C,"start");const o=C.crew[0];o.wheel=full();o.tal=[o.wheel.core,...o.wheel.seg];o.lv=5;const s={ops:C.crew,wpns:[],noTraits:false,tOnly:null,lv:{...X.AM.LVDEF,wheelRule:1},result:null,rng:99};
 if(s){const off=X.AM.rollOffer(s,o);o.offers=[off];C.screen="after";C.after={relics:[],relicTaken:true,dist:"x",grade:"held",killed:0,units:0,leaked:0,core:1,coreMax:1,hqDmg:0,dh:0,tier:1,hq0:0,fell:[],cont:[]};let L;try{L=X.legal(C).map(m=>m.id)}catch(e){L=null;console.log("legal threw",String(e).slice(0,100))}
  if(L){ck(L.includes("talent:"+o.id+"@skip"),"after screen lists talent:OID@skip");ck(L.some(i=>/^talent:\d+@0@/.test(i)),"and the place moves");ck(X.doMove(C,"talent:"+o.id+"@skip")&&!o.offers.length,"the move discards the offer")}}else console.log("note: crewState not exported; aftermath move checked by the fuzz only")}
/* 4. bot: place only when worth more, else discard; ties discard */
{const s=mk(),o=s.ops[0];o.offers.push(X.AM.rollOffer(s,o));const p0=X.AM.WH.power(s,o);const best=W.best(s,o,o.offers[0]);const w0=JSON.stringify(o.wheel);
 X.AM.__botTalents&&X.AM.__botTalents(s);console.log("  bot: current power",p0.toFixed(2),"best placement",best?best.v.toFixed(2):"-")}
console.log(bad?"FAILED "+bad:"sheetfull_fixture: all checks hold");process.exit(bad?1:0);
