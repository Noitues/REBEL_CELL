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
const {fixWords}=require("./player_words.js");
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
/* closure-internal tables and generators: the page exposes them as AM.__export (a read-only hook added for the port export, no behavior change); fails loudly if the hook is missing */
function hook(name){let h;try{h=ev("AM.__export")}catch(e){h=null}if(!h||h[name]===undefined)throw new Error("EXPORT FAILED: page export hook AM.__export."+name+" missing");return h[name]}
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
const OUTS={};           /* rel -> the object written (the ops merge rewrites some) */
function write(rel,obj,count){OUTS[rel]=obj;const f=path.join(OUT,rel);fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,JSON.stringify(fixWords(rel,obj),null,1)+"\n");if(count!=null)COUNTS[rel]=count}
const tryTx=(f,...a)=>{try{const r=f(...a);return typeof r==="string"?r:null}catch(e){return null}};
const grp=d=>{const m=/^([^:]{2,40}):/.exec(d||"");return m?m[1]:null};

/* ------------------------------------------------------------------ 1. levers */
/* Lever descriptions the page does not carry (13 raid levers, 2 campaign levers); each is written from the code that reads the lever (S0b item 7). */
const LEVER_DESC_FILL={
  "raid.stepTicks":"Pace: the corp steps one cell every this many ticks (a round is TICKS ticks); read by resolveRound and the forecast",
  "raid.mapMaxPx":"View only: maximum height in pixels of the raid map on a narrow screen",
  "raid.gridW":"Raid grid width in cells (generated layouts)",
  "raid.gridH":"Raid grid height in cells (generated layouts)",
  "raid.gridMinPath":"Generated layouts: minimum path length in cells (1 or 2 paths)",
  "raid.gridMinPath3":"Generated layouts: minimum path length in cells when there are 3 paths",
  "raid.gridMaxRun":"Generated layouts: longest corridor, in cells, that paths may share",
  "raid.spotBeside":"Operatives stand on open ground within this many cells of a road; turrets, sentries and beacons work by the same cell distance",
  "raid.noGoCells":"No-go zone: open ground within this many cells of road the corp already holds (GHOST may stand there)",
  "raid.flankBack":"A Flanker enters this many cells before the Safehouse",
  "raid.mineSplashR":"Mine splash radius in cells (a mine hits units this close to the one that stepped on it)",
  "raid.turretReach":"Reach in cells of a claimed-site turret (the Turret device and site turrets shoot this far)",
  "raid.wallReach":"A BUILD weapon's barricade goes on the road cell within this many cells of its operator that the most paths cross",
  "campaign.purgeBossPct":"Percent chance (a hash of the HQ street seed) that the Corp HQ boss is an AUTOCLAVE variant (purgeBossVar picks it); 0 = never, the default",
  "campaign.blastBossPct":"Percent chance (a hash of the HQ street seed) that the Corp HQ boss is a blast-counter variant (blastBossVar picks it); 0 = never, the default"};
/* config domain of a netrun lever: where the code READS it. street = read only by reward / offer / implant roll / upgrade price code, or a reward-weight family read by a computed name
   (rw..., iw...); fight = everything else (card, status, unique, plan and wheel rules). Raid levers are config raid, CL0 levers config campaign. */
const STREET_FN=new Set(["rollOffer","rollPowers","rollImps","classOffers","starterCards","up2Cost"]);
function leverReads(id){const re=new RegExp("(?:LV|LVDEF|LV0)[.]"+id+"(?![A-Za-z0-9_])","g");const fns=new Set();let m;
  const fnAt=p=>{const sub=code.slice(Math.max(0,p-8000),p);let best=null;const r2=/(?:^|[\n;{} ])(?:function\s+([A-Za-z0-9_$]+)\s*[(]|(?:const|let)\s+([A-Za-z0-9_$]+)\s*=\s*(?:[(]?[A-Za-z0-9_$,]*[)]?\s*=>|function))/g;let q;while((q=r2.exec(sub)))best=q[1]||q[2];return best||"?"};
  while((m=re.exec(code)))fns.add(fnAt(m.index));return [...fns]}
function netrunConfig(id){if(/^(rw|iw)[CUR][0-9]$/.test(id))return"street";const r=leverReads(id);return r.length&&r.every(f=>STREET_FN.has(f))?"street":"fight"}
/* V58d: the value each lever had in the build before (campaign domain); old_value in levers.json. Setting every lever at its old_value reproduces v58-2 (with siteShield 0: v57). */
const LEVER_OLD={boss1Camp:0,weaponC6b:0,rarity5Rule:0,eventData:0,eventNew:0,implFree2:0,assistRaid:1,assist2:0,wheel2:0,t2Hp:0,t2Pro:0,t2Ctr:0,bossHpAdd:0,fwHp:0,gyHp:0,bkHp:0,nzHp:0,cnt3Pct:0,t3bHp:6,powerConvMax:3,disWindowPer:4,disWindowMax:4,gap1130:0,gapC1:0,talentBoth:0,implantRaid:0,scope2:0,implPrice2:0,c4Price:0,hqRaidCapPct:20,mixRule:0,soloSplit:0,siteRaidHp50:130,siteRaidHp75:200,siteRaidHp100:320,junkGlitch:0,sheetFull:0,tagHooks:0,chargeState:0,weaponC6:0,boss1Ruled:0,tagReads2:0};
function exportLevers(){
  const TK=need("TK"),AM=need("AM"),CL0=need("CL0"),CLNAME=need("CLNAME");
  const rows=[];
  for(const k of Object.keys(TK.LVDEF))rows.push({id:k,domain:"netrun",default:TK.LVDEF[k],group:grp(TK.LVNAME[k]),description:TK.LVNAME[k]||null});
  const AMN=ev("AM.LVN");
  for(const k of Object.keys(AM.LVDEF))rows.push({id:k,domain:"raid",default:AM.LVDEF[k],group:grp(AMN&&AMN[k]),description:(AMN&&AMN[k])||null});
  const LV_PAIRS={};{const m=code.match(/const LEVERS=\[([\s\S]*?)\];/);if(m)for(const x of m[1].matchAll(/\["(\w+)","([^"]+)"\]/g))LV_PAIRS[x[1]]=x[2]}
  for(const r of rows)if(r.domain==="raid"&&r.description==null&&LV_PAIRS[r.id]){r.description=LV_PAIRS[r.id]}
  for(const k of Object.keys(CL0))rows.push({id:k,domain:"campaign",default:CL0[k],group:grp(CLNAME[k]),description:CLNAME[k]||null});
  for(const r of rows){if((r.domain==="campaign"||r.domain==="netrun")&&LEVER_OLD[r.id]!==undefined)r.old_value=LEVER_OLD[r.id];const k=r.domain+"."+r.id;if(r.description==null&&LEVER_DESC_FILL[k])r.description=LEVER_DESC_FILL[k];
    r.config=r.domain==="netrun"?netrunConfig(r.id):r.domain==="raid"?"raid":"campaign"}
  const undoc=rows.filter(r=>r.description==null).map(r=>r.domain+"."+r.id);if(undoc.length)WARN.push("levers without a description: "+undoc.join(","));
  rows.sort((a,b)=>a.domain.localeCompare(b.domain)||a.id.localeCompare(b.id));
  write("levers.json",{note:"domain netrun = TK.LVDEF, raid = AM.LVDEF, campaign = CL0 (the live CL object may differ only by campaign-time overrides). An id can exist in two domains with different meaning. config = the generated Godot config the lever goes to: fight | street | raid | campaign. Rule: raid domain -> raid, campaign domain -> campaign; netrun domain -> street when every read of the lever (LV.id) sits in reward / offer / implant roll / upgrade price code (rollOffer, rollPowers, rollImps, classOffers, starterCards, up2Cost) or the id is a reward-weight family read by a computed name (rwC1.., iwU2..), else fight (card, status, unique, plan and wheel rules). The group field is the version label of the prototype (text before the colon of the description) and stays as is.",levers:rows},rows.length);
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
    target:c.t,archetype:c.a,archetype_name:TK.ARCH_C[c.a]||null,rarity:c.r,kind:c.kd||"ATTACK",exhaust:!!c.ex,junk:!!c.junk,unique:!!c.uq,one_per_cell:!!c.uniq,inn:!!c.inn,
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
    classes:Object.keys(TK.CLASSCARDS).sort().map(c=>({id:c,starter:TK.CLASSCARDS[c].starter,pool:TK.CLASSCARDS[c].pool})),neutral:TK.NEUTRAL,pool:TK.POOL,key_order:Object.keys(TK.CARDS),
    up2_riders:ser(TK.UP2TX,"TK.UP2TX"),cards},cards.length);
  /* implants */
  const imps=[];const C4=Object.fromEntries(ev("c4Rows()").map(x=>[x.id,x]));const impBuild=ev("TK.impBuild"),irar=ev("TK.irar"),impUpTx=ev("TK.impUpTx");
  for(const id of Object.keys(TK.IMPS).sort()){const r={id,name:TK.INAME[id],rarity:irar(id),price_credits:C4[id].price_new,
    text:typeof TK.IMPS[id]==="string"?TK.IMPS[id]:tryTx(TK.IMPS[id]),spike:TK.SPIKES.includes(id),build:null,plus:null};
    try{r.build=impBuild(id)||null}catch(e){}
    try{r.plus=ser(impUpTx(id),"TK.impUpTx."+id)}catch(e){}
    if(ev("CL.scope2")){r.price_credits_old=C4[id].price_pre;r.carrier="ONE_OPERATIVE";r.new_1201=true}/* G2 (v69-1): netrun only; the price table is the sheet's 32 to 45 by the old value order, the old price (with the C4 add) stays as price_credits_old */
    if(ev("CL.implantRaid")&&C4[id].raid_half){const pc=C4[id].raid_token==="IMPCT";r.new_1201=true;r.text_full=r.text;r.text=C4[id].text_base;r.price_credits_old=C4[id].price_old;r.raid_half={effect:pc?"percent_damage":"talent_effect",talent_effect:pc?null:C4[id].raid_token,percent:pc?ev("AM.LVDEF.imxPct"):null,lever:pc?"imxPct":null,family:C4[id].family,text:C4[id].raid_text}}
    if(id==="PILOTLIGHT")r.new_1130=true;/* V59a: offered only with gap1130 1 */
    imps.push(r)}
  const iupb=ser(TK.IUPB,"TK.IUPB");
  write("implants.json",{note:"plus = the implant's '+' version text (impUpTx). Build-specific upgrade riders: iupb (by build id). key_order = Object.keys(TK.IMPS) (the order rollImps walks).",iupb,key_order:Object.keys(TK.IMPS),implants:imps},imps.length);
  /* uniques */
  for(const k of Object.keys(TK.UQTX))CODE["TK.UQTX."+k]=TK.UQTX[k].toString();
  const uq=TK.UNIQS.slice().sort().map(k=>({id:k,name:TK.cname(k),build:CARDS[k].ub,class:CARDS[k].ucls,cost_def:ser(TK.UQCOST[k],"TK.UQCOST."+k),effect_text:tryTx(TK.UQTX[k]),effect_fn:"$fn:TK.UQTX."+k,text_base:tryTx(CARDS[k].tx,false,null),text_up1:tryTx(CARDS[k].tx,true,null)}));
  write("uniques.json",{note:"cost_def.k is the cost kind applied by applyUq (see code_only.json TK.UQCOST / UQTX for the hand-written parts).",uniques:uq,
    roll:{pct1:"CL.uniquePct1",pct2:"CL.uniquePct2",pct3:"CL.uniquePct3",perCampaign:"CL.uniquePerCampaign",offer:"CL.uniqueOffer",stream:"uqStream"}},uq.length);
  /* statuses */
  const st=Object.keys(TK.ST).sort().map(k=>{const s=TK.ST[k];const o={id:k,holder:s.h,side:s.side,duration_rule:s.dur,icon:s.ic,name:s.nm,text:tryTx(s.tx,1,null)||tryTx(s.tx,1)||tryTx(s.tx),text_fn:"$fn:TK.ST."+k+".tx",levers:[]};
    for(const f of Object.keys(s))if(typeof s[f]==="function")CODE["TK.ST."+k+"."+f]=s[f].toString();else if(!["h","side","dur","ic","nm"].includes(f))o[f]=ser(s[f],"TK.ST."+k+"."+f);
    if(typeof s.init==="function"){const src=s.init.toString().replace(/\s+/g,"");let m;
      if((m=/^\(\)=>LV\.(\w+)$/.exec(src))){if(TK.LVDEF[m[1]]===undefined)throw new Error("EXPORT FAILED: status "+k+" init reads unknown lever "+m[1]);o.init={lv:m[1]}}
      else if(src==="()=>0")o.init=0;else if(src==='()=>""')o.init="";
      else throw new Error("EXPORT FAILED: status "+k+" init is not a lever, 0 or empty text: "+src)}
    if(o.text==null)WARN.push("status text not callable: "+k);
    /* levers a status uses: LV.id reads inside its own functions, the lever ids st<Name>*, and levers whose description starts with the status name */
    const ls=new Set();for(const f of Object.keys(s))if(typeof s[f]==="function"){for(const m of s[f].toString().matchAll(/LV[.]([A-Za-z0-9_]+)/g))if(TK.LVDEF[m[1]]!==undefined)ls.add(m[1])}
    const cap=k[0]+k.slice(1).toLowerCase();for(const id of Object.keys(TK.LVDEF)){if(id.startsWith("st"+cap)||(TK.LVNAME[id]&&TK.LVNAME[id].toUpperCase().startsWith(k+":")))ls.add(id)}
    o.levers=[...ls].sort();return o});
  write("statuses.json",{note:"duration_rule: decay = loses 1 per tick/turn (see statusEnd in ENGINE_ORDER.md). DEBUFFS = the runner-side debuffs.",debuffs:TK.DEBUFFS,statuses:st},st.length);
  const buildsRows=ser(TK.BUILDS,"TK.BUILDS").slice().sort((a,b)=>a.id.localeCompare(b.id));/* v62 (gapC1): PILOT LIGHT is a FIRE / SURGE item: it is listed in the FIRE build's implants in the data (the page keeps it out of the build list; refDeck puts it first at gap1130) */if(ev("CL.gapC1")){const fb=buildsRows.find(b=>b.id==="FIRE");if(fb&&!fb.imps.includes("PILOTLIGHT"))fb.imps.push("PILOTLIGHT")}
  write("builds.json",{builds:buildsRows,v18b_map:ser(TK.V18B_MAP,"TK.V18B_MAP"),v18b_neutral:TK.V18B_NEUTRAL,v18b_imps:TK.V18B_IMPS,counterK:TK.COUNTERK,newK:TK.NEWK},TK.BUILDS.length);
  /* JUNKPRI lives inside the TK closure: read from the page source (worst junk first, answers exhaust in this order) */
  const JUNKPRI=JSON.parse(code.match(/const JUNKPRI=(\[[^\]]*\])/)[1]);
  const junk=Object.keys(CARDS).filter(k=>CARDS[k].junk).sort().map(k=>({id:k,name:TK.cname(k),cost:CARDS[k].cost,text:tryTx(CARDS[k].tx,false,null),why:typeof CARDS[k].why==="string"?CARDS[k].why:null,lever_burnHp:k==="BURN"?"burnHp":null,levers:({BURN:"burnHp",LEAK:"leakDmg, leakFloor, junkLeak",TOLL:"tollMax, junkToll",DEADCODE:"junkDead",HANDSHAKE:"junkHand"})[k]||null,playable_junk:!!CARDS[k].pl,exhaust_rank:JUNKPRI.indexOf(k)}));
  write("junk.json",{note:"v35: six junk kinds. BURN costs burnHp health at END TURN for each BURN in hand (healthTick); LEAK takes leakDmg integrity from the weakest segment per LEAK in hand at END TURN (never below leakFloor, resolve()); TOLL adds +1 (cap tollMax) to the cost of every other non-answer card while in hand (cost0); HANDSHAKE (playable_junk) must be played before any other non-answer card (playable / why); DEAD CODE and GLITCH only fill the hand (GLITCH is exhausted at END TURN). Junk is dumped by plan steps (plans.json: dc, lk, tl, hs, gl, bn). Answers (CARDS with ans:true: RECYCLE, SWEEP, DEFRAG) exhaust junk worst-first (JUNKPRI); the implant FILTER exhausts the first junk drawn each fight (draw1).",junk,uqJunk:ser(TK.uqJunk,"TK.uqJunk")},junk.length);
}

/* ------------------------------------------------------------------ 3. netrun corp: wheels, plans, strength table, protocols */
function exportCorp(){
  const TK=need("TK");const WS=TK.WSMAP,SEQS=TK.SEQS;
  /* S4: the wheels with a second (back) spin and with the SPAWNER brood, read from spin2Now / broodNow's own source: fails loudly if the page changes the form */
  const sb=/s\.cfg\.arch!=="([a-z0-9_]+)"/.exec((srcOf("spin2Now")||"").replace(/\s+/g,""));const bd=/s\.cfg\.arch==="([a-z0-9_]+)"/.exec((srcOf("broodNow")||"").replace(/\s+/g,""));
  if(!sb||!bd||!TK.ARCHS[sb[1]]||!TK.ARCHS[bd[1]])throw new Error("EXPORT FAILED: spin2Now / broodNow no longer name one wheel by cfg.arch: update the spins_back / brood export");
  const SPINBACK_ARCH=sb[1],BROOD_ARCH=bd[1];
  const wheels=Object.keys(TK.ARCHS).sort().map(k=>{const a=TK.ARCHS[k];const o={id:k,plan_id:SEQS[k]?k:null,plan_steps:SEQS[k]||null,wall_seal_rule:WS[k]||null,beaten_by_builds:TK.BUILDS.filter(b=>b.counter===k).map(b=>b.id),
    is_counter_wheel:TK.COUNTERK.includes(k),is_new_kind:TK.NEWK.includes(k),crush_type:(TK.CRW[k]||null),spins_back:k===SPINBACK_ARCH,brood:k===BROOD_ARCH};
    for(const f of Object.keys(a)){if(typeof a[f]==="function"){CODE["TK.ARCHS."+k+"."+f]=a[f].toString();o[f]="$fn:TK.ARCHS."+k+"."+f;const t=tryTx(a[f]);if(t!=null)o[f+"_text"]=t}else o[f]=ser(a[f],"TK.ARCHS."+k+"."+f)}
    const hb=TK.BUILDS.filter(b=>b.counter===k).map(b=>b.weak);if(hb.length)o.how_to_beat=TK.BUILDS.filter(b=>b.counter===k).map(b=>({build:b.id,answers:b.answers,weak:b.weak}));
    return o});
  /* the corp pointer spin table (page const SPINS) and the range of the second (back) spin, read from spinAt's own source: fails loudly if the page changes the form */
  const spinSrc=(srcOf("spinAt")||"").replace(/\s+/g,"");const spinM=/\[a,-Math\.sign\(a\)\*\(1\+Math\.floor\(rnd\(r\)\*3\)\)\]/.exec(spinSrc);
  if(!spinM)throw new Error("EXPORT FAILED: spinAt no longer has the form [a,-sign(a)*(1+floor(rnd*3))]: update the spin_back export");
  const spinsM=/^constSPINS=(\[[-0-9,]+\]);?$/.exec((srcOf("SPINS")||"").replace(/\s+/g,""));const spins=spinsM?JSON.parse(spinsM[1]):null;if(!Array.isArray(spins)||!spins.length||!spins.every(Number.isInteger))throw new Error("EXPORT FAILED: SPINS is not an integer list");
  write("wheels.json",{spins,spin_back:{min:1,max:3,rule:"second spin of a turn = -sign(first) * (min + floor(rnd * (max - min + 1))), one more draw on the same spin stream (spinAt)"},note:"layout = 12 starting segment types (type:count). rule = the wheel rule text. counters = the build the wheel is meant to counter... (see 'counters' and builds.json counter). plan_steps are ids into plans.json steps (SQ). wall_seal_rule is WSMAP (w=wall target rule, s=seal target rule).",wheels},wheels.length);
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
/* v37 stationed cells (SY1): the campaign rule block as data + references. The numbers are levers (levers.json); the pin table is READ from the page by running pinOf / moveFree
   for every pinRule (not typed), the move grammar and the hand-written functions go to code_only.json. */
function exportStations(CL0,AM,pickL){
  const lev=pickL(/^(stationing|stationCap|pinRule|restation|remoteHeat|raidToTrace|evacuate|reinforce)/);
  const names={0:"A locked cells",1:"B paid restation",2:"C last runner fixed",3:"last runner fixed, the rest pay"};
  const pin_rules=[0,1,2,3].map(r=>{const o=ev("(function(r){const sv=CL.pinRule,ss=CL.stationing;CL.pinRule=r;CL.stationing=1;try{const mk=reg=>({crew:[{id:1,cs:'X'}],stn:{at:{1:'HQ'},last:1,paid:0,launches:{},regroup:reg}});"+
    "const pinned=pinOf(mk([]),{id:1,cs:'X'}),inRegroup=pinOf(mk([1]),{id:1,cs:'X'});const other=(function(){const C=mk([]);C.crew.push({id:2,cs:'Y'});C.stn.at[2]='HQ';return pinOf(C,{id:2,cs:'Y'})})();"+
    "return{last_runner_pinned:!!pinned,others_pinned:!!other,regroup_unpins:!!pinned&&!inRegroup,restation_free:!!moveFree(null,null),pin_text:pinned||''}}finally{CL.pinRule=sv;CL.stationing=ss}})("+r+")");
    return{id:r,name:names[r],last_runner_pinned:o.last_runner_pinned,others_pinned:o.others_pinned,regroup_unpins:o.regroup_unpins,restation_free:o.restation_free,pin_text:o.pin_text}});
  const fns=["stn","stOf","nbrIds","claimedIds","reachInfo","runnable","noRun","pinOf","moveFree","restPrice","occupants","stationWhy","stationMove","stationMoves","advMoves","advanceMove","rosterOf","raidForecast","traceSite","traceRoad","evacWhy","evacMove","stnAfterRaid","stnAnchor","stnAutoPlace","enterSite","routeFor","raidCrew","makeRaid","stnOn","stnActive"];
  /* v38 site raids (SY2): the target, the small layout, the rosters, the wave trim / health / round levers, the evacuated end */
  const srFns=["siteRaidOn","isPurgeThr","siteRaidTarget","siteRaidRoute","siteNbr","siteRosterOf","recallRosterOf","smallTrim","smallHp","smallLv","srTier","smallEvacEnd"];
  const srFlow={};for(const n of srFns){try{CODE["campaign."+n]=ev(n).toString();srFlow[n]="$fn:campaign."+n}catch(e){WARN.push("site raid fn missing "+n)}}
  const srLev=pickL(/^(siteRaid|purgeRecall$)/);
  const flow={};for(const n of fns){try{CODE["campaign."+n]=ev(n).toString();flow[n]="$fn:campaign."+n}catch(e){WARN.push("stations fn missing "+n)}}
  return{note:"v37 stationed cells (designer 2026-11-14) and v38 site raids (designer 2026-11-15), docs/design/campaign_b/STATIONING_SPEC.md sections 3, 8, 9; IN the port scope (designer 2026-11-15, PORT_SPEC section 14). Stationing is behind lever stationing (0 = the v36 rules exactly), site raids behind lever siteRaid (0 = the v37 road raids exactly). Every operative is stationed at our HQ or at one claimed site (state C.stn.at). The numbers are levers (levers.json domain campaign, plus the raid levers stnSpread and stnHqSpread). pin_rules is computed from the page's own pinOf / moveFree, one row per pinRule value. Like the rest of the campaign flow (campaign.json flow_code) it is not content: no row needs an operation (ops are for content rows: cards, statuses, units, devices...). Behavior is hand-written campaign code (flow_code, code_only.json 'campaign.*'): the port hand-writes it like the other campaign flow.",
    adjacency:"Sites sit on a grid (column = tier 1..3, row = chain); adjacent = one step along a chain or one step to the next chain at the same tier; our HQ is next to every tier 1 site, the Corp HQ next to every tier 3 site. Station ids: HQ (our HQ) or a claimed site id.",
    state_fields:{"C.stn.at":"operative id -> station (HQ or claimed site id)","C.stn.last":"id of the operative who launched the most recent netrun (the pin under pinRule 2 and 3), cleared when the next raid has resolved","C.stn.paid":"paid restation moves since the last raid (raises the credit price by restationStep each)","C.stn.launches":"station id -> netruns launched from it since the last raid (the trace road)","C.stn.regroup":"operative ids that may still restation once for free (pinRule 0), set when a raid resolves, cleared at the next launch","C.stn.n":"cumulative counters for reports","C.adv":"pending advance choice after a won netrun: {op, site}"},
    log_records:["launch","station","advance","evac"],
    levers:lev,raid_levers:{stnSpread:AM.LVDEF.stnSpread,stnHqSpread:AM.LVDEF.stnHqSpread},pin_rules,
    reach:{rule:"A netrun is launched by one operative at a site ADJACENT to their station. Adjacent = one step along a chain (tier 1 - 2 - 3 of one chain) or one step to the next chain at the same tier; our HQ is next to every tier 1 site; a tier 3 site is also next to the Corp HQ. An operative at HQ may run REMOTE at any open site next to a claimed site: Heat +remoteHeat at launch. A claimed site with nobody in it is a dormant tap.",code:"$fn:campaign.reachInfo",neighbors:"$fn:campaign.nbrIds"},
    moves:[{id_form:"station:<opid>@<HQ|site id>:<heat|cr|free>",screen:"map",rule:"restation an operative; the price is Heat (restationHeat), credits (restationCost + restationStep x paid moves since the last raid) or free (pin rules A and C, the regroup, or the dead-end fallback)",code:"$fn:campaign.stationMove"},
      {id_form:"advance:<yes|no>",screen:"map (after a won netrun, state C.adv)",rule:"the winner stays or moves into the site just taken, free whatever the pins",code:"$fn:campaign.advanceMove"},
      {id_form:"evac:<opid>",screen:"brief (raid briefing)",rule:"an operative stationed on the raid's road gives the site up without a fight (the site becomes taken) and fights at HQ; needs lever evacuate",code:"$fn:campaign.evacMove"}],
    raid:{roster:"$fn:campaign.rosterOf",forecast:"$fn:campaign.raidForecast",trace_road:"$fn:campaign.traceRoad",anchor:"$fn:campaign.stnAnchor",auto_place:"$fn:campaign.stnAutoPlace",after_raid:"$fn:campaign.stnAfterRaid",
      rule:"Operatives stationed on the raid's road fight, each deployed within stnSpread cells of their own site; operatives at HQ fight at HQ within stnHqSpread cells; off-road operatives sit out (reinforce 0). With raidToTrace the road is the cheapest road home that passes the claimed site with the most netruns launched from it since the last raid (runs from HQ do not count)."},
    site_raids:{levers:srLev,raid_levers:{stnSupSpread:AM.LVDEF.stnSupSpread},
      rules:["The Heat 25 / 50 / 75 raids (not raid scenarios unless the spec has site) take routeFor -> siteRaidRoute; the PURGE (heatPurge) stays a road raid.",
        "Target (siteRaidTarget): the claimed site with the most netruns launched from it since the last raid (traceSite; ties: smaller id), else the latest claimed site (largest claimedAt; ties: smaller id), else our HQ.",
        "Layout (siteRaidRoute): a cross of lanes siteRaidRadius cells long (at least 3) meeting on the target cell, padded by siteRaidPad; the core cell sits one step behind the target on the side of the first neighbor that is ours (order W, N, S, E; none: W); one lane per other side whose neighbor is not ours; no such side: one lane from the nearest site not claimed (ties: smaller id). Target HQ: siteRaidHqLanes lanes (E, N, S).",
        "Size (makeRaid): ROUNDS = siteRaidRounds, CORE = siteRaidCore, INCOME = round(INCOME x siteRaidIncomePct / 100) (smallLv); smallTrim keeps round(n x siteRaidWavePct<tier> / 100) units of each wave (at least 1, evenly spaced: unit floor(i x n / k)); smallHp scales unit health by siteRaidHp<tier> percent (at least 1). tier = the Heat tier 25 / 50 / 75 (srTier).",
        "Roster (siteRosterOf): the target operative (kind site), with siteRaidSupport every operative at a claimed site next to the target (kind support, side = the direction of their site: W / E by column, else N / S by row; placed within stnSupSpread cells of the target); everyone else sits out (kind out); the operative away on a netrun (awayCs) is away. Target HQ: the operatives at HQ (kind hq). An empty roster is allowed (the slots defend alone).",
        "Result (aftermath): lost (outcome lost, or the target contested) = the site is taken back, its operative falls back to HQ, no HQ damage, Heat as an overrun; held = Heat vents as held. Evacuate ends the raid at once as lost without a fight (smallEvacEnd).",
        "PURGE with purgeRecall (recallRosterOf): every living operative is recalled to HQ (kind recall) and fights on the full road, placed freely; the road is the usual random road (no trace); HQ damage as in v36."],
      state_fields:{"site.claimedAt":"claim order of a site (C.claimSeq + 1 at each claim): the latest claimed site is the fallback target","C.claimSeq":"claims so far","C.rctx.route.sr":"the site raid of the current raid: {small, kind site|hq, target, why launches|latest|hq, n, core, lanes [{side, from, far}], neighbors}","roster where[op]":"site | support {site, from, side} | hq | recall | out {at} | away"},
      flow_code:srFlow},
    flow_code:flow}}

function exportCampaign(){
  const TK=need("TK"),AM=need("AM"),CL0=need("CL0");
  const pickL=re=>Object.fromEntries(Object.keys(CL0).filter(k=>re.test(k)).sort().map(k=>[k,CL0[k]]));
  const streetGen=ev("streetGen");const samples=[];const CLx=ev("CL");const sbOld=CLx.streetBranch;CLx.streetBranch=0;/* v55: street_gen.json stays the v54 street (the port replays it under proto_replay); the branching street is street_branch.json */
  for(const st of [1,2,3]){for(const seed of [1,2,3]){const g=streetGen(seed,st,{});samples.push({seed,site_tier:st,depth:g.depth,places:g.places,layers:g.layers.map(L=>L.map(n=>({id:n.id,layer:n.layer,row:n.row,type:n.type,arch:n.arch,tier:n.tier,links:n.links})))})}}
  {const g=streetGen(1,4,{boss:true});samples.push({seed:1,site_tier:4,hq:true,depth:g.depth,places:g.places,layers:g.layers.map(L=>L.map(n=>({id:n.id,layer:n.layer,row:n.row,type:n.type,arch:n.arch,tier:n.tier,links:n.links})))})}
  CLx.streetBranch=sbOld;
  {/* v55 PNB1: the branching street (lever streetBranch 1), same row format as the port's street fixture (id:row:type:arch:tier:links:pv) */
   const nodeStr=n=>[n.id,n.row,n.type,n.arch||"",n.tier,n.links.join("."),n.pv||""].join(":");const rows=[];const seeds=[];for(let k=1;k<=12;k++)seeds.push(k);for(let k=1;k<=12;k++)seeds.push(Math.imul(k,0x9E3779B1)|0);
   const kinds=[{kind:"street",tiers:[1,2,3,4],o:()=>({depth:CLx.streetDepth,boss:false,dom:[],noElite:false,elitePct:CLx.elitePct})},{kind:"heat",tiers:[1,2,3],o:()=>({depth:CLx.streetDepth,boss:false,dom:[],noElite:false,elitePct:CLx.elitePct+CLx.heatElitePlus})},{kind:"reclaim",tiers:[1,2,3],o:()=>({depth:CLx.reclaimDepth,boss:false,dom:[],noElite:false,elitePct:CLx.elitePct})},{kind:"hq",tiers:[4],o:()=>({depth:CLx.hqDepth,boss:true,dom:[],noElite:false,elitePct:CLx.elitePct})},{kind:"hq_plans",tiers:[4],o:()=>({depth:CLx.hqDepth,boss:true,dom:[],noElite:true,elitePct:CLx.elitePct})}];
   CLx.streetBranch=1;for(const K of kinds)for(const st of K.tiers)for(const seed of seeds){const o=K.o();const g=streetGen(seed,st,o);rows.push({kind:K.kind,seed,st,opt:{depth:o.depth,boss:o.boss,no_elite:o.noElite,elite_pct:o.elitePct},street:{st:g.st,seed:g.seed,depth:g.depth,places:g.places,layers:g.layers.map(L=>L.map(nodeStr))}})}CLx.streetBranch=sbOld;
   write("street_branch.json",{note:"PNB1 (port content/config/street_branch.tres, StreetGenerator._link_branching): lever streetBranch 1 = the netrun street is a branching map. Config = starts (rooms in layer 1, clamped to streetMax) and max_links (most links forward from a room). Layer sizes: layer 1 = starts, layer D = 1, the others as the street_gen order but capped at max_links x the layer behind; links between two layers are a monotone staircase (steps H / D / V, V = the extra link with chance linkExtraPct; every step draws ri(0,n-1) on the street stream unless V is taken or the only move). The rest of the generation (types, wheels, counters) is street_gen.json's. rows = streetGen at the default levers, nodes id:row:type:arch:tier:links(dot-joined):pv.",config:{starts:CLx.streetStarts,max_links:CLx.streetMaxLinks},levers:{streetBranch:1,linkExtraPct:CLx.linkExtraPct,streetDepth:CLx.streetDepth,streetMin:CLx.streetMin,streetMax:CLx.streetMax},rows},rows.length)}
  CODE["street.streetLinkBranching"]=ev("streetLinkBranching").toString();
  CODE["street.streetGen"]=streetGen.toString();CODE["street.enterNode"]=ev("enterNode").toString();CODE["street.finishFight"]=ev("finishFight").toString();CODE["street.rewardDone"]=ev("rewardDone").toString();CODE["street.nextNodes"]=ev("nextNodes").toString();CODE["street.nodeWheel"]=ev("nodeWheel").toString();
  write("street_gen.json",{note:"Street = CL.streetDepth layers of 1..4 nodes (rows 0-3), links forward; seed = Math.imul(seed,0x9E3779B1)^Math.imul(st+1,0x85EBCA6B)^0x1B873593 (stream 'street', see rng.json). The generation order (streetGen in code_only 'street.streetGen') is part of the contract: shuffles and chance() calls must happen in that order for identical streets. Node types: fight (ROUTER), elite, event (TERMINAL), shop (MAINFRAME), rack (SERVER RACK), boss. Rewards per node type: see the street flow in ENGINE_ORDER.md.",
    levers:pickL(/^(street|archMax|counterPct|counterAim|rack|elite|mf|terminal|linkExtra|stTier|hpLoss|patch|term|runHp|reward|heal)/),
    node_labels:ser(ev("NODE_LBL"),"NODE_LBL"),room_labels:ser(ev("ROOM_LBL"),"ROOM_LBL"),story_labels:ev("STORY_LBL"),places_mid:ev("PLACES_MID"),arch_pool_tier1:ev("ARCHK"),arch_pool_tier2plus:[...ev("ARCHK"),...TK.NEWK],counter_wheels:TK.COUNTERK,asset_keys:ev("AKEYS"),asset_cap:ev("ASSET_CAP"),implant_exclusive:[["LONGNUDGE","SNAPNUDGE"]],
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
    relics:ser(ev("RELIC"),"RELIC"),starter_weapon_bias:ser(ev("STARTER_BIAS"),"STARTER_BIAS"),
    stations:exportStations(CL0,AM,pickL),
    /* S7 (campaign from move 0): the closure literals a new campaign and a recruit roll read (page rollSet / rollOp / addOp / starterCards); read from the
       script text, every literal must exist exactly as the page writes it, else the export fails */
    crew_roll:(()=>{const lit=n=>{const ms=[...code.matchAll(new RegExp("const "+n+"=(\\[[^\\]]*\\])","g"))].map(m=>m[1]);if(!ms.length||ms.some(x=>x!==ms[0]))throw new Error("EXPORT FAILED: crew_roll literal "+n);return JSON.parse(ms[0])};
      return{note:"callsigns = AM NAMES (rollOp picks a free one), op_classes = OPK (the new-campaign roll and the recruit pool walk it), class_order = Object.keys(AM.CLS) (rollOp's random class), starter_core = TK STARTER_CORE (starterCards: the first starterSize - class starters of it, then the class starters), workshop_devices = WS_DEVK (the device kinds ws:dev:K may star)",
        callsigns:lit("NAMES"),op_classes:lit("OPK"),class_order:Object.keys(AM.CLS),starter_core:lit("STARTER_CORE"),workshop_devices:lit("WS_DEVK")}})(),
    /* S7 part 2 (raids in the campaign): the closure literals the raid hand-over and the aftermath read (page RELK, carryOn, SLOTK, initSlots'
       default kind, tierFor's TIERS, doctrineOf's two pools, AM RBUILDS order for buildOf); read from the script text, else the export fails */
    raid_side:(()=>{const one=(re,nm)=>{const ms=[...code.matchAll(re)].map(m=>m[1]);if(!ms.length||ms.some(x=>x!==ms[0]))throw new Error("EXPORT FAILED: raid_side literal "+nm);return ms[0]};
      const arr=(re,nm)=>JSON.parse(one(re,nm));const doc=ev("doctrineOf").toString();const dm=doc.match(/const k=(\[[^\]]*\]);const ctr=(\[[^\]]*\]);/);if(!dm)throw new Error("EXPORT FAILED: raid_side doctrine pools");
      const carry=one(/const carryOn=C=>!!C\.kit\.(\w+);/g,"carryOn");const own=one(/const own=st&&AKEYS\.includes\(st\.kind\)\?st\.kind:"(\w+)";/g,"initSlots own");
      const rb=code.match(/const RBUILDS=\[([\s\S]*?)\];\n/);if(!rb)throw new Error("EXPORT FAILED: raid_side RBUILDS");
      return{note:"relic_order = RELK (the aftermath shuffles the relics not in the kit, in this order, on the operatives stream), carry_relic = the relic carryOn reads (the Quartermaster: the drafted weapons carry over), slot_kinds = SLOTK (the brief's slot: move), slot_default = the kind a slot of a site with no asset kind gets (initSlots), raid_tiers = tierFor's TIERS (the fight tier steps), doctrine_shape / doctrine_counter = doctrineOf's pools (the counter pool joins from raidCounterFrom), rbuild_order = AM RBUILDS ids in page order (buildOf: the first best build wins)",
        relic_order:arr(/const RELK=(\[[^\]]*\])/g,"RELK"),carry_relic:carry,slot_kinds:arr(/const SLOTK=(\[[^\]]*\])/g,"SLOTK"),slot_default:own,raid_tiers:arr(/const TIERS=(\[[^\]]*\]);const TNAME/g,"TIERS"),
        doctrine_shape:JSON.parse(dm[1]),doctrine_counter:JSON.parse(dm[2]),rbuild_order:[...rb[1].matchAll(/\{id:"(\w+)"/g)].map(m=>m[1]),
        /* wsLv: a workshop device star raises raid levers by campaign levers (device -> [[raid lever, campaign lever], ...]) */
        device_stars:(()=>{const w=ev("wsLv").toString();const o={};for(const m of w.matchAll(/if\(d\.(\w+)\)(\{[^}]*\}|o\.\w+=L\.\w+\+CL\.\w+;)/g)){o[m[1]]=[...m[2].matchAll(/o\.(\w+)=L\.(\w+)\+CL\.(\w+)/g)].map(x=>{if(x[1]!==x[2])throw new Error("EXPORT FAILED: raid_side wsLv "+x[0]);return[x[1],x[3]]})}
          if(Object.keys(o).length<7)throw new Error("EXPORT FAILED: raid_side device stars");return o})(),
        /* the HQ hacks' effects: the lever (or flag) each hasHack(C,"ID") check feeds -> the hack id */
        hack_effects:(()=>{const o={};for(const m of code.matchAll(/hasHack\(C,"(\w+)"\)[^;]{0,80}?CL\.(hack\w+)/g))o[m[2]]=m[1];for(const m of code.matchAll(/(noElite):[^,]{0,20}hasHack\(C,"(\w+)"\)/g))o[m[1]]=m[2];
          const ids=ev("HACKS").map(h=>h.id);if(Object.keys(o).length!==ids.length||Object.values(o).some(x=>!ids.includes(x)))throw new Error("EXPORT FAILED: raid_side hack effects "+JSON.stringify(o));return o})()}})(),
    flow_code:["maybeRaid","beginRaid","finishFight","aftermath","claimSite","heatAdd","nextThr","genCity2","newCampaign"].reduce((o,n)=>{try{CODE["campaign."+n]=ev(n).toString();o[n]="$fn:campaign."+n}catch(e){WARN.push("campaign fn missing "+n)}return o},{})},Object.keys(CL0).length);
  /* classes */
  const classes=Object.keys(TK.OPS).sort().map(c=>({id:c,name:AM.CLS[c].n,netrun_archetype:TK.OPS[c].a,netrun_starter_cards:TK.OPS[c].cards,netrun_passive:TK.OPS[c].tx,raid_role_text:TK.OPS[c].raid,class_starter_deck:TK.CLASSCARDS[c].starter,class_pool:TK.CLASSCARDS[c].pool,
    raid_signature_traits:AM.CLS[c].sig,takeover_note:AM.CLS[c].tk,run_hp:CL0["runHp"+c],weapon_types:ev("STARTER_BIAS")[c],raid_lean:ev("ROLE")[c]||null,class_roles:ser(AM.CLASS_ROLES[c],"AM.CLASS_ROLES."+c),...(AM.CLASS_ROLES6[c]?{class_roles_c6:ser(AM.CLASS_ROLES6[c],"AM.CLASS_ROLES6."+c)}:{})}));
  write("classes.json",{note:"starter_deck = TK.starterCards(class,CL.starterSize) takes the first CL.starterSize of class_starter_deck (plus core). run_hp = runHp<class> + runHpPerLv x level. Talents: level-ups offer 3 of talents.json (rollOffer in raid module, code_only 'AM.rollOffer'); XP thresholds XP2..XP5 (raid levers).",
    levels:{runHpPerLv:CL0.runHpPerLv,xp:[2,3,4,5].map(n=>AM.LVDEF["XP"+n])},classes,talents_file:"talents.json"},classes.length);
}

/* ------------------------------------------------------------------ 5. raid content */
/* like ser(), but a zero-argument function that returns a string becomes {text, $fn} */
function serT(v,p){
  if(typeof v==="function"){CODE[p]=v.toString();const t=tryTx(v,need("AM").LVDEF);return t!=null?{"$fn":"$fn:"+p,text:t}:"$fn:"+p}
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
    kinds:Object.keys(AM.ASSETS),asset_text:ser(AM.ASSETS,"AM.ASSETS"),slot_kinds:ev("SLOTK"),slot_text:ser(ev("SLOTTX"),"SLOTTX"),slot_levers:slotLv,turret_sites:ser(hook("TURRET_SITES"),"TURRET_SITES"),levers:Object.fromEntries(Object.keys(AL).filter(k=>/^(FWHP|TURD|CLAYD|fort|devFort|turret|clay)/i.test(k)).sort().map(k=>[k,AL[k]]))},Object.keys(AM.ASSETS).length);
  write("talents.json",{note:"A level-up offers 3 (rollOffer). Some talents stack (see pickTalent in code_only).",talents:byIdArr(Object.fromEntries(Object.entries(AM.TALENTS).filter(([k,v])=>!v.w)),"AM.TALENTS"),xp_levers:[2,3,4,5].map(n=>AL["XP"+n])},Object.keys(AM.TALENTS).filter(k=>!AM.TALENTS[k].w).length);
  write("traits.json",{note:"A rolled operator gets 1 signature trait of its class (45% a second one at recruit, always for a veteran). synergies = trait x weapon-tag. pair_synergies = links between two classes.",traits:byIdArr(AM.TRAITS,"AM.TRAITS"),synergies:serT(AM.SYN,"AM.SYN"),class_signature:Object.fromEntries(Object.keys(AM.CLS).sort().map(c=>[c,AM.CLS[c].sig])),
    pair_synergies:ser(hook("SYS"),"SYS")},Object.keys(AM.TRAITS).length);
  const units=Object.keys(AM.UNITS).sort().map(k=>{const u=AM.UNITS[k];return{id:k,...serT(u,"AM.UNITS."+k),hp_value:typeof u.hp==="string"?AL[u.hp]:u.hp,hp_lever:typeof u.hp==="string"?u.hp:null,...(u.shield?{shield_value:AL[u.shield],shield_lever:u.shield}:{})}});
  write("units.json",{note:"spd = cells per tick, br = barricade smash, armor = hits of that damage or less do nothing unless they ignore armor.",units},units.length);
  const doc=Object.keys(AM.DOCTRINES).sort().map(k=>({id:k,...serT(AM.DOCTRINES[k],"AM.DOCTRINES."+k)}));
  write("doctrines.json",{note:"A doctrine reshapes the waves (doctrineWave) and says what counters it (ctr, pun). Order = DOK. Unlocked from Heat per CL.doctrineFrom.",order:AM.DOK,doctrines:doc,punish:ser(hook("DOCTRINE_PUN"),"DOCTRINE_PUN"),doctrine_synergy:ser(hook("DOCTRINE_SYN"),"DOCTRINE_SYN")},doc.length);
  /* V58d: corp unit mix by Heat (lever mixRule) and the unit -> countering role chart; page constants RAID_MIX / RAID_COUNTER */
  {const MIX=need("RAID_MIX"),CTR=need("RAID_COUNTER");
   const WHY={T:"no resistance",B:"2 cells a tick: tar / jams / block stop it mid-step",H:"armor 1, resists SNIPE until exposed",R:"armor 2, resists SNIPE until exposed",D:"swarm, flies over BLOCK / TAR / MINE",S:"pins the nearest operator",W:"smashes devices",M:"kill early; punishes clumping",F:"walks in from behind",E:"suppresses TECH first",A:"shield pool: KINETIC 1 for 1, ENERGY twice over, PIERCE passes",Z:"hidden until near an operative or a BEACON",K:"moves every 2nd step",N:"a pack of bodies: splash and mines"};
   const ALT={B:"BOMBARD",W:"MEND",S:"DECOY"};
   const mix=[];for(const t of Object.keys(MIX).map(Number).sort((x,y)=>x-y))MIX[t].forEach((set,i)=>mix.push({id:"mix"+t+"_"+i,heat_tier:t,set_index:i,units:set.slice()}));
   write("raid_mix.json",{note:"v58-3 (lever mixRule 1; 0 = v58-2 doctrine waves). Applies to SITE raids only (mixApply, after the waves are built and trimmed): the raid seed picks set (raidSeed(C)>>>4) % sets.length of the Heat tier (mixTier: heat >= heatPurge 100, >= heatRaid3 75, >= heatRaid2 50, else 25); unit i of every wave takes type units[i % units.length]; wave sizes, rounds and hp are unchanged. No rng stream: the pick is a hash of the raid seed. With lever soloSplit 1 (default 0) and tier >= 50 and lanes > 1, unit i also moves to lane 1 + (i % lanes). Order: ENGINE_ORDER.md section S.",levers:["mixRule","soloSplit","behaviorRule"],tiers:Object.keys(MIX).map(Number).sort((x,y)=>x-y),sets:mix,sets_c5:(()=>{const M5=need("RAID_MIX_C5"),o=[];for(const t of Object.keys(M5).map(Number).sort((x,y)=>x-y))for(const i of Object.keys(M5[t]).map(Number).sort((x,y)=>x-y))o.push({id:"mix"+t+"_"+i+"_c5",heat_tier:t,set_index:i,units:M5[t][i].slice(),replaces:MIX[t][i].map((k,j)=>M5[t][i][j]===k?null:{from:k,to:M5[t][i][j],at:j}).filter(Boolean),new_1201:true});return o})(),c5_note:"v65 (C5, lever behaviorRule 1): the four new units replace ONE existing unit each, one for one, in these sets of the same tier and index (the set of sets above that the raid seed picks stays the same); with behaviorRule 0 the sets above are used as they are. Same set length, same wave size."},mix.length);
   const ctr=Object.keys(CTR).sort().map(k=>({unit:k,counter_role:CTR[k],alt_role:ALT[k]||null,why:WHY[k]||null}));
   write("raid_counter.json",{note:"Draft rock-paper-scissors chart (first draft, designer to confirm): unit id (units.json) -> the role (roles.json) that counters it. Data only: no rule reads it yet (the bench and the view text use it); 'any' = no counter needed. alt_role = a second role that also answers it.",counters:ctr},ctr.length)}
  const hpPct=ev("heatPctOf");const hpTable={};for(const h of [0,10,25,26,50,51,75,76,100])hpTable[h]=hpPct(h);
  write("raid_levels.json",{note:"Raid length and strength by Heat. Unit health scales by heatPctOf(heat) (raidHp25..100); waves = AM.FIGHTS letters (T B H R D S W M F E = unit ids).",
    levers:Object.fromEntries(Object.keys(CL0).filter(k=>/^(raidRounds|raidHp|heat75Pct|purgePct|heat50Hp|raidCounter|raidJam|raidTar|raidWall|raidTakeBack|raidKeep|raidCredits|doctrineFrom|heatRaidPct)/.test(k)).sort().map(k=>[k,CL0[k]])),
    raid_levers:Object.fromEntries(Object.keys(AL).filter(k=>/^(ROUNDS|TICKS|stepTicks|ENTRY|GAP|FRONTDEAD|WALLSUM|CORE|START|INCOME|HP[A-Z]|ARMORY|SHOP|REROLL)/.test(k)).map(k=>[k,AL[k]])),heat_hp_pct_samples:hpTable,fights:ser(AM.FIGHTS,"AM.FIGHTS"),raid_heats:ev("AM.RREF_HEATS")},Object.keys(AM.FIGHTS).length);
  const ch=AM.CHAINS.map(c=>{if(typeof c.tx==="function")CODE["AM.CHAINS."+c.id+".tx"]=c.tx.toString();return{id:c.id,need:c.need,text:tryTx(c.tx,AL),fn:"$fn:AM.CHAINS."+c.id+".tx",extra:Object.fromEntries(Object.keys(c).filter(k=>!["id","need","tx"].includes(k)).map(k=>[k,ser(c[k],"AM.CHAINS."+c.id+"."+k)]))}});
  write("chains.json",{note:"A chain is ready when the crew holds a role from each 'need' group (crewRoles / chainsReady). The effect is hand-written in resolveRound.",chains:ch.sort((a,b)=>a.id.localeCompare(b.id))},ch.length);
  /* slice S6: engine tables the raid round reads that the content rows do not carry (key orders of the page objects, which the rows lose when sorted by
     id; unit letters the resolver tests inline; the class weapon synergy). Literals inside AM's closure are read from the page source and fail loudly. */
  const pageLit=(rx,what)=>{const m=code.match(rx);if(!m)throw new Error("EXPORT FAILED: engine table "+what+" not found in the page source");return m};
  const lettersOf=(rx,what)=>[...pageLit(rx,what)[1].matchAll(/u\.k==="([A-Z])"/g)].map(m=>m[1]);
  const engineTables={weapon_order:AM.WK.slice(),device_order:AM.DEVK.slice(),mod_order:AM.MODK.slice(),trait_order:Object.keys(AM.TRAITS),talent_order:Object.keys(AM.TALENTS).filter(k=>!AM.TALENTS[k].w),
    synergy_order:AM.SYN.map(y=>y.id),chain_order:AM.CHAINS.map(c=>c.id),
    talent_stack:JSON.parse(pageLit(/const STACK=new Set\((\[[^\]]*\])\)/,"STACK")[1]),
    unit_tags:{tank:lettersOf(/a\.tank&&\(tagHooksOn\(\)\?\(UNITS\[u\.k\]\.armor\|\|0\)>0:\(([^)]*)\)\)/,"tank targets"),skeet:lettersOf(/a\.skeet&&\(tagReads2On\(\)\?\(UNITS\[u\.k\]\.air\|\|UNITS\[u\.k\]\.fast\):\(([^)]*)\)\)/,"skeet targets"),skeet_tags:["FLYING","FAST"],snipe_resist:lettersOf(/if\((u\.k==="[A-Z]")&&!u\.exp&&!\(u\.shred>0\)/,"snipe resist")},
    strike_rank:JSON.parse(pageLit(/const rank=(\{[^}]*\})/,"SPAWNER rank")[1].replace(/([A-Z]):/g,'"$1":')),
    relic_effects:(()=>{for(const lit of ['s.kit.fence?1:0','(k==="LONG"&&s.kit.longrifle)','s.kit.armorer?2:3','!s.kit.claymore'])if(!code.includes(lit))throw new Error("EXPORT FAILED: relic literal "+lit+" not in the page");
      return{fence:{income:1},longrifle:{shop_weapon:"LONG"},armorer:{merge_n:2},claymore:{claymore:1}}})(),
    auction:(()=>{const lit='const long=!s.ban.includes("LONG")&&rnd(s)<0.5;';if(!code.includes(lit))throw new Error("EXPORT FAILED: openAuction literal not in the page");return{weapon:"LONG",p:0.5,star_weapon:1,star_other:2}})(),
    max_traits:(()=>{if(!code.includes('(k!=="CROSS"||o.traits.length<3)'))throw new Error("EXPORT FAILED: rollOffer trait cap literal not in the page");return 3})(),
    link_default:(()=>{const m=pageLit(/const LINKDEF=\{id:"([^"]+)",k:"([^"]+)"/,"LINKDEF");return{id:m[1],k:m[2]}})(),
    class_weapon_syn:Object.fromEntries(Object.keys(AM.CLS).sort().map(c=>[c,ev("CLASSSYN")[c]&&ev("CLASSSYN")[c].weapon?ev("CLASSSYN")[c].weapon.id:null])),
    note:"slice S6: key orders of WPN / DEV / MODS / TRAITS / TALENTS (shop rolls, talent offers), STACK (stacking talents), unit letters the resolver tests inline (dmgOf tank / skeet, the Heavy SNIPE resist), the SPAWNER strike rank (newState), the class weapon synergy (CLASSSYN weapon id), the link of a pair without its own LINKFX (LINKDEF)"};
  write("roles.json",{note:"ROLE_TAB: item -> roles for weapons (W), devices (D), mods (M), traits (T), talents (R).",roles:ser(AM.ROLES,"AM.ROLES"),role_order:AM.ROLEK,role_tab:ser(AM.ROLE_TAB,"AM.ROLE_TAB"),class_roles:ser(AM.CLASS_ROLES,"AM.CLASS_ROLES"),engine_tables:engineTables},Object.keys(AM.ROLE_TAB).length);
  write("rbuilds.json",{note:"Raid builds: counter = the doctrine that counters them; answers = the pieces that beat that doctrine.",rbuilds:ser(AM.RBUILDS,"AM.RBUILDS").slice().sort((a,b)=>a.id.localeCompare(b.id)),rb19:ser(hook("RB19"),"RB19")},AM.RBUILDS.length);
  const lay=AM.LAYOUT_ORDER.map(id=>{const L=AM.LAYOUTS[id];let errs=[];try{errs=AM.layoutErrors(L)}catch(e){errs=["(layoutErrors failed: "+e.message+")"]}return{...ser(L,"AM.LAYOUTS."+id),validator_errors:errs}});
  const genL=hook("genLayout"),genSamples=[];for(const np of [1,2,3])for(const seed of [1,2,3,4])genSamples.push({spec:{seed,np,sites:[{f:0.3},{f:0.6},{f:0.85}]},layout:ser(genL({seed,np,sites:[{f:0.3},{f:0.6},{f:0.85}]}),"genLayout.sample")});
  const vsrc=AM.validateLayout.toString();CODE["AM.validateLayout"]=vsrc;
  const rules=[...vsrc.matchAll(/`([^`]*)`|"([^"]{12,})"/g)].map(m=>(m[1]||m[2]).replace(/\$\{[^}]*\}/g,"<x>"));
  write("layouts.json",{note:"Layout format: W,H grid (x right, y down), hq [x,y], paths [{cells:[[x,y],...]}] each ending at the HQ, sites = claimed-site cells on a path (defense slots), noBuild cells, spur. validator_rules are the error templates of validateLayout (a layout is legal when none fires); source: code_only AM.validateLayout. Order = LAYOUT_ORDER.",
    validator_rules:[...new Set(rules)],validator_levers:Object.fromEntries(Object.keys(AL).filter(k=>/^(layout|grid|mapM|noGo|spot|flank)/.test(k)).sort().map(k=>[k,AL[k]])),order:AM.LAYOUT_ORDER,layouts:lay,generator:{note:"genLayout(spec) (source: code_only src.genLayout / src.genPaths) draws on the 'raid layout' stream per attempt (rng.json). Samples: spec {seed,np,sites:[{f}]} -> layout; sites f = place along the route 0..1 (spec.sites is optional).",samples:genSamples}},lay.length);
  write("site_slots.json",{note:"Defense slots on claimed sites: initSlots / slotCfg / supplyOf / refreshSlots / retakeRisk (code_only campaign.*).",
    levers:Object.fromEntries(Object.keys(CL0).filter(k=>/slot|supply|retake|reclaim|fort/i.test(k)).sort().map(k=>[k,CL0[k]])),slot_kinds:ev("SLOTK"),slot_text:ser(ev("SLOTTX"),"SLOTTX")},Object.keys(CL0).length);
  for(const n of ["TURRET_SITES","SYS","DOCTRINE_PUN","DOCTRINE_SYN","RB19","doctrineWave","wCalc","genLayout","genPaths"]){let s=null;try{const h=ev("AM.__export")[n];if(typeof h==="function")s=h.toString()}catch(e){}if(!s)s=srcOf(n);if(s)CODE["src."+n]=s;else WARN.push("source not found: "+n)}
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
  ,{name:"raid doctrine pick",used_for:"doctrineOf(C,tier): found by the S0b2 RNG audit (not in the first ten). Own stream r={rng:raidSeed(C)^0x3C6EF372} (the state is the XOR itself, NOT multiplied); two draws: u=rnd (compared with raidCounterPct once the raid number reaches raidCounterFrom) then floor(rnd*pool.length) picks the doctrine from ARMORED / SWARM / BLITZ (+ the four counter doctrines from raidCounterFrom); skipped (STANDARD) below the doctrineFrom tier or when a scenario forces the doctrine. raidSeed(C) = (imul(C.seed,92821)+C.rctx.seed*68917+C.rctx.st*31)|0",seed_expr:"(raidSeed(C)^0x3C6EF372)|0",init:((imul(imul(seed,92821)+1*68917+1*31|0,1))^0x3C6EF372)|0,example:"campaign seed 1, rctx.seed 1, st 1"}
  ,{name:"cell crack (per crack)",used_for:"V53 cellSync: which whole wedge of /root a new point of HQ damage cracks: ONE draw floor(rnd * whole wedges), the wedges in index order; a fresh stream per crack, hits = cracks so far (C.cell.rootHits)",seed_expr:"(imul(C.seed,0x9E3779B1)^imul(hits+1,0x85EBCA6B)^0x0D0C7)|0",init:(imul(seed,0x9E3779B1)^imul(0+1,0x85EBCA6B)^0x0D0C7)|0,example:"seed 1, no crack yet"}
  ,{name:"cell milestone offer (per offer)",used_for:"V53 cellRollOffer: the order of the pick stickers not yet on /root (content id order, Fisher-Yates from the end; pool size - 1 draws); a fresh stream per offer, ms = milestones reached (C.cell.ms.length, after the new one)",seed_expr:"(imul(C.seed,0x9E3779B1)^imul(ms+1,0xC2B2AE35)^0x0D0C8)|0",init:(imul(seed,0x9E3779B1)^imul(1+1,0xC2B2AE35)^0x0D0C8)|0,example:"seed 1, one milestone reached"}
  ].map(s=>({...s,samples_seed_1:samples(s.init,20)}));
  const AUD=rngAudit();
  write("rng.json",{note:"Algorithm 'mulberry32 variant' (the same in TK.rnd and AM.rnd). state is an int32; next(): t=(state=(state+0x6D2B79F5)|0); t=imul(t^(t>>>15),t|1); t^=t+imul(t^(t>>>7),t|61); value=((t^(t>>>14))>>>0)/4294967296. shuffle (Fisher-Yates from the end): for i=len-1..1: j=floor(next()*(i+1)); swap(i,j). pick(a)=a[floor(next()*len)]. Streams are plain {rng:int32} objects; the port must keep each draw in the same ORDER for bit-identical results, or may use another PRNG as long as every system has its own stream (then golden digests that depend on a draw cannot be matched: use the move lists with the stated seeds only with this exact algorithm). 20 sample values per stream for seed 1 follow.",
    algorithm:{name:"mulberry32 (variant, state advanced before mixing)",add_constant:"0x6D2B79F5",source:{"TK.rnd":ev("TK.rnd").toString().replace("if(__XP.rng)__XP.rng(s);",""),"AM.rnd (module-internal, same text; checked)":(()=>{const m=code.match(/function rnd\(s\)\{[^\n]*/g);if(!m||m.length<2||m[0]!==m[1])WARN.push("TK.rnd and AM.rnd texts differ or are not both found");return m?m[m.length-1].replace("if(__XP.rng)__XP.rng(s);",""):null})()},shuffle:ev("TK.shuffle").toString(),pick:ev("TK.pick").toString()},streams:S,draw_order:AUD.draw_order,audit:AUD.verdict},S.length);
}

/* RNG audit (S0b item 5): replays the recorded bot campaigns with the export-only switch __XP.rng and logs stream + call site of every draw (rng_audit.js) */
function rngAudit(){
  const CS=JSON.parse(fs.readFileSync(path.join(HERE,"golden_sources","campaigns.json"),"utf8"));
  const r=require("./rng_audit.js").audit(loadPage,CS.campaigns,(c,m)=>campMove(c,m),html.slice(0,html.indexOf("<script>")).split("\n").length-1);
  const named=Object.keys(r.streams).filter(k=>k!=="UNRESOLVED"&&!/copy/.test(k)).sort();
  const verdict={campaigns:CS.campaigns.map(x=>x.seed),total_draws:r.total,draws_per_stream:r.streams,unresolved:r.unknown,
    streams_beyond_the_ten:Object.keys(r.unknown).length?Object.keys(r.unknown):["raid doctrine pick (doctrineOf): one stream, two draws; now listed in streams (11th)","V53 cell crack (cellSync) and cell milestone offer (cellRollOffer): own streams per crack / per offer, listed in streams (12th and 13th)"],
    note:"Site numbers are line numbers of campaign_auto.html (build in export_info.json). Every draw of TK.rnd / AM.rnd over the recorded campaigns was attributed to a stream by the state object it advanced or by the drawing function. 'campaign' and 'fight' / 'raid round state' are the state objects; draws on forecast copies are excluded from draw_order (the exact forecast and previews run the rules on a copy)."};
  if(Object.keys(r.unknown).length)WARN.push("RNG audit: UNRESOLVED draws (possible eleventh stream): "+Object.keys(r.unknown).join(" | ").slice(0,300));
  return{draw_order:r.draw_order,verdict}}
/* ------------------------------------------------------------------ 6b. opening rule (v42) */
/* v48: the escalation turn by turn past the caps: 6 plans of different rows, a player who plays nothing (the fight is kept alive: run health huge, the outcome cleared), the types the engine really armed on each END TURN */
const ENR=ev("(function(){const keys=[\"bunker:1\",\"berserk:3\",\"berserk:e5\",\"breach:6\",\"defuse:2\",\"boss:boss\"];const TURNS=40;const out=[]; for(const key of keys){const [arch,row]=key.split(\":\");const node=arch===\"boss\"?{type:\"boss\",tier:6,f:6,arch,pv:\"\"}:row[0]===\"e\"?{type:\"elite\",tier:+row.slice(1),f:+row.slice(1),arch,pv:\"\"}:{type:\"fight\",tier:+row,f:+row,arch,pv:\"\"};  const C=newCampaign(1);doMove0(C,\"op:SAPPER\");doMove0(C,\"op:HACKER\");doMove0(C,\"start\");const op=C.crew[0];const cfg=streetCfg(C,node,op,runMaxHp(op),runMaxHp(op));cfg.rhp0=99999;cfg.rhpMax=99999;  const S=TK.newFight(cfg,5,op.deck.map(x=>({...x})));const turns=[];const e0=cfg.escFrom;  for(let t=0;t<TURNS+e0;t++){S.outcome=null;const turn=S.turn;const n=TK.escN(S);const dmg=TK.rampDmg(S,TK.rampN(S));const ev2=TK.endTurn(S);if(n>0&&n<=TURNS)turns.push({enrage_turn:n,fight_turn:turn,armed_types:(ev2.arm||[]).filter(a=>a.esc).map(a=>a.type),integrity_added_to_every_corp_segment_so_far:(S.escSteps||0)*cfg.escHp,damage_ramp_added_to_corp_hits:dmg})}  out.push({plan:key,enrage_turn:e0,escalation_order:S.escOrder.slice(),turns})}return out})()");
{const oc=ev("openingCheck()"),START=ev("TK.OPEN_START"),PR=ev("TK.LV.planRule");
  /* port export (SY4b, SY5): the check's own inputs, so the port's validator replays the same rows (openingRows' CLS / plan rows are local: read from its source, refused when they move); and the v44 seeded check (planRule 0) as rows_v44 / check_v44, run with planRule 0 for the call */
  const orSrc=ev("openingRows.toString()"),clsM=orSrc.match(/CLS=(\[[^\]]*\])/);if(!clsM)throw new Error("sequence_check: openingRows has no CLS list");
  const prM=orSrc.match(/PR\?(\[[^\]]*\]):OPEN_ROWS/);if(!prM)throw new Error("sequence_check: openingRows has no plan rows list");
  const check_v44={classes:JSON.parse(clsM[1]),states:ev("OPEN_STATES").map(([nm,imps])=>({name:nm,imps:imps.slice()})),rows:ev("OPEN_ROWS").map(String),boss_variants:ev("OPEN_PV").slice(),heats:JSON.parse((orSrc.match(/heats=o.heats\|\|(\[[^\]]*\])/)||[0,"null"])[1]),seeds:10,seed0:1,campaign_seed:+((orSrc.match(/newCampaign(?:Old)?\((\d+)\)/)||[0,"0"])[1])};
  const check={...check_v44,rows:JSON.parse(prM[1]).map(String),boss_variants:[""],seeds:1};
  if(!Array.isArray(check_v44.heats)||!check_v44.campaign_seed)throw new Error("sequence_check: openingRows heats / campaign seed moved");
  const oc44=(()=>{const pr=ev("TK.LV.planRule");ev("TK.LV.planRule=0");try{return ev("openingCheck({seeds:10})")}finally{ev("TK.LV.planRule="+pr)}})();
  write("sequence_check.json",{note:"v45 opening rule check over the authored fight plans (designer 2026-11-16). DETERMINISTIC now: a fight plan has no seed, so there is one case per wheel x strength row x start state and no seeds column. The first END TURN with nothing played may cost at most max_loss run health and must not break the start segment, for every plan x 4 classes x 6 start implants x Heat 0 / 100. One row per plan (wheels x rows 1-6 and e1-e6 = an elite on that strength row; the boss wheel, boss variants off); cases = 4 x 6 x 2 = 48 per row. With planRule 0 (v44) the check is the v42 seeded one and start_bonus_v44 is the table it needed (port export: rows_v44 / check_v44 = that seeded check over seeds 1..10, run with planRule 0; check = the inputs of the plan check above); with planRule 1 the table is not read (its bonuses are folded into each plan's setup.start).",
    levers:{planRule:PR,openMaxLoss:ev("CL.openMaxLoss"),openGuard:ev("CL.openGuard"),openTries:ev("CL.openTries"),openHpCap:ev("CL.openHpCap")},start_bonus_v44:ser(START,"sequence_check.start_bonus_v44"),
    rows:oc.rows.map(r=>({plan:r.wheel+":"+r.row,wheel:r.wheel,row:r.row,cases:r.n,max_loss:r.maxLoss,mean_loss:r.meanLoss,start_segment_broke:r.broke,worst:r.worst})),violations:oc.violations.length,check,enrage_turn_by_turn:ENR,
    rows_v44:oc44.rows.map(r=>({wheel:r.wheel,row:r.row,boss_variant:r.pv,cases:r.n,max_loss:r.maxLoss,mean_loss:r.meanLoss,start_segment_broke:r.broke,worst:r.worst})),violations_v44:oc44.violations.length,check_v44},oc.rows.length)}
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
  const S=C.S;if(!S)return null;
  let plan=null;try{const st=TKx.seqStepAt(S,S.turn);plan=st?st.nm:null}catch(e){}
  let ptr=null;try{ptr=TKx.ptrs(S)}catch(e){}
  return{screen:C.screen,turn:S.turn,rot:S.rot,energy:S.en,phase:S.ph,outcome:S.outcome,health:[S.rhp==null?null:S.rhp,S.rhpMax==null?null:S.rhpMax],
    segments:S.segs.map(g=>g.owner[0]+":"+g.type+":"+g.hp+":"+(g.virus||0)+":"+stStr(g.st)),
    pointers:ptr,intent:S.intent,intent2:S.intent2,hand:S.hand.map(cardTag),draw_pile:S.draw.map(c=>c.id),discard_pile:S.discard.map(c=>c.id),exhaust_pile:S.exh.map(c=>c.id),
    runner_status:sortedObj(S.rs),corp_status:sortedObj(S.cs),marks:sortedObj(S.marks),charges:S.charges,walls:S.walls,player_walls:S.pw,sealed:S.sealed,disarm:S.disarm,perm_disarm:S.permDis,
    plan_step:plan,chain:S.chain,esc_steps:S.escSteps,powers:sortedObj(S.powers),/* v61 BOSS1: only a fight with a boss1 spec carries this key, so every older digest is unchanged */...(S.b1?{boss1:{held:Object.keys(S.b1.held).sort(),outline:S.b1.out,seal_life:sortedObj(S.b1.life),cursor:S.b1.q,phase3_at:S.b1.p3at,barriers:TKx.b1Barriers(S),abilities_on:TKx.B1ABIL.map((a,k)=>TKx.b1On(S,k)?a.id:null).filter(Boolean)}}:{})}}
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
function loadPage(){const c={structuredClone,console:{log(){},warn(){},error(){}},Math,setTimeout};vm.createContext(c);vm.runInContext(code+"\n;this.CMA=CMA;this.TK=TK;this.AM=AM;this.DEV=DEV;",c);c.__st=new Set();vm.runInContext("__XP",c).cov=(k,id)=>{if(k==="st")c.__st.add(id)};return c}
/* ---- a recorded run: scenario (id or spec) + the ordered move ids; `driver` produces the moves, `replay` re-applies them */
function startRun(c,scn,lv){c.CMA.dev.exact(true);if(lv&&Object.keys(lv).length)vm.runInContext("Object.assign(CL,"+JSON.stringify(lv)+")",c);/* v47: a golden may carry lever overrides (selection entry `levers`): they are applied after the page loads, before the scenario */const r=vm.runInContext("CMA.scenario("+JSON.stringify(scn)+")",c);if(r&&r.ok===false)throw new Error("scenario failed: "+JSON.stringify(scn).slice(0,80)+" "+(r.msg||""));}
function applyMove(c,id){const r=c.CMA.move(id);return r}
/* coverage of one fight run: everything a tag can name. Statuses count when applied (giveSt hook), not only when seen in a digest. */
function newCov(){return{statuses:new Set(),plan:new Set(),cards:new Set(),ups:new Set(),segTypes:new Set(),arch:null,imps:new Set(),uniq:new Set(),outcome:null,bossvars:new Set(),junk:new Set()}}
function noteFight(c,cov){const C=c.CMA.C;const S=C.S;if(!S)return;cov.arch=S.cfg.arch;for(const k of Object.keys(S.rs||{}))cov.statuses.add(k);for(const k of Object.keys(S.cs||{}))cov.statuses.add(k);if(S.walls&&S.walls.length)cov.statuses.add("WALL");if(S.pw&&S.pw.length)cov.statuses.add("PWALL");for(const g of S.segs){cov.segTypes.add(g.type);for(const k of Object.keys(g.st||{}))cov.statuses.add(k)}
  try{const st=c.TK.seqStepAt(S,S.turn);if(st){cov.plan.add(st.nm);if(S.cfg.sig&&S.turn%3===0)cov.plan.add("SIGNATURE: CRUSH")}}catch(e){}for(const k of Object.keys(S.cfg.imp||{}))if(S.cfg.imp[k])cov.imps.add(k);if(S.outcome)cov.outcome=S.outcome;
  if(S.cfg.boss&&S.cfg.pv)for(const l of String(S.cfg.pv))cov.bossvars.add(l);
  for(const pile of [S.hand,S.draw,S.discard,S.exh])for(const cd of pile)if(c.TK.CARDS[cd.k]&&c.TK.CARDS[cd.k].junk)cov.junk.add(cd.k)}
function notePlay(c,cov,id){const C=c.CMA.C;const hc=C.S&&C.S.hand[+id.split(":")[1].split("@")[0]];if(!hc)return;cov.cards.add(hc.k);cov.ups.add(hc.up===2?"++":hc.up?"+":"base");if(c.TK.CARDS[hc.k]&&c.TK.CARDS[hc.k].uq)cov.uniq.add(hc.k)}
function finishCov(c,cov){for(const k of c.__st)cov.statuses.add(k)}
function fightDriver(c,seedStr,cap){
  const rnd=lcg(hashStr(seedStr));const steps=[];let n=0;
  const cov=newCov();
  const note=()=>noteFight(c,cov);
  note();
  while(n<cap){const C=c.CMA.C;const st=c.CMA.state();const mv=movesOf(st);let id=null,fc=null;
    if(C.screen==="fight"&&C.S&&!C.S.outcome){const plays=mv.filter(m=>/^play:/.test(m.id));const endM=mv.find(m=>m.id==="end");
      if(plays.length&&rnd()<0.9){const wts=plays.map(m=>{const hc=C.S.hand[+m.id.split(":")[1].split("@")[0]];const d=hc?c.TK.CARDS[hc.k]:null;return d&&(d.uq||d.kd==="POWER")?4:1});let tot=0;for(const w of wts)tot+=w;let x=rnd()*tot,pi=0;for(;pi<plays.length-1;pi++){x-=wts[pi];if(x<0)break}const m=plays[pi];id=m.id;notePlay(c,cov,id)}
      else{id="end";fc=endM?endM.line:null}}
    else{const cont=mv.find(m=>m.id==="continue");if(cont&&n>0){id="continue";steps.push(rec(c,id,null));n++}break}
    steps.push(rec(c,id,fc));n++;note();if(c.CMA.C.screen!=="fight"&&!c.CMA.C.S)break}
  finishCov(c,cov);return{steps,cov}
  function rec(c,id,fc){const r=applyMove(c,id);const ok=(r&&typeof r==="object")?r.ok!==false:!!r;return{move:id,ok,forecast:fc,digest:digestOf(c)}}}
function raidDriver(c,seedStr,cap){
  const rnd=lcg(hashStr(seedStr));const steps=[];let n=0;const cov={units:new Set(),devices:new Set(),doctrine:null,layout:null,weapons:new Set(),contested:0,retaken:0,rounds:0,chains:new Set(),aftermath:new Set()};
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
  /* aftermath (v36-2): the raid's own continue runs aftermath(C) (screen "after"); take the first relic offered, continue, accept the first recruit offered else skip */
  for(let g=0;g<4&&n<cap+8;g++){const C=c.CMA.C;if(C.screen==="after"&&C.after){const a=C.after;cov.aftermath.add("grade:"+a.grade);if(a.retaken)cov.aftermath.add("retaken");if(a.taken&&!a.retaken)cov.aftermath.add("takeback");if(a.reached)cov.aftermath.add("hq_reached");if(a.hqDmg>0)cov.aftermath.add("hq_damage");if(a.recruit)cov.aftermath.add("recruit_offer");
      if(a.relics.length&&!a.relicTaken){cov.aftermath.add("relic_offer");rec("relic:"+a.relics[0])}rec("continue")}
    else if(C.screen==="recruit"){const mv=movesOf(c.CMA.state()).filter(m=>/^recruit:/.test(m.id)&&m.id!=="recruit:skip");rec(mv.length?mv[0].id:"recruit:skip")}else break}
  return{steps,cov}}
function raidSeeds(c,spec){const C=c.CMA.C;let rs=null;try{rs=c.vm_raidSeed?c.vm_raidSeed():vm.runInContext("raidSeed(CMA.C)",c)}catch(e){}return{scenario_seed:spec&&spec.seed!=null?spec.seed:null,campaign_seed:C.seed,raid_context_seed:C.rctx?C.rctx.seed:null,raid_state_seed:rs}}
function runCandidate(kind,scn,tag,cap,lv){const c=loadPage();startRun(c,scn,lv);const seeds=kind==="fight"?fightSeeds(c):raidSeeds(c,typeof scn==="object"?scn:null);const out=kind==="fight"?fightDriver(c,tag,cap):raidDriver(c,tag,cap);return{c,seeds,...out}}
/* V55: a raid selection entry with "tal": N appends up to N page tal: moves (HQ wheel moves on the map after the raid: the first legal swap of an operative's wheel, else the first move) to the raid's steps, so the golden covers them (the campaign digest carries each operative's wheel). */
function talTail(r,n){for(let k=0;k<n;k++){const L=vm.runInContext("(function(){const M=[];talMoves(CMA.C,M);return M})()",r.c).filter(m=>m.id);const m=L.find(x=>/swap/.test(x.tx))||L[0];if(!m)break;const ok=r.c.CMA.move(m.id);if(ok&&ok.ok===false)break;r.steps.push({move:m.id,forecast:null,digest:digestOf(r.c)})}}
function replaySteps(c,scn,moves){startRun(c,scn);const dg=[];for(const m of moves){const r=applyMove(c,m);dg.push({ok:(r&&typeof r==="object")?r.ok!==false:!!r,digest:digestOf(c)})}return dg}

const GOLD=path.join(OUT,"golden");
const SEL_FILE=path.join(GOLD,"selection.json");
const DESIGNER_SRC=path.join(HERE,"golden_sources","designer_logs.json");
/* PORT_SPEC 13.1 (known prototype defect, designer 2026-11-14): an END TURN whose forecast line promises a health that the real turn then undercuts (the thrown-out turn that the
   forecast reads as 0). Such a step is flagged `known_defect` and listed in the header: it is a recorded page defect, NOT a target, so S4's forecast test must not compare the
   page's forecast there (the digests still compare: they are the page's real result). Detected from the data, not typed. */
function markDefects(o){if(o.kind!=="fight")return;const out=[];
  o.steps.forEach((st,i)=>{if(st.move!=="end"||typeof st.forecast!=="string")return;const m=/health (\d+)→(\d+)/.exec(st.forecast);if(!m)return;
    const d=st.digest||{};const h=d.health||(d.last_fight&&d.last_fight.health);if(!h||h[0]==null)return;
    if(h[0]<+m[2]){st.known_defect="forecast_vs_result";out.push({step:i,kind:"forecast_vs_result",forecast_health_after:+m[2],real_health_after:h[0],spec:"PORT_SPEC 13.1"})}});
  o.known_defects=out}
function fmtGolden(o){/* pretty header, one line per step */
  markDefects(o);const {steps,...head}=o;let s=JSON.stringify(head,null,1);s=s.slice(0,s.length-2)+",\n \"steps\": [\n"+steps.map(x=>"  "+JSON.stringify(x)).join(",\n")+"\n ]\n}\n";return s}
const NL=String.fromCharCode(10);
function fmtCamp(o){const {moves,checkpoints,...head}=o;let s=JSON.stringify(head,null,1);s=s.slice(0,s.length-2)+","+NL+' "moves": ['+NL+moves.map((m,i)=>(i%12===0?"  ":"")+JSON.stringify(m)+(i<moves.length-1?(i%12===11?","+NL:","):"")).join("")+NL+" ],"+NL+' "checkpoints": ['+NL+checkpoints.map(x=>"  "+JSON.stringify(x)).join(","+NL)+NL+" ]"+NL+"}"+NL;return s}
function tagsOfFight(cov){const t=[];for(const k of cov.statuses)t.push("st:"+k);for(const k of cov.plan)t.push("plan:"+k);for(const k of cov.cards)t.push("card:"+k);for(const k of cov.ups)t.push("up:"+k);for(const k of cov.segTypes)t.push("seg:"+k);for(const k of cov.imps)t.push("imp:"+k);for(const k of cov.uniq)t.push("uq:"+k);if(cov.arch)t.push("arch:"+cov.arch);if(cov.outcome)t.push("out:"+cov.outcome);for(const k of cov.bossvars)t.push("bossvar:"+k);for(const k of cov.junk)t.push("junk:"+k);return t}
function tagsOfRaid(cov,c){const t=[];for(const k of cov.units)t.push("unit:"+k);for(const k of cov.devices)t.push("dev:"+k);for(const k of cov.weapons)t.push("wpn:"+k);if(cov.doctrine)t.push("doc:"+cov.doctrine);if(cov.layout)t.push("lay:"+cov.layout);if(cov.contested)t.push("contested");if(cov.dock)t.push("dock");if(cov.dockHq)t.push("dock:purge");if(cov.dock&&!cov.dockHq)t.push("dock:site");for(const k of (cov.chains||[]))t.push("chain:"+k);if(cov.retaken)t.push("retaken");for(const k of (cov.aftermath||[]))t.push("after:"+k);return t}
function greedy(cands,min,max,have0){const have=new Set(have0||[]),pick=[];const left=cands.slice();
  while(pick.length<max&&left.length){let bi=-1,bg=0;left.forEach((c,i)=>{let g=0;for(const t of c.tags)if(!have.has(t))g++;if(g>bg){bg=g;bi=i}});
    if(bi<0){if(pick.length>=min)break;bi=0}
    const c=left.splice(bi,1)[0];pick.push(c);for(const t of c.tags)have.add(t)}
  return{pick,have}}
/* ---- hand-scripted fights (golden_sources/scripted_fights.json): fixed seeds + scripted moves, not the random policy.
   script steps: "end" | "p:CARD" (first legal play of that card id) | "p:CARD#n" (the n-th legal target, 0-based) | "turn" (play every card first-legal in hand order, then end) | "turns:N" */
const SCRIPT_SRC=path.join(HERE,"golden_sources","scripted_fights.json");
function loadScripted(){return fs.existsSync(SCRIPT_SRC)?JSON.parse(fs.readFileSync(SCRIPT_SRC,"utf8")):{fights:[],unreachable:{}}}
function fightSeeds(c){const S=c.CMA.C.S;return S?{fight_seed:S.iseed,fight_state_at_start:S.rng}:null}
function scriptedFight(c,script,id){const steps=[];const cov=newCov();let n=0;
  const rec=(mv,fc)=>{const r=applyMove(c,mv);const ok=(r&&typeof r==="object")?r.ok!==false:!!r;if(!ok)throw new Error("scripted fight "+id+": move refused: "+mv+" ("+(r&&r.msg)+")");steps.push({move:mv,forecast:fc||null,digest:digestOf(c)});n++;noteFight(c,cov)};
  const plays=()=>movesOf(c.CMA.state()).filter(m=>/^play:/.test(m.id));
  const cardOf=m=>{const hc=c.CMA.C.S.hand[+m.id.split(":")[1].split("@")[0]];return hc?hc.k:null};
  const endLine=()=>{const m=movesOf(c.CMA.state()).find(x=>x.id==="end");return m?m.line:null};
  noteFight(c,cov);
  const live=()=>c.CMA.C.screen==="fight"&&c.CMA.C.S&&!c.CMA.C.S.outcome;
  const playMove=(mv)=>{notePlay(c,cov,mv.id);rec(mv.id)};
  const doStep=st=>{if(!live())return;
    if(st==="end"){rec("end",endLine());return}
    if(st==="turn"){for(let g=0;g<14&&live();g++){const pl=plays();if(!pl.length)break;playMove(pl[0])}if(live())rec("end",endLine());return}
    let m=/^turns:([0-9]+)$/.exec(st);if(m){for(let i=0;i<+m[1];i++)doStep("turn");return}
    m=/^p:([A-Z0-9_]+)(?:#([0-9]+))?$/.exec(st);if(!m)throw new Error("scripted fight "+id+": bad step "+st);
    const cand=plays().filter(x=>cardOf(x)===m[1]);const k=m[2]?+m[2]:0;if(!cand[k])throw new Error("scripted fight "+id+": no legal play for "+st+" (hand "+c.CMA.C.S.hand.map(h=>h.k).join(",")+")");playMove(cand[k])};
  for(const st of script){doStep(st)}
  /* a fight not over is played out with END TURN so the file ends at an outcome; then one continue */
  for(let g=0;g<400&&live();g++)rec("end",endLine());
  if(c.CMA.C.screen==="fight"&&c.CMA.C.S&&c.CMA.C.S.outcome)rec("continue");
  finishCov(c,cov);return{steps,cov}}
/* --probe-scripted [id-substring]: runs the scripted fights only and prints, per fight, the tags it covers that the seeded policy never reached (node export_proto.js --probe-scripted) */
function probeScripted(){const SCR=loadScripted();const filt=process.argv[process.argv.indexOf("--probe-scripted")+1];const want=new Set((process.env.WANT||"").split(",").filter(Boolean));
  for(const f of SCR.fights){if(filt&&!filt.startsWith("--")&&!f.id.includes(filt))continue;try{const c=loadPage();startRun(c,f.spec);const r=scriptedFight(c,f.script,f.id);const t=tagsOfFight(r.cov).filter(x=>/^(card|plan|st|uq|bossvar|junk):/.test(x));const rare=t.filter(x=>!want.size||want.has(x));console.log(f.id,"steps",r.steps.length,"out",(r.cov.outcome||"-"),rare.join(" "))}catch(e){console.log(f.id,"ERROR",String(e.message).slice(0,200))}}}
/* the coverage universe of the game itself (not of the candidates): every id a tag can name */
function fightUniverse(c){const TK=c.TK,u=new Set();
  for(const k of Object.keys(TK.CARDS)){const d=TK.CARDS[k];if(d.junk){u.add("junk:"+k);if(d.pl)u.add("card:"+k)}else u.add("card:"+k)}
  for(const k of TK.UNIQS)u.add("uq:"+k);for(const k of Object.keys(TK.ST))u.add("st:"+k);for(const k of Object.values(TK.SQ))u.add("plan:"+k.nm);
  for(const l of "abcdef")u.add("bossvar:"+l);for(const k of Object.keys(TK.IMPS))u.add("imp:"+k);for(const k of Object.keys(TK.TYPES))u.add("seg:"+k);for(const k of Object.keys(TK.ARCHS))u.add("arch:"+k);
  for(const k of ["base","+","++"])u.add("up:"+k);u.add("out:won");u.add("out:lost");return u}
function selectGolden(){
  ev("CMP.scenarios()");const L=ev("DEV.SCENARIOS"),meta={};for(const m of ev("CMP.scenarios()"))meta[m.id]=m;
  const fightIds=L.filter(x=>["fight","boss"].includes((meta[x.id]||{}).kind)).map(x=>x.id);
  const nonRef=fightIds.filter(i=>!i.startsWith("ref-"));const ref=fightIds.filter(i=>i.startsWith("ref-")).filter((_,i)=>i%9===0);
  const fc=[];const items=[...nonRef,...ref].map(id=>({id}));{const archs=Object.keys(ev("TK.ARCHS")).filter(a=>a!=="boss").sort(),bl=ev("TK.BUILDS").map(b=>b.id);let k=0;for(const a of archs)for(const t of [3,5,6]){items.push({id:"syn:"+a+":"+t,scn:{kind:"fight",arch:a,build:bl[(k++)%bl.length],seed:700+k,tier:t}})}
    for(const u of ev("TK.UNIQS")){const b=ev("TK.CARDS")[u].ub;items.push({id:"syn:"+u,scn:{kind:"fight",arch:"firewall",build:b,seed:900+items.length,tier:5,unique:u}})}}
  for(const it of items){const id=it.id;try{const r=runCandidate("fight",it.scn||id,"g:"+id,70);fc.push({id,scn:it.scn,tags:tagsOfFight(r.cov),steps:r.steps.length})}catch(e){WARN.push("candidate fight "+id+": "+e.message.slice(0,60))}}
  const SCR=loadScripted();const scrTags=new Set();for(const f of SCR.fights){const c=loadPage();startRun(c,f.spec);const r=scriptedFight(c,f.script,f.id);for(const t of tagsOfFight(r.cov))scrTags.add(t)}
  const fg=greedy(fc.filter(c=>c.steps>=3),44,90,scrTags);const FU=fightUniverse(loadPage());for(const t of scrTags)fg.have.add(t);
  const prevSel=fs.existsSync(SEL_FILE)?JSON.parse(fs.readFileSync(SEL_FILE,"utf8")):null;const keepR=!!(process.env.KEEP_RAIDS&&prevSel);const raidIds=keepR?[]:L.filter(x=>(meta[x.id]||{}).kind==="raid").map(x=>x.id);const rc=[];
  for(const id of raidIds){try{const r=runCandidate("raid",id,"g:"+id,60);const cov=r.cov;rc.push({id,tags:tagsOfRaid(cov),steps:r.steps.length,rounds:cov.rounds})}catch(e){WARN.push("candidate raid "+id+": "+e.message.slice(0,60))}}
  const rg=greedy(rc.filter(c=>c.rounds>=1),32,45);
  const univ=(arr)=>[...new Set(arr.flatMap(c=>c.tags))].sort();
  const sel={note:"Chosen by 'node export_proto.js --select' (greedy coverage over the candidate scenarios). The export then only runs these. Re-run --select after a rules change.",
    fights:fg.pick.map(c=>({id:c.id,...(c.scn?{scn:c.scn}:{}),tag:"g:"+c.id,cap:70})),raids:keepR?prevSel.raids:rg.pick.map(c=>({id:c.id,tag:"g:"+c.id,cap:60})),
    coverage:{fights_candidates:fc.length,scripted_fights:SCR.fights.length,fights_universe_tags:FU.size,fights_covered_tags:[...FU].filter(t=>fg.have.has(t)).length,raids_candidates:keepR?prevSel.coverage.raids_candidates:rc.length,raids_universe_tags:keepR?prevSel.coverage.raids_universe_tags:univ(rc).length,raids_covered_tags:keepR?prevSel.coverage.raids_covered_tags:rg.have.size,
      fights_uncovered:[...FU].filter(t=>!fg.have.has(t)).sort(),fights_uncovered_reasons:SCR.unreachable||{},raids_uncovered:keepR?prevSel.coverage.raids_uncovered:univ(rc).filter(t=>!rg.have.has(t))}};
  fs.mkdirSync(GOLD,{recursive:true});fs.writeFileSync(SEL_FILE,JSON.stringify(sel,null,1)+"\n");console.log("selection written:",sel.fights.length,"fights,",sel.raids.length,"raids");console.log(JSON.stringify(sel.coverage).slice(0,1500))}
function exportGolden(){
  if(NO_GOLDEN)return;if(!fs.existsSync(SEL_FILE))throw new Error("EXPORT FAILED: golden/selection.json missing: run with --select first");
  const sel=JSON.parse(fs.readFileSync(SEL_FILE,"utf8"));
  for(const d of ["fights","raids"]){fs.mkdirSync(path.join(GOLD,d),{recursive:true});for(const f of fs.readdirSync(path.join(GOLD,d)))if(f.endsWith(".json"))fs.unlinkSync(path.join(GOLD,d,f))}
  const index=[];const pad=(n,w)=>String(n).padStart(w,"0");let nf=0,nr=0;
  for(const s of sel.fights){const r=runCandidate("fight",s.scn||s.id,s.tag,s.cap);
    const o={kind:"fight",id:s.id,scenario:s.scn?null:s.id,name:s.id,spec:s.scn?ser(s.scn,"scn."+s.id):ser(ev("DEV.SCENARIOS").find(x=>x.id===s.id).spec,"scn."+s.id),driver:{seed_string:s.tag,cap:s.cap,policy:"lcg(fnv1a(seed_string)); each step: 90% a random legal play move (unique and POWER cards weighted x4), else END TURN; stop at the outcome; one continue after it"},
      rng:{streams:["fight","fight spin (per turn)","fight escalation order"],seeds:r.seeds,note:"fight_seed = S.iseed (spin and escalation streams derive from it), fight_state_at_start = S.rng; see rng.json"},moves:r.steps.map(x=>x.move),coverage_tags:tagsOfFight(r.cov).sort(),steps:r.steps.map(x=>({move:x.move,forecast:x.forecast,digest:x.digest}))};
    const f="fights/"+pad(++nf,2)+"_"+s.id.replace(/[^a-z0-9]+/gi,"_")+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"fight",id:s.id,moves:o.moves.length,tags:o.coverage_tags.length,...(o.known_defects&&o.known_defects.length?{known_defects:o.known_defects.length}:{})});}
  /* the designer's two logged fights (recorded move lists, undo included) */
  if(fs.existsSync(DESIGNER_SRC)){const D=JSON.parse(fs.readFileSync(DESIGNER_SRC,"utf8"));
    for(const g of D.fights){const c=loadPage();startRun(c,g.spec);const dseeds=fightSeeds(c);const steps=[];for(const m of g.moves){const fc=(()=>{if(m!=="end")return null;const mv=movesOf(c.CMA.state()).find(x=>x.id==="end");return mv?mv.line:null})();const r=applyMove(c,m);steps.push({move:m,forecast:fc,digest:digestOf(c)})}
      const o={kind:"fight",id:g.id,scenario:null,name:g.spec.name||g.id,spec:g.spec,driver:{recorded:true,source:g.source},rng:{streams:["fight","fight spin (per turn)","fight escalation order"],seeds:dseeds},moves:g.moves,logged_end:g.logged_end,steps};
      const f="fights/"+pad(++nf,2)+"_"+g.id+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"fight",id:g.id,moves:g.moves.length,designer_log:true,...(o.known_defects&&o.known_defects.length?{known_defects:o.known_defects.length}:{})})}}
  else WARN.push("designer logs missing: "+DESIGNER_SRC);
  const SCR=loadScripted();
  for(const g of SCR.fights){const c=loadPage();startRun(c,g.spec);const sd=fightSeeds(c);let r;try{r=scriptedFight(c,g.script,g.id)}catch(e){/* ours (VS1 V52): a script recorded on the port page that no longer plays under this page's rules is dropped with a warning, never fatal */WARN.push("scripted fight "+g.id+" dropped (script does not play under this page): "+String(e.message).slice(0,100));continue}
    const o={kind:"fight",id:g.id,scenario:null,name:g.name||g.id,spec:ser(g.spec,"scn."+g.id),driver:{scripted:true,script:g.script,purpose:g.purpose||null},rng:{streams:["fight","fight spin (per turn)","fight escalation order"],seeds:sd},moves:r.steps.map(x=>x.move),coverage_tags:tagsOfFight(r.cov).sort(),steps:r.steps};
    const f="fights/"+pad(++nf,2)+"_scripted_"+g.id.replace(/[^a-z0-9]+/gi,"_")+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"fight",id:g.id,moves:o.moves.length,scripted:true,tags:o.coverage_tags.length})}
  /* v61 BOSS1: the AUTOCLAVE fight goldens come after every older fight file (appended, so no older file is renumbered): selection.json key `boss1` */
  for(const s of (sel.boss1||[])){const r=runCandidate("fight",s.id,s.tag,s.cap);
    const o={kind:"fight",id:s.id,scenario:s.id,name:s.id,spec:ser(ev("DEV.SCENARIOS").find(x=>x.id===s.id).spec,"scn."+s.id),driver:{seed_string:s.tag,cap:s.cap,policy:"lcg(fnv1a(seed_string)); each step: 90% a random legal play move (unique and POWER cards weighted x4), else END TURN; stop at the outcome; one continue after it"},rng:{streams:["fight","fight spin (per turn)","fight escalation order"],seeds:r.seeds,note:"the AUTOCLAVE quarantine order is fixed (no stream); see ENGINE_ORDER.md section W"},moves:r.steps.map(x=>x.move),coverage_tags:tagsOfFight(r.cov).sort(),steps:r.steps.map(x=>({move:x.move,forecast:x.forecast,digest:x.digest}))};
    const f="fights/"+pad(++nf,2)+"_"+s.id.replace(/[^a-z0-9]+/gi,"_")+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"fight",id:s.id,moves:o.moves.length,tags:o.coverage_tags.length,boss1:true})}
  for(const s of sel.raids){const r=runCandidate("raid",s.id,s.tag,s.cap,s.levers);if(s.tal)talTail(r,s.tal);
    const o={kind:"raid",id:s.id,scenario:s.id,...(s.levers?{levers:s.levers}:{}),spec:ser(ev("DEV.SCENARIOS").find(x=>x.id===s.id).spec,"scn."+s.id),rng:{streams:["raid round state","raid layout (generated layouts only)","campaign (relic order)","operatives (orng)"],seeds:r.seeds,note:"raid_state_seed derives the raid round state stream (rng.json); aftermath draws the relic order from the campaign stream"},coverage_tags:tagsOfRaid(r.cov).sort(),driver:{seed_string:s.tag,cap:s.cap,policy:"lcg(fnv1a(seed_string)); deploy, place each operative on the first accepted spot of a seeded permutation of 1..23, place each device on the first accepted node of a seeded permutation of 1..60, then round / continue"},
      moves:r.steps.map(x=>x.move),steps:r.steps.map(x=>({move:x.move,forecast:x.forecast,digest:x.digest}))};
    const f="raids/"+pad(++nr,2)+"_"+s.id.replace(/[^a-z0-9]+/gi,"_")+(s.tal?"_tal":"")+".json";fs.writeFileSync(path.join(GOLD,f),fmtGolden(o));index.push({file:f,kind:"raid",id:s.id,moves:o.moves.length})}
  /* full-campaign goldens: replay the recorded bot moves; a digest at every node end, raid end and the campaign end */
  fs.mkdirSync(path.join(GOLD,"campaigns"),{recursive:true});for(const f of fs.readdirSync(path.join(GOLD,"campaigns")))if(f.endsWith(".json"))fs.unlinkSync(path.join(GOLD,"campaigns",f));
  let nc=0,nck=0;if(fs.existsSync(CAMP_SRC)){const CS=JSON.parse(fs.readFileSync(CAMP_SRC,"utf8"));const want=sel.campaigns||CS.campaigns.map(x=>x.seed);
    for(const e of CS.campaigns.filter(x=>want.includes(x.seed))){const c=loadPage();if(e.levers)vm.runInContext("Object.assign(CL,"+JSON.stringify(e.levers)+")",c);/* V53: a stress golden carries CL overrides */c.CMA.dev.exact(true);c.CMA.newCampaign(e.seed);const seeds={campaign_seed:e.seed,campaign_state:c.CMA.C.rng,operatives_state:c.CMA.C.orng};
      const cks=[];const ARR=new Set(["netrun","map","after","recruit","end"]);let i=0;
      for(const m of e.list){const pre=c.CMA.C.screen;if(!campMove(c,m))throw new Error("campaign "+e.seed+": move refused at "+i+": "+m);i++;const C=c.CMA.C;
        const last=i===e.list.length;if(m==="bot:raid_setup")cks.push({at:i,move:m,kind:"raid_setup",screen:C.screen,digest:digestOf(c)});else if((C.screen!==pre&&ARR.has(C.screen))||last)cks.push({at:i,move:m,kind:C.screen==="after"?"raid_end":C.screen==="end"?"campaign_end":C.screen==="map"?"street_end":last?"campaign_end":"node_end",screen:C.screen,digest:digestOf(c)})}
      const C=c.CMA.C;const o={kind:"campaign",id:"campaign_seed"+e.seed+(e.tag?"_"+e.tag:""),seed:e.seed,...(e.levers?{levers:e.levers}:{}),ops:e.ops,won:C.result==="won",end_kind:C.endKind||"",final_screen:C.screen,driver:{bot:"CMA_BOT.runOne(seed,{C: page campaign}) after op: / start moves; the bot only makes moves, moves[] is authoritative",moves:e.list.length,checkpoints:cks.length},
        rng:{streams:["campaign","operatives (orng)","street (per site visit)","fight","fight spin (per turn)","fight escalation order","unique roll","raid source","raid round state","raid layout (generated layouts only)","raid doctrine pick"],seeds,note:"all eleven streams derive from the campaign seed; see rng.json and draw_order"},
        moves:e.list,checkpoints:cks};
      const f="campaigns/"+pad(++nc,2)+"_seed"+e.seed+(e.tag?"_"+e.tag:"")+"_"+(o.won?"won":"lost")+".json";fs.writeFileSync(path.join(GOLD,f),fmtCamp(o));nck+=cks.length;index.push({file:f,kind:"campaign",id:o.id,moves:e.list.length,checkpoints:cks.length,won:o.won})}}
  /* coverage recomputed from what the files actually hold */
  const FU=fightUniverse(loadPage());const have=new Set();for(const x of index)if(x.kind==="fight"){const g=JSON.parse(fs.readFileSync(path.join(GOLD,x.file),"utf8"));for(const t of (g.coverage_tags||[]))have.add(t)}
  const cov=Object.assign({},sel.coverage);cov.fights_universe_tags=FU.size;cov.fights_covered_tags=[...FU].filter(t=>have.has(t)).length;cov.fights_uncovered=[...FU].filter(t=>!have.has(t)).sort();cov.fights_uncovered_reasons=loadScripted().unreachable||{};cov.scripted_fights=loadScripted().fights.length;
  write("golden/index.json",{fights:nf,raids:nr,campaigns:nc,coverage:cov,files:index});COUNTS["golden fights"]=nf;COUNTS["golden raids"]=nr;COUNTS["golden campaigns"]=nc;COUNTS["golden campaign checkpoints"]=nck}

/* ---- full-campaign recording: the bot (CMA_BOT.runOne on the page campaign) only MAKES moves; every move id is captured through the session-log hook DEV.LOG.post.
   node export_proto.js --record-campaigns 1,2,3 [ops=GUNNER+SAPPER]   appends/replaces entries in golden_sources/campaigns.json (about 70 s per campaign). */
const CAMP_SRC=path.join(HERE,"golden_sources","campaigns.json");
/* apply one campaign move: a page move, or a pseudo-move that runs the bot's direct raid edits through the page's own functions (same code as CMP_BOT.raid / runOne0) */
function campMove(c,m){
  if(m==="bot:brief_slots"){vm.runInContext("botSlots(CMA.C)",c);return true}
  if(m==="bot:raid_setup"){const B=c.AM.BOT,s=c.CMA.C.rs;B.talents(s);B.auction(s);B.draft(s);B.devDraft(s);B.talents(s);B.setup(s);if(B.late(s)){B.talents(s);B.setup(s)}return true}
  const r=c.CMA.move(m);return !(r&&r.ok===false)}
function recordCampaigns(seeds,levers,tag){
  let all={note:"Bot-played full campaigns (CMA_BOT.runOne on the page campaign; the bot makes moves, it never steers design). moves = every accepted move id in order. Regenerate with --record-campaigns; the export only replays these.",campaigns:[]};
  if(fs.existsSync(CAMP_SRC))all=JSON.parse(fs.readFileSync(CAMP_SRC,"utf8"));
  for(const seed of seeds){const c=loadPage();if(levers)vm.runInContext("Object.assign(CL,"+JSON.stringify(levers)+")",c);c.CMA.dev.exact(true);c.CMA.newCampaign(seed);const moves=[];const old=c.DEV.LOG.post;
    c.DEV.LOG.post=function(C,id,ok,pre){if(ok)moves.push(id);return old.apply(this,arguments)};
    /* the bot also changes the raid directly (AMR_BOT placement, drafting, slot kinds); those changes are not moves. They are recorded as the pseudo-moves bot:brief_slots (before deploy) and bot:raid_setup (before every round); replay runs the same page functions (campMove) */
    const oldPre=c.DEV.LOG.pre;c.DEV.LOG.pre=function(C,id){
      if(C&&C.screen==="brief"&&/^deploy:/.test(id))moves.push("bot:brief_slots");if(C&&C.screen==="raid"&&id==="round")moves.push("bot:raid_setup");return oldPre.apply(this,arguments)};
    const pair=ev("CMP_BOT.PAIRS")[(seed-1)%6];for(const m of vm.runInContext("CMA_BOT.startMoves(CMA.C,"+JSON.stringify(pair)+")",c))c.CMA.move(m);
    const t=Date.now();const r=vm.runInContext("CMA_BOT.runOne("+seed+",{C:CMA.C})",c);const C=c.CMA.C;
    const e={seed,...(tag?{tag}:{}),...(levers?{levers}:{}),ops:pair.join("+"),won:C.result==="won",end_kind:C.endKind||"",screen_end:C.screen,moves:moves.length,conceded:C.conceded||0,ms:Date.now()-t,list:moves};
    all.campaigns=all.campaigns.filter(x=>!(x.seed===seed&&(x.tag||"")===(tag||"")));all.campaigns.push(e);all.campaigns.sort((x,y)=>x.seed-y.seed||(x.tag||"").localeCompare(y.tag||""));
    fs.mkdirSync(path.dirname(CAMP_SRC),{recursive:true});fs.writeFileSync(CAMP_SRC,JSON.stringify(all)+String.fromCharCode(10));console.log("seed",seed,"won",e.won,e.end_kind,"screen",e.screen_end,"moves",e.moves,"conceded",e.conceded,e.ms+"ms")}}

/* ------------------------------------------------------------------ main (grows below) */
/* S1b: merge ops/*.ops.json into the rows (field ops), validated against ops/vocabulary.json, text staleness checked */
function exportOps(){const {mergeOps,FILES}=require("./ops_merge.js");const D={};for(const f of FILES){if(!OUTS[f])throw new Error("EXPORT FAILED: ops merge needs "+f);D[f]=OUTS[f]}
  const r=mergeOps(D);for(const f of FILES)if(f!=="levers.json")write(f,D[f]);for(const s of r.stale_known)WARN.push("known stale text: "+s);
  write("ops_vocabulary.json",r.vocabulary,Object.keys(r.vocabulary.ops).length)}
/* V52 (VS1, port PRS1 / PRS2): content/config/b_start_config.tres (BStartConfigData). Field names = the .tres; values = the page levers CL.<camelCase>. List fields are arrays here (the page keeps them as comma strings). */
function exportStart(){const CLv=ev("CL");const csv=t=>String(t).split(",").map(x=>x.trim()).filter(x=>x);
  write("start_config.json",{note:"Port BStartConfigData (content/config/b_start_config.tres). Master lever rosterRule (campaign lever, 1 = the PRS1 / PRS2 rules, 0 = v51). Bot knobs are the port placeholders, tuned in a later step.",lever:"rosterRule",rosterRule:CLv.rosterRule,config:{start_offer_n:CLv.startOfferN,start_pick_n:CLv.startPickN,reward_offer_n:CLv.rewardOfferN,reward_pools:csv(CLv.rewardPools),reward_upgrades:csv(CLv.rewardUpgrades),roster_cap:CLv.rosterCap,active_max:CLv.activeMax,sell_pct:CLv.sellPct,sell_per_level:CLv.sellPerLevel,bot_count:CLv.botCount,bot_level:CLv.botLevel,bot_class:CLv.botClass,bot_weapons:csv(CLv.botWeapons),bot_weapon_star:CLv.botWeaponStar,bot_prefix:CLv.botPrefix},
    page_levers:{start_offer_n:"startOfferN",start_pick_n:"startPickN",reward_offer_n:"rewardOfferN",reward_pools:"rewardPools",reward_upgrades:"rewardUpgrades",roster_cap:"rosterCap",active_max:"activeMax",sell_pct:"sellPct",sell_per_level:"sellPerLevel",bot_count:"botCount",bot_level:"botLevel",bot_class:"botClass",bot_weapons:"botWeapons",bot_weapon_star:"botWeaponStar",bot_prefix:"botPrefix"},
    moves:{start:["op:CLASS (pick an offered class; refused when not offered)","start (when startPickN picked)"],reward:["nr:take:N","nr:skip"],crew:["bench:ID","field:ID","sell:ID (arms)","sell:ID:confirm (pays sell_pct of recruit price + sell_per_level per level above 1)"]},
    state:{"C.rosterOn":"0/1 (set at campaign creation from the lever)","C.cand":"start offer (operative records)","C.candImp":"implant id per cand index","C.bench":"operative ids on the bench","C.nr":"reward entries {kind: op|imp|impup|wpn|upg, id, price, roll?}","C.sellArm":"operative id awaiting sell:ID:confirm"}},1)}
/* V53 (VS1, port PCW1 / PHB2): content/config/b_cell_config.tres (BCellConfigData) and content/cell_doctrine/*.tres (BCellDoctrineData, one row each). From this build the prototype owns these values; the port imports them. */
function exportCell(){const CLv=ev("CL"),DOC=ev("CELLDOC"),BEN=ev("CELL_BENCH");const csv=t=>String(t).split(",").map(x=>x.trim()).filter(x=>x);
  write("cell_config.json",{note:"Port BCellConfigData (content/config/b_cell_config.tres). Master lever cellRule (campaign lever, 1 = the PCW1 / PHB2 cell layer, 0 = v52). The layer applies in city mode only (the page: every campaign; scenarios are built with cellRule 0). bench_talents: key = the talent's proto id (page talent id), value {effect, n}; effects xp_active (+n XP to each ACTIVE operative), credits (+n credits), repair (+n HQ integrity, mends the lowest-index cracked wedge first); applied after each claimed netrun, crew order then talent order, for each benched operative that holds the talent.",
    lever:"cellRule",cellRule:CLv.cellRule,
    config:{doctrine_on:!!CLv.cellRule,slots_max:CLv.cellSlots,pick_n:CLv.cellPickN,milestones:csv(CLv.cellMilestones),bench_talents:BEN},
    page_levers:{doctrine_on:"cellRule (1 = true)",slots_max:"cellSlots",pick_n:"cellPickN",milestones:"cellMilestones (comma list kind:n)",bench_talents:"table CELL_BENCH in the page"},
    milestone_kinds:{tier:"a site of tier n is claimed",held:"raids held on a claimed site (site raids only) >= n",hack:"hacks extracted >= n",netruns:"claimed netruns completed >= n"},
    streams:{crack:"seed = to_int32(imul(campaign seed, to_int32(0x9E3779B1)) ^ imul(cracks so far + 1, to_int32(0x85EBCA6B)) ^ 0x0D0C7); one draw: whole wedges in index order, pick floor(next * count)",offer:"seed = to_int32(imul(campaign seed, to_int32(0x9E3779B1)) ^ imul(milestones reached + 1, to_int32(0xC2B2AE35)) ^ 0x0D0C8); pool = pick stickers (combo_of empty) not on /root, content id order; Fisher-Yates from the end (the page shuffle); first pick_n"},
    moves:{doctrine:["doc:pick:N@W (sticker N of the open pick onto free wedge W; screens map, brief, after, nreward)","doc:move:A@B (a placed sticker to a free wedge; free)"],repair:["ws:repair:W / shop:hq:W (mend /root wedge W first; refused when W is not cracked); ws:repair / shop:hq with no wedge mend the lowest-index cracked wedge first"]},
    state:{"C.cellOn":"0/1 (set at campaign creation from the lever; scenarios are built with 0)","C.cell.rootDmg":"cracked wedge indices, ascending; always hqMax - hqHp of them (synced after every move)","C.cell.rootHits":"cracks ever made (crack stream seed)","C.cell.doc":"wedge index -> doctrine id","C.cell.ms":"milestones reached, in order","C.cell.offer":"the open pick (doctrine ids)","C.cell.q":"picks waiting behind it","C.cell.runs":"claimed netruns completed","C.cell.held":"site raids held","C.cell.scorch":"corp HQ integrity taken by SCORCHED EARTH","C.cell.fx":"derived: active effect totals {effect or lever:NAME: n}","C.cell.combos":"derived: [{id, wedges:[a,b]}]"}},1);
  const RULE={open_source:"campaign: C.offer cards = 3 + cellFx(reward_cards) on every reward page (rewardOffer in finishFight)",leak:"campaign: cellLeak(C) shows the route of the raid at the next unfired Heat threshold on the netrun-complete page, or of the queued raid (one step earlier than before)",early_warning:"raid preview: incomingHtml / incomingText list rounds up to round + 1 + NODE assets + wavePre (wsLv sets wavePre while the sticker is on); the raid engine never reads it",discipline:"campaign: cellAfterRaid gives each benched operative floor(best active XP gain x 50 / 100)",scorched:"stations: reachInfo / stnFallback treat a site the corp took (state taken) as a tap while the sticker is on: an operative stationed there keeps launching from it with no remote Heat (it sits out raids, as before)",supply_lines:"netrun start: startStreet opens a reward page (card:K / card:skip / reroll, 3 + reward_cards cards of the runner's class) before the first node",deep_bench:"roster: rosterCap + 1 (bench = roster cap - active max)",safehouse:"roster: activeMax + 1 (the operatives that fight in a raid); no raid lever, no slot",black_budget:"HQ: every workshop buy (ws:slot, ws:inv, ws:dev, ws:depot, ws:vault, ws:repair, ws:order) costs blackBudgetOff (2) less, at least 1; the safehouse shop and the raid shop are not HQ actions",hardline:"HQ: ws:repair and shop:hq (/root repairs) cost ceil(price / 2), after BLACK BUDGET",entrench:"stations: moveFree(C,o) is true, so a restation is the free move and has no Heat / credit price (pins still apply)",ghost:"netruns: the first enterSite after a raid (K.ghostArm) is live (K.ghostLive) until toCity: clearHeat (netrun, T3 hack), eliteHeat, deathHeat and the remote-launch Heat are 0"};
  const rows=Object.keys(DOC).sort().map(id=>{const d=DOC[id],s2=!!d.s2&&CLv.scope2;const nm=id.replace("b_cell_doctrine_","");return{id,proto_id:d.proto_id,display_name:d.display_name,text:d.text,tags:d.tags,effect:d.effect,amount:d.amount,lever:d.lever,combo_of:d.combo_of,...(d.new_1129?{new_1129:true}:{}),
    ...(s2?{text_old:d.text_old,effects:[{face:"CAMPAIGN",effect:d.effect,amount:d.amount}],page_rule:RULE[nm],...(d.s2only?{}:{effects_old:d.c1?d.c1.faces.map(e=>({face:e.face,effect:e.effect,amount:e.amount,...(e.lever?{lever:e.lever}:{}),...(e.tag?{open_tag:e.tag}:{}),...(e.kept?{kept:true}:{})})):[]}),new_1201:true}
    :d.c1?{text_old:d.text_old,c1_family:[d.c1.fam],effects:d.c1.faces.map(e=>({face:e.face,effect:e.effect,amount:e.amount,...(e.lever?{lever:e.lever}:{}),...(e.tag?{open_tag:e.tag}:{}),...(e.kept?{kept:true}:{})})),...(d.c1.replace?{replaces_effect:true}:{}),...(d.c1.proposal?{proposal:d.c1.proposal}:{}),new_1201:true}:{})}});
  write("cell_doctrine.json",{note:"Port BCellDoctrineData (content/cell_doctrine/*.tres), one row per .tres in content id order; id is the .tres id (a StringName in the port). A pick sticker is offered at a milestone; a combo (combo_of = two pick sticker ids sharing a tag) is never offered and is on while its parts sit on touching uncracked wedges, adding its own effect. effect is one of first_fight_wedge (corp wedges that start ours in the first fight of each netrun), scorch (corp HQ boss integrity bonus drops by the total taken, never below 0), bench_xp_pct (percent of the best active operative's XP gain after a raid, rounded down, to each benched operative), reward_cards (extra cards on every street reward page), raid_lever (raises the raid lever named in lever by amount), route_preview (the reward page shows where the next queued raid comes from).",rows},rows.length)}
/* V54 (VS1, port PTT2a): content/config/b_talent_wheel_config.tres (BTalentWheelConfigData) and content/talent_wheel/*.tres (BTalentData, 13 rows). From this build the prototype owns these values; the port imports them. */
function exportWheel(){const CLv=ev("CL"),WH=ev("AM.WH");
  write("talent_wheel_config.json",{note:"Port BTalentWheelConfigData (content/config/b_talent_wheel_config.tres). Master lever wheelRule (campaign lever, 1 = the PTT2a sticker wheel, 0 = v53 flat pick of 3). City mode only: scenarios are built with wheelRule 0 (a scenario spec may carry crew[i].wheel, used only while the lever is 1). ring_offsets are compass degrees. pool = the generated (flat-list) talents on the wheel: proto id -> {tier, tag}; a talent not listed is never offered on the wheel. Geometry: cells = core -1, segments 0..8 ring after ring; ring r segment i spans ring_offsets[r] + (360/ring_counts[r]) * i .. +1 pitch; a segment overlaps the segments of the neighbouring rings it shares an arc with (both ring-1 and ring-2 segments overlap 2 inner and 2 outer), the core overlaps every ring-0 segment, ring-mates border each other.",
    lever:"wheelRule",wheelRule:CLv.wheelRule,
    config:{wheel_on:WH.CFG.wheel_on,offer_n:WH.CFG.offer_n,sheet_minors:WH.CFG.sheet_minors,ring_counts:WH.CFG.ring_counts,ring_offsets:WH.CFG.ring_offsets,ring_kinds:["MAJOR","MINOR","MINOR"],major_slots:[0,1,2],minor_slots:[3,4,5,6,7,8],sheet_majors:1,wheel2_ring_note:"G1 (lever wheel2 1): ring 0 is the thick MAJOR ring (cells 0-2), rings 1 and 2 are the thin MINOR rings (cells 3-5 and 6-8); no adjacency: minor_max, chain_max, chain_talent and the touches() geometry are NOT read; a sticker goes in any free slot of its kind; talent_wheel2.json holds the stickers",minor_max:WH.CFG.minor_max,chain_max:WH.CFG.chain_max,chain_talent:WH.CFG.chain_talent,tags:WH.CFG.tags,pool:WH.CFG.pool},
    page_levers:{wheel_on:"wheelRule (1 = true)"},
    rules:{offer:"a level-up (raid XP or paid training) offers offer_n class-fitting SIGNATUREs while the core is empty, else offer_n sheets for the innermost empty ring (a waiting offer reserves its ring): a sheet = 1 MAJOR + sheet_minors MINORs; MAJORs distinct (not held unless stacking REACH / DMG / SHOT, not waiting in another offer, CROSS only below 3 traits and then it draws its trait), MINORs distinct within the offer; pools in text id order; draws on the raid stream (page rnd): signature: idx = floor(next * pool size); sheet: MAJOR idx, then each MINOR idx, then CROSS trait pick. A full wheel gets no offer.",synergy:"a MINOR boosts each MAJOR / SIGNATURE it overlaps or borders with the same tag, scanned in touches() order, up to minor_max (its ops apply once per boosted talent); two overlapping non-MINOR talents whose roles form a chain (each covers one group of the chain the other lacks; roles = role_tab T, else the tag when the tag is a chain role) add one chain seam per chain in chain_order, at most chain_max per operative; each seam adds chain_talent W_CHAIN (+1 damage per hit). Effective talent list (fx) = core, then segments in order: a MAJOR once, a MINOR once per boost, then W_CHAIN once per seam.",power:"opPower (page): sum over the operative calcs of shots x (dmg + far + vs-hurt + vs-jam + splash add) + tick-1 extra x the same + jam + jam dmg + wall + reach + wall-hp auras; the bot placement and the reference crews use it (no hidden information)"},
    moves:{talent:["talent:OPID@I (a signature onto the core; raid and aftermath)","talent:OPID@I@P (a sheet: P = the segment of each sticker in order MAJOR, MINOR, MINOR, digits within the ring, e.g. 201 = MAJOR on segment 2, first MINOR on 0, second on 1; refused when P is not a permutation or a segment is taken)"],tal:["tal:OPID@A@B (V55, port tal_move; the screens map, safe, brief, after, recruit): the sticker on wheel segment A moves to segment B, a swap when B holds one. Refused (port why codes): syntax (not three integers, or wheelRule 0), no operative, offer_waiting (that operative has a pending offer), segment (A = B or outside 0..8), ring_locked (A or B in a ring beyond the outermost ring holding a sticker), nothing_to_move (both empty). The core is not a segment: it never moves. op.tal (the owned list) is unchanged; the wheel is adopted first if missing (also on a refused move)."]},
    state:{"C.wheelOn":"0/1 (set at campaign creation from the lever; scenarios are built with 0)","raid lv.wheelRule":"1 while the campaign has it on (raidCfg)","op.wheel":"{core: talent id or \"\", seg: 9 talent ids or \"\"}; absent = the flat list","op.tal":"the OWNED talent list (core, then stickers in placement order): crew rules and roles read it","op.offers":"pending offers: signature entries {k, core:true}; sheet entries {k: MAJOR, m: [MINOR, MINOR], ring, tr?}"}},1);
  write("talent_wheel.json",{note:"Port content/talent_wheel/*.tres (BTalentData, game-owned wheel talents: 4 new SIGNATUREs, 8 MINORs, the chain seam effect W_CHAIN), one row per .tres in content id order. ops = the .tres ops dictionary (op r_act / r_aura; field names as in the port act vocabulary). The page applies them in wCalc / opCalc (see ENGINE_ORDER section N).",talents:WH.ROWS.slice().sort((a,b)=>a.id<b.id?-1:1).map(r=>WH.g1.retired.includes(r.proto_id)?{...r,retired_wheel2:true}:r)},WH.ROWS.length);
  exportG1(CLv,WH)}
/* G1 (v68-1, lever wheel2): the stickers of the new wheel, one row per id. Port field names are not fixed yet: ids, kinds and numbers are. */
function exportG1(CLv,WH){const G=WH.g1,T=G.T;const TAL=ev("AM.TALENTS");
  const rows=Object.keys(T).sort().map(id=>{const t=T[id];return{id,display_name:t.n,kind:t.k,...(t.c?{class_id:t.c}:{}),...(t.bench?{bench_major:true}:{}),...(t.ct?{cross_of:t.ct,not_offered_to_class:t.xc}:{}),text_netrun:t.nl,text_raid:t.rl,...(t.rlOld&&t.rlOld!==t.rl?{text_old:{text_raid:t.rlOld}}:{}),...(t.sn?{sig_n:t.sn,sig_reach:t.sr,sig_reach_applies:t.srOn===undefined?true:t.srOn}:{}),...(t.plus?{plus_to:t.plus}:{}),...(t.needs?{needs:t.needs}:{}),...(t.new_1201?{new_1201:true}:{}),...(TAL[id]&&!t.ct?{old_tier:(TAL[id].tier||((WH.CFG.pool[id]||{}).tier)||"MAJOR")}:{}),...(G.mapFx[id]?{raid_effect_ids:G.mapFx[id]}:{})}});
  const idmap={};for(const id of Object.keys(TAL)){if(T[id])idmap[id]=T[id].ct?null:[id];else if(G.retired.includes(id))idmap[id]=id==="CROSS"?G.sigs.map(s=>"CT_"+s):null}for(const id of G.retired)if(!(id in idmap))idmap[id]=null;
  write("talent_wheel2.json",{note:"G1 (lever wheel2, 2026-12-01): the talent wheel as ruled. Core = signature (level 2, 1 of the class's 3). 3 MAJOR slots (thick ring), 6 MINOR slots (two thin rings). A level-up at levels 3, 4, 5 offers sheets of 1 MAJOR + 2 MINOR; a full wheel still gets the sheet (place over an old sticker or discard). Position has no effect. sig_n / sig_reach = {netrun, raid} base numbers a signature exposes (EXTRA MAG adds 1 to sig_n, LONG ARM adds 1 to sig_reach; sig_reach_applies false = the signature has no reach in that mode); CROSS-TRAINED holds the named signature at half strength (n rounded up, at least 1 where n > 0; reach unchanged; EXTRA MAG / LONG ARM feed only the core signature). Retired ids: see id_map (null = gone).",lever:"wheel2",wheel2:CLv.wheel2,rows,id_map:idmap},rows.length)}
/* TS-A (tag template drop A, DATA ONLY): the derived tag fields on existing rows, the new files tags / hooks / enemies / assists / boss_abilities, tag_check. Tables: tags_derive.js. */
const TAG_TOUCHED=["cards.json","junk.json","uniques.json","implants.json","statuses.json","weapons.json","mods.json","devices.json","traits.json","chains.json","campaign.json","emplacements.json","talents.json","talent_wheel.json","cell_doctrine.json","classes.json","raid_counter.json","ops_vocabulary.json","protocols.json","plans.json","units.json","doctrines.json","roles.json"];
function exportTags(){const TD=require("./tags_derive.js");const AM_RAR=opt("AM.RAR");
  const r=TD.deriveTags(OUTS,{WARN,AM_RAR,gapC1:!!ev("CL.gapC1"),talentBoth:!!ev("CL.talentBoth"),c2rows:ev("c2Rows()"),implantRaid:!!ev("CL.implantRaid"),c4rows:ev("c4Rows()")});
  for(const f of TAG_TOUCHED){if(!OUTS[f])throw new Error("EXPORT FAILED: tags: "+f+" was not written before the tag step");write(f,OUTS[f])}
  write("tags.json",r.files["tags.json"],Object.keys(r.files["tags.json"].families).length);
  write("hooks.json",r.files["hooks.json"],r.files["hooks.json"].triggers.length+r.files["hooks.json"].filters.length+r.files["hooks.json"].scalers.length+r.files["hooks.json"].verbs.length);
  write("enemies.json",r.files["enemies.json"],r.files["enemies.json"].rows.length);
  {const AS=r.files["assists.json"];/* G3 (v70-1, lever assist2): one row per class, the netrun and the raid line, the numbers as read from the page levers */
    if(ev("CL.assist2")){const L=n=>ev("CL."+n);
      AS.note="G3 (v70-1, designer 2026-12-01, effects-by-class sheet round 3, ruling 2B): one bench assist per class, the same for every operative of the class. A benched operative (alive, on the roster, not the runner in a netrun, not in the raid) offers it once per fight / raid stop (TRAINER held by the runner, netrun: twice), a FREE move (no energy, no credits, no turn end). The three bench majors add the rider listed on every row. Rules: ENGINE_ORDER.md section AG. Lever assist2.";
      AS.schema=AS.schema.concat(["netrun_line","raid_line","netrun_effect","raid_effect","numbers","riders","lever","new_1201"]);
      const N={SAPPER:{nl:"Put a TIME BOMB on one corp wedge, free",rl:"Drop a mine on any node",ne:"charge.set kind bomb on a corp wedge (the TIME BOMB card's chargeSet)",re:"MINE device placed through addDev + placeDev (the bought mine's checks and burst)",num:{netrun:{bomb_turns:L("bombDelay"),bomb_damage:L("bombDmg"),bomb_splash:L("bombSplash")},raid:{}}},
        HACKER:{nl:"Disable one corp wedge for a turn",rl:"Jam every unit on one node for 2 ticks",ne:"the scrambled list (the SCRAMBLE card): the wedge's protocol does not run this END TURN",re:"u.jam on every unit on the node in ticks 1 to asJam of the next round (the JAMMER state: it skips its next step)",num:{netrun:{},raid:{jam_ticks:L("assistJam")}}},
        GUNNER:{nl:"Deal 4 to one corp wedge",rl:"One shot of 4 at any unit in sight",ne:"hit() single target, card damage class (shield and ADAPT apply; no runner talent or implant adds)",re:"one KINETIC hit at tick 0 of the next round on a unit in an operative's reach (armor and shield apply)",num:{netrun:{damage:L("assistHit")},raid:{damage:L("assistRaidHit")}}},
        FIXER:{nl:"Put 4 GUARD on one of your wedges",rl:"Fully mend one barricade",ne:"s.guard of the wedge + 4 (hits blocked)",re:"a barricade device to its full hp (devHp0)",num:{netrun:{guard:L("assistGuard")},raid:{}}}};
      const RID=[{major:"MENDER",netrun:"+"+L("assistMend")+" integrity on your weakest wedge",raid:"+"+L("assistMend")+" hp on your weakest barricade"},{major:"BANKER",netrun:"your next payload is free",raid:"your next Resupply buy costs "+L("assistBankOff")+" less"},{major:"FAST LEARNER",netrun:"draws "+L("assistDraw")+" payload",raid:"one operative gets "+L("assistAct")+" more tick-1 action"}];
      AS.rows=["SAPPER","HACKER","GUNNER","FIXER"].map(c=>({id:"b_assist_"+c.toLowerCase(),object_type:"ASSIST",scope:"BOTH",class:c,family:null,rarity5:null,uses:L("assistUses"),restock:null,hook:null,netrun_line:N[c].nl,raid_line:N[c].rl,netrun_effect:N[c].ne,raid_effect:N[c].re,numbers:N[c].num,riders:RID,lever:"assist2",new_1201:true}));
      if(!ev("CL.assistRaid")){/* G4 (v71-1, lever assistRaid 0): netrun-only; the G3 raid lines are kept as raid_old */
        AS.schema=AS.schema.concat(["raid_old"]);AS.note+=" G4 (v71-1, designer 2026-12-01: no active bench actions in raids): lever assistRaid 0, the assists are NETRUN only; the raid lines of G3 are kept in raid_old (lever assistRaid 1 brings them back).";
        AS.rows=AS.rows.map(w=>{const {raid_line,raid_effect,...q}=w;q.scope="NETRUN";q.numbers={netrun:w.numbers.netrun};q.riders=w.riders.map(x=>({major:x.major,netrun:x.netrun,raid_old:x.raid}));q.raid_old={line:raid_line,effect:raid_effect,numbers:w.numbers.raid};q.lever="assist2";return q})}
      AS.trainer={major:"TRAINER",netrun:"each bench assist can be used "+L("assistTrainer")+" times in a fight (the runner holds it)",raid:"none (the raid line is the extra upgrade option)"}}
    write("assists.json",AS,AS.rows.length)}
  /* v61 BOSS1: the five AUTOCLAVE abilities (rows of boss_abilities.json) and the boss plan (boss_autoclave.json), both read from the page (TK.B1ABIL, TK.B1PLAN, the boss1* levers) */
  {const BA=r.files["boss_abilities.json"];BA.note="Corp-side axis boss_ability (template section 9): each HQ boss ability carries the same tags as everything else; growers read the tags, never a boss by name. v61 (BOSS1): the five AUTOCLAVE abilities, one per tier 3 site (switched_off_by = the site; a HELD site switches its ability OFF). hook = {trigger, filters, verb, scaler} in hooks.json words; target_state / segment_state = state_id words; punishes_family = template families the ability works against. The other four bosses of HQ_BOSSES.md come later.";
    BA.schema=BA.schema.concat(["site_name","text","levers","hook"]);const AB=ev("TK.B1ABIL"),SN=ev("TK.B1SITENAME");
    BA.rows=AB.map(a=>({id:a.id,boss:"AUTOCLAVE",name:a.nm,damage_type:null,target_state:a.target_state,segment_state:a.segment_state,punishes_family:a.punishes_family,switched_off_by:a.site,site_name:SN[a.site],text:a.tx,levers:a.levers,hook:a.hook}));
    write("boss_abilities.json",BA,BA.rows.length)}
  exportBoss1();exportBoss1b();
  const chk=require("./tag_check.js").check(OUTS);
  if(chk.errors.length)throw new Error("EXPORT FAILED: tag_check: "+chk.errors.length+" problems: "+chk.errors.slice(0,40).join(" | "));
  for(const k of Object.keys(r.report.counts))COUNTS["tags."+k]=r.report.counts[k];
  if(process.env.TAG_REPORT)fs.writeFileSync(process.env.TAG_REPORT,JSON.stringify(r.report,null,1));
}
/** v61 BOSS1: data/boss_autoclave.json: phases, barrier positions, quarantine order, ability list, sites, the corp's plan (steps of the three phases) and every boss1 lever with its value */
function exportBoss1(){const TK=need("TK"),LV=TK.LVDEF;const g=k=>LV[k];
  const ORD=ev("TK.b1Ord()");const ABIL=TK.B1ABIL;
  const o={note:"v61 BOSS1 (page v61-1): the AUTOCLAVE HQ boss, a dev prototype (docs/design/campaign_b/HQ_BOSSES.md section 1; ENGINE_ORDER.md section W). Not in the campaign: the campaign's HQ fight stays the stub until the port decides. Everything here is read from the page; the numbers are the levers boss1* in levers.json (domain netrun) and bossProto (campaign).",
    id:"AUTOCLAVE",corp:"SOLACE",master_lever:"bossProto",ruling_lever:"boss1Ruled",wheel_base:"boss (the BLOCK SERVER's wheel, setup and enrage; PLANS['boss:boss'].setup)",
    geometry:{slots:12,note:"a barrier is a boundary of the wheel on the screen: boundary b lies between screen slot b and slot b+1 (slot 0 at 12 o'clock, clockwise; wedge i stands on slot (i + rot) mod 12). A wedge crosses it when the END TURN spin carries it over, either direction.",barriers:{first:{boundary:g("boss1B1"),label:"3 o'clock",from:"phase 1"},second:{boundary:g("boss1B2"),label:"9 o'clock",from:"phase 3, or phase 1 with ability AC_BARRIER2"},third:{boundary:g("boss1B3"),label:"12 o'clock",from:"boss1P3Turns turns into phase 3"}}},
    cleanse:{strips:["virus","every seg status except SEALED","mark","guard","countermeasure"],states:TK.B1CLEARS,both_sides:true,skips:"a SEALED wedge and a wedge under your own seal",when:"END TURN, at the spin, before the pointers fire",with_abilities:{AC_REGROW:"a corp wedge regains boss1Regain % of its starting integrity (capped at it)",AC_DEFUSE:"the delayed charges on the wedge are removed"}},
    quarantine:{rule:"FX1 (lever boss1Ruled 1, designer 2026-12-01): the outline s.b1.out = the next n wedges of ANY owner, yours too, in the fixed order from the cursor (dead or already sealed wedges are skipped); it is announced at the END TURN before (turn 1: at the start) and sealed at the END TURN (the engine's SEALED: the wedge does nothing, nobody can target or hurt it, its statuses hold); a seal falls at the start of an END TURN when its life reaches 0. There is no 'leave two corp wedges open' rule, no 'never the last corp wedge' rule and no CORE rule: the win is owning every wedge and only a wedge that is not sealed can be damaged or taken; when every corp wedge is sealed the player ends the turn and waits. No rng.",order_step:g("boss1Step"),order:ORD,picks:"ANY wedge (lever boss1Ruled 1)",player_wedge_sealed:{fires:false,targetable_by_either_side:false,takes_damage:false,statuses:"hold (no tick, no decay, none lands)"},win:"own every wedge",phase_look:{1:1,2:g("boss1Look"),3:g("boss1Look")},lever_0_boss1Ruled:{note:"boss1Ruled 0 = v66-1: corp wedges only",picks:"corp wedges only",min_open:g("boss1MinOpen"),never_the_last_corp_wedge:true,core_first:"in phase 3 every boss1CoreEvery-th outline (turns since phase 3 began) starts with the CORE when it is corp and open"}},
    phases:[{phase:1,starts_at_owned:1,barriers:["first"],quarantine_count:g("boss1Q1"),seal_life:g("boss1S1"),mends:0},
      {phase:2,starts_at_owned:g("boss1P2"),barriers:["first"],quarantine_count:g("boss1Q2"),seal_life:g("boss1S2"),mends:g("boss1Rep"),note:"a sealed corp wedge mends boss1Rep integrity at every END TURN it stood sealed"},
      {phase:3,starts_at_owned:g("boss1P3"),barriers:["first","second"],barriers_after_turns:{[g("boss1P3Turns")]:["first","second","third"]},quarantine_count:g("boss1Q3a"),quarantine_count_after_turns:{[g("boss1P3Turns")]:g("boss1Q3b")},seal_life:g("boss1S3"),mends:g("boss1Rep")}],
    phase_rule:"the phase is checked at the end of each END TURN (bossCheck): bp 2 when you own boss1P2 wedges, bp 3 at boss1P3; the BLOCK SERVER's own phase effects (PURGE integrity, 4th pointer, FINAL PROTOCOL) are off unless boss1Stub is 1",
    abilities:ABIL.map(a=>({id:a.id,site:a.site,name:a.nm,text:a.tx})),sites:{names:ev("TK.B1SITENAME"),default_held:ev("TK.B1HELD")},ability_rule:"ability k is ON when its tier 3 site is NOT held; a held site switches it off (PORT_SPEC section 18 rule 1)",
    plan:{note:"the BLOCK SERVER's wheel, enrage and spins (spins come from phase 1) with the steps changed: no WALL (wl) or SEAL (sl) step in any phase (the barrier and the quarantine are the wheel's own). A record is [spin, spin2, step key, signature 0|1].",setup:ev("TK.B1PLAN.setup"),enrage_turn:ev("TK.B1PLAN.enrageTurn"),phases:ev("TK.B1PLAN.phases")},
    levers:Object.fromEntries(Object.keys(LV).filter(k=>/^boss1/.test(k)).map(k=>[k,LV[k]])),levers_campaign:{bossProto:need("CL0").bossProto,boss1Ruled:need("CL0").boss1Ruled}};
  write("boss_autoclave.json",o,1)}
/** v74 BOSS1b: data/boss_pool.json: the boss pool, the held-site rule, the loss / retry flow and the retry raid numbers (read from the page) */
function exportBoss1b(){const TK=need("TK"),CL0=need("CL0");const A=TK.B1ABIL;const L=k=>CL0[k];
  write("boss_pool.json",{note:"v74 BOSS1b (page v74-1, lever boss1Camp; docs/design/campaign_b/HQ_BOSSES.md section 1 'Campaign'; ENGINE_ORDER.md section AK). The campaign's Corp HQ fight is the boss of the pool. Today the pool has ONE entry and nothing is drawn from any stream.",
    boss_pool:need("BOSS_POOL"),master_lever:"boss1Camp",lever_default:L("boss1Camp"),
    pick:{one_entry:"no draw: the boss is pool[0]; no RNG stream is touched, so lever-0 and one-entry streams equal today's",two_or_more:"NOT built: one draw on the named stream 'boss' (state = imul(seed,0x9E3779B1) ^ imul(7,0x85EBCA6B) ^ 0x0B055B05, the street / uq stream pattern) at campaign start, after the start moves: index = floor(rnd * pool.length)"},
    bosses:{boss1:{id:"AUTOCLAVE",ability_sites:Object.fromEntries(A.map(a=>[a.site,{ability:a.id,name:a.nm}])),abilities_table:"boss_abilities.json",fight_data:"boss_autoclave.json"}},
    held_rule:{count:"tier 3 sites (A3 B3 C3 D3 E3) whose state field (site.state) is 'claimed' at the moment the boss fight starts; 'taken' (retaken by the corp), 'open' and 'locked' do not count",read:"at the start of EVERY boss fight attempt (a retry attempt re-reads it after the retry raid)",effect:"each held site switches its ability off (boss_abilities.json); the spec is {held:[site ids]}"},
    loss_flow:{runner:"lost for good like any lost netrun (the safety net saves once, as everywhere)",boss:"restored to full: the next attempt is a fresh fight",retry_raid:{builder:"the Heat 100 raid builder (raid thr heatPurge) with the target forced to OUR HQ (a site raid on the HQ)",heat:"Heat reads 100 for the raid and returns to its old value after it",extra_waves:L("retryWaveAdd"),wave_pct:L("retryWavePct"),rounding:"ceil on the live units of each wave; extra units copy the wave's live units in unit-letter order (ties: position), cycling",stack:"retryStack "+L("retryStack")+": the retry raid does not grow again after a further boss loss",slots:"no raid slot is added"},raid_held:"HQ integrity above 0: another boss attempt with another operative (normal HQ approach)",raid_lost:"HQ integrity 0: campaign lost",no_operative_left:"campaign lost (endKind cell)"},
    levers:{boss1Camp:L("boss1Camp"),retryWaveAdd:L("retryWaveAdd"),retryWavePct:L("retryWavePct"),retryStack:L("retryStack")}},1)}
/* C8 (v72-1): the offer table (lever rarity5Rule) and the events table (lever eventData), read from the page as they are. pool_census.json is written by pool_census.js (bot runs), not here. */
function exportC8(){const TK=need("TK");const T=TK.OFFER_TABLE;const cards=TK.CARDS;
  write("offer_table.json",{note:T.note,lever:"rarity5Rule",lever_default:ev("CL.rarity5Rule"),rarities:T.rarities,columns:["type","tier","common","uncommon","rare","epic","unique"],
    fight_types:{normal:"a normal street fight or a Corp HQ room fight (not rich: no RIG / POWER cards)",patrol:"a normal fight in a patrolled district (rich)",elite:"an elite node (street or Corp HQ room; rich)",rack_mid:"a server rack that is not the street's last layer (rich)",rack_final:"the street's final server rack, the boss (rich; tier 3 carries the UNIQUE column)",supply:"a site supply reward (not rich)"},
    tiers:{"1":"netrun tier 1","2":"netrun tier 2","3":"netrun tier 3","HQ":"the Corp HQ rooms (a type without an HQ row uses its normal row of that tier)"},
    rows:T.rows,
    roll:{stream:"the campaign stream (rnd(C))",per_card:"draw 1: x = rnd; rarity = the first of common, uncommon, rare, epic, unique whose running percent passes x * 100; draw 2: a uniform pick among the cards of that rarity in the slot's pool, sorted by id (floor(rnd * n))",slots:"the first 2 (rewardClass) from the class pool, then neutral, then class, then neutral again (never an empty offer); then one shuffle of the offer (2 draws for 3 cards)",fallback:"an empty rarity pool for that slot falls to the next LOWER rarity (same x), then upward; UNIQUE only from the runner's class uniques, only in a rich offer, only while the campaign has found fewer than uniquePerCampaign",unique:"UNIQUE keeps its rules: one copy a campaign (uniquePerCampaign), costs apply when it is taken (junk, max health, ...); the old separate tier 3 unique roll is off while rarity5Rule is 1",not_on_the_table:["weapons","implants","doctrines","shop and safehouse buy offers (they keep the old draw and the flat price per rarity)"]},
    epic_proposal:{lever:"epicRetag",lever_default:ev("CL.epicRetag"),note:"existing RARE cards that would carry EPIC; with epicRetag 1 they leave the RARE pool for the EPIC pool of the table (whose EPIC column is 0 until ruled, so no offer changes yet)",cards:TK.EPIC_RETAG.map(id=>({id,name:cards[id].nm||id,reason:TK.EPIC_WHY[id]}))}},T.rows.length);
  const E=ev("EVENTS"),V=ev("EV_VERBS");const tiers=[1,2,3,"HQ"];
  write("events.json",{note:"K7: events as data, no story text. pick FIXED = every option has one visible effect, RANDOM = an option's effect is rolled when it is taken; kind DECISION = the effects are shown, UNKNOWN = only the price is shown. The pick of an event node: the eligible rows (tier, requires, once, lever eventNew) sorted by id; one row = no draw; else one draw on the campaign stream by weight. EV_STASH is today's dead drop / stash (street and Corp HQ room), unchanged; the other rows are new_1201.",lever:"eventData",lever_default:ev("CL.eventData"),sublever:"eventNew",sublever_default:ev("CL.eventNew"),
    closed_verbs:V,fields:["id","label","tiers","weight","pick","kind","requires {seen, held, class}","once","new_1201","options[{id, label, cost {verb, n | lever}, loss [{verb, n}], gain [{verb, n | lever}] | outcomes [{w, gain}] + fallback, needs [tokens], choose}]"],
    per_tier:Object.fromEntries(tiers.map(t=>[String(t),{today:E.filter(e=>e.tiers.includes(t)&&!e.new_1201).map(e=>e.id),new_1201:E.filter(e=>e.tiers.includes(t)&&e.new_1201).map(e=>e.id)}])),
    rows:E.slice().sort((a,b)=>a.id<b.id?-1:1)},E.length)}
const STEPS=[exportLevers,exportNetrun,exportCorp,exportCampaign,exportStart,exportCell,exportWheel,exportRaid,exportRefs,exportOps,exportTags,exportC8,exportRng,exportGolden];
function main(){ev("AM.WH.g1.textOn=false");/* G1: the exported talent rows keep the text of the v67-2 wheel; the wheel2 lines are in talent_wheel2.json */fs.mkdirSync(OUT,{recursive:true});{const i=process.argv.indexOf("--record-campaigns");if(i>=0){{const j=process.argv.indexOf("--levers"),t=process.argv.indexOf("--tag");recordCampaigns(process.argv[i+1].split(",").map(Number),j>=0?JSON.parse(process.argv[j+1]):null,t>=0?process.argv[t+1]:"")}return}}if(process.argv.includes("--probe-scripted")){probeScripted();return}if(process.argv.includes("--select")){selectGolden();for(const w of WARN)console.log("WARN",w);return}for(const f of STEPS)f();
  write("code_only.json",{note:"Hand-written behavior: function source text keyed by '<table>.<id>.<field>'. The Godot port must hand-write these (or generate from the rules in ENGINE_ORDER.md). Source is the page's own minified-ish JS.",count:Object.keys(CODE).length,functions:Object.fromEntries(Object.keys(CODE).sort().map(k=>[k,CODE[k]]))},Object.keys(CODE).length);
  const build=(html.match(/const BUILD_ID="([^"]+)"/)||[])[1];
  write("export_info.json",{build_id:build,source:"tools/proto_web/campaign_auto.html",counts:COUNTS,warnings:WARN});
  console.log("build",build);for(const k of Object.keys(COUNTS).sort())console.log(k.padEnd(34),COUNTS[k]);for(const w of WARN)console.log("WARN",w)}
main();
