#!/usr/bin/env node
/* Prototype export for the Godot port (designer 2026-11-14). Run from the repo root:
     node tools/proto_web/export/export_proto.js [--no-golden]
   Loads tools/proto_web/campaign_auto.html in a vm (no DOM), reads its tables and writes pretty JSON under
   tools/proto_web/export/data/. No dependencies. Fails loudly if an expected table is missing. Deterministic:
   two runs give identical bytes. Hand-written functions are NOT run into data: their source text goes to
   data/code_only.json (the port must hand-write those behaviors) and the data holds "$fn:<path>" references. */
"use strict";
const fs=require("fs"),vm=require("vm"),path=require("path");
const HERE=__dirname;
const HTML=process.env.HTML||path.join(HERE,"..","campaign_auto.html");
const OUT=path.join(HERE,"data");
const NO_GOLDEN=process.argv.includes("--no-golden");
const html=fs.readFileSync(HTML,"utf8");
const code=html.match(/<script>([\s\S]*)<\/script>/)[1];
const ctx={structuredClone,console,Math,setTimeout};vm.createContext(ctx);
vm.runInContext(code,ctx);
const ev=e=>vm.runInContext(e,ctx);
const COUNTS={};
const CODE={};            /* "<table>.<id>.<field>" -> function source (behavior that lives only in code) */
const WARN=[];
function need(expr){let v;try{v=ev(expr)}catch(e){throw new Error("EXPORT FAILED: table missing: "+expr+" ("+e.message+")")}if(v===undefined||v===null)throw new Error("EXPORT FAILED: table empty: "+expr);return v}
/* JSON-safe, stable-order copy; functions become "$fn:<path>" and their source goes to CODE */
function ser(v,p){
  if(typeof v==="function"){CODE[p]=v.toString();return "$fn:"+p}
  if(v===null||typeof v!=="object")return typeof v==="number"&&!isFinite(v)?String(v):v;
  if(v instanceof Set)return [...v].map((x,i)=>ser(x,p+"["+i+"]")).sort();
  if(Array.isArray(v))return v.map((x,i)=>ser(x,p+"["+i+"]"));
  const o={};for(const k of Object.keys(v).sort())o[k]=ser(v[k],p+"."+k);return o}
/* optional table: null + a warning when it lives inside a closure of the page (not reachable from outside) */
function opt(expr){try{return ev(expr)}catch(e){WARN.push("not reachable from outside the page closure: "+expr);return null}}
/* source text of a top-level declaration that sits inside a closure of the page (not reachable at run time): cut out of the script text.
   A function is cut by brace matching, a const to the end of its line; a function cut is compiled to prove it is whole. */
function srcOf(name){
  let i=code.search(new RegExp("(^|\\n)\\s*function "+name+"\\s*\\("));
  if(i>=0){i=code.indexOf("function "+name,i);let d=0,q=null;const j=code.indexOf("{",i);
    for(let k=j;k<code.length;k++){const c=code[k];
      if(q){if(c==="\\")k++;else if(c===q)q=null;continue}
      if(c==="\""||c==="'"||c==="`"){q=c;continue}
      if(c==="{")d++;else if(c==="}"){d--;if(d===0){const s=code.slice(i,k+1);try{new Function("return "+s)}catch(e){WARN.push("srcOf("+name+") did not compile: "+e.message.slice(0,60))}return s}}}
    return null}
  const m=new RegExp("(^|\\n)\\s*const "+name+"\\s*=").exec(code);if(!m)return null;
  const a=m.index+m[0].indexOf("const ");const e=code.indexOf("\n",a);return code.slice(a,e<0?code.length:e)}
const sortById=a=>a.slice().sort((x,y)=>String(x.id).localeCompare(String(y.id)));
function write(rel,obj,count){const f=path.join(OUT,rel);fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,JSON.stringify(obj,null,1)+"\n");if(count!=null)COUNTS[rel]=count}
const tryTx=(f,...a)=>{try{const r=f(...a);return typeof r==="string"?r:null}catch(e){return null}};
const grp=d=>{const m=/^([^:]{2,40}):/.exec(d||"");return m?m[1]:null};

/* ------------------------------------------------------------------ 1. levers */
function exportLevers(){
  const TK=need("TK"),AM=need("AM"),CL0=need("CL0"),CLNAME=need("CLNAME");
  const rows=[];
  for(const k of Object.keys(TK.LVDEF))rows.push({id:k,domain:"netrun",default:TK.LVDEF[k],group:grp(TK.LVNAME[k]),description:TK.LVNAME[k]||null});
  const AMN=ev("AM.LVN");
  for(const k of Object.keys(AM.LVDEF))rows.push({id:k,domain:"raid",default:AM.LVDEF[k],group:grp(AMN&&AMN[k]),description:(AMN&&AMN[k])||null});
  const LV_PAIRS={};{const m=code.match(/const LEVERS=\[([\s\S]*?)\];/);if(m)for(const x of m[1].matchAll(/\["(\w+)","([^"]+)"\]/g))LV_PAIRS[x[1]]=x[2]}
  for(const r of rows)if(r.domain==="raid"&&r.description==null&&LV_PAIRS[r.id]){r.description=LV_PAIRS[r.id]}
  for(const k of Object.keys(CL0))rows.push({id:k,domain:"campaign",default:CL0[k],group:grp(CLNAME[k]),description:CLNAME[k]||null});
  const undoc=rows.filter(r=>r.description==null).map(r=>r.domain+"."+r.id);if(undoc.length)WARN.push("levers without a description: "+undoc.join(","));
  rows.sort((a,b)=>a.domain.localeCompare(b.domain)||a.id.localeCompare(b.id));
  write("levers.json",{note:"domain netrun = TK.LVDEF, raid = AM.LVDEF, campaign = CL0 (the live CL object may differ only by campaign-time overrides). An id can exist in two domains with different meaning.",levers:rows},rows.length);
}

/* ------------------------------------------------------------------ 2. netrun content */
function exportNetrun(){
  const TK=need("TK"),CARDS=TK.CARDS;
  const price=k=>ev("cardP")(k);
  const classOf={};for(const c of Object.keys(TK.CLASSCARDS)){for(const k of TK.CLASSCARDS[c].pool)(classOf[k]=classOf[k]||[]).push(c)}
  const buildOf={};for(const b of TK.BUILDS)for(const k of b.cards)(buildOf[k]=buildOf[k]||[]).push(b.id);
  const v18=ev("TK.V18B_MAP");const v18of={};for(const b of Object.keys(v18))for(const k of v18[b])(v18of[k]=v18of[k]||[]).push(b);
  const neutral=new Set(TK.NEUTRAL),pool=new Set(TK.POOL);
  const cards=[];
  for(const id of Object.keys(CARDS).sort()){const c=CARDS[id];const row={id,name:TK.cname(id),cost:c.cost,cost_up1:c.ucost!=null?c.ucost:c.cost,cost_up2:null,
    target:c.t,archetype:c.a,archetype_name:TK.ARCH_C[c.a]||null,rarity:c.r,kind:c.kd||"ATTACK",exhaust:!!c.ex,junk:!!c.junk,unique:!!c.uq,inn:!!c.inn,
    classes:(classOf[id]||[]).slice().sort(),neutral:neutral.has(id),in_pool:pool.has(id),builds:(buildOf[id]||[]).slice().sort(),builds_v18:(v18of[id]||[]).slice().sort(),
    price_credits:price(id),text_base:tryTx(c.tx,false,null),text_up1:tryTx(c.tx,true,null),text_up2:tryTx(c.tx,2,null),
    has_ok_rule:typeof c.ok==="function",has_why:c.why!==undefined&&typeof c.why!=="undefined",nm:c.nm||null,
    code:{fn:"$fn:TK.CARDS."+id+".fn",tx:"$fn:TK.CARDS."+id+".tx",ok:typeof c.ok==="function"?"$fn:TK.CARDS."+id+".ok":null}};
    try{row.cost_up2=TK.up2Cost(id);row.up2_rider=TK.up2Rider(id)}catch(e){row.cost_up2=null;row.up2_rider=null}
    if(row.text_base==null)WARN.push("card text not callable with a null state: "+id);
    if(c.uq){row.unique_def={build:c.ub,class:c.ucls,cost:ser(TK.UQCOST[id],"TK.UQCOST."+id)}}
    for(const f of ["fn","tx","ok"])if(typeof c[f]==="function")CODE["TK.CARDS."+id+"."+f]=c[f].toString();
    if(typeof c.why==="function")CODE["TK.CARDS."+id+".why"]=c.why.toString();else if(typeof c.why==="string")row.why=c.why;
    cards.push(row)}
  write("cards.json",{note:"text_* are the page's own card texts (they hold the numbers). The numbers live in the hand-written fn of each card: see code_only.json (TK.CARDS.<id>.fn). up1 = '+', up2 = '++' (the ++ rider: cost cut or rider text inside text_up2).",
    classes:Object.keys(TK.CLASSCARDS).sort().map(c=>({id:c,starter:TK.CLASSCARDS[c].starter,pool:TK.CLASSCARDS[c].pool})),neutral:TK.NEUTRAL,pool:TK.POOL,
    up2_riders:ser(TK.UP2TX,"TK.UP2TX"),cards},cards.length);
  /* implants */
  const imps=[];const impBuild=ev("TK.impBuild"),irar=ev("TK.irar"),impUpTx=ev("TK.impUpTx");
  for(const id of Object.keys(TK.IMPS).sort()){const r={id,name:TK.INAME[id],rarity:irar(id),price_credits:TK.IMPPRICE[id]!=null?TK.IMPPRICE[id]:ev("CL.priceImpDefault"),
    text:typeof TK.IMPS[id]==="string"?TK.IMPS[id]:tryTx(TK.IMPS[id]),spike:TK.SPIKES.includes(id),build:null,plus:null};
    try{r.build=impBuild(id)||null}catch(e){}
    try{r.plus=ser(impUpTx(id),"TK.impUpTx."+id)}catch(e){}
    imps.push(r)}
  const iupb=ser(TK.IUPB,"TK.IUPB");
  write("implants.json",{note:"plus = the implant's '+' version text (impUpTx). Build-specific upgrade riders: iupb (by build id).",iupb,implants:imps},imps.length);
  /* uniques */
  for(const k of Object.keys(TK.UQTX))CODE["TK.UQTX."+k]=TK.UQTX[k].toString();
  const uq=TK.UNIQS.slice().sort().map(k=>({id:k,name:TK.cname(k),build:CARDS[k].ub,class:CARDS[k].ucls,cost_def:ser(TK.UQCOST[k],"TK.UQCOST."+k),effect_text:tryTx(TK.UQTX[k]),effect_fn:"$fn:TK.UQTX."+k,text_base:tryTx(CARDS[k].tx,false,null),text_up1:tryTx(CARDS[k].tx,true,null)}));
  write("uniques.json",{note:"cost_def.k is the cost kind applied by applyUq (see code_only.json TK.UQCOST / UQTX for the hand-written parts).",uniques:uq,
    roll:{pct1:"CL.uniquePct1",pct2:"CL.uniquePct2",pct3:"CL.uniquePct3",perCampaign:"CL.uniquePerCampaign",offer:"CL.uniqueOffer",stream:"uqStream"}},uq.length);
  /* statuses */
  const st=Object.keys(TK.ST).sort().map(k=>{const s=TK.ST[k];const o={id:k,holder:s.h,side:s.side,duration_rule:s.dur,icon:s.ic,name:s.nm,text:tryTx(s.tx,1,null)||tryTx(s.tx,1)||tryTx(s.tx),text_fn:"$fn:TK.ST."+k+".tx",levers:[]};
    for(const f of Object.keys(s))if(typeof s[f]==="function")CODE["TK.ST."+k+"."+f]=s[f].toString();else if(!["h","side","dur","ic","nm"].includes(f))o[f]=ser(s[f],"TK.ST."+k+"."+f);
    if(o.text==null)WARN.push("status text not callable: "+k);return o});
  write("statuses.json",{note:"duration_rule: decay = loses 1 per tick/turn (see statusEnd in ENGINE_ORDER.md). DEBUFFS = the runner-side debuffs.",debuffs:TK.DEBUFFS,statuses:st},st.length);
  write("builds.json",{builds:ser(TK.BUILDS,"TK.BUILDS").slice().sort((a,b)=>a.id.localeCompare(b.id)),v18b_map:ser(TK.V18B_MAP,"TK.V18B_MAP"),v18b_neutral:TK.V18B_NEUTRAL,v18b_imps:TK.V18B_IMPS,counterK:TK.COUNTERK,newK:TK.NEWK},TK.BUILDS.length);
  const junk=Object.keys(CARDS).filter(k=>CARDS[k].junk).sort().map(k=>({id:k,name:TK.cname(k),cost:CARDS[k].cost,text:tryTx(CARDS[k].tx,false,null),why:typeof CARDS[k].why==="string"?CARDS[k].why:null,lever_burnHp:k==="BURN"?"burnHp":null,levers:({BURN:"burnHp",LEAK:"leakDmg, leakFloor, junkLeak",TOLL:"tollMax, junkToll",DEADCODE:"junkDead",HANDSHAKE:"junkHand"})[k]||null,playable_junk:!!CARDS[k].pl}));
  write("junk.json",{note:"v35: six junk kinds. BURN costs burnHp health at END TURN for each BURN in hand (healthTick); LEAK takes leakDmg integrity from the weakest segment per LEAK in hand at END TURN (never below leakFloor, resolve()); TOLL adds +1 (cap tollMax) to the cost of every other non-answer card while in hand (cost0); HANDSHAKE (playable_junk) must be played before any other non-answer card (playable / why); DEAD CODE and GLITCH only fill the hand (GLITCH is exhausted at END TURN). Junk is dumped by plan steps (plans.json: dc, lk, tl, hs, gl, bn). Answers (CARDS with ans:true: RECYCLE, SWEEP, DEFRAG) exhaust junk worst-first (JUNKPRI); the implant FILTER exhausts the first junk drawn each fight (draw1).",junk,uqJunk:ser(TK.uqJunk,"TK.uqJunk")},junk.length);
}

/* ------------------------------------------------------------------ 3. netrun corp: wheels, plans, strength table, protocols */
function exportCorp(){
  const TK=need("TK");const WS=TK.WSMAP,SEQS=TK.SEQS;
  const wheels=Object.keys(TK.ARCHS).sort().map(k=>{const a=TK.ARCHS[k];const o={id:k,plan_id:SEQS[k]?k:null,plan_steps:SEQS[k]||null,wall_seal_rule:WS[k]||null,beaten_by_builds:TK.BUILDS.filter(b=>b.counter===k).map(b=>b.id),
    is_counter_wheel:TK.COUNTERK.includes(k),is_new_kind:TK.NEWK.includes(k),crush_type:(TK.CRW[k]||null)};
    for(const f of Object.keys(a)){if(typeof a[f]==="function"){CODE["TK.ARCHS."+k+"."+f]=a[f].toString();o[f]="$fn:TK.ARCHS."+k+"."+f;const t=tryTx(a[f]);if(t!=null)o[f+"_text"]=t}else o[f]=ser(a[f],"TK.ARCHS."+k+"."+f)}
    const hb=TK.BUILDS.filter(b=>b.counter===k).map(b=>b.weak);if(hb.length)o.how_to_beat=TK.BUILDS.filter(b=>b.counter===k).map(b=>({build:b.id,answers:b.answers,weak:b.weak}));
    return o});
  write("wheels.json",{note:"layout = 12 starting segment types (type:count). rule = the wheel rule text. counters = the build the wheel is meant to counter... (see 'counters' and builds.json counter). plan_steps are ids into plans.json steps (SQ). wall_seal_rule is WSMAP (w=wall target rule, s=seal target rule).",wheels},wheels.length);
  const steps=Object.keys(TK.SQ).sort().map(k=>{const s=TK.SQ[k];return{id:k,...ser(s,"TK.SQ."+k)}});
  const bossPhases=ser(TK.BOSSSEQ,"TK.BOSSSEQ");
  write("plans.json",{note:"v45: with planRule 1 each fight uses the authored record of fight_plans.json instead of these cycles (the steps and their effects below stay the rule). SEQS: wheel id -> ordered list of plan step ids; the plan cycles (seqCycle / seqStepAt). WALL / SEAL / CRUSH / WAVE steps read the strength row (TIER wall, seal, crush, waveB/S/L) and the wheel's WSMAP rule. BOSSSEQ: boss phases (phase 1, phase 2 ...). Step behavior is hand-written in seqRun (code_only.json).",
    steps,plans:ser(SEQS,"TK.SEQS"),boss_phases:bossPhases,boss_notes:ser(TK.BOSSNOTE,"TK.BOSSNOTE"),crush_types:ser(TK.CRW,"TK.CRW"),wave_levers:Object.keys(ev("TK.LV")).filter(k=>/^wave|^crush|^wall|^seal/i.test(k)).sort().map(k=>({id:k,default:ev("TK.LVDEF")[k]}))},steps.length);
  const CLv=ev("CL");const rows=["1","2","3","4","5","6","elite","boss"];
  const cols={hp:"corp integrity added to every segment",wall:"walls per WALL cast",seal:"seals per SEAL cast",counter:"retakes per turn",flip:"taken-segment bonus (flip)",seq:"plans",shield:"plan shield +",plan:"plan strike +",pro:"protocol VOLLEY/TRACE damage +",hit:"direct trace health (0 on all rows in v34)",esc:"escalation starts this many turns earlier",crush:"CRUSH damage",waveB:"WAVE base",waveS:"WAVE step",waveL:"WAVE length",buff:"wheel buffs at start",p4:"elite: protocol 4 on"};
  const tiers=Object.fromEntries(rows.map(r=>[r,ser(TK.TIER[r],"TK.TIER."+r)]));
  const pick={};for(const k of Object.keys(CLv))if(/^stTier|^tierD|^tierHQ|^hqHeatHp|^bossHpBase|^bossShortHp|^hackBossHp|^hackEsc/.test(k))pick[k]=CLv[k];
  write("strength_table.json",{note:"TK.TIER rows (fightCfg reads row = node.tier for a fight, 'elite' for an elite room, 'boss' for the boss). Which row: the street node's tier = CL['stTier'+siteTier+layerBand] where layer band a = layers 1-3, b = 4-6, c = 7+ (streetTier); siteTier 4 = Corp HQ street. Reference cells T1 = row 3, T2 = row 4, T3a = row 5, T3b = row 6, BOSS = boss row at Heat REFDECK.BOSS_HEAT. Boss integrity adds hqHeatHp per Heat and bossHpBase. See fightCfg source in code_only.json (TK.fightCfg).",
    columns:cols,rows:tiers,selection_levers:pick,default_row_by_site_tier:{1:["stTier1a","stTier1b","stTier1c"].map(k=>CLv[k]),2:["stTier2a","stTier2b","stTier2c"].map(k=>CLv[k]),3:["stTier3a","stTier3b","stTier3c"].map(k=>CLv[k]),4:["stTier4a","stTier4b","stTier4c"].map(k=>CLv[k])}},rows.length);
  CODE["TK.fightCfg"]=TK.fightCfg.toString();CODE["TK.newFight"]=TK.newFight.toString();CODE["TK.endTurn"]=TK.endTurn.toString();CODE["TK.resolve"]=TK.resolve.toString();CODE["TK.play"]=TK.play.toString();
  const types=Object.keys(TK.TYPES).sort().map(k=>{const t=TK.TYPES[k];const p=TK.PRO[k]||{};return{id:k,hp:t.hp,glyph:t.g,fire_text:t.tx,fire_fn:typeof t.fn==="function"?"$fn:TK.TYPES."+k+".fn":undefined,protocol_name:p.nm||null,protocol_text:typeof p.tx==="function"?tryTx(p.tx):p.tx||null,protocol_fn:"$fn:TK.PRO."+k+".tx",raid_role:TK.RAID[k]||null,...Object.fromEntries(Object.keys(t).filter(f=>!["hp","g","tx"].includes(f)&&typeof t[f]!=="function").map(f=>[f,ser(t[f],"TK.TYPES."+k+"."+f)]))}});
  for(const k of Object.keys(TK.TYPES))for(const f of Object.keys(TK.TYPES[k]))if(typeof TK.TYPES[k][f]==="function")CODE["TK.TYPES."+k+"."+f]=TK.TYPES[k][f].toString();
  for(const k of Object.keys(TK.PRO))for(const f of Object.keys(TK.PRO[k]))if(typeof TK.PRO[k][f]==="function")CODE["TK.PRO."+k+"."+f]=TK.PRO[k][f].toString();
  write("protocols.json",{note:"Segment types (TYPES) and what their PROTOCOL does when the corp pointer arms and fires them (proto() in code_only: TK.PRO). 'fire' = what the segment does for its owner when a pointer lands on it (fire()). Glossary: kw.",types,kw:ser(TK.KW,"TK.KW"),pointer_levers:Object.keys(ev("TK.LV")).filter(k=>/^ptr|pointer|ghost|spin/i.test(k)).sort().map(k=>({id:k,default:ev("TK.LVDEF")[k]}))},types.length);
}

/* ------------------------------------------------------------------ 4. street, campaign, classes */
function exportCampaign(){
  const TK=need("TK"),AM=need("AM"),CL0=need("CL0");
  const pickL=re=>Object.fromEntries(Object.keys(CL0).filter(k=>re.test(k)).sort().map(k=>[k,CL0[k]]));
  const streetGen=ev("streetGen");const samples=[];
  for(const st of [1,2,3]){for(const seed of [1,2,3]){const g=streetGen(seed,st,{});samples.push({seed,site_tier:st,depth:g.depth,places:g.places,layers:g.layers.map(L=>L.map(n=>({id:n.id,layer:n.layer,row:n.row,type:n.type,arch:n.arch,tier:n.tier,links:n.links})))})}}
  {const g=streetGen(1,4,{boss:true});samples.push({seed:1,site_tier:4,hq:true,depth:g.depth,places:g.places,layers:g.layers.map(L=>L.map(n=>({id:n.id,layer:n.layer,row:n.row,type:n.type,arch:n.arch,tier:n.tier,links:n.links})))})}
  CODE["street.streetGen"]=streetGen.toString();CODE["street.enterNode"]=ev("enterNode").toString();CODE["street.finishFight"]=ev("finishFight").toString();CODE["street.rewardDone"]=ev("rewardDone").toString();CODE["street.nextNodes"]=ev("nextNodes").toString();CODE["street.nodeWheel"]=ev("nodeWheel").toString();
  write("street_gen.json",{note:"Street = CL.streetDepth layers of 1..4 nodes (rows 0-3), links forward; seed = Math.imul(seed,0x9E3779B1)^Math.imul(st+1,0x85EBCA6B)^0x1B873593 (stream 'street', see rng.json). The generation order (streetGen in code_only 'street.streetGen') is part of the contract: shuffles and chance() calls must happen in that order for identical streets. Node types: fight (ROUTER), elite, event (TERMINAL), shop (MAINFRAME), rack (SERVER RACK), boss. Rewards per node type: see the street flow in ENGINE_ORDER.md.",
    levers:pickL(/^(street|archMax|counterPct|counterAim|rack|elite|mf|terminal|linkExtra|stTier|hpLoss|patch|term|runHp|reward|heal)/),
    node_labels:ser(ev("NODE_LBL"),"NODE_LBL"),room_labels:ser(ev("ROOM_LBL"),"ROOM_LBL"),story_labels:ev("STORY_LBL"),places_mid:ev("PLACES_MID"),arch_pool_tier1:ev("ARCHK"),arch_pool_tier2plus:[...ev("ARCHK"),...TK.NEWK],counter_wheels:TK.COUNTERK,
    card_rarity_weights:Object.fromEntries(Object.keys(TK.LV).filter(k=>/^rw[CUR]\d$/.test(k)).sort().map(k=>[k,TK.LV[k]])),implant_rarity_weights:Object.fromEntries(Object.keys(TK.LV).filter(k=>/^iw[CUR]\d$/.test(k)).sort().map(k=>[k,TK.LV[k]])),
    offer_rules:"rollOffer(R,classes,n,rich,nClass): n cards, at least nClass from the class pools, rest neutral; weights rwC/rwU/rwR + tr where tr = 0 normal, 1 rich (street tier < 3) or 2 rich (tier 3); POWER kind only when rich. rollImps: weights iwC/U/R + 1 or 2 (tier 3).",
    samples},samples.length);
  const hacks=ev("HACKS").map(h=>({id:h.id,name:h.n,text:tryTx(h.tx)}));
  write("campaign.json",{note:"City, Heat, raid schedule, HQ, recruit, prices. Every number is a lever (levers.json domain campaign); this file groups them. Prices: removal = shopRemove + removeStep x uses; upgrade = shopUpgrade + upgStep x uses (up2: shopUpgrade + upg2Add + upg2Step x uses); transform = transformPrice + transformStep x uses; reroll = rerollBase + rerollStep x rerolls; flat card prices priceCardC/U/R; implant price table = implants.json; implant upgrade = impUpPrice + impUpStep x count; uniques: uniquePct1..3 chance per T3 rack, uniquePerCampaign, uniqueOffer.",
    corps:ev("CORPS"),city:{chains:ev("CHAIN_ID"),avenue_names:ev("AVE_NAMES"),cross_street_names:ev("XST_NAMES"),district_names:ev("DIST_NAMES"),hacks,hackBossHp:CL0.hackBossHp,hacksNeeded:CL0.hacksNeeded,
      site_levers:pickL(/^(city|siteUnits|hq|hack|reclaim|stTier|tierD|tierHQ|segPerAsset)/)},
    heat:pickL(/^(heat|purge|patrol|lieLow|ventClean|netRestoreHeat|shopHeat|raidVent)/),heat_thresholds:{levers:ev("THR_K"),values:ev("THR_K").map(k=>CL0[k])},
    raid_schedule:pickL(/^(raid|heatRaid|heat50|heat75|purgePct|hqRaidCap|hqHit|doctrineFrom|routeCost|retake|slot)/),
    recruit:pickL(/^(recruit|crewPlaces|starter|reward|relic|maxOps|distHp)/),
    prices:pickL(/^(price|shop|remove|upg|upg2|transform|reroll|buy|repair|order|impUp|unique|patch|depot|vault|credits)/),
    raid_routes:{note:"v47 (designer 2026-11-16): every raid routes through claimed sites and ends at our HQ; no special PURGE. Lever routeRule 1 (0 = v46: Heat 100 is the recalled PURGE). The order of resolution is ENGINE_ORDER.md section I. Route = [target, the claimed sites on its shortest street path to HQ (routeMaxStops counts the target; lowest site id breaks ties), HQ]. Stop 1 is exactly the v46 site raid; a stop that holds ends the raid; a stop that falls sends the surviving units (plus routeLeakCarry percent of the units that breached its core in the last round) and the waves not yet played to the next stop (rounds = max(routeMinRounds, rounds not yet played)); the HQ stop is fought by the operatives stationed at HQ when the raid began, HQ damage = routeHqDmg per unit that reaches it (routeHqPerUnit 1) capped by hqRaidCapPct.",levers:pickL(/^(route[A-Z]|siteRaid(WavePct|Hp|Rounds)100$)/),dead_with_routeRule_1:["purgePct","purgeRecall"],state_fields:{"C.rctx.stops":"route ids in order, last is HQ","C.rctx.stopIdx":"index of the stop being fought","C.rctx.fell":"ids of the sites that fell in this raid","C.rctx.supUsed":"operative ids that supported a fallen stop","C.rctx.carry":"{units:[{k,hp,lane}], waves:[[unit]], rounds, from} for the next stop, null at stop 1","C.rctx.slog":"one record per fallen stop","rec.fell, rec.stops":"raid record (aftermath)"},move_ids:"none added (continue, then deploy at the next stop)",log_records:"none added",golden_levers:"a golden entry may carry levers (selection.json raids[].levers); dock-purge-4 is recorded under routeRule 0",flow_code:["routeOn","routePath","routeStops","routeNext","applyCarry","routeLv","routeSeed","setupStop","settleCash","settleCrew","settleStock","stnFallback","routeFallTx","beginRaid","makeRaid","aftermath"].reduce((o,n)=>{try{CODE["campaign."+n]=ev(n).toString();o[n]="$fn:campaign."+n}catch(e){WARN.push("routes fn missing "+n)}return o},{})},
    merge_anytime:{note:"v46 (designer 2026-11-16): weapon merges at any time. Lever mergeAnytime 1 (0 = v45: merges only in raid setup). NO raid scenario golden is needed: the rule is the raid-setup rule itself (AM.mergePlan / AM.mergeN, fee mergeFee = s4Fee when the result is star 4) run on a stand-in state of one operative's weapons. Where it lives in the page: lkState, lkPlan, lkWhy, lkApply, lkMove, lkMoves, armWhy (mg), armMove (:m), campaign_auto.html. Stand-in state order = raid start order (equipped locker entries, starters, spare locker entries, shared carry, the bought weapon last), so the survivor is the same weapon as in setup: a starter first, else the lowest id equipped copy, else the lowest id. The survivor is never a carry copy (a carry-only set does not merge); consumed carry copies leave C.carry. Mods: the survivor keeps its mod, else takes the first consumed mod, the rest are lost (setup puts them in the raid mod bag; the city has none). Only on the city map (screen map, not in a netrun, not an advance choice); refused in a raid.",levers:pickL(/^mergeAnytime$/),move_ids:["lmerge:OPID:KEY:STAR (merge one set of the operative's weapons of that kind and star; fee only when the result is star 4)","arm:w:STATION:I@OPID:m (buy the armory offer and merge it at once with the operative's copies; the bought weapon is never stored, so a full locker is no reason to refuse and the spare cap can never be exceeded)"],state_fields:"none added: a merge edits op.keep (st, mod), op.sst / op.smod (a starter that is the survivor) and C.carry; C.cSpent.merge counts the star 4 fee",bot:"botLkMerge: the city bot merges every legal set before its other city moves",view:"Armory panel: MERGE button per distinct weapon of each operative at a station (red no match / max star), and +MERGE on an armory offer that completes a set"},
    stationing:{note:"v37 stationed cells (designer 2026-11-14). Every number is a lever (levers.json); stationing 0 = the v36 rules. Adjacency in this city: sites sit on a grid (column = tier 1..3, row = chain); adjacent = one step along a chain or one step to the next chain at the same tier; our HQ is next to every tier 1 site, the Corp HQ next to every tier 3 site. Station ids: HQ (our HQ) or a claimed site id.",levers:pickL(/^(stationing|stationCap|pinRule|restation|remoteHeat|raidToTrace|evacuate|reinforce)/),raid_levers:{stnSpread:AM.LVDEF.stnSpread,stnHqSpread:AM.LVDEF.stnHqSpread,CREW:AM.LVDEF.CREW},crew_places:CL0.crewPlaces,
      state_fields:{"C.stn.at":"operative id -> station (HQ or claimed site id)","C.stn.last":"id of the operative who launched the most recent netrun (the pin under pinRule 2 and 3), cleared when the next raid has resolved","C.stn.paid":"paid restation moves since the last raid (raises the credit price by restationStep each)","C.stn.launches":"station id -> netruns launched from it since the last raid (the trace road)","C.stn.regroup":"operative ids that may still restation once for free (pinRule 0), set when a raid resolves, cleared at the next launch","C.stn.n":"cumulative counters for reports","C.adv":"pending advance choice after a won netrun: {op, site}"},
      move_ids:["station:OPID@SITE|HQ:heat|cr|free","advance:yes|no","evac:OPID","site:SITE@OPID (a launch: reach is checked, a remote run adds remoteHeat)"],log_records:["launch","station","advance","evac"],
      pin_rules:["0 A locked cells","1 B paid restation","2 C last runner pinned, the rest free","3 last runner pinned, the rest at the price (default)"],
      flow_code:["stn","nbrIds","reachInfo","noRun","pinOf","stationWhy","stationMove","advMoves","advanceMove","rosterOf","raidForecast","traceSite","traceRoad","evacWhy","evacMove","stnAfterRaid","stnAnchor","stnAutoPlace"].reduce((o,n)=>{try{CODE["campaign."+n]=ev(n).toString();o[n]="$fn:campaign."+n}catch(e){WARN.push("stationing fn missing "+n)}return o},{})},
    relics:ser(ev("RELIC"),"RELIC"),starter_weapon_bias:ser(ev("STARTER_BIAS"),"STARTER_BIAS"),
    flow_code:["maybeRaid","beginRaid","finishFight","aftermath","claimSite","heatAdd","nextThr","genCity2","newCampaign"].reduce((o,n)=>{try{CODE["campaign."+n]=ev(n).toString();o[n]="$fn:campaign."+n}catch(e){WARN.push("campaign fn missing "+n)}return o},{})},Object.keys(CL0).length);
  /* classes */
  const classes=Object.keys(TK.OPS).sort().map(c=>({id:c,name:AM.CLS[c].n,netrun_archetype:TK.OPS[c].a,netrun_starter_cards:TK.OPS[c].cards,netrun_passive:TK.OPS[c].tx,raid_role_text:TK.OPS[c].raid,class_starter_deck:TK.CLASSCARDS[c].starter,class_pool:TK.CLASSCARDS[c].pool,
    raid_signature_traits:AM.CLS[c].sig,takeover_note:AM.CLS[c].tk,run_hp:CL0["runHp"+c],weapon_types:ev("STARTER_BIAS")[c],raid_lean:ev("ROLE")[c]||null,class_roles:ser(AM.CLASS_ROLES[c],"AM.CLASS_ROLES."+c)}));
  write("classes.json",{note:"starter_deck = TK.starterCards(class,CL.starterSize) takes the first CL.starterSize of class_starter_deck (plus core). run_hp = runHp<class> + runHpPerLv x level. Talents: level-ups offer 3 of talents.json (rollOffer in raid module, code_only 'AM.rollOffer'); XP thresholds XP2..XP5 (raid levers).",
    levels:{runHpPerLv:CL0.runHpPerLv,xp:[2,3,4,5].map(n=>AM.LVDEF["XP"+n])},classes,talents_file:"talents.json"},classes.length);
}

/* ------------------------------------------------------------------ 5. raid content */
/* like ser(), but a zero-argument function that returns a string becomes {text, $fn} */
function serT(v,p){
  if(typeof v==="function"){CODE[p]=v.toString();const t=tryTx(v);return t!=null?{"$fn":"$fn:"+p,text:t}:"$fn:"+p}
  if(v===null||typeof v!=="object")return v;
  if(Array.isArray(v))return v.map((x,i)=>serT(x,p+"["+i+"]"));
  const o={};for(const k of Object.keys(v).sort())o[k]=serT(v[k],p+"."+k);return o}
const byIdArr=(obj,p,idk)=>Object.keys(obj).sort().map(k=>({[idk||"id"]:k,...serT(obj[k],p+"."+k)}));
function exportRaid(){
  const AM=need("AM"),CL0=need("CL0"),AL=AM.LVDEF;
  const roleW=AM.ROLE_TAB.W,roleD=AM.ROLE_TAB.D;
  const SB=ev("STARTER_BIAS");
  const clsOfW={};for(const c of Object.keys(SB))for(const w of SB[c])(clsOfW[w]=clsOfW[w]||[]).push(c);
  const wpn=Object.keys(AM.WPN).sort().map(k=>{const w=AM.WPN[k];const o={id:k,name:w.n,abbr:w.ab,type_tags:w.tags,rarity:AM.RAR[w.rar]||w.rar,cost:w.cost,shots:w.shots!=null?w.shots:null,damage:w.dmg!=null?w.dmg:null,reach:w.rng!=null?w.rng:null,
    roles:roleW[k]||[],starter_bias_classes:(clsOfW[k]||[]).sort(),
    star3_rider:w.s3?serT(w.s3,"AM.WPN."+k+".s3"):null,star4_rider:w.s4?serT(w.s4,"AM.WPN."+k+".s4"):null,text:w.tx||null};
    for(const f of Object.keys(w))if(!["n","ab","tags","cost","shots","dmg","rng","rar","s3","s4","tx"].includes(f))o[f]=serT(w[f],"AM.WPN."+k+"."+f);
    return o});
  write("weapons.json",{note:"Stars: star 1 = base; 3 copies merge to star 2 (numbers scale, see merge / wCalc in code_only AM.*), star 3 = s3 rider, star 4 = s4 rider (star 2 has no rider). Reach shape: reachShape / shapeTx. Mods: mods.json.",
    reach_shape_levers:Object.fromEntries(Object.keys(AL).filter(k=>/reach|diamond|shape/i.test(k)).sort().map(k=>[k,AL[k]])),weapon_levers:Object.fromEntries(Object.keys(AL).filter(k=>/^(s4|star|merge|sell|WCOST|RARE|SIDEARM|rw)/.test(k)).sort().map(k=>[k,AL[k]])),weapons:wpn},wpn.length);
  write("mods.json",{note:"A mod fits a shooting weapon (REACH: also jamming). Price modCostS. Fit / strip: fitMod / stripMod.",mods:byIdArr(AM.MODS,"AM.MODS")},Object.keys(AM.MODS).length);
  const dev=Object.keys(AM.DEV).sort().map(k=>({id:k,...serT(AM.DEV[k],"AM.DEV."+k),roles:roleD[k]||[],signature_for_classes:Object.keys(AM.SIGDEV).filter(c=>AM.SIGDEV[c]===k)}));
  write("devices.json",{note:"hp / cost fields name raid levers (devHp, dcMine ...). Device behavior is hand-written (resolveRound / devAt).",link_effects:serT(AM.LINKFX,"AM.LINKFX"),devices:dev},dev.length);
  const slotLv=Object.fromEntries(Object.keys(CL0).filter(k=>/^ds[A-Z]|^raidWall|^slot/.test(k)).sort().map(k=>[k,CL0[k]]));
  write("emplacements.json",{note:"Asset kinds a claimed site can hold; slot kinds (SLOTK) are the defense slots a raid uses. Fortify levels: fortCost / fortify in code_only.",
    kinds:Object.keys(AM.ASSETS),asset_text:ser(AM.ASSETS,"AM.ASSETS"),slot_kinds:ev("SLOTK"),slot_text:ser(ev("SLOTTX"),"SLOTTX"),slot_levers:slotLv,turret_sites:ser(opt("TURRET_SITES"),"TURRET_SITES"),levers:Object.fromEntries(Object.keys(AL).filter(k=>/^(FWHP|TURD|CLAYD|fort|devFort|turret|clay)/i.test(k)).sort().map(k=>[k,AL[k]]))},Object.keys(AM.ASSETS).length);
  write("talents.json",{note:"A level-up offers 3 (rollOffer). Some talents stack (see pickTalent in code_only).",talents:byIdArr(AM.TALENTS,"AM.TALENTS"),xp_levers:[2,3,4,5].map(n=>AL["XP"+n])},Object.keys(AM.TALENTS).length);
  write("traits.json",{note:"A rolled operator gets 1 signature trait of its class (45% a second one at recruit, always for a veteran). synergies = trait x weapon-tag. pair_synergies = links between two classes.",traits:byIdArr(AM.TRAITS,"AM.TRAITS"),synergies:serT(AM.SYN,"AM.SYN"),class_signature:Object.fromEntries(Object.keys(AM.CLS).sort().map(c=>[c,AM.CLS[c].sig])),
    pair_synergies:ser(opt("SYS"),"SYS")},Object.keys(AM.TRAITS).length);
  const units=Object.keys(AM.UNITS).sort().map(k=>{const u=AM.UNITS[k];return{id:k,...serT(u,"AM.UNITS."+k),hp_value:typeof u.hp==="string"?AL[u.hp]:u.hp,hp_lever:typeof u.hp==="string"?u.hp:null}});
  write("units.json",{note:"spd = cells per tick, br = barricade smash, armor = hits of that damage or less do nothing unless they ignore armor.",units},units.length);
  const doc=Object.keys(AM.DOCTRINES).sort().map(k=>({id:k,...serT(AM.DOCTRINES[k],"AM.DOCTRINES."+k)}));
  write("doctrines.json",{note:"A doctrine reshapes the waves (doctrineWave) and says what counters it (ctr, pun). Order = DOK. Unlocked from Heat per CL.doctrineFrom.",order:AM.DOK,doctrines:doc,punish:ser(opt("DOCTRINE_PUN"),"DOCTRINE_PUN"),doctrine_synergy:ser(opt("DOCTRINE_SYN"),"DOCTRINE_SYN")},doc.length);
  const hpPct=ev("heatPctOf");const hpTable={};for(const h of [0,10,25,26,50,51,75,76,100])hpTable[h]=hpPct(h);
  write("raid_levels.json",{note:"Raid length and strength by Heat. Unit health scales by heatPctOf(heat) (raidHp25..100); waves = AM.FIGHTS letters (T B H R D S W M F E = unit ids).",
    levers:Object.fromEntries(Object.keys(CL0).filter(k=>/^(raidRounds|raidHp|heat75Pct|purgePct|heat50Hp|raidCounter|raidJam|raidTar|raidWall|raidTakeBack|raidKeep|raidCredits|doctrineFrom|heatRaidPct)/.test(k)).sort().map(k=>[k,CL0[k]])),
    raid_levers:Object.fromEntries(Object.keys(AL).filter(k=>/^(ROUNDS|TICKS|stepTicks|ENTRY|GAP|FRONTDEAD|WALLSUM|CORE|START|INCOME|HP[A-Z]|ARMORY|SHOP|REROLL)/.test(k)).map(k=>[k,AL[k]])),heat_hp_pct_samples:hpTable,fights:ser(AM.FIGHTS,"AM.FIGHTS"),raid_heats:ev("AM.RREF_HEATS")},Object.keys(AM.FIGHTS).length);
  const ch=AM.CHAINS.map(c=>{if(typeof c.tx==="function")CODE["AM.CHAINS."+c.id+".tx"]=c.tx.toString();return{id:c.id,need:c.need,text:tryTx(c.tx),fn:"$fn:AM.CHAINS."+c.id+".tx",extra:Object.fromEntries(Object.keys(c).filter(k=>!["id","need","tx"].includes(k)).map(k=>[k,ser(c[k],"AM.CHAINS."+c.id+"."+k)]))}});
  write("chains.json",{note:"A chain is ready when the crew holds a role from each 'need' group (crewRoles / chainsReady). The effect is hand-written in resolveRound.",chains:ch.sort((a,b)=>a.id.localeCompare(b.id))},ch.length);
  write("roles.json",{note:"ROLE_TAB: item -> roles for weapons (W), devices (D), mods (M), traits (T), talents (R).",roles:ser(AM.ROLES,"AM.ROLES"),role_order:AM.ROLEK,role_tab:ser(AM.ROLE_TAB,"AM.ROLE_TAB"),class_roles:ser(AM.CLASS_ROLES,"AM.CLASS_ROLES")},Object.keys(AM.ROLE_TAB).length);
  write("rbuilds.json",{note:"Raid builds: counter = the doctrine that counters them; answers = the pieces that beat that doctrine.",rbuilds:ser(AM.RBUILDS,"AM.RBUILDS").slice().sort((a,b)=>a.id.localeCompare(b.id)),rb19:ser(opt("RB19"),"RB19")},AM.RBUILDS.length);
  const lay=AM.LAYOUT_ORDER.map(id=>{const L=AM.LAYOUTS[id];let errs=[];try{errs=AM.layoutErrors(L)}catch(e){errs=["(layoutErrors failed: "+e.message+")"]}return{...ser(L,"AM.LAYOUTS."+id),validator_errors:errs}});
  const vsrc=AM.validateLayout.toString();CODE["AM.validateLayout"]=vsrc;
  const rules=[...vsrc.matchAll(/`([^`]*)`|"([^"]{12,})"/g)].map(m=>(m[1]||m[2]).replace(/\$\{[^}]*\}/g,"<x>"));
  write("layouts.json",{note:"Layout format: W,H grid (x right, y down), hq [x,y], paths [{cells:[[x,y],...]}] each ending at the HQ, sites = claimed-site cells on a path (defense slots), noBuild cells, spur. validator_rules are the error templates of validateLayout (a layout is legal when none fires); source: code_only AM.validateLayout. Order = LAYOUT_ORDER.",
    validator_rules:[...new Set(rules)],validator_levers:Object.fromEntries(Object.keys(AL).filter(k=>/^(layout|grid|mapM|noGo|spot|flank)/.test(k)).sort().map(k=>[k,AL[k]])),order:AM.LAYOUT_ORDER,layouts:lay},lay.length);
  write("site_slots.json",{note:"Defense slots on claimed sites: initSlots / slotCfg / supplyOf / refreshSlots / retakeRisk (code_only campaign.*).",
    levers:Object.fromEntries(Object.keys(CL0).filter(k=>/slot|supply|retake|reclaim|fort/i.test(k)).sort().map(k=>[k,CL0[k]])),slot_kinds:ev("SLOTK"),slot_text:ser(ev("SLOTTX"),"SLOTTX")},Object.keys(CL0).length);
  for(const n of ["TURRET_SITES","SYS","DOCTRINE_PUN","DOCTRINE_SYN","RB19","doctrineWave","wCalc","genLayout","genPaths"]){const s=srcOf(n);if(s)CODE["src."+n]=s;else WARN.push("source not found: "+n)}
  for(const n of ["initSlots","slotCfg","supplyOf","refreshSlots","retakeRisk","slotN","slotCostTotal","routeFor","raidCrew","raidCfg","makeRaid","doctrineOf","heatPctOf","nextStep","aftermath"]){try{CODE["campaign."+n]=ev(n).toString()}catch(e){WARN.push("campaign fn not reachable: "+n)}}
  for(const n of ["resolveRound","forecast","newState","rollOp","rollOffer","pickTalent","merge","buy","reroll","place","opCalc","gridFromLayout"]){const f=AM[n];if(typeof f==="function")CODE["AM."+n]=f.toString();else WARN.push("AM fn not reachable: "+n)}
}

/* ------------------------------------------------------------------ 6. reference sets, scenarios */
function exportRefs(){
  ev("CMP.scenarios()");/* builds the reference scenarios (lazily generated) */
  const RD=need("REFDECK"),refDeck=ev("refDeck");const decks=[];
  for(const id of Object.keys(RD.CORES).sort())for(const band of Object.keys(RD.GROWTH).sort())for(const cell of RD.TIERS){
    try{const r=refDeck(id,band,cell);decks.push({id:id+"/"+band+"/"+cell,build:id,band,cell,class:r.cls,strength_row:r.tier,boss:!!r.boss,deck:r.deck,deck_size:r.deck.length,implants:r.implants})}catch(e){WARN.push("refDeck failed "+id+" "+band+" "+cell+": "+e.message.slice(0,60))}}
  decks.sort((a,b)=>a.id.localeCompare(b.id));
  write("ref_decks.json",{note:"All REFDECK decks resolved (12 builds x 3 bands x 5 cells). deck entries: card id, + = upgraded, ++ = double upgrade. strength_row = TK.TIER row of the cell (cell_f: t1 3, t2 4, t3a 5, t3b 6, boss 6; boss cell adds BOSS_HEAT Heat). General implants: general_imps; neutral: neutral_imps.",
    cell_f:RD.CELL_F,boss_heat:RD.BOSS_HEAT,bands:Object.keys(RD.GROWTH),growth:ser(RD.GROWTH,"REFDECK.GROWTH"),cells:RD.TIERS,general_imps:RD.GENERAL_IMPS,neutral_imps:RD.NEUTRAL_IMPS,cores:ser(RD.CORES,"REFDECK.CORES"),decks},decks.length);
  const L=need("DEV.SCENARIOS");const meta={};for(const m of ev("CMP.scenarios()"))meta[m.id]=m;
  const all=L.map(x=>({id:x.id,name:x.name,kind:(meta[x.id]||{}).kind||null,group:(meta[x.id]||{}).grp||null,desc:(meta[x.id]||{}).desc||null,spec:ser(x.spec,"scn."+x.id)})).sort((a,b)=>a.id.localeCompare(b.id));
  const crews=all.filter(x=>x.id.startsWith("rref-"));
  if(crews.length!==60)WARN.push("expected 60 rref crews, found "+crews.length);
  write("ref_crews.json",{note:"The 60 raid reference crews (AM.rrefSpec): line x strength x Heat. spec = CMA.scenario(spec) input (kind raid).",lines:ser(ev("AM.RREF_LINES"),"AM.RREF_LINES"),heats:ev("AM.RREF_HEATS"),budget:ser(ev("AM.RREF_BUDGET"),"AM.RREF_BUDGET"),strength:ser(ev("AM.RREF_STR"),"AM.RREF_STR"),star:ser(ev("AM.RREF_STAR"),"AM.RREF_STAR"),crews},crews.length);
  write("scenarios.json",{note:"Every built-in scenario (DEV.SCENARIOS): CMA.scenario(id) builds it; spec is the declarative form (CMA.scenario(spec)). kind fight / boss / street / raid / city.",count:all.length,scenarios:all},all.length);
}

/* ------------------------------------------------------------------ 8. rng */
function exportRng(){
  const rnd=ev("TK.rnd");const imul=Math.imul;
  const samples=(init,n)=>{const s={rng:init|0};const out=[];for(let i=0;i<n;i++)out.push(rnd(s));return{initial_state:init|0,state_after:s.rng,values:out}};
  const seed=1;
  const fseed=ev("fightSeed")({seed:1,D:{st:1,seed:0,streetNo:0}},{id:11});
  const S=[
    {name:"campaign",used_for:"C.rng: city generation (genCity2: avenue / cross street names, site kinds, hack order), reward offers (rollOffer / rollPowers / rollImps take the campaign object as R), event rolls, shuffles of the street choice pools; the draw order inside each function is the contract",seed_expr:"(imul(seed,48271)+12345)|0",init:(imul(seed,48271)+12345)|0},
    {name:"operatives (orng)",used_for:"starter operative rolls (rollSet), recruit pools, relic order (aftermath); drawn through orand(C), the state is copied back to C.orng after every draw",seed_expr:"(imul(seed,0x85EBCA6B)^0x27D4EB2F)|0",init:(imul(seed,0x85EBCA6B)^0x27D4EB2F)|0},
    {name:"street (per site visit)",used_for:"streetGen(seed,st): layer sizes, links, node types, wheel archetypes, counter wheels (see street_gen.json); seed = the site seed (city) or the campaign seed; st = site tier (4 = Corp HQ)",seed_expr:"(imul(seed|0,0x9E3779B1)^imul(st+1,0x85EBCA6B)^0x1B873593)|0",init:(imul(seed|0,0x9E3779B1)^imul(1+1,0x85EBCA6B)^0x1B873593)|0,example:"seed 1, st 1"},
    {name:"fight",used_for:"newFight: the wheel layout shuffle (v45 plans: still run so the deck order is unchanged, the result is replaced by the plan), the deck shuffle, every later shuffle of the fight (draw pile reshuffle; with a plan the junk dump is NOT shuffled any more); seed = fightSeed(C,node) = (imul(C.seed,7919)+C.D.st*7907+(C.D.seed|0)*613+n.id*104729+(C.D.streetNo||0)*15485863+13)|0. NOTE the state is (seed*2654435761)|0 computed as a DOUBLE product then ToInt32: for |seed| above about 3.4e6 the product exceeds 2^53 and loses low bits; the port must reproduce the double product, not a 32-bit multiply",seed_expr:"(fightSeed*2654435761)|0",init:(fseed*2654435761)|0,example:"campaign seed 1, st 1, street seed 0, node id 11, fightSeed="+fseed},
    {name:"fight spin (per turn)",used_for:"ONLY with planRule 0 (v44; with a v45 plan the spins are plan data, see fight_plans.json): spinAt(seed,t): the corp pointer spin of turn t (a pick from SPINS and a magnitude 1-3); a fresh stream per turn, seed = the fight seed iseed",seed_expr:"(imul(seed|0,0x2545F491)^imul(t+1,0x9E3779B1))|0",init:(imul(fseed|0,0x2545F491)^imul(1+1,0x9E3779B1))|0,example:"fightSeed above, t=1"},
    {name:"fight escalation order",used_for:"ONLY with planRule 0 (v44; a v45 plan carries setup.escOrder): escOrderOf(seed,types): the order in which corp types are armed by the escalation",seed_expr:"(imul(seed|0,0x85EBCA6B)^0x51ED27)|0",init:(imul(fseed|0,0x85EBCA6B)^0x51ED27)|0,example:"fightSeed above"},
    {name:"unique roll",used_for:"uniqueRoll: one draw floor(rnd*100) against uniquePct(idx), then the offer pick",seed_expr:"(imul(C.seed|0,0x9E3779B1)^imul(idx+1,0x85EBCA6B)^0x00C0FFEE)|0",init:(imul(seed|0,0x9E3779B1)^imul(0+1,0x85EBCA6B)^0x00C0FFEE)|0,example:"seed 1, idx 0"},
    {name:"raid source",used_for:"maybeRaid / routeFor: which frontier site the raid starts at (one draw, floor(rnd*cands.length)); thr = the Heat threshold index, C.raids.length = raids so far",seed_expr:"(imul(C.seed,0x9E3779B1)^imul(thr+1,0x85EBCA6B)^(C.raids.length*0x27D4EB2F))|0",init:(imul(seed,0x9E3779B1)^imul(0+1,0x85EBCA6B)^(0*0x27D4EB2F))|0,example:"seed 1, thr 0, no raid yet"},
    {name:"raid round state",used_for:"AM.newState: raid shop rolls (weapons, devices, mods), rarity picks, operative trait / talent rolls inside the raid, wave composition (doctrineWave); seed = raidSeed(C) = (imul(C.seed,92821)+C.rctx.seed*68917+C.rctx.st*31)|0",seed_expr:"(imul(raidSeed,0x9E3779B1)^0x2C1B3A)|0",init:(imul(imul(seed,92821)+1*68917+1*31|0,0x9E3779B1)^0x2C1B3A)|0,example:"campaign seed 1, rctx.seed 1, st 1"},
    {name:"raid layout",used_for:"genLayout attempt loop: stream per attempt att (0..399)",seed_expr:"(imul((spec.seed|0)||1,0x9E3779B1)^imul(att+1,0x85EBCA6B))|0",init:(imul(1,0x9E3779B1)^imul(0+1,0x85EBCA6B))|0,example:"spec.seed 1, att 0"}
  ].map(s=>({...s,samples_seed_1:samples(s.init,20)}));
  write("rng.json",{note:"Algorithm 'mulberry32 variant' (the same in TK.rnd and AM.rnd). state is an int32; next(): t=(state=(state+0x6D2B79F5)|0); t=imul(t^(t>>>15),t|1); t^=t+imul(t^(t>>>7),t|61); value=((t^(t>>>14))>>>0)/4294967296. shuffle (Fisher-Yates from the end): for i=len-1..1: j=floor(next()*(i+1)); swap(i,j). pick(a)=a[floor(next()*len)]. Streams are plain {rng:int32} objects; the port must keep each draw in the same ORDER for bit-identical results, or may use another PRNG as long as every system has its own stream (then golden digests that depend on a draw cannot be matched: use the move lists with the stated seeds only with this exact algorithm). 20 sample values per stream for seed 1 follow.",
    algorithm:{name:"mulberry32 (variant, state advanced before mixing)",add_constant:"0x6D2B79F5",source:{"TK.rnd":ev("TK.rnd").toString(),"AM.rnd (module-internal, same text; checked)":(()=>{const m=code.match(/function rnd\(s\)\{[^\n]*/g);if(!m||m.length<2||m[0]!==m[1])WARN.push("TK.rnd and AM.rnd texts differ or are not both found");return m?m[m.length-1]:null})()},shuffle:ev("TK.shuffle").toString(),pick:ev("TK.pick").toString()},streams:S},S.length);
}

/* ------------------------------------------------------------------ 6b. opening rule (v42) */
/* v48: the escalation turn by turn past the caps: 6 plans of different rows, a player who plays nothing (the fight is kept alive: run health huge, the outcome cleared), the types the engine really armed on each END TURN */
const ENR=ev("(function(){const keys=[\"bunker:1\",\"berserk:3\",\"berserk:e5\",\"breach:6\",\"defuse:2\",\"boss:boss\"];const TURNS=40;const out=[]; for(const key of keys){const [arch,row]=key.split(\":\");const node=arch===\"boss\"?{type:\"boss\",tier:6,f:6,arch,pv:\"\"}:row[0]===\"e\"?{type:\"elite\",tier:+row.slice(1),f:+row.slice(1),arch,pv:\"\"}:{type:\"fight\",tier:+row,f:+row,arch,pv:\"\"};  const C=newCampaign(1);doMove0(C,\"op:SAPPER\");doMove0(C,\"op:HACKER\");doMove0(C,\"start\");const op=C.crew[0];const cfg=streetCfg(C,node,op,runMaxHp(op),runMaxHp(op));cfg.rhp0=99999;cfg.rhpMax=99999;  const S=TK.newFight(cfg,5,op.deck.map(x=>({...x})));const turns=[];const e0=cfg.escFrom;  for(let t=0;t<TURNS+e0;t++){S.outcome=null;const turn=S.turn;const n=TK.escN(S);const dmg=TK.rampDmg(S,TK.rampN(S));const ev2=TK.endTurn(S);if(n>0&&n<=TURNS)turns.push({enrage_turn:n,fight_turn:turn,armed_types:(ev2.arm||[]).filter(a=>a.esc).map(a=>a.type),integrity_added_to_every_corp_segment_so_far:(S.escSteps||0)*cfg.escHp,damage_ramp_added_to_corp_hits:dmg})}  out.push({plan:key,enrage_turn:e0,escalation_order:S.escOrder.slice(),turns})}return out})()");
{const oc=ev("openingCheck()"),START=ev("TK.OPEN_START"),PR=ev("TK.LV.planRule");
  write("sequence_check.json",{note:"v45 opening rule check over the authored fight plans (designer 2026-11-16). DETERMINISTIC now: a fight plan has no seed, so there is one case per wheel x strength row x start state and no seeds column. The first END TURN with nothing played may cost at most max_loss run health and must not break the start segment, for every plan x 4 classes x 6 start implants x Heat 0 / 100. One row per plan (wheels x rows 1-6 and e1-e6 = an elite on that strength row; the boss wheel, boss variants off); cases = 4 x 6 x 2 = 48 per row. With planRule 0 (v44) the check is the v42 seeded one and start_bonus_v44 is the table it needed; with planRule 1 the table is not read (its bonuses are folded into each plan's setup.start).",
    levers:{planRule:PR,openMaxLoss:ev("CL.openMaxLoss"),openGuard:ev("CL.openGuard"),openTries:ev("CL.openTries"),openHpCap:ev("CL.openHpCap")},start_bonus_v44:ser(START,"sequence_check.start_bonus_v44"),
    rows:oc.rows.map(r=>({plan:r.wheel+":"+r.row,wheel:r.wheel,row:r.row,cases:r.n,max_loss:r.maxLoss,mean_loss:r.meanLoss,start_segment_broke:r.broke,worst:r.worst})),violations:oc.violations.length,enrage_turn_by_turn:ENR},oc.rows.length)}
/* v45 fight plans: one record per wheel x strength row, named fields (the page stores arrays [spin, spin2, step, sig] per turn) */
{const P=need("TK.PLANS");const turn=r=>({spin:r[0],spin2:r[1],step:r[2],signature:!!r[3]});const tl=t=>({opening:t.opening.map(turn),loop:t.loop.map(turn)});
  const plans=Object.keys(P).sort().map(k=>{const p=P[k];const [wheel,row]=k.split(":");const o={id:k,wheel,row:row==="boss"?"boss":row[0]==="e"?{elite_on_strength_row:+row.slice(1)}:+row,
    setup:{segments_1_to_11:p.setup.types.map((t,i)=>({type:t,integrity:p.setup.hp[i]})),integrity_row_bonus_authored:p.setup.hpBonus0,start_segment_integrity:p.setup.start,escalation_order:p.setup.escOrder,note:"segment 0 is the runner's (owner us, NODE, start_segment_integrity). Integrity at run time = integrity + (cfg.hpBonus - integrity_row_bonus_authored) - soft opening reduction (elites), i.e. the authored row bonus plus Heat / boss / lever additions"},
    open_len:p.openLen||(p.phases?p.phases[0].openLen:null),enrage_turn:p.enrageTurn,authored_from_seed:p.seed,start_bonus_over_base:p.startBonus};
    if(p.phases)o.phases=p.phases.map(tl);else Object.assign(o,tl(p));
    if(p.enrage)o.enrage={rows_for_enrage_turn_1_to_n:{armed_types_from_escalation_order:p.enrage.arm,integrity_added_to_every_corp_segment_so_far:p.enrage.hp,damage_ramp_added_to_corp_hits:p.enrage.dmg},then_once_the_caps_lift:{from_enrage_turn:p.enrage.tail.from,armed_types:{rule:"armed(n) = min(n * arm_step, len(setup.escalation_order)) for every enrage turn n >= from_enrage_turn: the cap of the rows is gone and (with arm_step 1 and 5 or 6 types) EVERY type is armed on the first lifted turn",arm_step:p.enrage.tail.armStep},integrity_added_to_every_corp_segment_so_far:{rule:"previous row + hp_step each enrage turn (an extra +hp_step on every corp segment each END TURN)",hp_step:p.enrage.tail.hpStep},damage_ramp_added_to_corp_hits:{rule:"previous row + dmg_step each enrage turn",dmg_step:p.enrage.tail.dmgStep}}};
    return o});
  write("fight_plans.json",{note:"v45 fixed fight plans (designer 2026-11-16): a fight's corp side is a pure function of (wheel, strength row, your moves). turn t of a fight is opening[t-1] while t <= open_len, then loop[(t - open_len - 1) mod len(loop)] forever. A turn record = {spin: the pointer spin, spin2: the GYRO second spin (0 for every other wheel), step: key of the wheel plan step (data/protocols.json plan steps, null = none), signature: true when the SIGNATURE step is added this turn}. The boss has phases[0..2] (the plan of each boss phase; spins always come from phases[0]; the step comes from the record of the CURRENT phase, same turn index). enrage_turn = the turn the soft capped escalation starts (the wheel's script keeps running as the loop; the pressure rows rise as listed: armed protocol types taken from setup.escalation_order, integrity added to every corp segment, and the damage ramp; the engine computes them with the same formulas, a test checks the rows). A plan is used by key wheel:row (row 1-6, e1-e6 = elite on that strength row, boss:boss); a fight whose key has no plan, or a boss variant (pv), plays the v44 seeded way. Authored by tools/proto_web/balance/plan_author.js from the v44 seeded behavior (seed in authored_from_seed). planRule 0 = the v44 seeded fight.",
    levers:{planRule:ev("TK.LV.planRule"),openLen:ev("TK.LV.openLen"),enrageTurn:ev("TK.LV.enrageTurn")},step_keys:ser(ev("TK.SQ"),"plans.step_keys"),plans},plans.length)}

/* ------------------------------------------------------------------ 7. golden runs */
/* The digest + driver functions below are mirrored in replay_golden.js (the replayer): keep them identical. */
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
/* ---- a recorded run: scenario (id or spec) + the ordered move ids; `driver` produces the moves, `replay` re-applies them */
function startRun(c,scn,lv){c.CMA.dev.exact(true);if(lv&&Object.keys(lv).length)vm.runInContext("Object.assign(CL,"+JSON.stringify(lv)+")",c);/* v47: a golden may carry lever overrides (selection entry `levers`): they are applied after the page loads, before the scenario */const r=vm.runInContext("CMA.scenario("+JSON.stringify(scn)+")",c);if(r&&r.ok===false)throw new Error("scenario failed: "+JSON.stringify(scn).slice(0,80)+" "+(r.msg||""));}
function applyMove(c,id){const r=c.CMA.move(id);return r}
function fightDriver(c,seedStr,cap){
  const rnd=lcg(hashStr(seedStr));const steps=[];let n=0;
  const cov={statuses:new Set(),plan:new Set(),cards:new Set(),ups:new Set(),segTypes:new Set(),arch:null,imps:new Set(),uniq:new Set(),outcome:null};
  const note=()=>{const C=c.CMA.C;const S=C.S;if(!S)return;cov.arch=S.cfg.arch;for(const k of Object.keys(S.rs||{}))cov.statuses.add(k);for(const k of Object.keys(S.cs||{}))cov.statuses.add(k);for(const g of S.segs){cov.segTypes.add(g.type);for(const k of Object.keys(g.st||{}))cov.statuses.add(k)}
    try{const st=c.TK.seqStepAt(S,S.turn);if(st)cov.plan.add(st.nm)}catch(e){}for(const k of Object.keys(S.cfg.imp||{}))if(S.cfg.imp[k])cov.imps.add(k);if(S.outcome)cov.outcome=S.outcome};
  note();
  while(n<cap){const C=c.CMA.C;const st=c.CMA.state();const mv=movesOf(st);let id=null,fc=null;
    if(C.screen==="fight"&&C.S&&!C.S.outcome){const plays=mv.filter(m=>/^play:/.test(m.id));const endM=mv.find(m=>m.id==="end");
      if(plays.length&&rnd()<0.9){const wts=plays.map(m=>{const hc=C.S.hand[+m.id.split(":")[1].split("@")[0]];const d=hc?c.TK.CARDS[hc.k]:null;return d&&(d.uq||d.kd==="POWER")?4:1});let tot=0;for(const w of wts)tot+=w;let x=rnd()*tot,pi=0;for(;pi<plays.length-1;pi++){x-=wts[pi];if(x<0)break}const m=plays[pi];id=m.id;const hc=C.S.hand[+id.split(":")[1].split("@")[0]];if(hc){cov.cards.add(hc.k);cov.ups.add(hc.up===2?"++":hc.up?"+":"base");if(c.TK.CARDS[hc.k]&&c.TK.CARDS[hc.k].uq)cov.uniq.add(hc.k)}}
      else{id="end";fc=endM?endM.line:null}}
    else{const cont=mv.find(m=>m.id==="continue");if(cont&&n>0){id="continue";steps.push(rec(c,id,null));n++}break}
    steps.push(rec(c,id,fc));n++;note();if(c.CMA.C.screen!=="fight"&&!c.CMA.C.S)break}
  return{steps,cov}
  function rec(c,id,fc){const r=applyMove(c,id);const ok=(r&&typeof r==="object")?r.ok!==false:!!r;return{move:id,ok,forecast:fc,digest:digestOf(c)}}}
function raidDriver(c,seedStr,cap){
  const rnd=lcg(hashStr(seedStr));const steps=[];let n=0;const cov={units:new Set(),devices:new Set(),doctrine:null,layout:null,weapons:new Set(),contested:0,retaken:0,rounds:0,chains:new Set()};
  const rec=(id,fc)=>{const r=applyMove(c,id);const ok=(r&&typeof r==="object")?r.ok!==false:!!r;steps.push({move:id,ok,forecast:fc||null,digest:digestOf(c)});n++;return ok};
  const note=()=>{const C=c.CMA.C;const R=C.rs;if(!R)return;cov.doctrine=R.doctrine;if(R.gspec)cov.layout=R.gspec.layout||null;for(const w of R.wpns)cov.weapons.add(w.k);for(const d of R.dev)cov.devices.add(d.k);if(c.AM&&c.AM.dockOn(R)){cov.dock=1;if(R.lv.dockHq)cov.dockHq=1}const v=C.rev;if(v){for(const f of v.frames)for(const u of f.units)cov.units.add(u.k);if(v.contested&&Object.keys(v.contested).length)cov.contested++;if(v.chains)for(const k of Object.keys(v.chains))cov.chains.add(k)}};
  const shuf=arr=>{for(let i=arr.length-1;i>0;i--){const j=Math.floor(rnd()*(i+1));[arr[i],arr[j]]=[arr[j],arr[i]]}return arr};
  /* one stop: the briefing (slots, deploy), then every operative on a seeded legal cell; v47: runs again at the briefing of every later stop of a route */
  const setupStop=()=>{let st=c.CMA.state();if(c.CMA.C.screen==="brief"){const mv=movesOf(st);const sl=mv.filter(m=>/^slot:/.test(m.id));if(sl.length&&rnd()<0.5)rec(sl[Math.floor(rnd()*sl.length)].id);rec("deploy")}
  /* place every operative on a seeded legal cell (AM.allSpots filtered by AM.canPlace), then each device on a seeded legal cell (AM.allCells filtered by AM.whyDev) */
  if(!c.CMA.C.rs)return;{const R=c.CMA.C.rs,AMx=c.AM,W=AMx.GR(R).W;
   for(const o of R.ops){const cells=shuf(AMx.allSpots(R).filter(x=>AMx.canPlace(R,o.id,x)));if(cells.length)rec("place:"+o.id+"@"+AMx.cname(cells[0],W))}
   if(AMx.dockOn(R)){const OVR=/override/.test(seedStr);/* v50: a golden whose id says override docks the supporters first, then each defender weapon prefers a socket a supporter holds (supOverride) */const isSup=o=>!!(o.stn&&o.stn.kind==="support");const ws=R.wpns.slice();if(OVR)ws.sort((x,y)=>{const a1=x.hold===null?9:isSup(R.ops.find(q=>q.id===x.hold))?0:1,b1=y.hold===null?9:isSup(R.ops.find(q=>q.id===y.hold))?0:1;return a1-b1});
   for(const w of ws){if(w.hold===null)continue;const o=R.ops.find(x=>x.id===w.hold);let cells=shuf(AMx.socketsOf(R,o).filter(x=>!AMx.dockWhy(R,w.id,x)));if(OVR&&!isSup(o)){const held=cells.filter(x=>R.wpns.some(q=>q.sock===x&&q.hold!==null&&isSup(R.ops.find(z=>z.id===q.hold))));if(held.length)cells=held}if(cells.length)rec("dock:"+w.id+"@"+AMx.cname(cells[0],W))}}/* v40: every held weapon is docked on a seeded legal socket */
   for(const d of R.dinv.slice()){const cells=shuf(AMx.allCells(R).filter(x=>AMx.whyDev(R,d.id,x)===null));if(cells.length)rec("dplace:"+d.id+"@"+AMx.cname(cells[0],W))}}};
  setupStop();
  while(n<cap){const C=c.CMA.C;if(C.screen!=="raid"){break}const st2=c.CMA.state();const mv=movesOf(st2);const rd=mv.find(m=>m.id==="round");const ct=mv.find(m=>m.id==="continue");
    if(rd&&!(C.rs&&C.rs.result)){rec("round",rd.line);cov.rounds++;note()}else if(ct){rec("continue");note();if(c.CMA.C.screen==="brief"){cov.stops=(cov.stops||0)+1;setupStop();if(c.CMA.C.screen!=="raid")break;continue}if(c.CMA.C.screen!=="raid")break}else break}
  return{steps,cov}}
function runCandidate(kind,scn,tag,cap,lv){const c=loadPage();startRun(c,scn,lv);const out=kind==="fight"?fightDriver(c,tag,cap):raidDriver(c,tag,cap);return{c,...out}}
function replaySteps(c,scn,moves){startRun(c,scn);const dg=[];for(const m of moves){const r=applyMove(c,m);dg.push({ok:(r&&typeof r==="object")?r.ok!==false:!!r,digest:digestOf(c)})}return dg}

const GOLD=path.join(OUT,"golden");
const SEL_FILE=path.join(GOLD,"selection.json");
const DESIGNER_SRC=path.join(HERE,"golden_sources","designer_logs.json");
function fmtGolden(o){/* pretty header, one line per step */
  const {steps,...head}=o;let s=JSON.stringify(head,null,1);s=s.slice(0,s.length-2)+",\n \"steps\": [\n"+steps.map(x=>"  "+JSON.stringify(x)).join(",\n")+"\n ]\n}\n";return s}
function tagsOfFight(cov){const t=[];for(const k of cov.statuses)t.push("st:"+k);for(const k of cov.plan)t.push("plan:"+k);for(const k of cov.cards)t.push("card:"+k);for(const k of cov.ups)t.push("up:"+k);for(const k of cov.segTypes)t.push("seg:"+k);for(const k of cov.imps)t.push("imp:"+k);for(const k of cov.uniq)t.push("uq:"+k);if(cov.arch)t.push("arch:"+cov.arch);if(cov.outcome)t.push("out:"+cov.outcome);return t}
function tagsOfRaid(cov,c){const t=[];for(const k of cov.units)t.push("unit:"+k);for(const k of cov.devices)t.push("dev:"+k);for(const k of cov.weapons)t.push("wpn:"+k);if(cov.doctrine)t.push("doc:"+cov.doctrine);if(cov.layout)t.push("lay:"+cov.layout);if(cov.contested)t.push("contested");if(cov.dock)t.push("dock");if(cov.dockHq)t.push("dock:purge");if(cov.dock&&!cov.dockHq)t.push("dock:site");for(const k of (cov.chains||[]))t.push("chain:"+k);if(cov.retaken)t.push("retaken");return t}
function greedy(cands,min,max){const have=new Set(),pick=[];const left=cands.slice();
  while(pick.length<max&&left.length){let bi=-1,bg=0;left.forEach((c,i)=>{let g=0;for(const t of c.tags)if(!have.has(t))g++;if(g>bg){bg=g;bi=i}});
    if(bi<0){if(pick.length>=min)break;bi=0}
    const c=left.splice(bi,1)[0];pick.push(c);for(const t of c.tags)have.add(t)}
  return{pick,have}}
function selectGolden(){
  ev("CMP.scenarios()");const L=ev("DEV.SCENARIOS"),meta={};for(const m of ev("CMP.scenarios()"))meta[m.id]=m;
  const fightIds=L.filter(x=>["fight","boss"].includes((meta[x.id]||{}).kind)).map(x=>x.id);
  const nonRef=fightIds.filter(i=>!i.startsWith("ref-"));const ref=fightIds.filter(i=>i.startsWith("ref-")).filter((_,i)=>i%9===0);
  const fc=[];const items=[...nonRef,...ref].map(id=>({id}));{const archs=Object.keys(ev("TK.ARCHS")).filter(a=>a!=="boss").sort(),bl=ev("TK.BUILDS").map(b=>b.id);let k=0;for(const a of archs)for(const t of [3,5,6]){items.push({id:"syn:"+a+":"+t,scn:{kind:"fight",arch:a,build:bl[(k++)%bl.length],seed:700+k,tier:t}})}
    for(const u of ev("TK.UNIQS")){const b=ev("TK.CARDS")[u].ub;items.push({id:"syn:"+u,scn:{kind:"fight",arch:"firewall",build:b,seed:900+items.length,tier:5,unique:u}})}}
  for(const it of items){const id=it.id;try{const r=runCandidate("fight",it.scn||id,"g:"+id,70);fc.push({id,scn:it.scn,tags:tagsOfFight(r.cov),steps:r.steps.length})}catch(e){WARN.push("candidate fight "+id+": "+e.message.slice(0,60))}}
  const fg=greedy(fc.filter(c=>c.steps>=3),44,90);
  const prevSel=fs.existsSync(SEL_FILE)?JSON.parse(fs.readFileSync(SEL_FILE,"utf8")):null;const keepR=!!(process.env.KEEP_RAIDS&&prevSel);const raidIds=keepR?[]:L.filter(x=>(meta[x.id]||{}).kind==="raid").map(x=>x.id);const rc=[];
  for(const id of raidIds){try{const r=runCandidate("raid",id,"g:"+id,60);const cov=r.cov;rc.push({id,tags:tagsOfRaid(cov),steps:r.steps.length,rounds:cov.rounds})}catch(e){WARN.push("candidate raid "+id+": "+e.message.slice(0,60))}}
  const rg=greedy(rc.filter(c=>c.rounds>=1),32,45);
  const univ=(arr)=>[...new Set(arr.flatMap(c=>c.tags))].sort();
  const sel={note:"Chosen by 'node export_proto.js --select' (greedy coverage over the candidate scenarios). The export then only runs these. Re-run --select after a rules change.",
    fights:fg.pick.map(c=>({id:c.id,...(c.scn?{scn:c.scn}:{}),tag:"g:"+c.id,cap:70})),raids:keepR?prevSel.raids:rg.pick.map(c=>({id:c.id,tag:"g:"+c.id,cap:60})),
    coverage:{fights_candidates:fc.length,fights_universe_tags:univ(fc).length,fights_covered_tags:fg.have.size,raids_candidates:keepR?prevSel.coverage.raids_candidates:rc.length,raids_universe_tags:keepR?prevSel.coverage.raids_universe_tags:univ(rc).length,raids_covered_tags:keepR?prevSel.coverage.raids_covered_tags:rg.have.size,
      fights_uncovered:univ(fc).filter(t=>!fg.have.has(t)),raids_uncovered:keepR?prevSel.coverage.raids_uncovered:univ(rc).filter(t=>!rg.have.has(t))}};
  fs.mkdirSync(GOLD,{recursive:true});fs.writeFileSync(SEL_FILE,JSON.stringify(sel,null,1)+"\n");console.log("selection written:",sel.fights.length,"fights,",sel.raids.length,"raids");console.log(JSON.stringify(sel.coverage).slice(0,1500))}
function exportGolden(){
  if(NO_GOLDEN)return;if(!fs.existsSync(SEL_FILE))throw new Error("EXPORT FAILED: golden/selection.json missing: run with --select first");
  const sel=JSON.parse(fs.readFileSync(SEL_FILE,"utf8"));
  for(const d of ["fights","raids"]){fs.mkdirSync(path.join(GOLD,d),{recursive:true});for(const f of fs.readdirSync(path.join(GOLD,d)))if(f.endsWith(".json"))fs.unlinkSync(path.join(GOLD,d,f))}
  const index=[];const pad=(n,w)=>String(n).padStart(w,"0");let nf=0,nr=0;
  for(const s of sel.fights){const r=runCandidate("fight",s.scn||s.id,s.tag,s.cap);
    const o={kind:"fight",id:s.id,scenario:s.scn?null:s.id,name:s.id,spec:s.scn?ser(s.scn,"scn."+s.id):ser(ev("DEV.SCENARIOS").find(x=>x.id===s.id).spec,"scn."+s.id),driver:{seed_string:s.tag,cap:s.cap,policy:"lcg(fnv1a(seed_string)); each step: 90% a random legal play move (unique and POWER cards weighted x4), else END TURN; stop at the outcome; one continue after it"},
      rng:{note:"fight stream seed iseed and initial state are in the first digest source: see rng.json (fight)",},moves:r.steps.map(x=>x.move),coverage_tags:tagsOfFight(r.cov).sort(),steps:r.steps.map(x=>({move:x.move,forecast:x.forecast,digest:x.digest}))};
    const f="fights/"+pad(++nf,2)+"_"+s.id.replace(/[^a-z0-9]+/gi,"_")+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"fight",id:s.id,moves:o.moves.length,tags:o.coverage_tags.length});}
  /* the designer's two logged fights (recorded move lists, undo included) */
  if(fs.existsSync(DESIGNER_SRC)){const D=JSON.parse(fs.readFileSync(DESIGNER_SRC,"utf8"));
    for(const g of D.fights){const c=loadPage();startRun(c,g.spec);const steps=[];for(const m of g.moves){const fc=(()=>{if(m!=="end")return null;const mv=movesOf(c.CMA.state()).find(x=>x.id==="end");return mv?mv.line:null})();const r=applyMove(c,m);steps.push({move:m,forecast:fc,digest:digestOf(c)})}
      const o={kind:"fight",id:g.id,scenario:null,name:g.spec.name||g.id,spec:g.spec,driver:{recorded:true,source:g.source},moves:g.moves,logged_end:g.logged_end,steps};
      const f="fights/"+pad(++nf,2)+"_"+g.id+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"fight",id:g.id,moves:g.moves.length,designer_log:true})}}
  else WARN.push("designer logs missing: "+DESIGNER_SRC);
  for(const s of sel.raids){const r=runCandidate("raid",s.id,s.tag,s.cap,s.levers);
    const o={kind:"raid",id:s.id,scenario:s.id,...(s.levers?{levers:s.levers}:{}),spec:ser(ev("DEV.SCENARIOS").find(x=>x.id===s.id).spec,"scn."+s.id),driver:{seed_string:s.tag,cap:s.cap,policy:"lcg(fnv1a(seed_string)); deploy, place each operative on the first accepted spot of a seeded permutation of 1..23, place each device on the first accepted node of a seeded permutation of 1..60, then round / continue"},
      moves:r.steps.map(x=>x.move),steps:r.steps.map(x=>({move:x.move,forecast:x.forecast,digest:x.digest}))};
    const f="raids/"+pad(++nr,2)+"_"+s.id.replace(/[^a-z0-9]+/gi,"_")+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"raid",id:s.id,moves:o.moves.length})}
  write("golden/index.json",{fights:nf,raids:nr,coverage:sel.coverage,files:index});COUNTS["golden fights"]=nf;COUNTS["golden raids"]=nr}

/* ------------------------------------------------------------------ main (grows below) */
const STEPS=[exportLevers,exportNetrun,exportCorp,exportCampaign,exportRaid,exportRefs,exportRng,exportGolden];
function main(){fs.mkdirSync(OUT,{recursive:true});if(process.argv.includes("--select")){selectGolden();for(const w of WARN)console.log("WARN",w);return}for(const f of STEPS)f();
  write("code_only.json",{note:"Hand-written behavior: function source text keyed by '<table>.<id>.<field>'. The Godot port must hand-write these (or generate from the rules in ENGINE_ORDER.md). Source is the page's own minified-ish JS.",count:Object.keys(CODE).length,functions:Object.fromEntries(Object.keys(CODE).sort().map(k=>[k,CODE[k]]))},Object.keys(CODE).length);
  const build=(html.match(/const BUILD_ID="([^"]+)"/)||[])[1];
  write("export_info.json",{build_id:build,source:"tools/proto_web/campaign_auto.html",counts:COUNTS,warnings:WARN});
  console.log("build",build);for(const k of Object.keys(COUNTS).sort())console.log(k.padEnd(34),COUNTS[k]);for(const w of WARN)console.log("WARN",w)}
main();
