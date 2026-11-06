// Night War campaign bot (paste into the page console, or run through the browser pane).
// Infiltrations are short-circuited to an auto win with a set HP loss; raids are played for real on the
// tower-defense engine by a simple placement bot. Usage: NWSIM.batch({loss:0.3,growth:0.1,seeds:10}).
(function(){
const P0={loss:0.3,growth:0.1,maxNights:60,maxRoster:6,lieLowHeat:12};
let P=P0;
function rowsLive(B){const c=[0,0,0,0,0];for(const u of alive(B))if(u.side==="corp"&&!u.def.struct)c[u.row]++;let row=0;for(let r=1;r<5;r++)if(c[r]>c[row])row=r;return{row,max:c[row]}}
function pressure(B){const p=[0,0,0,0,0];for(const q of B.spawnQ)p[q.row]+=q.type==="HEAVY"?3:1;for(const u of alive(B))if(u.side==="corp"&&!u.def.struct)p[u.row]+=u.key==="HEAVY"?3:1;return[0,1,2,3,4].sort((a,b)=>p[b]-p[a]||a-b)}
function playCards(B){
  let played=true;
  while(played){played=false;const order=pressure(B);
    for(let i=B.hand.length-1;i>=0&&!played;i--){const k=B.hand[i];
      if(k==="TURRET"||k==="WALL"||k==="DECOY"){const cols=k==="WALL"?[5,6,4]:[2,1,3,0];
        for(const r of order){for(const c of cols)if(playCard(B,i,{cell:true,row:r,col:c})){played=true;break}if(played)break}}
      else if(k==="MINE"){for(const r of order){if(playCard(B,i,{cell:true,row:r,col:8})){played=true;break}}}
      else if(k==="SMOKE"&&B.t>0){const l=rowsLive(B);if(l.max>=2)played=playCard(B,i,{row:l.row})}
      else if(k==="EMP"&&B.t>0){const d=alive(B).filter(u=>u.side==="corp"&&u.def.fly).sort((a,b)=>a.x-b.x)[0];if(d)played=playCard(B,i,{cell:true,row:d.row,col:Math.max(0,Math.min(COLS-1,Math.floor(d.x)))})}
    }}
}
function botRaid(B){
  const order=pressure(B);const sq=G.ops.filter(o=>B.squad.includes(o.id)).sort((a,b)=>(b.level||0)-(a.level||0)||a.id-b.id);
  sq.slice(0,CFG.squad).forEach((o,i)=>{const r=order[i%5];const col=OPS[o.t].rng>2?2:4;placeOp(B,o,r,col)||placeOp(B,o,r,col-1)||placeOp(B,o,order[(i+1)%5],col)});
  const force=B.spawnQ.length;let g=0;
  while(!B.over&&g++<5000){if(B.paused){playCards(B);B.paused=false}stepBattle(B,G)}
  return force}
function autoInfil(id){const g=G;const sq=squadOps(g);UI.inSpin={node:id,squad:sq.map(o=>o.id)};const n=g.nodes[id];const c=spinCfg(g,n,sq);spinDone({won:true,hpLost:Math.round(c.hp*P.loss),hp:c.hp})}
const PRI={KEY:6,BARRACKS:8,FOUNDRY:7,DRONEHUB:7,ARMORY:5,CLINIC:4,RELAY:3};
function pickReward(){const g=G;const pref=["TURRET","WALL","MINE","DECOY","SMOKE","EMP"];
  const kit=UI.reward.filter(x=>x.kind==="kit").sort((a,b)=>pref.indexOf(a.k)-pref.indexOf(b.k))[0];
  if(kit&&pref.indexOf(kit.k)>=0&&pref.indexOf(kit.k)<4)g.kit.push(kit.k);else{const s=UI.reward.find(x=>x.kind==="spin");g.spinBonus[s.k]=(g.spinBonus[s.k]||0)+1}
  UI.reward=null;endNight()}
function order(st){const g=G;
  if(UI.reward){pickReward();return}
  const adj=adjCorp(g);const live=g.ops.filter(o=>!o.dead).length;
  if(g.cash>=CFG.recruitCost&&live<P.maxRoster){doOrder("recruit",g.offer[0]);st.recruits++;return}
  if(g.raidIn===1){const s=adj.find(id=>SOURCE[g.nodes[id].type]&&g.nodes[id].type!=="HQ"&&canSabotage(g,id));if(s&&healthy(g).length>=2){doOrder("sabotage",s);st.sabotage++;return}}
  if(g.heat>=P.lieLowHeat||squadOps(g).length<2){doOrder("lielow");st.lielow++;return}
  const cand=adj.filter(id=>g.nodes[id].type!=="HQ"||keys(g)>=3).sort((a,b)=>{const pa=g.nodes[a].type==="HQ"?100:PRI[g.nodes[a].type],pb=g.nodes[b].type==="HQ"?100:PRI[g.nodes[b].type];return pb-pa||(a<b?-1:1)});
  if(!cand.length){doOrder("lielow");st.lielow++;return}
  st.infils++;autoInfil(cand[0])}
function run(seed){
  $("seed").value=seed;startWar();const st={seed,infils:0,sabotage:0,lielow:0,recruits:0,raids:[]};let guard=0;
  while(!G.over&&G.night<=P.maxNights&&guard++<800){
    if(BATTLE){const B=BATTLE;const force=botRaid(B);st.raids.push({night:G.night,at:B.node,res:B.over,through:B.breach,cap:B.nodeHp,force,downed:B.downed.length});finishBattle();continue}
    UI.squad=new Set(G.ops.filter(o=>!o.dead).map(o=>o.id));order(st)}
  const g=G;const alive=g.ops.filter(o=>!o.dead);
  return{seed,outcome:g.over||"timeout",nights:g.night,keys:keys(g),heat:g.heat,hideout:g.hideoutHp,held:ours(g).length,
    raids:st.raids.length,raidsLost:st.raids.filter(r=>r.res==="lost").length,deaths:g.ops.filter(o=>o.dead).length,alive:alive.length,
    avgLevel:+(alive.reduce((a,o)=>a+(o.level||0),0)/Math.max(1,alive.length)).toFixed(1),infils:st.infils,sabotage:st.sabotage,lielow:st.lielow,recruits:st.recruits,raidLog:st.raids}}
function batch(opts){P=Object.assign({},P0,opts||{});const keep=CFG.growth;CFG.growth=P.growth;const out=[];
  for(let s=1;s<=(P.seeds||10);s++)out.push(run(P.seed0?P.seed0+s:s));CFG.growth=keep;return out}
window.NWSIM={batch,run,botRaid};
})();
