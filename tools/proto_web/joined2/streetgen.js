/* Made by make_net.js from ../campaign_auto.html: the street generator of Campaign B, word for word, with the values its levers had there. Do not edit. */
(function (root) {
"use strict";
const CL={"streetDepth":8,"hqDepth":10,"streetMin":2,"streetMax":4,"streetStarts":3,"streetMaxLinks":2,"streetBranch":1,"linkExtraPct":45,"rackMid":4,"eliteFrom":3,"eliteTo":6,"elitePct":85,"mfFrom":3,"mfTo":5,"mfExtraPct":10,"terminalPct":25,"archMax":2,"counterPct":35,"counterAimPct":0,"gap1130":1,"cnt3Pct":20,"purgeBossPct":0,"blastBossPct":0,"streetSeedMul":7919,"stTier1a":1,"stTier1b":3,"stTier1c":3,"stTier2a":2,"stTier2b":4,"stTier2c":4,"stTier3a":5,"stTier3b":6,"stTier3c":6,"stTier4a":5,"stTier4b":6,"stTier4c":6};
const TK=(function(){
function rnd(s){let t=(s.rng=(s.rng+0x6D2B79F5)|0);t=Math.imul(t^(t>>>15),t|1);t^=t+Math.imul(t^(t>>>7),t|61);return((t^(t>>>14))>>>0)/4294967296}
function shuffle(s,a){for(let i=a.length-1;i>0;i--){const j=Math.floor(rnd(s)*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a}
const pick=(s,a)=>a[Math.floor(rnd(s)*a.length)];
const COUNTERK=["purge","firebreak","defuse","breach","quar","null","gyrolock","drain","failover","mirror","throttle"];
const NEWK=["bunker","berserk","mimic","immune","phoenix","tracer","noise","landfill","shatter","warden","citadel","vault","piledriver","tsunami"];
return{rnd,shuffle,pick,COUNTERK,NEWK,ARCHS:{},LV:{cnt3Pct:CL.cnt3Pct}}})();
const ARCHK=["firewall","swarm","gyro"];
const STORY_LBL=["ground floor","2nd floor","3rd floor","top floor"];
const PLACES_MID=["lobby","parking deck","loading dock","3rd floor offices","atrium","skybridge","server floor","maintenance shaft","sublevel archive","courier hall","cafeteria","security desk"];
const isFightNode=n=>n.type==="fight"||n.type==="elite"||n.type==="rack"||n.type==="boss";
const isEliteNode=n=>n.type==="elite"||n.type==="rack";
const streetTier=(st,l)=>CL["stTier"+st+(l<=3?"a":l<=6?"b":"c")];
/** The street of one site visit: layers of nodes with links; seeded, ties by node id. */
const routeAround=(layers,x)=>{let cur=layers[0].filter(n=>n.id!==x.id);for(let l=1;l<layers.length;l++){const nx=new Set(cur.flatMap(n=>n.links));cur=layers[l].filter(n=>nx.has(n.id)&&n.id!==x.id)}return cur.length>0};
/** v55 PNB1 (port StreetGenerator._link_branching): between two layers the links are a monotone staircase over the rooms by row; steps H (next room behind, same ahead), D (both advance), V (same behind, next ahead = the extra link, taken with chance linkExtraPct). Every room has 1..streetMaxLinks links forward and one back, no crossings. */
function streetLinkBranching(layers,D,ri,chance){const ML=CL.streetMaxLinks;const reach=(a,b,deg)=>a>=0&&b>=0&&b<=(ML-deg)+ML*a;
  for(let l=0;l<D-1;l++){const A=layers[l],B=layers[l+1];const na=A.length,nb=B.length;let i=0,j=0,deg=1;const pairs=[[0,0]];
    while(i<na-1||j<nb-1){const moves=[];
      if(j<nb-1&&deg<ML&&reach(na-1-i,nb-1-(j+1),deg+1))moves.push("V");
      if(i<na-1){if(reach(na-2-i,nb-1-j,1))moves.push("H");if(j<nb-1&&reach(na-2-i,nb-2-j,1))moves.push("D")}
      let mv;if(moves.includes("V")&&chance(CL.linkExtraPct))mv="V";else{const rest=moves.filter(m=>m!=="V");mv=rest.length?rest[ri(0,rest.length-1)]:"V"}
      if(mv==="V"){j++;deg++}else if(mv==="H"){i++;deg=1}else{i++;j++;deg=1}
      pairs.push([i,j])}
    for(const p of pairs)A[p[0]].links.push(B[p[1]].id)}}
function streetGen(seed,st,opt){const r={rng:(Math.imul(seed|0,0x9E3779B1)^Math.imul(st+1,0x85EBCA6B)^0x1B873593)|0};const gopt=opt||{};const D=gopt.depth||CL.streetDepth;
  const ri=(a,b)=>a+Math.floor(TK.rnd(r)*(Math.max(a,b)-a+1));const chance=p=>TK.rnd(r)*100<p;
  const mids=TK.shuffle(r,PLACES_MID.slice());const places=["street level"];for(let l=2;l<D;l++)places.push(mids[(l-2)%mids.length]);places.push("roof relay");
  const layers=[];const smax=Math.min(4,CL.streetMax),smin=Math.min(smax,CL.streetMin);
  const BR=!!CL.streetBranch;let prevK=0;/* v55 PNB1 (port street_generator.gd): 3 start rooms, 1-2 links per room, no crossing */
  for(let l=1;l<=D;l++){let k=l===D?1:(BR&&l===1)?Math.max(1,Math.min(smax,CL.streetStarts)):(l===1||l===D-1)?ri(smin,Math.min(3,smax)):ri(smin,smax);if(l===CL.rackMid)k=Math.max(k,Math.min(3,smax));
    if(BR&&l>1&&l<D)k=Math.min(k,CL.streetMaxLinks*prevK);prevK=k;
    const rows=TK.shuffle(r,[0,1,2,3]).slice(0,k).sort((a,b)=>a-b);
    layers.push(rows.map((row,i)=>({id:l*10+i+1,layer:l,idx:i,row,type:"fight",arch:null,tier:streetTier(st,l),links:[],place:places[l-1]})))}
  if(BR)streetLinkBranching(layers,D,ri,chance);else
  for(let l=0;l<D-1;l++){const A=layers[l],B=layers[l+1];
    if(B.length===1){A.forEach(n=>{n.links=[B[0].id]});continue}
    A.forEach((n,i)=>{const j0=A.length===1?ri(0,B.length-1):Math.round(i*(B.length-1)/(A.length-1));const set=new Set([j0]);for(const d of [-1,1])if(B[j0+d]&&set.size<3&&chance(CL.linkExtraPct))set.add(j0+d);n.links=[...set].sort((a,b)=>a-b).map(j=>B[j].id)});
    B.forEach((m,j)=>{if(A.some(n=>n.links.includes(m.id)))return;const i0=A.length===1?0:Math.round(j*(A.length-1)/(B.length-1));const order=A.map((n,i)=>i).sort((a,b)=>Math.abs(a-i0)-Math.abs(b-i0)||a-b);const pk=order.find(i=>A[i].links.length<3);const n=A[pk!==undefined?pk:order[0]];n.links.push(m.id);n.links.sort((a,b)=>a-b)})}
  const free=l=>layers[l-1].filter(n=>n.type==="fight");
  layers[D-1][0].type=gopt.boss?"boss":"rack";
  if(CL.rackMid>=1&&CL.rackMid<D){const L=layers[CL.rackMid-1];L[ri(0,L.length-1)].type="rack"}
  for(let l=CL.eliteFrom;l<=Math.min(CL.eliteTo,D-1);l++)if(chance(gopt.elitePct!=null?gopt.elitePct:CL.elitePct)&&!gopt.noElite){const f=free(l);if(f.length>=2)f[ri(0,f.length-1)].type="elite"}
  {const ls=TK.shuffle(r,[...Array(Math.max(0,CL.mfTo-CL.mfFrom+1)).keys()].map(i=>CL.mfFrom+i)).filter(l=>l<D);for(const l of ls){const f=free(l);if(f.length>=2){f[ri(0,f.length-1)].type="shop";break}}
   if(!layers.some(L=>L.some(n=>n.type==="shop")))for(const l of ls){const f=free(l);if(f.length){f[0].type="shop";break}}}
  for(let l=3;l<D;l++)for(const n of free(l))if(chance(CL.mfExtraPct)&&free(l).length>=2)n.type="shop";
  for(let l=2;l<D;l++)for(const n of free(l))if(chance(CL.terminalPct)&&free(l).length>=2)n.type="event";
  const archCnt={};
  {const pool=st>=2?[...ARCHK,...TK.NEWK]:ARCHK;for(const L of layers)for(const n of L)if(isFightNode(n)){const ok=pool.filter(a=>(archCnt[a]||0)<CL.archMax);const a=TK.pick(r,ok.length?ok:pool);n.arch=a;archCnt[a]=(archCnt[a]||0)+1}}
  if(gopt.boss)layers[D-1][0].arch="boss";
  if(gopt.boss&&CL.purgeBossPct>0&&((Math.imul(seed|0,0x9E3779B1)>>>0)%100)<CL.purgeBossPct)layers[D-1][0].pv=["","a","b","c"][Math.max(1,Math.min(3,TK.LV.purgeBossVar|0))];/* v35: the AUTOCLAVE roll (default 0 %), a hash of the street seed: no stream is touched */
  if(gopt.boss&&!layers[D-1][0].pv&&CL.blastBossPct>0&&((Math.imul((seed|0)^0x5bd1e995,0x85EBCA6B)>>>0)%100)<CL.blastBossPct)layers[D-1][0].pv=["","d","e","f"][Math.max(1,Math.min(3,TK.LV.blastBossVar|0))];/* v36: the blast-counter roll (default 0 %) */
  /* v12 counter wheels: from tier 2, in layers with 2+ nodes, never the only way through (a route around always exists) */
  if(CL.counterPct>0)for(const L of layers)if(L.length>=2){const cand=L.filter(n=>isFightNode(n)&&n.type!=="boss"&&n.type!=="rack"&&n.tier>=2);if(cand.length&&chance(CL.counterPct)){const n=cand[ri(0,cand.length-1)];const keep=n.arch;{const dom=CL.counterAimPct>0?(gopt.dom||[]):[];let pool=TK.COUNTERK.slice();if(dom.length&&chance(CL.counterAimPct)){const bid=dom[ri(0,dom.length-1)];const ws=Object.keys(TK.ARCHS).filter(k=>TK.ARCHS[k].counters===bid&&k!=="firewall");if(ws.length)pool=ws}
      pool=pool.filter(a=>(archCnt[a]||0)<CL.archMax);if(pool.length){n.arch=TK.pick(r,pool);if(!routeAround(layers,n))n.arch=keep;else{archCnt[keep]--;archCnt[n.arch]=(archCnt[n.arch]||0)+1}}}}}
  /** v59 (gap1130, cnt3Pct): a fixed share of tier 3 fights (rows 5 and 6) are the counter wheel of POWER (NULL FIELD) or DISABLE (FAILOVER); a hash of the street seed and node id, no stream is touched; never the only way through */
  if(CL.gap1130&&TK.LV.cnt3Pct>0)for(const L of layers)for(const n of L)if(n.type==="fight"&&n.tier>=5&&((Math.imul((seed|0)^Math.imul(n.id,0x9E3779B1),0x85EBCA6B)>>>0)%100)<TK.LV.cnt3Pct){const keep=n.arch;n.arch=((Math.imul((seed|0)+n.id,0x27D4EB2F)>>>16)&1)?"null":"failover";if(!routeAround(layers,n))n.arch=keep}
  return{st,seed,depth:D,layers,places}}
const streetNodes=sg=>sg.layers.flat();
const streetNode=(sg,id)=>streetNodes(sg).find(n=>n.id===id)||null;
const StreetGen={CL,rnd:TK.rnd,shuffle:TK.shuffle,pick:TK.pick,ARCHK,COUNTERK:TK.COUNTERK,NEWK:TK.NEWK,STORY_LBL,isFightNode,isEliteNode,routeAround,streetGen,streetNodes,streetNode};
if (typeof module === "object" && module.exports) module.exports = StreetGen; else root.StreetGen = StreetGen;
})(typeof self !== "undefined" ? self : this);
