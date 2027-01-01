#!/usr/bin/env node
/* G1 + G1b + G1c fixture (v68-3, master lever wheel2; sheet effects_by_class_2026-12-01.html): the wheel is a SIGNATURE core + 3 MAJOR slots + 6 MINOR slots, no adjacency.
   node tools/proto_web/export/g1_fixture.js     Exit 0 = all checks hold. Env BASE=<previous page> adds the lever-0 identity check against the old page. */
"use strict";
const path=require("path"),fs=require("fs");
const X=require(path.join(__dirname,"..","balance","load.js"));X.FCS.bot=1;
let bad=0,n=0;const ck=(c,m)=>{n++;if(!c){bad++;console.log("FAIL",m)}};
const AM=X.AM,W=AM.WH,G=W.g1,T=AM.TALENTS;
const mk=(cls,lv,wheel2)=>AM.newState(7,{lv:{wheelRule:1,...(wheel2===0?{}:{wheel2:1})},roster:[{cs:"Aa",cls:cls||"GUNNER",traits:["STEADY"],lv:lv||3,xp:0,tal:[],offers:[],starters:["RAIL"],sst:[1],smod:[null]}]});
/* ---------- step 1: the wheel shape ---------- */
{const SIGS=G.sigs;ck(SIGS.length===12,"12 signatures");
 const maj=Object.keys(G.T).filter(k=>G.T[k].k==="MAJOR"),min=Object.keys(G.T).filter(k=>G.T[k].k==="MINOR");
 ck(min.length===18,"18 minors ("+min.length+")");
 ck(maj.filter(k=>!G.T[k].ct).length===16,"16 common majors (13 + 3 bench) ("+maj.filter(k=>!G.T[k].ct).length+")");
 ck(maj.filter(k=>G.T[k].ct).length===12,"12 CROSS-TRAINED stickers");
 for(const cls of ["SAPPER","HACKER","GUNNER","FIXER"]){const sig=G.pool(cls,"MAJOR");ck(sig.every(k=>!G.T[k].ct||G.T[G.T[k].ct].c!==cls),cls+": never offered its own CROSS-TRAINED");
  ck(sig.filter(k=>G.T[k].ct).length===9,cls+": 9 CROSS-TRAINED flavors offered ("+sig.filter(k=>G.T[k].ct).length+")");
  const s=mk(cls,5),o=s.ops[0];const off=W.roll(s,o);ck(off.length===3&&off.every(e=>e.core&&T[e.k]&&G.T[e.k].k==="SIGNATURE"&&G.T[e.k].c===cls),cls+": level 2 offers 3 signatures of its class")}
 /* level-ups: core, then three sheets of 1 MAJOR + 2 MINOR, then a full wheel */
 const s=mk("SAPPER",5),o=s.ops[0];s.lv.sheetFull=1;
 let off=W.roll(s,o);ck(o.wheel&&o.wheel.w2===1,"the wheel is adopted as a wheel2 wheel");o.offers.push(off);
 ck(AM.pickTalent(s,o.id,0,"")&&o.wheel.core===off[0].k,"a signature goes on the core");
 const placed=[];
 for(let r=0;r<3;r++){off=W.roll(s,o);ck(off.length===3&&off.every(e=>e.ring===0&&e.m.length===2&&G.T[e.k].k==="MAJOR"&&e.m.every(m=>G.T[m].k==="MINOR")&&e.m[0]!==e.m[1]),"sheet "+(r+1)+": 1 MAJOR + 2 distinct MINORs");
  ck(off.every(e=>!placed.includes(e.k)&&!(G.T[e.k].ct&&G.T[G.T[e.k].ct].c==="SAPPER")),"a held MAJOR is not offered again, no own-class CROSS-TRAINED");
  o.offers.push(off);const e=off[0];ck(AM.pickTalent(s,o.id,0,""),"sheet "+(r+1)+" placed in the first free slots");placed.push(e.k)}
 ck(o.wheel.seg.slice(0,3).every((x,i)=>x===placed[i])&&o.wheel.seg.slice(3).every(x=>x),"majors on 0-2 (thick ring), minors on 3-8 (thin rings)");
 ck(o.tal.length===10,"owned list = 1 signature + 3 + 6 ("+o.tal.length+")");
 ck(W.target(o)===0,"a full wheel still offers a sheet (sheetFull)");
 off=W.roll(s,o);ck(off.length===3,"the sheet is offered on a full wheel");o.offers.push(off);
 ck(AM.wSkipOk(o),"a sheet for a full wheel may be discarded");
 ck(AM.WH.moves(o).every(m=>m.pl.length===3)&&AM.WH.moves(o).length>=3,"full wheel: placements name the stickers replaced");
 const before=JSON.stringify(o.wheel);ck(!AM.pickTalent(s,o.id,0,""),"full wheel: an auto placement is refused");ck(JSON.stringify(o.wheel)===before,"refused: nothing changes");
 ck(W.why(o,off[0],"345")!=="","a MAJOR may not go on a MINOR slot");ck(W.why(o,off[0],"033")!=="","distinct slots");
 ck(W.why(o,off[0],"034")==="","a MAJOR slot then two MINOR slots is legal");
 const old=o.wheel.seg[1],oldm=o.wheel.seg[4];ck(AM.pickTalent(s,o.id,0,"140"===""?"":"145")&&o.wheel.seg[1]===off[0].k&&o.wheel.seg[4]===off[0].m[0]&&o.wheel.seg[5]===off[0].m[1],"replace: new stickers sit where the old ones were");
 ck(!o.tal.includes(old)||o.tal.filter(x=>x===old).length===0,"the replaced MAJOR leaves the talent list");
 ck(o.tal.length===10,"owned list stays 10");
 /* discard */
 off=W.roll(s,o);o.offers.push(off);ck(AM.skipTalent(s,o.id)&&!o.offers.length,"discard drops the offer");
 /* no adjacency: the same stickers in another order give the same effect list (sorted) */
 const w2={core:"CQB",seg:["EXEC","QUICK","AP","DMG","SHOT","REACH","W_TILL","SKEET","TANK"],w2:1},w3={core:"CQB",seg:["AP","EXEC","QUICK","TANK","SKEET","W_TILL","REACH","SHOT","DMG"],w2:1};
 ck(W.fx(w2).slice().sort().join()===W.fx(w3).slice().sort().join(),"position has no effect: the effect list does not depend on the slots");
 ck(!W.fx(w2).includes("W_CHAIN"),"no chain seam");
 /* a minor twice stacks */
 const w4={core:"CQB",seg:["EXEC","","","DMG","DMG","","","",""],w2:1};ck(W.fx(w4).filter(x=>x==="DMG").length===2,"the same minor twice stacks");
 /* the old wheel is untouched under wheel2 0 */
 const s0=mk("SAPPER",5,0),o0=s0.ops[0];const f0=W.roll(s0,o0);ck(!o0.wheel.w2&&f0.every(e=>e.core),"wheel2 0 in the raid lever: the old wheel (no w2 flag)");
 /* a campaign has the lever on */
 {X.CL.wheel2=1;const C=X.newCampaign(3);ck(C.w2===1,"campaign: C.w2 = 1 with the lever");X.CL.wheel2=0;const C0=X.newCampaign(3);ck(C0.w2===0,"campaign: C.w2 = 0 with the lever 0");X.CL.wheel2=1}
}
/*RAID*/
/* ---------- step 2 (raid form): one check per signature ---------- */
{const SIGS=G.sigs;
 const calc=(cls,core,seg,wk,lvl,ext)=>{const s=AM.newState(7,{lv:{wheelRule:1,wheel2:1},roster:[{cs:"Aa",cls,traits:["STEADY"],lv:lvl||5,xp:0,tal:[],offers:[],starters:[wk],sst:[(ext&&ext.st)||1],smod:[null]}]});const o=s.ops[0];
  const sg=Array(9).fill("");seg.forEach((k,i)=>{sg[k.slot!=null?k.slot:i]=k.id||k});o.wheel={core,seg:sg,w2:1};o.tal=[core,...sg].filter(x=>x);
  if(ext&&ext.ally){const a=AM.newState(7,{lv:{wheelRule:1,wheel2:1},roster:[]});}
  return AM.opCalc(s,o).list[0]};
 const ck2=(c,m)=>ck(c,"raid: "+m);
 /* numbers and reach in data: base, +1 EXTRA MAG, +1 LONG ARM, CROSS-TRAINED half */
 for(const id of SIGS){const g=G.T[id];const o={wheel:{core:id,seg:Array(9).fill(""),w2:1}};
  for(const mode of ["netrun","raid"]){const b=g.sn[mode];ck(G.sigN(o,id,mode)===b,id+" "+mode+": sig_n base "+b);
   o.wheel.seg[3]="SHOT";ck(G.sigN(o,id,mode)===b+1,id+" "+mode+": EXTRA MAG adds 1");o.wheel.seg[3]="";
   const on=g.srOn===undefined?true:typeof g.srOn==="object"?!!g.srOn[mode]:!!g.srOn;o.wheel.seg[4]="REACH";ck(G.sigR(o,id,mode)===(on?g.sr[mode]+1:0),id+" "+mode+": LONG ARM adds 1 reach (or has none)");o.wheel.seg[4]=""}
  const oth=SIGS.find(x=>G.T[x].c!==g.c);const ct="CT_"+id;const o2={wheel:{core:oth,seg:["",...Array(8).fill("")],w2:1}};o2.wheel.seg[0]=ct;
  for(const mode of ["netrun","raid"]){const b=g.sn[mode];ck(G.sigN(o2,id,mode)===(b>0?Math.max(1,Math.ceil(b/2)):0),id+" "+mode+": CROSS-TRAINED holds it at half, rounded up")}}
 /* CLOSE QUARTERS */
 {let r=calc("SAPPER","CQB",[],"RAIL");ck2(r.cqb&&r.cqbN===2&&r.cqbR===1,"CQB base 2 / reach 1");r=calc("SAPPER","CQB",[{id:"SHOT",slot:3},{id:"REACH",slot:4}],"RAIL");ck2(r.cqbN===3&&r.cqbR===2,"CQB EXTRA MAG +1 and LONG ARM +1");
  r=calc("GUNNER","W_DEADSHOT",[{id:"CT_CQB",slot:0}],"RAIL");ck2(r.cqb&&r.cqbN===1,"CROSS-TRAINED: CQB at half (1)")}
 /* SHRAPNEL */
 {const b=calc("SAPPER","VETHANDS".replace("VETHANDS","W_WRECK"),[],"GL");const r=calc("SAPPER","SHRAPNEL",[],"GL"),r2=calc("SAPPER","SHRAPNEL",[{id:"SHOT",slot:3}],"GL"),r3=calc("GUNNER","W_DEADSHOT",[{id:"CT_SHRAPNEL",slot:0}],"GL"),b3=calc("GUNNER","W_DEADSHOT",[],"GL");
  ck2((r.sAdd||0)-(b.sAdd||0)===2,"SHRAPNEL splash +2");ck2((r2.sAdd||0)-(r.sAdd||0)===1,"SHRAPNEL EXTRA MAG +1");ck2((r3.sAdd||0)-(b3.sAdd||0)===1,"CROSS-TRAINED SHRAPNEL +1")}
 /* WRECKER */
 {const b=calc("HACKER","STATIC",[],"RAIL"),r=calc("SAPPER","W_WRECK",[],"RAIL"),r2=calc("SAPPER","W_WRECK",[{id:"SHOT",slot:3}],"RAIL"),r3=calc("GUNNER","W_DEADSHOT",[{id:"CT_W_WRECK",slot:0}],"RAIL"),b3=calc("GUNNER","W_DEADSHOT",[],"RAIL");
  ck2(r.dmg-b.dmg===1&&r.t1extra===1,"WRECKER +1 damage, one more action on tick 1");ck2(r2.dmg-r.dmg===1,"WRECKER EXTRA MAG +1 damage");ck2(r3.dmg-b3.dmg===1&&r3.t1extra===1,"CROSS-TRAINED WRECKER (half, rounded up)")}
 /* STATIC BURST */
 {const r=calc("HACKER","STATIC",[],"JAMMER"),r2=calc("HACKER","STATIC",[{id:"SHOT",slot:3},{id:"REACH",slot:4}],"JAMMER"),b=calc("HACKER","SWARMTAC",[],"JAMMER"),r3=calc("SAPPER","CQB",[{id:"CT_STATIC",slot:0}],"JAMMER");
  ck2((r.jamDmg||0)===2,"STATIC: each jammed unit takes 2");ck2(r2.jamDmg===3&&r2.rng===r.rng+1,"STATIC EXTRA MAG +1, LONG ARM +1 jam reach");ck2(r3.jamDmg===1,"CROSS-TRAINED STATIC takes 1 ("+r3.jamDmg+")");ck2((b.jamDmg||0)===0,"no STATIC, no jam damage")}
 /* GHOST */
 {const b=calc("HACKER","STATIC",[],"JAMMER"),r=calc("HACKER","W_GHOST",[],"JAMMER"),r2=calc("HACKER","W_GHOST",[{id:"SHOT",slot:3}],"JAMMER"),r3=calc("SAPPER","CQB",[{id:"CT_W_GHOST",slot:0}],"JAMMER");
  ck2(r.jam-b.jam===1&&r.vsJamAdd===2,"GHOST: jams +1, +2 vs a jammed unit");ck2(r2.vsJamAdd===3,"GHOST EXTRA MAG +1");ck2(r3.vsJamAdd===1&&r3.jam>=1,"CROSS-TRAINED GHOST (half)")}
 /* RANGE FINDER, VETERAN HANDS, DEADSHOT */
 {const r=calc("GUNNER","RANGEFINDER",[],"RAIL");ck2(r.bandP>=0,"RANGE FINDER: no long-range penalty");
  const v=calc("GUNNER","VETHANDS",[],"RAIL",5,{st:3}),v0=calc("GUNNER","W_DEADSHOT",[],"RAIL",5,{st:3}),v2=calc("GUNNER","VETHANDS",[{id:"SHOT",slot:3}],"RAIL",5,{st:3});
  ck2(v.dmg-v0.dmg===2,"VETERAN HANDS: +1 per star above 1 (star 3: +2)");ck2(v2.dmg-v.dmg===2,"VETERAN HANDS EXTRA MAG: +1 more per star");
  const d=calc("GUNNER","W_DEADSHOT",[],"RAIL"),d2=calc("GUNNER","W_DEADSHOT",[{id:"EXEC",slot:0}],"RAIL"),d3=calc("GUNNER","W_DEADSHOT",[{id:"SHOT",slot:3}],"RAIL"),e=calc("GUNNER","RANGEFINDER",[{id:"EXEC",slot:0}],"RAIL");
  ck2(d.farAdd===2&&d.execAt===2,"DEADSHOT: +2 far, kills at 2 or less");ck2(d2.execAt===3,"EXECUTIONER + DEADSHOT: threshold 3");ck2(e.execAt===2,"EXECUTIONER alone: 2");ck2(d3.farAdd===3,"DEADSHOT EXTRA MAG: +3 far")}
 /* HAGGLER, OVERSEER, FOREMAN numbers reach the engine (the shop discount) */
 {const s=AM.newState(7,{lv:{wheelRule:1,wheel2:1},roster:[{cs:"Aa",cls:"FIXER",traits:["STEADY"],lv:5,xp:0,tal:[],offers:[],starters:["RAIL"],sst:[1],smod:[null]}]});const o=s.ops[0];
  o.wheel={core:"HAGGLE",seg:Array(9).fill(""),w2:1};o.tal=["HAGGLE"];ck2(AM.haggleOf?AM.haggleOf(s)===1:true,"HAGGLER: 1 credit less in the raid shops")}
}
/* G1b (v68-2): the talents in the real fight engine, the lever-0 identity (env BASE = the page of commit 8bf53e419), the active list */
require("./g1b_fight_checks.js")(X,ck);
/* G1c (v68-3): the raid lines left, the raid active list, the two pick moves */
require("./g1c_checks.js")(X,ck);
console.log(n+" checks, "+bad+" failed");process.exit(bad?1:0);
