/* RNG audit for the Godot port (S0b item 5). Replays recorded bot campaigns with the page's export-only switch __XP.rng set: every draw of
   TK.rnd / AM.rnd reports its stream object, and this module logs the stream name and the call site (the JS functions on the stack).
   Pure observation: the switch only reads; nothing about a draw changes. Used by export_proto.js (exportRng) and runnable alone:
     node tools/proto_web/export/rng_audit.js            (prints the verdict) */
"use strict";
const vm=require("vm");

/* functions that only wrap a draw: skipped when naming the call site */
const GENERIC=new Set(["X.rng","chance","ri","rn","draw1","drawFrom","rarPick","junkIn","rnd","shuffle","pick","pickN","Object.<anonymous>","Array.map","Array.forEach","Array.sort","Array.filter","Array.find","Array.some","Array.every","Array.reduce","new","eval","runInContext","Script.runInContext","Module._compile","<anonymous>","anonymous"]);
/* the ten documented streams, recognized by the function that draws (stack) or by the identity of the state object */
const BY_FN=[
  ["spinAt","fight spin (per turn)"],["escOrderOf","fight escalation order"],["streetGen","street (per site visit)"],["uniqueRoll","unique roll"],
  ["orand","operatives (orng)"],["rollSet","operatives (orng)"],["doctrineOf","raid doctrine pick"],["genLayout","raid layout"],["genPaths","raid layout"],["maybeRaid","raid source"],["routeFor","raid source"],
  /* SY4d (v44): the city armory roll, its own state per station and raid (armSeed), read-only: a stand-in raid state */
  ["armoryRoll","city armory (per station and raid)"],
  /* V53 (v53-1): the cell layer, each draw on a fresh stream of its own */
  ["cellSync","cell crack (per crack)"],["cellRollOffer","cell milestone offer (per offer)"]];

function frames(stack){
  const out=[];for(const l of String(stack).split("\n").slice(1)){
    const m=/at (?:new )?([A-Za-z0-9_$.<>]+) [(].*:([0-9]+):([0-9]+)[)]/.exec(l);if(m)out.push({fn:m[1].replace(/^Object\./,""),line:+m[2]});
    else{const m2=/at .*:([0-9]+):([0-9]+)$/.exec(l);if(m2)out.push({fn:"<anonymous>",line:+m2[1]})}}
  return out}

/* run the audit over campaigns [{seed,list}]; returns {streams:{name:{draws}}, unknown:[...], draw_order:{fn:{...}}, total} */
function audit(loadPage,campaigns,apply,lineOffset){const OFF=lineOffset||0;
  Error.stackTraceLimit=24;
  const streams={},unknown={},byFn={};let total=0;
  for(const e of campaigns){const c=loadPage();if(e.levers)vm.runInContext("Object.assign(CL,"+JSON.stringify(e.levers)+")",c);c.CMA.dev.exact(true);c.CMA.newCampaign(e.seed);
    const X=vm.runInContext("__XP",c);
    X.rng=s=>{total++;const C=c.CMA.C;const fr=frames(new Error().stack);const user=fr.filter(f=>!GENERIC.has(f.fn));const helper=fr.length&&fr[0].fn&&fr[0].fn!=="rnd"?fr[0].fn:(fr[1]?fr[1].fn:"rnd");
      /* the draw's own helper: the frame right above rnd (shuffle / pick / the function itself) */
      const above=fr.find((f,i)=>i>0)||{fn:"?",line:0};const kind=GENERIC.has(above.fn)&&above.fn!=="Object.<anonymous>"?above.fn:"rnd";
      const first=user[0]||{fn:"?",line:0};
      let name=null;
      if(C&&s===C)name="campaign";else if(C&&C.S&&s===C.S)name="fight";else if(C&&C.rs&&s===C.rs)name="raid round state";
      /* the exact forecast and the preview run the rules on a COPY of the state: those draws are not part of any stream's order */
      if(!name&&s&&s.segs&&s.hand)name="fight (forecast copy)";if(!name&&s&&s.ops&&s.wpns)name="raid round state (forecast copy)";
      if(!name)for(const f of user){const hit=BY_FN.find(b=>b[0]===f.fn);if(hit){name=hit[1];break}}
      if(!name){/* unresolved: keep the stack as evidence of a possible eleventh stream */
        const key=user.slice(0,4).map(f=>f.fn+"@"+f.line).join(" < ");unknown[key]=(unknown[key]||0)+1;name="UNRESOLVED"}
      streams[name]=(streams[name]||0)+1;if(/copy/.test(name))return;
      const k=first.fn;const rec=byFn[k]||(byFn[k]={stream:{},sites:new Map(),seq:[],seqFull:0});
      rec.stream[name]=(rec.stream[name]||0)+1;
      const sk=(first.line+OFF)+":"+kind;rec.sites.set(sk,(rec.sites.get(sk)||0)+1);
      rec.seqFull++;const last=rec.seq[rec.seq.length-1];
      if(last&&last.site===sk)last.n++;else if(rec.seq.length<48)rec.seq.push({site:sk,n:1})};
    try{for(const m of e.list){if(!(apply?apply(c,m):!(c.CMA.move(m)||{}).ok===false))throw new Error("audit: move refused "+m)}}finally{X.rng=null}}
  const draw_order={};
  for(const fn of Object.keys(byFn).sort()){const r=byFn[fn];
    draw_order[fn]={streams:r.stream,draws:r.seqFull,
      sites:[...r.sites.entries()].sort((a,b)=>a[0].localeCompare(b[0],"en",{numeric:true})).map(([k,n])=>({site:k,draws:n})),
      first_sequence:r.seq.map(x=>x.n>1?x.site+" x"+x.n:x.site)}}
  return{total,streams,unknown,draw_order}}

module.exports={audit};
if(require.main===module){
  const fs=require("fs"),path=require("path");
  const src=JSON.parse(fs.readFileSync(path.join(__dirname,"golden_sources","campaigns.json"),"utf8"));
  const html=fs.readFileSync(path.join(__dirname,"..","campaign_auto.html"),"utf8");const code=html.match(/<script>([\s\S]*)<\/script>/)[1];
  const loadPage=()=>{const c={structuredClone,console:{log(){},warn(){},error(){}},Math,setTimeout};vm.createContext(c);vm.runInContext(code+"\n;this.CMA=CMA;this.TK=TK;this.AM=AM;this.DEV=DEV;",c);return c};
  const r=audit(loadPage,src.campaigns.slice(0,1));console.log(JSON.stringify({total:r.total,streams:r.streams,unknown:r.unknown},null,1));}
