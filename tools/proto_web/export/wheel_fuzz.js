#!/usr/bin/env node
/* V54 fuzz: N random-move campaigns x M moves on the page API (legal() ids only), wheelRule on. At fixed moves every crew member is granted a level-up
   offer (the wheel's own roll on a scratch stream) and random placements, valid and not, are tried through AM.pickTalent: a refused one must change
   nothing, a placed one must keep wheel and tal consistent. Reports throws, no-legal-move states and wheel invariant breaks.
   node tools/proto_web/export/wheel_fuzz.js [campaigns=10] [moves=300] [first seed=1] */
"use strict";
const path=require("path");
const X=require(path.join(__dirname,"..","balance","load.js"));X.FCS.bot=1;
const N=+process.argv[2]||10,M=+process.argv[3]||300,S0=+process.argv[4]||1;
const addB=(C,cls)=>{const o=structuredClone(C.crew[0]);o.id=C.oidN++;o.cs="Bn"+o.id;o.cls=cls;o.spot=null;delete o.wheel;o.tal=[];C.crew.push(o);if(C.ops&&!C.ops.includes(cls))C.ops.push(cls)};/* G3=1 (v70-1): two benched operatives of other classes join at move 30, and an assist: move is taken 30% of the time (the assist moves are reachable) */
const G3=!!process.env.G3;let asm=0;
let throws=0,stuck=0,broke=0,total=0,placed=0,refused=0,talentMoves=0,replaced=0,discarded=0,skipMoves=0,hol=0;const G1C=!!process.env.G1C;/* G1C=1 (v68-3): the first operative holds SECOND HOLSTER from move 60, so holster: moves are in the legal list */
const inv=(C,where)=>{for(const o of C.crew){if(!o.wheel)continue;const w=o.wheel;const own=[w.core,...w.seg].filter(x=>x).sort().join();if(own!==o.tal.slice().sort().join()){broke++;console.log("BROKEN wheel vs tal",where,o.cs,own,"|",o.tal.join());return}
  if(w.seg.length!==9){broke++;console.log("BROKEN seg length",where,o.cs);return}}};
for(let k=0;k<N;k++){const seed=S0+k;let r=(seed*2654435761)>>>0;const rnd=()=>{r=(Math.imul(r,1664525)+1013904223)>>>0;return r/4294967296};
  const C=X.newCampaign(seed);X.setCUR(C);
  for(let i=0;i<M&&C.screen!=="end";i++){let L;try{L=X.legal(C).filter(m=>m.id&&m.id!=="restart"&&m.id!=="new")}catch(e){throws++;console.log("THROW legal",seed,i,String(e.stack).split("\n").slice(0,3).join(" | "));break}
    if(!L.length){stuck++;console.log("NO LEGAL MOVE",seed,i,C.screen);break}
    if(G1C&&i===60&&C.crew[0]&&C.w2){const o0=C.crew[0];if(!o0.offers.length){const w=o0.wheel&&o0.wheel.w2?o0.wheel:{core:"",seg:Array(9).fill(""),w2:1};if(!w.seg.includes("HOLSTER")){const f=w.seg.findIndex((x,q)=>q<3&&x==="");if(f>=0){w.seg[f]="HOLSTER";o0.wheel=w;o0.tal=[w.core,...w.seg].filter(x=>x)}}}}
    if(i%40===20){/* grant level-ups and try placements through the page's own pickTalent (scratch raid stream) */
      const fake={lv:{...X.AM.LVDEF,wheelRule:1,wheel2:C.w2?1:0},rng:(seed*977+i)|0,ops:C.crew,wpns:[],noTraits:false,tOnly:null,result:null};
      for(const o of C.crew){if(o.lv>=5&&!o.offers.length&&!(o.wheel&&X.AM.WH.target(o)!==null))continue;/* V59b: at level 5 a sheetFull wheel keeps being offered sheets */if(o.offers.length<2){o.lv=Math.min(5,o.lv+1);const off=X.AM.rollOffer(fake,o);if(off.length)o.offers.push(off)}
        /* G1b: the legal list's own talent moves (AM.WH.moves is what the screens list as talent:OP@I@PL): a listed move must be accepted */if(o.offers.length&&rnd()<0.6){const mv=X.AM.WH.moves(o);if(mv.length){const m=mv[Math.floor(rnd()*mv.length)];let ok2=false;try{ok2=X.AM.pickTalent(fake,o.id,m.i,m.pl)}catch(e4){throws++;console.log("THROW legal talent move",seed,i,o.cs,String(e4.stack).split("\n").slice(0,3).join(" | "))}if(ok2)talentMoves++;else{broke++;console.log("LISTED TALENT MOVE REFUSED",seed,i,o.cs,m.i,m.pl)}inv(C,seed+":"+i)}}
          
        let g=0;while(o.offers.length&&g++<6){if(rnd()<0.5)break;/* G1b: half the time the offer is left waiting, so the legal list offers its talent moves to the random walk */if(X.AM.wSkipOk(o)&&rnd()<0.3){const sn=JSON.stringify(o.wheel);let k2=false;try{k2=X.AM.skipTalent(fake,o.id)}catch(e3){throws++;console.log("THROW skip",seed,i,o.cs,String(e3.stack).split("\n").slice(0,3).join(" | "))}if(k2){discarded++;if(JSON.stringify(o.wheel)!==sn){broke++;console.log("SKIP CHANGED WHEEL",seed,i)}}continue}
          const e=o.offers[0][Math.floor(rnd()*o.offers[0].length)];const idx=o.offers[0].indexOf(e);const pls=["","012","021","102","120","201","210","01","0123","99","1x2","034","145","278","033","345","036"];const pl=e.core?(rnd()<0.3?"1":""):pls[Math.floor(rnd()*pls.length)];
          const occ=e.ring!=null&&o.wheel&&Array.from({length:X.AM.WH.CFG.ring_counts[e.ring]},(_,q)=>X.AM.WH.at(o.wheel,X.AM.WH.cell(e.ring,q))).some(v=>v!=="");const snap=JSON.stringify([o.wheel,o.tal,o.offers,o.traits]);let ok;try{ok=X.AM.pickTalent(fake,o.id,idx,pl)}catch(e2){throws++;console.log("THROW pick",seed,i,o.cs,pl,String(e2.stack).split("\n").slice(0,3).join(" | "));ok=null}
          if(ok){placed++;if(occ)replaced++}else{refused++;if(JSON.stringify([o.wheel,o.tal,o.offers,o.traits])!==snap){broke++;console.log("REFUSED PICK CHANGED STATE",seed,i,o.cs,pl)}}
          if(ok===null)break;if(!ok&&g>5)o.offers.shift()}
        inv(C,seed+":"+i)}}
    const TL=L.filter(m=>/^talent:/.test(m.id));/* G1b: a legal talent move (a waiting offer) is taken half the time, so the legal list's placements are exercised */let id=(TL.length&&rnd()<0.5?TL[Math.floor(rnd()*TL.length)]:L[Math.floor(rnd()*L.length)]).id;if(G1C&&rnd()<0.3){const q=L.filter(m=>/^holster:/.test(m.id));if(q.length)id=q[Math.floor(rnd()*q.length)].id}
    if(G3&&i===30){addB(C,["HACKER","GUNNER","FIXER","SAPPER"][seed%4]);addB(C,["SAPPER","FIXER","GUNNER","HACKER"][seed%4])}
    if(G3&&rnd()<0.3){const q=L.filter(m=>/^assist:/.test(m.id));if(q.length)id=q[Math.floor(rnd()*q.length)].id}
    try{const ok=X.doMove(C,id);total++;if(ok&&/^assist:/.test(id))asm++;if(ok&&/^holster:/.test(id))hol++;if(ok&&/^talent:/.test(id)){talentMoves++;if(/@skip$/.test(id))skipMoves++}}catch(e){throws++;console.log("THROW",seed,i,id,String(e.stack).split("\n").slice(0,3).join(" | "));break}
    inv(C,seed+":"+i)}
  console.log("seed",seed,"screen",C.screen,"moves",C.moves,"wheels",C.crew.filter(o=>o.wheel).length)}
console.log(`fuzz: ${N} campaigns, ${total} moves, throws ${throws}, no-legal-move ${stuck}, wheel breaks ${broke}, placements ${placed}, refused ${refused}, talent moves ${talentMoves}, replace placements ${replaced}, discards (direct) ${discarded}, discard moves (legal list) ${skipMoves}${G1C?`, holster moves ${hol}`:""}${G3?`, assists ${asm}`:""}`);process.exit(throws||stuck||broke?1:0);
