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
  const S=C.S;if(!S||C.screen!=="fight")return{screen:C.screen,last:C.last?C.last.outcome||null:null};
  let plan=null;try{const st=TKx.seqStepAt(S,S.turn);plan=st?st.nm:null}catch(e){}
  let ptr=null;try{ptr=TKx.ptrs(S)}catch(e){}
  return{screen:C.screen,turn:S.turn,rot:S.rot,energy:S.en,phase:S.ph,outcome:S.outcome,health:[S.rhp==null?null:S.rhp,S.rhpMax==null?null:S.rhpMax],
    segments:S.segs.map(g=>g.owner[0]+":"+g.type+":"+g.hp+":"+(g.virus||0)+":"+stStr(g.st)),
    pointers:ptr,intent:S.intent,intent2:S.intent2,hand:S.hand.map(cardTag),draw_pile:S.draw.map(c=>c.id),discard_pile:S.discard.map(c=>c.id),exhaust_pile:S.exh.map(c=>c.id),
    runner_status:sortedObj(S.rs),corp_status:sortedObj(S.cs),marks:sortedObj(S.marks),charges:S.charges,walls:S.walls,sealed:S.sealed,disarm:S.disarm,perm_disarm:S.permDis,
    plan_step:plan,chain:S.chain,esc_steps:S.escSteps,powers:sortedObj(S.powers)}}
function raidDigest(C){
  const R=C.rs;if(!R||C.screen!=="raid")return{screen:C.screen};
  const d={screen:C.screen,round:R.round,front:R.front,core:R.core,credits:R.credits,phase:R.phase,doctrine:R.doctrine,
    ops:R.ops.map(o=>[o.id,o.cls,o.lv,o.xp,o.spot]),weapons:R.wpns.map(w=>[w.id,w.k,w.st,w.mod||"",w.hold||0]),devices:R.dev.map(x=>[x.id,x.k,x.cell,x.hp]),dev_inventory:R.dinv.map(x=>x.id),walls:R.walls,contested:sortedObj(R.contested),
    slots:(R.slots||[]).map(x=>[x.id,x.cell,x.kind,!!x.match,x.units])};
  const v=C.rev;if(v&&v.round===R.round-1||v&&R.phase==="result"||v&&v.round===R.round)d.last_round={round:v.round,from:v.from,to:v.to,core_from:v.coreFrom,core_to:v.coreTo,kills:v.kills,breaches:v.breaches,contested:v.contested,
    frames:v.frames.map(f=>({t:f.t,queued:f.queued,units:f.units.map(u=>[u.id,u.k,u.hp,u.pos,u.lane,u.cell,u.st]),walls:f.walls,pops:f.pops,fired:f.fired,calls:f.calls,kills:f.kills}))};
  return d}
function digestOf(ctxx){const C=ctxx.CMA.C;if(!C)return null;const d=C.screen==="raid"?raidDigest(C):fightDigest(C,ctxx.TK);return JSON.parse(JSON.stringify(d))/* deep copy: the digest must not alias live state arrays */}
function movesOf(st){return st.moves.filter(l=>/^[a-z]/.test(l)&&!/[<>]|:N\b/.test(l.split(" — ")[0])).map(l=>({id:l.split(" — ")[0].trim().split(/\s+/)[0],line:l}))}
function lcg(seed){let x=(seed>>>0)||1;return()=>{x=(Math.imul(x,1103515245)+12345)&0x7fffffff;return x/0x80000000}}
function hashStr(s){let h=2166136261>>>0;for(let i=0;i<s.length;i++){h^=s.charCodeAt(i);h=Math.imul(h,16777619)>>>0}return h>>>0}
function loadPage(){const c={structuredClone,console:{log(){},warn(){},error(){}},Math,setTimeout};vm.createContext(c);vm.runInContext(code+"\n;this.CMA=CMA;this.TK=TK;this.AM=AM;this.DEV=DEV;",c);return c}

function loadPage(){const c={structuredClone,console:{log(){},warn(){},error(){}},Math,setTimeout};vm.createContext(c);vm.runInContext(code+"\n;this.CMA=CMA;this.TK=TK;this.AM=AM;this.DEV=DEV;",c);return c}
function startRun(c,scn,lv){c.CMA.dev.exact(true);if(lv&&Object.keys(lv).length)vm.runInContext("Object.assign(CL,"+JSON.stringify(lv)+")",c);/* v47: a golden may carry lever overrides */const r=vm.runInContext("CMA.scenario("+JSON.stringify(scn)+")",c);if(r&&r.ok===false)throw new Error("scenario failed")}
const GOLD=path.join(HERE,"data","golden");const filt=process.argv[2]||"";let bad=0,files=0,steps=0;
const index=JSON.parse(fs.readFileSync(path.join(GOLD,"index.json"),"utf8"));
for(const e of index.files){if(filt&&!e.file.includes(filt))continue;const g=JSON.parse(fs.readFileSync(path.join(GOLD,e.file),"utf8"));files++;
  const c=loadPage();let scn=g.scenario||g.spec;startRun(c,scn,g.levers);let fileBad=0;
  for(let i=0;i<g.steps.length;i++){const st=g.steps[i];let fc=null;if(st.move==="end"||st.move==="round"){const mv=movesOf(c.CMA.state()).find(x=>x.id===st.move);fc=mv?mv.line:null}
    const r=c.CMA.move(st.move);const ok=(r&&typeof r==="object")?r.ok!==false:!!r;const d=digestOf(c);steps++;
    if(canon(d)!==canon(st.digest)||(st.forecast!==undefined&&st.forecast!==null&&fc!==st.forecast)){fileBad++;if(fileBad===1)console.log("MISMATCH",e.file,"step",i,st.move,canon(d).slice(0,200),"vs",canon(st.digest).slice(0,200))}}
  if(fileBad){bad++}}
console.log("replayed",files,"files,",steps,"steps,",bad,"files with mismatches");process.exit(bad?1:0);
