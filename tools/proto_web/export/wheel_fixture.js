#!/usr/bin/env node
/* V54 wheel fixture (port PTT2a, scripts/core/talent_wheel.gd): checks the page's wheel against
   (1) a DIRECT TRANSCRIPTION of the port's GDScript functions (overlaps / borders / touches / synergies / fx_ids), written below line for line from
       talent_wheel.gd and fed ONLY from the exported data files (talent_wheel_config.json, talent_wheel.json, chains.json, roles.json): 200 random
       legal placements (a core + 3 full sheets, any permutation per ring) must give identical seam lists and identical effective talent lists;
   (2) rule checks: content counts, geometry, offer shapes and seeded repeat, refused placements change nothing, the raid applies the wheel with
       forecast == result and a seeded replay equal, MINOR / chain limits, lever 0 = the flat offers;
   then a random-move fuzz is run by wheel_fuzz.js.   Exit 0 = all checks hold.     node tools/proto_web/export/wheel_fixture.js [placements=200] */
"use strict";
const path=require("path"),fs=require("fs");
const X=require(path.join(__dirname,"..","balance","load.js"));X.FCS.bot=1;X.CL.wheel2=0;X.CL.stickerFixed=0;/* V58c: this fixture checks the V54 / V55 rules (moves, taken segments refused); sticker_fixture.js checks stickerFixed 1 */
const D=n=>JSON.parse(fs.readFileSync(path.join(__dirname,"data",n),"utf8"));
const CFG=D("talent_wheel_config.json").config,ROWS=D("talent_wheel.json").talents,CH=D("chains.json").chains,ROLE_T=D("roles.json").role_tab.T;
const CHAIN_ORDER=["HELD + BOMBARD","BLOCK + MEND","PIN + SNIPE","SHRED + ANY","REDIRECT + HELD","SUPPORT + REACH","ECON + COMBO"];/* b_raid_rules.tres chain_order */
let bad=0;const ck=(c,m)=>{if(!c){bad++;console.log("FAIL",m)}};
const N=+process.argv[2]||200;
/* ---------------- the transcription of talent_wheel.gd (GDScript names kept) ---------------- */
const CORE=-1;
const fposmod=(x,y)=>x-y*Math.floor(x/y),posmod=(x,y)=>((x%y)+y)%y;
const own={};for(const r of ROWS)own[r.proto_id]=r;
function tier_of(id){if(own[id]&&own[id].tier!=="")return own[id].tier;return ((CFG.pool[id]||{}).tier)||""}
function tag_of(id){if(own[id]&&own[id].tag!=="")return own[id].tag;return ((CFG.pool[id]||{}).tag)||""}
function chain_roles(){const out={};for(const cid of CHAIN_ORDER){const c=CH.find(x=>x.id===cid);for(const grp of c.need)for(const r of grp)out[r]=true}return out}
function roles_of(id){if(Object.prototype.hasOwnProperty.call(ROLE_T,id))return ROLE_T[id];const tg=tag_of(id);return (tg!==""&&chain_roles()[tg])?[tg]:[]}
function ring_start(ring){let n=0;for(let r=0;r<ring;r++)n+=CFG.ring_counts[r];return n}
function cell(ring,idx){return ring_start(ring)+idx}
function ring_of(c){if(c===CORE)return -1;let n=0;for(let r=0;r<CFG.ring_counts.length;r++){n+=CFG.ring_counts[r];if(c<n)return r}return -1}
const _pitch=ring=>360/CFG.ring_counts[ring];
const _mid=(ring,idx)=>fposmod(CFG.ring_offsets[ring]+_pitch(ring)*(idx+0.5),360);
function inner_of(ring,idx){const out=[];if(ring<=0)return out;const half=(_pitch(ring)+_pitch(ring-1))*0.5;
  for(let j=0;j<CFG.ring_counts[ring-1];j++){const d=Math.abs(fposmod(_mid(ring,idx)-_mid(ring-1,j)+180,360)-180);if(d<half-0.01)out.push(j)}return out}
function overlaps(c){const out=[];const rings=CFG.ring_counts.length;
  if(c===CORE){for(let i=0;i<CFG.ring_counts[0];i++)out.push(cell(0,i));return out}
  const r=ring_of(c);const idx=c-ring_start(r);if(r===0)out.push(CORE);
  for(const j of inner_of(r,idx))out.push(cell(r-1,j));
  if(r+1<rings)for(let j=0;j<CFG.ring_counts[r+1];j++)if(inner_of(r+1,j).includes(idx))out.push(cell(r+1,j));
  out.sort((a,b)=>a-b);return out}
function borders(c){const out=[];if(c===CORE)return out;const r=ring_of(c);const n=CFG.ring_counts[r];const idx=c-ring_start(r);
  for(const d of[-1,1]){const j=cell(r,posmod(idx+d,n));if(j!==c&&!out.includes(j))out.push(j)}out.sort((a,b)=>a-b);return out}
function touches(c){const out=overlaps(c);for(const j of borders(c))if(!out.includes(j))out.push(j);out.sort((a,b)=>a-b);return out}
const at=(w,c)=>c===CORE?String(w.core||""):((c>=0&&c<w.seg.length)?String(w.seg[c]):"");
function _covers(need,roles){for(const grp of need){let any=false;for(const r of grp)if(roles.includes(String(r)))any=true;if(!any)return false}return true}
function _forms(need,ra,rb){if(need.length===0||ra.length===0||rb.length===0)return false;return _covers(need,ra.concat(rb))&&!_covers(need,ra)&&!_covers(need,rb)}
function synergies(w){const out=[];const cells=[CORE];for(let i=0;i<w.seg.length;i++)cells.push(i);
  for(const c of cells){const m=at(w,c);if(m===""||tier_of(m)!=="MINOR")continue;const tg=tag_of(m);let n=0;
    for(const t of touches(c)){const x=at(w,t);if(n>=CFG.minor_max||x===""||tier_of(x)==="MINOR"||tag_of(x)!==tg)continue;out.push({kind:"boost",a:c,b:t,tag:tg});n++}}
  let chains=0;
  for(const a of cells){const ta=at(w,a);if(ta===""||tier_of(ta)==="MINOR")continue;
    for(const b of overlaps(a)){const tb=at(w,b);if(b<=a||tb===""||tier_of(tb)==="MINOR")continue;const ra=roles_of(ta),rb=roles_of(tb);
      for(const cid of CHAIN_ORDER){if(chains>=CFG.chain_max)break;const ch=CH.find(x=>x.id===cid);if(ch&&_forms(ch.need,ra,rb)){out.push({kind:"chain",a,b,chain:cid});chains++}}}}
  return out}
function fx_ids(w){const syn=synergies(w);const boosts={};let chains=0;for(const sm of syn){if(sm.kind==="boost")boosts[sm.a]=(boosts[sm.a]||0)+1;else chains++}
  const out=[];const cells=[CORE];for(let i=0;i<w.seg.length;i++)cells.push(i);
  for(const c of cells){const t=at(w,c);if(t==="")continue;const n=tier_of(t)==="MINOR"?(boosts[c]||0):1;for(let i=0;i<n;i++)out.push(t)}
  for(let i=0;i<chains;i++)out.push(CFG.chain_talent);return out}
/* ---------------- 1. property test: 200 random legal placements ---------------- */
const W=X.AM.WH;
let seed=12345;const rnd=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296};const pickR=a=>a[Math.floor(rnd()*a.length)];
ck(JSON.stringify(W.CFG.ring_counts)===JSON.stringify(CFG.ring_counts)&&W.CFG.minor_max===CFG.minor_max&&W.CFG.chain_max===CFG.chain_max,"page config == exported config");
for(let c=-1;c<9;c++){ck(JSON.stringify(W.overlaps(c))===JSON.stringify(overlaps(c)),"overlaps "+c);ck(JSON.stringify(W.touches(c))===JSON.stringify(touches(c)),"touches "+c)}
const sigs={},majors=[],minors=[];for(const k of Object.keys(CFG.pool))if(CFG.pool[k].tier==="MAJOR")majors.push(k);
for(const r of ROWS){if(r.tier==="SIGNATURE")(sigs[r.class_id]=sigs[r.class_id]||[]).push(r.proto_id);if(r.tier==="MINOR")minors.push(r.proto_id)}
for(const k of Object.keys(CFG.pool))if(CFG.pool[k].tier==="SIGNATURE")(sigs[X.AM.TALENTS[k].c]=sigs[X.AM.TALENTS[k].c]||[]).push(k);
majors.sort();minors.sort();
ck(Object.values(sigs).every(a=>a.length===3)&&Object.keys(sigs).length===4,"3 signatures per class (12)");ck(majors.length===24,"24 MAJORs, got "+majors.length);ck(minors.filter(k=>!["W_TILL","W_PATCH","W_RIG"].includes(k)).length===8,"8 MINORs (v54)");ck(minors.length===11,"11 MINORs with the 3 new_1129 ones");
let nb=0,nc=0,nonempty=0;
for(let t=0;t<N;t++){const cls=pickR(Object.keys(sigs));const w=W.empty();w.core=pickR(sigs[cls]);const perm=()=>{const a=[0,1,2];for(let i=2;i>0;i--){const j=Math.floor(rnd()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a};
  const used=new Set([w.core]);
  for(let r=0;r<3;r++){let m;do{m=pickR(majors)}while(used.has(m));used.add(m);const mn=[];while(mn.length<2){const x=pickR(minors);if(!mn.includes(x))mn.push(x)}
    const st=[m,...mn],pl=perm();st.forEach((k,j)=>{w.seg[W.cell(r,pl[j])]=k})}
  const a=JSON.stringify(W.syn(w)),b=JSON.stringify(synergies(w)),fa=JSON.stringify(W.fx(w)),fb=JSON.stringify(fx_ids(w));
  if(a!==b||fa!==fb){ck(false,"placement "+t+" differs: "+a+" vs "+b)}
  const sy=synergies(w);nb+=sy.filter(x=>x.kind==="boost").length;nc+=sy.filter(x=>x.kind==="chain").length;if(sy.length)nonempty++;
  ck(sy.filter(x=>x.kind==="chain").length<=CFG.chain_max,"chain max");const per={};for(const x of sy)if(x.kind==="boost")per[x.a]=(per[x.a]||0)+1;ck(Object.values(per).every(v=>v<=CFG.minor_max),"minor max")}
console.log(`property: ${N} random legal placements equal the GDScript transcription (boost seams ${nb}, chain seams ${nc}, wheels with a seam ${nonempty})`);
ck(nb>0&&nc>0,"the random placements exercise boosts and chains");
/* ---------------- 2. rules ---------------- */
const mkState=(seed,lvRule)=>X.AM.newState(seed,{lv:{wheelRule:lvRule},roster:[{cs:"Aa",cls:"GUNNER",traits:["STEADY"],lv:1,xp:0,tal:[],offers:[],starters:["RAIL"],sst:[1],smod:[null]}]});
{/* offers: core first, then sheets by ring; a waiting offer reserves its ring; a full wheel gets none */
 const s=mkState(7,1),o=s.ops[0];o.offers.push(X.AM.rollOffer(s,o));const o1=o.offers[0];
 ck(o1.length===3&&o1.every(e=>e.core&&W.tierOf(e.k)==="SIGNATURE"&&X.AM.TALENTS[e.k].c==="GUNNER"),"level 2 offers 3 GUNNER signatures");
 ck(new Set(o1.map(e=>e.k)).size===3,"signatures distinct");
 const s2=mkState(7,1),p2=s2.ops[0];p2.offers.push(X.AM.rollOffer(s2,p2));ck(JSON.stringify(p2.offers)===JSON.stringify(o.offers),"seeded: same seed, same offer");
 ck(!X.AM.pickTalent(s,o.id,0,"1"),"a signature with a placement text is refused");ck(o.tal.length===0&&o.offers.length===1,"refused pick changes nothing");
 ck(X.AM.pickTalent(s,o.id,1,""),"core pick");ck(o.wheel.core===o1[1].k&&o.tal.join()===o1[1].k&&o.offers.length===0,"core placed, tal = [core]");
 o.offers.push(X.AM.rollOffer(s,o));const sh=o.offers[0];
 ck(sh.length===3&&sh.every(e=>e.ring===0&&e.m.length===2&&W.tierOf(e.k)==="MAJOR"&&e.m.every(m=>W.tierOf(m)==="MINOR")&&e.m[0]!==e.m[1]),"level 3 offers 3 sheets for ring 0 (1 MAJOR + 2 distinct MINORs)");
 ck(new Set(sh.map(e=>e.k)).size===3,"MAJORs distinct in the offer");
 o.offers.push(X.AM.rollOffer(s,o));ck(o.offers[1].every(e=>e.ring===1),"a waiting offer reserves its ring: the next offer is for ring 1");
 const before=JSON.stringify(o);for(const bp of["01","0123","012x","001","3","220"])ck(!X.AM.pickTalent(s,o.id,0,bp),"bad placement refused: "+bp);ck(JSON.stringify(o)===before,"refused placements change nothing");
 ck(X.AM.pickTalent(s,o.id,0,"201"),"sheet placed");const st=[sh[0].k,...sh[0].m];ck(o.wheel.seg[2]===st[0]&&o.wheel.seg[0]===st[1]&&o.wheel.seg[1]===st[2],"placement 201 = MAJOR on 2, MINORs on 0 and 1");
 ck(o.tal.length===4&&o.tal.slice(1).join()===st.join(),"tal = core + stickers in placement order");
 ck(X.AM.pickTalent(s,o.id,0,""),"in order placement of ring 1");o.offers.push(X.AM.rollOffer(s,o));ck(o.offers[0].every(e=>e.ring===2),"ring 2");X.AM.pickTalent(s,o.id,0,"");
 const n0=o.offers.length;o.offers.push(...(()=>{const r=X.AM.rollOffer(s,o);return r.length?[r]:[]})());ck(o.offers.length===n0&&X.AM.rollOffer(s,o).length===0,"a full wheel gets no offer");
 ck(o.wheel.seg.every(x=>x!=="")&&o.wheel.core!=="","wheel full: core + 9 segments");}
{/* lever 0: the flat pick */
 const s=mkState(7,0),o=s.ops[0];o.offers.push(X.AM.rollOffer(s,o));ck(o.offers[0].length===3&&o.offers[0].every(e=>!e.core&&e.ring==null&&!X.AM.TALENTS[e.k].w),"wheelRule 0: flat offers, no wheel talents");
 ck(X.AM.pickTalent(s,o.id,0)&&!o.wheel&&o.tal.length===1,"flat pick has no wheel")}
{/* the raid applies the wheel: SHARP EDGE + HAIR TRIGGER boost a DAMAGE talent; the calc, the forecast and a seeded replay agree */
 const build=()=>{const s=mkState(11,1),o=s.ops[0];o.wheel=W.empty();o.wheel.core="W_DEADSHOT";o.wheel.seg[0]="DMG";o.wheel.seg[1]="W_EDGE";o.wheel.seg[2]="W_TRIGGER";o.tal=["W_DEADSHOT","DMG","W_EDGE","W_TRIGGER"];return s};
 const s=build(),o=s.ops[0];const w=o.wheel;
 ck(JSON.stringify(W.fx(w))===JSON.stringify(["W_DEADSHOT","DMG","W_EDGE","W_TRIGGER"]),"MINORs that touch no same-tag talent do nothing? (EDGE / TRIGGER touch DMG on ring 0: ring-mates border it, the core is SNIPE)");
 const flat=X.AM.newState(11,{roster:[{cs:"Aa",cls:"GUNNER",traits:["STEADY"],lv:3,xp:0,tal:["DMG"],offers:[],starters:["RAIL"],sst:[1],smod:[null]}]});
 const c1=X.AM.opCalc(flat,flat.ops[0]).list[0];const c2=X.AM.opCalc(s,o).list[0];
 ck(c2.dmg===c1.dmg+1&&c2.t1extra===c1.t1extra+1&&c2.farAdd===2&&c2.exec===true,"calc: DEADSHOT far +2 and exec, EDGE +1 dmg (boosting DMG; DEADSHOT adds no damage), TRIGGER +1 tick-1 action: dmg "+c1.dmg+"->"+c2.dmg+" t1 "+c1.t1extra+"->"+c2.t1extra);
 /* a chain seam: DMG (DAMAGE) overlapping OVERRIDE (SHRED) forms SHRED + ANY */
 const w2=W.empty();w2.core="W_WRECK";w2.seg[0]="DMG";w2.seg[3]="OVERRIDE";ck(W.syn(w2).some(x=>x.kind==="chain"&&x.chain==="SHRED + ANY"),"DAMAGE + SHRED overlap = SHRED + ANY seam");
 ck(W.fx(w2).includes("W_CHAIN"),"a chain seam adds W_CHAIN to the effective list");
 const sA=build(),sB=build();const fA=X.AM.forecast(sA);const b0=JSON.stringify(X.AM.forecast(build()));ck(JSON.stringify(fA)===b0,"forecast repeat equal");
 const rA=X.AM.resolveRound(sA);const rB=X.AM.resolveRound(sB);ck(JSON.stringify(rA)===JSON.stringify(rB),"seeded replay of a wheel round equal");
 const fc=X.AM.forecast(build());const sR=build();X.AM.resolveRound(sR);const last=sR.hist[sR.hist.length-1];
 ck(!fc||(fc.from===last.from&&fc.to===last.to),"forecast front == result front with a wheel crew: "+(fc?fc.from+"->"+fc.to:"none")+" vs "+(last?last.from+"->"+last.to:"none"))}
{/* talent effects the page now has: FOREMAN / SANDBAGS wall hp, GHOST HAND jam, ACID TIPS, TRACER */
 const mk=(core,seg0)=>{const s=X.AM.newState(5,{roster:[{cs:"Aa",cls:"HACKER",traits:[],lv:3,xp:0,tal:[],offers:[],starters:["JAMMER"],sst:[1],smod:[null]}]});const o=s.ops[0];o.wheel=W.empty();o.wheel.core=core;seg0.forEach((k,i)=>o.wheel.seg[i]=k);o.tal=[core,...seg0];return {s,o}};
 const a=mk("W_GHOST",[]),b=mk("STATIC",[]);const ca=X.AM.opCalc(a.s,a.o).list[0],cb=X.AM.opCalc(b.s,b.o).list[0];
 ck(ca.jam===cb.jam+1&&ca.vsJamAdd===2,"GHOST HAND: jam +1, +2 vs jammed (jam "+cb.jam+"->"+ca.jam+")");
 const c=mk("W_GHOST",["SWARMTAC","W_SPIKE","W_RELAY"]);const cc=X.AM.opCalc(c.s,c.o).list[0];ck(cc.jamDmg===undefined||cc.jamDmg>=0,"calc with a SLOW enhancer builds")}
{/* a vet recruit in a wheel raid gets a core; scenario spec wheel honored only with the lever */
 const sp=X.AM.rrefSpec("SHRED","ok",75);ck(sp.crew.every(c=>c.wheel&&c.wheel.core&&c.wheel.seg.slice(0,3).every(x=>x)&&c.wheel.seg.slice(3).every(x=>x==="")),"reference crews carry a lv-3 wheel (core + ring 0)");
 const sp2=X.AM.rrefSpec("SHRED","ok",25);ck(sp2.crew.every(c=>c.wheel&&c.wheel.core&&c.wheel.seg.every(x=>x==="")),"lv-2 reference crews: core only");
 ck(sp.crew.every(c=>c.talents.length===2)&&JSON.stringify(X.AM.rrefSpec("SHRED","ok",75))===JSON.stringify(sp),"the flat list stays, the policy is deterministic")}
{/* V55: the HQ move tal:OPID@A@B against a transcription of talent_wheel.gd why_move / move (open_rings, ring_locked, offer_waiting, segment, nothing_to_move) */
 const open_rings=w=>{let n=0;for(let c=0;c<w.seg.length;c++)if(w.seg[c]!=="")n=Math.max(n,ring_of(c)+1);return n};
 const why_move=(o,a,b)=>{if((o.offers||[]).length)return"offer_waiting";const n=o.wheel.seg.length;if(a===b||a<0||b<0||a>=n||b>=n)return"segment";const op=open_rings(o.wheel);if(ring_of(a)>=op||ring_of(b)>=op)return"ring_locked";if(o.wheel.seg[a]===""&&o.wheel.seg[b]==="")return"nothing_to_move";return""};
 let r=12345;const rnd=()=>{r=(Math.imul(r,1664525)+1013904223)>>>0;return r/4294967296};const ids=ROWS.map(x=>x.proto_id);
 const C=X.newCampaign(7);X.setCUR(C);X.doMove(C,"op:SAPPER");X.doMove(C,"op:GUNNER");X.doMove(C,"start");const o=C.crew[0];
 ck(C.wheelOn===1&&C.screen==="map","tal check starts on the map with wheelRule 1");let moved=0,refused=0,codes={};
 for(let k=0;k<400;k++){const seg=Array(9).fill("");const rings=Math.floor(rnd()*4);for(let i=0;i<rings*3;i++)if(rnd()<0.7)seg[i]=ids[Math.floor(rnd()*ids.length)];
  o.wheel={core:rnd()<0.5?ids[0]:"",seg:seg.slice()};o.offers=rnd()<0.15?[[{k:ids[0]}]]:[];const a=Math.floor(rnd()*13)-2,b=Math.floor(rnd()*13)-2;
  const why=why_move(o,a,b);const before=JSON.stringify(o);const core=o.wheel.core;const exp=seg.slice();if(!why){const t=exp[a];exp[a]=exp[b];exp[b]=t}
  const ok=X.doMove(C,"tal:"+o.id+"@"+a+"@"+b);codes[why||"ok"]=(codes[why||"ok"]||0)+1;
  ck(ok===!why,"tal:"+a+"@"+b+" expected "+(why||"ok")+" got "+ok);
  if(why){refused++;ck(JSON.stringify(o)===before,"a refused tal move changes nothing ("+why+")")}else{moved++;ck(o.wheel.seg.join()===exp.join(),"tal swap result")}
  ck(o.wheel.core===core,"the core is fixed")}
 ck(moved>30&&refused>50,"tal check covers both: "+moved+" moved, "+refused+" refused "+JSON.stringify(codes));
 ck(X.doMove(C,"tal:"+o.id+"@x@1")===false&&X.doMove(C,"tal:99@0@1")===false&&X.doMove(C,"tal:"+o.id+"@0")===false,"syntax / unknown operative refused");
 o.offers=[];o.wheel={core:"",seg:[ids[0],ids[1],"","","","","","",""]};const L=X.legal(C).filter(m=>/^tal:/.test(m.id));
 ck(L.length>0,"legal lists tal moves");
 {const C2=X.newCampaign(7);X.setCUR(C2);X.doMove(C2,"op:SAPPER");X.doMove(C2,"op:GUNNER");X.doMove(C2,"start");const o2=C2.crew[0];o2.wheel={core:"",seg:[ids[0],ids[1],"","","","","","",""]};o2.offers=[];
  for(const m of X.legal(C2).filter(m=>/^tal:/.test(m.id))){const C3=JSON.parse(JSON.stringify(C2));X.setCUR(C3);ck(X.doMove(C3,m.id)===true,"every listed tal move is legal: "+m.id)}X.setCUR(C)}
 const sc=C.screen;C.screen="ops";ck(X.doMove(C,"tal:"+o.id+"@0@1")===false,"tal refused off the workshop screens");C.screen=sc;
 const C0=(()=>{const c=X.newCampaign(7);return c})();X.CL.wheelRule=0;const Cx=X.newCampaign(7);X.setCUR(Cx);X.doMove(Cx,"op:SAPPER");X.doMove(Cx,"op:GUNNER");X.doMove(Cx,"start");ck(X.doMove(Cx,"tal:"+Cx.crew[0].id+"@0@1")===false,"tal refused with wheelRule 0");X.CL.wheelRule=1}
console.log(bad?`wheel fixture: ${bad} FAILED`:"wheel fixture: all checks hold");process.exit(bad?1:0);
