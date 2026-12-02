#!/usr/bin/env node
/* V58c fixture (port PK1): fixed talent stickers (stickerFixed), aimed /root repair (aimRepair), GLITCH out of the junk pool (junkGlitch).
   node tools/proto_web/export/sticker_fixture.js     Exit 0 = all checks hold. */
"use strict";
const path=require("path");
const X=require(path.join(__dirname,"..","balance","load.js"));X.FCS.bot=1;X.CL.wheel2=0;X.CL.corpAllAct=0;/* v78 CORPACT: this fixture checks the v77 fight rules */
let bad=0;const ck=(c,m)=>{if(!c){bad++;console.log("FAIL",m)}};
const W=X.AM.WH,ids=["DMG","SHOT","REACH","QUICK","TANK","EXEC","SKEET","AP","STAR"].filter(k=>X.AM.TALENTS[k]);
const mkState=lv=>X.AM.newState(7,{lv:{wheelRule:1},roster:[{cs:"Aa",cls:"GUNNER",traits:["STEADY"],lv:3,xp:0,tal:[],offers:[],starters:["RAIL"],sst:[1],smod:[null]}]});
const sheet=()=>({k:"DMG",m:["SHOT","REACH"],ring:0});
/* 1. replace by placing a sheet over an occupied segment */
for(const fixed of [1,0]){X.CL.stickerFixed=fixed;
 const s=mkState(),o=s.ops[0];o.wheel=W.empty();o.wheel.seg[0]="QUICK";o.wheel.seg[1]="TANK";o.tal=["QUICK","TANK"];
 const e=sheet();o.offers.push([e]);const cr0=s.credits;const why=W.why(o,e,"012");
 if(fixed){ck(why==="","stickerFixed 1: a sheet may name an occupied segment ("+why+")");const ok=X.AM.pickTalent(s,o.id,0,"012");
  ck(ok&&o.wheel.seg[0]==="DMG"&&o.wheel.seg[1]==="SHOT"&&o.wheel.seg[2]==="REACH","the new stickers sit on 0, 1, 2");
  ck(!o.tal.includes("QUICK")&&!o.tal.includes("TANK")&&o.tal.length===3,"the replaced stickers leave the talent list ("+o.tal.join()+")");
  ck(s.credits===cr0,"replace costs nothing");
  const own=[o.wheel.core,...o.wheel.seg].filter(x=>x).sort().join();ck(own===o.tal.slice().sort().join(),"wheel and talent list agree");
  /* the core still takes a signature only while empty */
  const s2=mkState(),o2=s2.ops[0];o2.wheel=W.empty();o2.wheel.core="W_DEADSHOT";const sg={k:"W_DEADSHOT",core:true};ck(W.why(o2,sg,"")!=="","the core still refuses a second signature")}
 else{ck(why!=="","stickerFixed 0: an occupied segment is refused");ck(!X.AM.pickTalent(s,o.id,0,"012")&&o.wheel.seg[0]==="QUICK","refused, nothing changed")}}
X.CL.stickerFixed=1;
/* 2. tal moves: refused everywhere, never listed */
{const C=X.newCampaign(7);X.setCUR(C);X.doMove(C,"op:SAPPER");X.doMove(C,"op:GUNNER");X.doMove(C,"start");const o=C.crew[0];
 o.wheel={core:"",seg:["DMG","SHOT","","","","","","",""]};o.tal=["DMG","SHOT"];o.offers=[];
 ck(C.wheelOn===1,"wheelRule on");const before=JSON.stringify(o.wheel);
 ck(X.doMove(C,"tal:"+o.id+"@0@2")===false&&X.doMove(C,"tal:"+o.id+"@0@1")===false&&JSON.stringify(o.wheel)===before,"tal moves refused, wheel untouched");
 ck(X.legal(C).filter(m=>/^tal:/.test(m.id)).length===0,"no tal move is listed");
 X.CL.stickerFixed=0;ck(X.legal(C).filter(m=>/^tal:/.test(m.id)).length>0,"stickerFixed 0: tal moves are listed again");X.CL.stickerFixed=1}
/* 3. aimed repair: any cracked wedge, preview == result, amount first aimed then lowest, bot aim order */
{X.CL.aimRepair=1;const C=X.newCampaign(3);X.setCUR(C);X.doMove(C,"op:SAPPER");X.doMove(C,"op:GUNNER");X.doMove(C,"start");
 C.hqHp=C.hqMax-5;X.cellSync(C);C.credits=500;const dm=C.cell.rootDmg.slice();ck(dm.length===5,"5 cracked");
 const L=X.legal(C).map(m=>m.id);/* on the map the workshop is listed as shop:* */for(const w of dm)ck(L.includes("shop:repair:"+w)&&L.includes("shop:hq:"+w),"repair aimed at wedge "+w+" listed (workshop and shop)");ck(L.includes("shop:repair")&&L.includes("shop:hq"),"plain repair listed");
 const amt=X.CL.repairAmt;X.CL.repairAmt=2;const aim=dm[3];const pv=X.cellRepairPreview(C,String(aim),2);ck(pv[0]===aim&&pv[1]===dm[0]&&pv.length===2,"preview: aimed first, then lowest ("+pv+")");
 ck(X.doMove(C,"ws:repair:"+aim),"aimed repair done");const left=C.cell.rootDmg.slice();ck(JSON.stringify(dm.filter(x=>!pv.includes(x)))===JSON.stringify(left),"result == preview ("+left+")");
 ck(X.doMove(C,"ws:repair")&&C.cell.rootDmg[0]!==left[0],"plain repair mends the lowest first");X.CL.repairAmt=amt;
 /* a cracked wedge's sticker is off until mended */
 const C2=X.newCampaign(3);X.setCUR(C2);X.doMove(C2,"op:SAPPER");X.doMove(C2,"op:GUNNER");X.doMove(C2,"start");
 const id=Object.keys(X.CELLDOC).find(k=>X.CELLDOC[k].effect&&!X.CELLDOC[k].combo_of.length&&!X.CELLDOC[k].new_1129);C2.cell.doc[4]=id;C2.hqHp=C2.hqMax-1;C2.cell.rootDmg=[4];X.cellRefresh(C2);
 const k0=JSON.stringify(C2.cell.fx);C2.credits=100;X.doMove(C2,"ws:repair:4");X.cellRefresh(C2);ck(k0==="{}"&&JSON.stringify(C2.cell.fx)!=="{}","the sticker on wedge 4 is off while cracked, on after the aimed repair")}
/* 4. GLITCH out of the corp junk pool */
{const kinds=(arch,boss)=>{const out=new Set();for(const k of Object.keys(X.TK.ARCHS)){}return out};
 const run=(jg,arch,boss)=>{X.CL.junkGlitch=jg;const seen=new Set();let ok=0;for(let sd=1;sd<=6;sd++){const cfg=X.TK.fightCfg({imps:[],ops:["GUNNER"],crew:[],first:false},{type:boss?"boss":"fight",f:boss?6:5,arch:boss?"boss":arch,pv:""});
   const deck=["BREACH","GUARD","BREACH","GUARD","BREACH","GUARD","BREACH","GUARD","BREACH","GUARD"].map((k,i)=>({id:i+1,k,up:false}));let S;try{S=X.TK.newFight(cfg,sd,deck)}catch(e){continue}
   for(let t=0;t<10&&!S.outcome;t++){X.TK.endTurn(S);for(const p of [S.hand,S.draw,S.discard,S.exh])for(const c of p)if(X.TK.CARDS[c.k]&&X.TK.CARDS[c.k].junk)seen.add(c.k);ok++}}return seen};
 for(const [arch,boss] of [["noise",0],["landfill",0]]){const a=run(1,arch,boss),b=run(0,arch,boss);console.log("  junk seen",arch,"junkGlitch 1:",[...a].join(",")||"-","| 0:",[...b].join(",")||"-");
  ck(!b.has("GLITCH"),arch+": no GLITCH at junkGlitch 0");if(arch==="noise")ck(a.has("GLITCH"),arch+": GLITCH at junkGlitch 1 (old behavior)")}
 /* boss phase 1 step 3: DUMP GLITCH -> NO DUMP (no other junk in its plan) */
 {const cfg=X.TK.fightCfg({imps:[],ops:["GUNNER"],crew:[],first:false},{type:"boss",f:6,arch:"boss",pv:""});const nm=jg=>{X.CL.junkGlitch=jg;const B=X.TK.newFight(cfg,1,[{id:1,k:"BREACH",up:false}]);B.bp=1;return X.TK.seqStepAt(B,3).nm};
  ck(/^DUMP GLITCH/.test(nm(1)),"boss phase 1 step 3 is DUMP GLITCH at junkGlitch 1");ck(/^NO DUMP/.test(nm(0)),"boss phase 1 step 3 is NO DUMP at junkGlitch 0")}
 X.CL.junkGlitch=0;
 const S=X.TK.newFight(X.TK.fightCfg({imps:[],ops:["GUNNER"],crew:[],first:false},{type:"fight",f:5,arch:"landfill",pv:""}),1,[{id:1,k:"BREACH",up:false}]);
 const txt=X.TK.seqCycle(S);ck(!/GLITCH/.test(txt),"the plan strip names no GLITCH ("+txt+")")}
X.CL.junkGlitch=1;
console.log(bad?"sticker fixture: FAILED "+bad:"sticker fixture: all checks hold");process.exit(bad?1:0);
