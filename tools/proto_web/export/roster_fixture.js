#!/usr/bin/env node
/* V52 roster fixture (port PRS1 / PRS2): drives a bot campaign to its first netrun-complete reward page, then exercises take / bench / field / sell with
   the credits raised, and checks preview == paid on every step. Exit 0 = all checks hold.
     node tools/proto_web/export/roster_fixture.js [seed] */
"use strict";
const path=require("path");
const X=require(path.join(__dirname,"..","balance","load.js"));
X.FCS.bot=1;
const seed=+process.argv[2]||2;let bad=0;
const ck=(c,m)=>{if(!c){bad++;console.log("FAIL",m)}};
const C=X.newCampaign(seed);const pair=X.CMA_BOT.PAIRS[(seed-1)%6];
ck(C.screen==="ops"&&C.cand.length===X.CL.startOfferN&&C.candImp.length===C.cand.length,"start offer: "+X.CL.startOfferN+" pairs");
ck(!X.doMove0(C,"op:"+["SAPPER","HACKER","GUNNER","FIXER"].find(k=>!C.cand.some(o=>o.cls===k))),"a class that is not offered cannot be picked");
for(const m of X.CMA_BOT.startMoves(C,pair))X.doMove0(C,m);
ck(C.screen==="map"&&C.crew.length===1&&C.imps.length===1,"start: one operative and its implant");
ck(!X.legal(C).some(m=>m.id&&/^recruit:/.test(m.id)),"no recruit on the map");
X.CMA_BOT.runOne(seed,{C,ops:pair,stop:c=>c.screen==="nreward"});
ck(C.screen==="nreward","the bot reached the reward page");
ck(C.nr.length>0&&C.nr.length<=X.CL.rewardOfferN&&C.nr.some(e=>e.kind==="op"),"offer holds an operative and at most "+X.CL.rewardOfferN);
const n0=C.crew.length;C.credits=500;
const oi=C.nr.findIndex(e=>e.kind==="op");const pr=C.nr[oi].price,cr0=C.credits;
ck(X.doMove0(C,"nr:take:"+oi)&&C.screen==="map","take closes the page");ck(C.credits===cr0-pr,"price paid == preview ("+pr+")");
ck(C.crew.length===n0+1&&(C.crew.length<=X.CL.activeMax?C.bench.length===0:C.bench.length===1),"recruit past active places starts on the bench");
/* bench / field / sell on the map */
const ids=C.crew.map(o=>o.id);const first=ids[0];
if(C.crew.length>=2){ck(X.doMove0(C,"bench:"+ids[1])&&C.bench.includes(ids[1]),"bench");ck(!X.doMove0(C,"bench:"+ids[1]),"bench twice refused");ck(X.doMove0(C,"field:"+ids[1])&&!C.bench.includes(ids[1]),"field")}
const o=C.crew[C.crew.length-1];const cr1=C.credits;const price=Math.floor(X.CL.recruitCost*X.CL.sellPct/100)+Math.max(0,o.lv-1)*X.CL.sellPerLevel;
ck(X.doMove0(C,"sell:"+o.id)&&C.credits===cr1,"sell asks first (nothing paid)");
ck(X.legal(C).some(m=>m.id==="sell:"+o.id+":confirm"),"confirm move is listed");
ck(X.doMove0(C,"sell:"+o.id+":confirm")&&C.credits===cr1+price,"sell paid == preview ("+price+")");
ck(!C.crew.some(q=>q.id===o.id)&&!C.ops.includes(o.cls)&&C.crew.length===n0,"sold operative gone, class open again");
ck(!X.doMove0(C,"sell:"+o.id+":confirm"),"confirm without a pending sell refused");
console.log(bad?"roster fixture: "+bad+" failures":"roster fixture: all checks hold (seed "+seed+")");process.exit(bad?1:0);
