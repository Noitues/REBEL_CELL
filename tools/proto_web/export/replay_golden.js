#!/usr/bin/env node
/* Replays every golden run through a FRESH load of the page and compares each step's digest (and the forecast line) with the recorded one.
     node tools/proto_web/export/replay_golden.js [glob-substring]
   Exit code 0 only when every digest of every file matches. The digest functions are copied from export_proto.js (keep identical). */
"use strict";
const fs=require("fs"),vm=require("vm"),path=require("path");
const HERE=__dirname;const HTML=process.env.HTML||path.join(HERE,"..","campaign_auto.html");
const html=fs.readFileSync(HTML,"utf8");const code=html.match(/<script>([\s\S]*)<\/script>/)[1];
function canon(v){if(v===null||typeof v!=="object")return JSON.stringify(v===undefined?null:v);if(Array.isArray(v))return "["+v.map(canon).join(",")+"]";return "{"+Object.keys(v).sort().map(k=>JSON.stringify(k)+":"+canon(v[k])).join(",")+"}"}
const cardTag=c=>c.id+":"+c.k+(c.up===2?"++":c.up?"+":"");
const stStr=o=>Object.keys(o||{}).sort().map(k=>k+"="+o[k]).join(",");
function sortedObj(o){const r={};for(const k of Object.keys(o||{}).sort())r[k]=o[k];return r}
function fightDigest(C,TKx){
  const S=C.S;if(!S)return null;
  let plan=null;try{const st=TKx.seqStepAt(S,S.turn);plan=st?st.nm:null}catch(e){}
  let ptr=null;try{ptr=TKx.ptrs(S)}catch(e){}
  return{screen:C.screen,turn:S.turn,rot:S.rot,energy:S.en,phase:S.ph,outcome:S.outcome,health:[S.rhp==null?null:S.rhp,S.rhpMax==null?null:S.rhpMax],
    segments:S.segs.map(g=>g.owner[0]+":"+g.type+":"+g.hp+":"+(g.virus||0)+":"+stStr(g.st)),
    pointers:ptr,intent:S.intent,intent2:S.intent2,hand:S.hand.map(cardTag),draw_pile:S.draw.map(c=>c.id),discard_pile:S.discard.map(c=>c.id),exhaust_pile:S.exh.map(c=>c.id),
    runner_status:sortedObj(S.rs),corp_status:sortedObj(S.cs),marks:sortedObj(S.marks),charges:S.charges,walls:S.walls,player_walls:S.pw,sealed:S.sealed,disarm:S.disarm,perm_disarm:S.permDis,
    plan_step:plan,chain:S.chain,esc_steps:S.escSteps,powers:sortedObj(S.powers),/* v61 BOSS1: only a fight with a boss1 spec carries this key, so every older digest is unchanged */...(S.b1?{boss1:{held:Object.keys(S.b1.held).sort(),outline:S.b1.out,seal_life:sortedObj(S.b1.life),cursor:S.b1.q,phase3_at:S.b1.p3at,barriers:TKx.b1Barriers(S),abilities_on:TKx.B1ABIL.map((a,k)=>TKx.b1On(S,k)?a.id:null).filter(Boolean)}}:{}),/* v75 BOSS2: only a fight with a boss2 spec carries this key, so every older digest is unchanged */...(S.b2?{boss2:{held:Object.keys(S.b2.held).sort(),buds:sortedObj(S.b2.bud),dc:S.b2.dc,rc:S.b2.rc,phase3_at:S.b2.p3at,abilities_on:TKx.B2ABIL.map((a,k)=>TKx.b2On(S,k)?a.id:null).filter(Boolean)}}:{}),/* v76 BOSS3: only a fight with a boss3 spec carries this key, so every older digest is unchanged */...(S.b3?{boss3:{held:Object.keys(S.b3.held).sort(),hq:S.b3.hq,plan:sortedObj(S.b3.plan),cursor:S.b3.cur,patients:sortedObj(S.b3.pat),phase2_at:S.b3.p2at,phase3_at:S.b3.p3at,triage_cards:[S.hand,S.draw,S.discard,S.exh].reduce((a,z)=>a+z.filter(c=>c.k==="TRIAGE").length,0),abilities_on:TKx.B3ABIL.map((a,k)=>TKx.b3On(S,k)?a.id:null).filter(Boolean)}}:{}),/* v79 BOSS4: only a fight with a boss4 spec carries this key, so every older digest is unchanged */...(S.b4?{boss4:{held:Object.keys(S.b4.held).sort(),live:S.b4.live,lifted:Object.keys(S.b4.lift).sort(),offers_drawn:S.b4.off,offers_made:S.b4.offN,open_offer:S.b4.open,answers:S.b4.ans.map(x=>x.id+(x.acc?":accept@":":decline@")+x.t),asleep:S.b4.sleep,sleep_cursor:S.b4.cur,billed:S.b4.billed,bill_accepted:S.b4.bill,bill_done:S.b4.billDone,phase2_at:S.b4.p2at,phase3_at:S.b4.p3at,form_cards:[S.hand,S.draw,S.discard,S.exh].reduce((a,z)=>a+z.filter(c=>c.k==="FORM").length,0),esc_delay:S.escDelay||0}}:{})}}
function raidDigest(C,AMx){
  const R=C.rs;if(!R||C.screen!=="raid")return{screen:C.screen};
  let chainsReady=null;try{chainsReady=AMx.chainsReady(R).ready}catch(e){}
  const d={screen:C.screen,round:R.round,front:R.front,core:R.core,credits:R.credits,phase:R.phase,doctrine:R.doctrine,
    ops:R.ops.map(o=>[o.id,o.cls,o.lv,o.xp,o.spot,o.stn?(o.stn.kind==="site"?o.stn.site:o.stn.kind==="support"?"support:"+o.stn.from+":"+o.stn.side:"HQ"):null]),weapons:R.wpns.map(w=>AMx.dockOn(R)?[w.id,w.k,w.st,w.mod||"",w.hold||0,w.sock==null?null:w.sock]:[w.id,w.k,w.st,w.mod||"",w.hold||0]),devices:R.dev.map(x=>[x.id,x.k,x.cell,x.hp]),dev_inventory:R.dinv.map(x=>x.id),walls:R.walls,contested:sortedObj(R.contested),
    chains_ready:chainsReady,slots:(R.slots||[]).map(x=>[x.id,x.cell,x.kind,!!x.match,x.units])};
  const sr=C.rctx&&C.rctx.route&&C.rctx.route.sr;if(sr)d.site_raid={kind:sr.kind,target:sr.target,why:sr.why,n:sr.n,core:sr.core,lanes:sr.lanes.map(l=>[l.side,l.from,!!l.far]),rounds:R.lv.ROUNDS,core_max:R.lv.CORE,income:R.lv.INCOME,waves:R.waves.map(w=>w.length)};
  const v=C.rev;if(v&&v.round===R.round-1||v&&R.phase==="result"||v&&v.round===R.round)d.last_round={round:v.round,from:v.from,to:v.to,core_from:v.coreFrom,core_to:v.coreTo,kills:v.kills,breaches:v.breaches,contested:v.contested,chains:sortedObj(v.chains),
    frames:v.frames.map(f=>({t:f.t,queued:f.queued,units:f.units.map(u=>[u.id,u.k,u.hp,u.pos,u.lane,u.cell,u.st]),walls:f.walls,pops:f.pops,fired:f.fired,calls:f.calls,kills:f.kills}))};
  return d}
const hashS=s=>{let h=2166136261>>>0;for(let i=0;i<s.length;i++){h^=s.charCodeAt(i);h=Math.imul(h,16777619)>>>0}return h.toString(16)};
/* campaign-level state (every screen that is not a fight or a raid): enough to catch any drift in Heat, HQ, credits, crew, decks, sites */
function campDigest(C){
  const deck=op=>({n:op.deck.length,h:hashS(op.deck.map(cardTag).join(","))});
  const o={screen:C.screen,heat:C.heat,hq:[C.hqHp,C.hqMax],credits:C.credits,step:C.step,result:C.result||null,end_kind:C.endKind||null,safety_net:C.safetyNet,imps:C.imps.slice().sort(),hacks:C.hacks.slice(),kit:sortedObj(C.kit),
    ops_unlocked:C.ops.slice(),lost_ops:C.lostOps.map(x=>x.cs),
    crew:C.crew.map(x=>({cs:x.cs,cls:x.cls,lv:x.lv,xp:x.xp,traits:(x.traits||[]).slice(),tal:(x.tal||[]).slice(),...(x.wheel?{wheel:x.wheel.core+"|"+x.wheel.seg.join(",")}:{}),deck:x.deck?deck(x):null})),
    sites:C.city?C.city.sites.map(s=>s.id+":"+s.state+":"+(s.takenCount||0)).join(","):null,fights_n:C.fights?C.fights.length:0,raids_n:C.raids?C.raids.length:0,moves:C.moves,
    /* v37 stationed cells (SY1): where every operative stands, the pin, paid moves, launch counts, the pending advance */
    stations:C.stn?{at:sortedObj(C.stn.at),last:C.stn.last,paid:C.stn.paid,launches:sortedObj(C.stn.launches),regroup:C.stn.regroup.slice().sort((x,y)=>x-y),adv:C.adv?{op:C.adv.op,site:C.adv.site}:null,n:sortedObj(C.stn.n)}:null};
  /* v53 cell layer (cellRule 1 campaigns only; absent otherwise, so older goldens compare unchanged) */
  if(C.cellOn&&C.cell){const K=C.cell;o.cell={root_dmg:K.rootDmg.slice(),root_hits:K.rootHits,doc:Object.keys(K.doc).map(Number).sort((x,y)=>x-y).map(w=>w+":"+K.doc[w]).join(","),doc_ms:K.ms.slice(),doc_offer:K.offer.slice(),doc_q:K.q,doc_runs:K.runs,doc_held:K.held,scorch:K.scorch,fx:sortedObj(K.fx),combos:K.combos.map(x=>x.id+"@"+x.wedges.join("-")),bench:C.bench.slice()}}
  return o}
/* the raid aftermath (screen "after"): grade, Heat change, HQ damage, retake, take-back, credits, relic and recruit offer */
function afterDigest(C){const a=C.after;if(!a)return{screen:C.screen};
  return{screen:C.screen,aftermath:{grade:a.grade,tier:a.tier,doctrine:a.doctrine,rounds:a.rounds,reached:a.reached,killed:a.killed,leaked:a.leaked,front:a.front,core:a.core,core_max:a.coreMax,
    heat_before:a.heat,heat_delta:a.dh,heat_after:a.heatAfter,hq_before:a.hq0,hq_damage:a.hqDmg,hq_raw:a.hqRaw,hq_capped:a.hqCapped,hq_after:a.hqAfter,
    taken_back:a.taken&&!a.retaken?a.taken:null,retaken:a.retaken,retake_blocked_why:a.keptWhy,retake_heat:a.retakeHeat,contested:a.contested,route_sites:a.routeSites,route_fell:a.fell||[],route_stops:a.stops||null,
    credits_clean:a.credClean,credits_kept:a.credKept,credits_now:a.credNow,recruit_offered:a.recruit,relics_offered:a.relics,relic_taken:a.relicTaken,crew:a.crew,crew_stats:a.crewStats,syn:a.syn,procs:sortedObj(a.procs)},
    campaign:campDigest(C),recruit_pool:C.rcand?C.rcand.map(x=>x.cls||x.k||x):null}}
/* every other screen: the last fight's full final state is kept (a lost or won fight is not collapsed to {screen,last}) */
function otherDigest(C,ctxx){const o=campDigest(C);o.last=C.last?C.last.outcome||null:null;if(ctxx.__lf)o.last_fight=ctxx.__lf;return o}
function digestOf(ctxx){const C=ctxx.CMA.C;if(!C)return null;let d;
  if(C.screen==="raid")d=raidDigest(C,ctxx.AM);else if(C.screen==="fight"&&C.S){d=fightDigest(C,ctxx.TK);ctxx.__lf=JSON.parse(JSON.stringify(d))}
  else if(C.screen==="after")d=afterDigest(C);else d=otherDigest(C,ctxx);
  return JSON.parse(JSON.stringify(d))/* deep copy: the digest must not alias live state arrays */}
function movesOf(st){return st.moves.filter(l=>/^[a-z]/.test(l)&&!/[<>]|:N\b/.test(l.split(" — ")[0])).map(l=>({id:l.split(" — ")[0].trim().split(/\s+/)[0],line:l}))}
function lcg(seed){let x=(seed>>>0)||1;return()=>{x=(Math.imul(x,1103515245)+12345)&0x7fffffff;return x/0x80000000}}
function hashStr(s){let h=2166136261>>>0;for(let i=0;i<s.length;i++){h^=s.charCodeAt(i);h=Math.imul(h,16777619)>>>0}return h>>>0}
function loadPage(){const c={structuredClone,console:{log(){},warn(){},error(){}},Math,setTimeout};vm.createContext(c);vm.runInContext(code+"\n;this.CMA=CMA;this.TK=TK;this.AM=AM;this.DEV=DEV;",c);if(process.env.RC_LEVERS_CL)vm.runInContext("Object.assign(CL,"+process.env.RC_LEVERS_CL+")",c);if(process.env.RC_LEVERS_LV)vm.runInContext("Object.assign(TK.LV,"+process.env.RC_LEVERS_LV+")",c);return c}

function loadPage(){const c={structuredClone,console:{log(){},warn(){},error(){}},Math,setTimeout};vm.createContext(c);vm.runInContext(code+"\n;this.CMA=CMA;this.TK=TK;this.AM=AM;this.DEV=DEV;",c);if(process.env.RC_LEVERS_CL)vm.runInContext("Object.assign(CL,"+process.env.RC_LEVERS_CL+")",c);if(process.env.RC_LEVERS_LV)vm.runInContext("Object.assign(TK.LV,"+process.env.RC_LEVERS_LV+")",c);return c}
function startRun(c,scn,lv){c.CMA.dev.exact(true);if(lv&&Object.keys(lv).length)vm.runInContext("Object.assign(CL,"+JSON.stringify(lv)+")",c);/* v47: a golden may carry lever overrides */const r=vm.runInContext("CMA.scenario("+JSON.stringify(scn)+")",c);if(r&&r.ok===false)throw new Error("scenario failed")}
const GOLD=process.env.GOLD||path.join(HERE,"data","golden");/* env GOLD = another golden folder; RC_LEVERS_CL / RC_LEVERS_LV = JSON lever overrides applied to every fresh page (parity checks against older rules) */const filt=process.argv[2]||"";let bad=0,files=0,steps=0;
/* goldens carry their own header levers (V58e: the PIN58D shim is gone) */const lvOf=g=>g.levers||{};
const index=JSON.parse(fs.readFileSync(path.join(GOLD,"index.json"),"utf8"));
for(const e of index.files){if(filt&&!e.file.includes(filt))continue;const g=JSON.parse(fs.readFileSync(path.join(GOLD,e.file),"utf8"));files++;
  if(g.kind==="campaign"){/* full campaign: new campaign at the seed, every move in order, digest compared at each checkpoint */
    const c=loadPage();vm.runInContext("Object.assign(CL,"+JSON.stringify(lvOf(g))+")",c);/* V53: a stress golden carries CL overrides */c.CMA.dev.exact(true);c.CMA.newCampaign(g.seed);let fileBad=0,k=0;
    for(let i=0;i<g.moves.length;i++){const m=g.moves[i];let ok=true;if(m==="bot:brief_slots")vm.runInContext("botSlots(CMA.C)",c);else if(m==="bot:raid_setup"){const B=c.AM.BOT,s=c.CMA.C.rs;B.talents(s);B.auction(s);B.draft(s);B.devDraft(s);B.talents(s);B.setup(s);if(B.late(s)){B.talents(s);B.setup(s)}}else{const r=c.CMA.move(m);ok=!(r&&r.ok===false)}steps++;if(!ok){fileBad++;console.log("MISMATCH",e.file,"move",i,g.moves[i],"refused");break}
      while(k<g.checkpoints.length&&g.checkpoints[k].at===i+1){const ck=g.checkpoints[k++];const d=digestOf(c);if(canon(d)!==canon(ck.digest)){fileBad++;if(fileBad===1)console.log("MISMATCH",e.file,"checkpoint at move",ck.at,ck.kind,canon(d).slice(0,200),"vs",canon(ck.digest).slice(0,200))}}}
    if(k!==g.checkpoints.length){fileBad++;console.log("MISMATCH",e.file,"unreached checkpoints",g.checkpoints.length-k)}
    if(fileBad)bad++;continue}
  const c=loadPage();let scn=g.scenario||g.spec;startRun(c,scn,lvOf(g));let fileBad=0;
  for(let i=0;i<g.steps.length;i++){const st=g.steps[i];let fc=null;if(st.move==="end"||st.move==="round"){const mv=movesOf(c.CMA.state()).find(x=>x.id===st.move);fc=mv?mv.line:null}
    const r=c.CMA.move(st.move);const ok=(r&&typeof r==="object")?r.ok!==false:!!r;const d=digestOf(c);steps++;
    if(canon(d)!==canon(st.digest)||(st.forecast!==undefined&&st.forecast!==null&&fc!==st.forecast)){fileBad++;if(fileBad===1)console.log("MISMATCH",e.file,"step",i,st.move,canon(d).slice(0,200),"vs",canon(st.digest).slice(0,200))}}
  if(fileBad){bad++}}
console.log("replayed",files,"files,",steps,"steps,",bad,"files with mismatches");process.exit(bad?1:0);
