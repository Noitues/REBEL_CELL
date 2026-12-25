/* ===== joined1: what makes one netrun of Campaign B stand on its own. Added by make_netrun.js at the end of the script of campaign_auto.html, inside its function. ===== */
/* Off: everything that belonged to the old raids, the old city, Heat, stations, weapons, armory, devices, talents and the cell's documents. */
Object.assign(CL,{stationing:0,rosterRule:0,cellRule:0,wheelRule:0,wheel2:0,armoryRule:0,siteRaid:0,mergeAnytime:0,scope2:0,boss1Camp:0,creditsStart:0,heatWin:0,heatElite:0,heatDeath:0,heatHack:0,heatScrub:0,heatWinElite:0,heatLoss:0,heatLossElite:0,patrolHeat:0,lockerRule:0});
heatAdd=function(C){return C.heat};clearHeatItems=function(){return[]};deathHeat=function(){return 0};maybeRaid=function(){return false};
/* Two of the events spoke of Heat: the fixer's favor is gone, and the crate pays credits where it cooled the Heat. */
{const i=EVENTS.findIndex(e=>e.id==="EV_FIXER_FAVOR");EVENTS.splice(i,1);const pry=EVENTS.find(e=>e.id==="EV_CRATE").options.find(o=>o.id==="pry");pry.outcomes=pry.outcomes.map(q=>q.gain.some(g=>g.verb==="HEAT_DOWN")?{w:q.w,gain:[{verb:"CREDITS",n:9}]}:q)}
const jnBare={lv:1,xp:0,wheel:null,spot:null};
/** The cell: who can run (each with a deck of their own), implants, credits. One object, plain data, saved as it is. */
function jnCell(seed,crew){const C=newCampaign(seed);Object.assign(C,{screen:"idle",safetyNet:false,credits:0,rosterOn:0,cellOn:0,cell:null,wheelOn:0,w2:0,ops:[],crew:[],cand:null,offer:null,jn:null,evLog:[]});for(const q of crew)jnJoin(C,q);return C}
/** Somebody joins with the starter deck of their class. */
function jnJoin(C,q){const op={...jnBare,id:C.oidN++,cs:q.sign,cls:q.kind,tal:[],traits:[],offers:[],starters:[],keep:[]};op.deck=TK.starterCards(q.kind,CL.starterSize).map(k=>({id:C.uid++,k,up:false}));C.crew.push(op);C.ops.push(q.kind);return op}
/** Somebody lost in a raid: gone from the netruns, with their deck. */
function jnGone(C,sign){const op=C.crew.find(o=>o.cs===sign);if(!op)return false;C.crew=C.crew.filter(o=>o!==op);C.ops=C.crew.map(o=>o.cls);C.lostOps.push({cs:op.cs,cls:op.cls,lv:1,where:"a raid"});return true}
/** Enters a street: q = {name, tier 1 to 3, seed} or {hq: true, name, seed}. */
function jnStart(C,sign,q){const op=C.crew.find(o=>o.cs===sign);if(!op||C.run||C.screen!=="idle")return false;
  C.D={hq:false,boss:!!q.hq,reclaim:false,st:q.hq?4:q.tier,name:q.name,seed:q.seed|0,streetNo:0,floor:0,nodes:[],path:[],fights:[],cur:null};C.jn=null;return startStreet(C,op.id)}
/** The street is over, won or lost: nothing of the old campaign follows. */
streetOver=function(C){const R=C.run,won=!!R.done&&!R.dead,op=R.op,cs=(C.crew.find(o=>o.id===op)||C.lostOps[C.lostOps.length-1]||{cs:"?"}).cs,n=R.pos!=null?streetNode(R.sg,R.pos):null;
  if(won&&(R.unb.credits||R.unb.fights.length))bankRun(C);
  C.streetLog.push({st:R.st,name:C.D.name,op:cs,out:won?"won":"lost",layer:n?n.layer:0,fights:R.fightN,moves:C.moves-R.m0,hp:R.hp});
  C.jn={won,sign:cs,layer:n?n.layer:0};Object.assign(C,{run:null,D:null,offer:null,S:null,runner:null,fighter:null,screen:"idle",fundo:[],abandonArmed:false,result:"",died:"",endKind:""});return true};
{const lose=streetDeath,done=finishFight;
/* Nobody left is for the joined campaign to judge; here the street only ends. */
streetDeath=function(C,op,rec,n){const r=lose(C,op,rec,n);if(C.screen==="end"){Object.assign(C,{result:"",died:"",endKind:"",screen:"reward",offer:{cards:[],imps:[],cardTaken:true,impTaken:true,lost:true}})}return r};
/* The boss of the last netrun: won ends the street, lost loses the runner, and the next one may try. */
finishFight=function(C){const n=C.D&&C.D.cur,R=C.run,op=C.crew.find(q=>q.id===C.fighter),r=done(C);if(r&&n&&n.type==="boss"&&C.screen==="end"){const won=C.result==="won";C.result="";C.endKind="";C.died="";if(won){R.done=true;return streetOver(C)}return streetDeath(C,op,C.last,n)}return r}}
/* Every move of a player or a bot goes straight to the rules (no autosave, no session log of the old page) and is told to whoever listens. */
let jnTold=null;
doMove=function(C,id){const ok=doMove0(C,id);if(ok&&jnTold)jnTold(id);return ok};
/** Plain words for a move, without anything of the raids of Campaign B. */
const jnNode=(C,n)=>{const p="step "+n.layer+", "+n.place+", "+STORY_LBL[n.row];if(n.type==="boss")return`${NODE_LBL[n.type]}: the boss of the corp HQ. Win and the campaign is won (${p})`;if(n.type==="fight")return`${NODE_LBL[n.type]}: a ${nodeWheel(n)} fight, strength ${n.tier} (${p})`;if(n.type==="elite")return`${NODE_LBL[n.type]}: a harder ${nodeWheel(n)} fight, strength ${n.tier}, that opens soft (${p})`;if(n.type==="rack")return`${NODE_LBL[n.type]}: a hard ${nodeWheel(n)} fight, strength ${n.tier}. ${n.layer===C.run.sg.depth?"Win it and the netrun is won":`On the way: keeps what you won so far and heals ${CL.rackHeal}`} (${p})`;if(n.type==="shop")return`${NODE_LBL[n.type]}: buy, upgrade or remove cards, patch up for credits (${p})`;return`${NODE_LBL[n.type]}: something you find on the way: an implant, an upgrade, a trade or a patch-up (${p})`};
nodeTx=function(C,n){return jnNode(C,n)};
const jnClean=t=>String(t).replace(/,? ?(and )?\d+ fights? of raid assets/g,"").replace(/raid assets/g,"segments").replace(/unbanked loot/g,"credits not yet safe").replace(/BANKS the run so far/g,"keeps what you won so far");
/** Why something at a MAINFRAME cannot be had now, or "". */
const jnNo=(C,id)=>{const i=id.indexOf(":"),a=i<0?id:id.slice(0,i);return a==="patch"?patchWhy(C)||"":["buy","buyimp","upgrade","remove","transform","impup"].includes(a)?mfWhy(C,a,id.slice(i+1))||"":""};
function jnMoves(C){if(!C.run)return[];const mf=C.screen==="safe"&&C.offer&&C.offer.mf;return legal(C).filter(m=>!m.hdr&&!(mf&&jnNo(C,m.id))&&!(m.id==="reroll"&&purse(C)<rerollPrice(C.offer))).map(m=>{const a=m.id.split(":")[0];let tx=m.tx;
  if(a==="go")tx=jnNode(C,streetNode(C.run.sg,+m.id.slice(3))||nextNodes(C).find(n=>String(n.id)===m.id.slice(3)));
  else if(a==="continue")tx=C.screen==="fight"?(C.S.outcome==="won"?"Go on to the reward":`Go on: ${runOp(C).cs} is lost`):"Go on";
  else if(a==="abandon")tx=m.id==="abandon"?"Give up this netrun (asks again: the runner is lost)":m.id.endsWith("confirm")?`Yes, give up: ${runOp(C).cs} is lost`:"No, keep running";
  else if(a==="card"||a==="uniq"||a==="imp"){const k=m.id.slice(a.length+1);tx=k==="skip"?(a==="imp"?"Leave the implants":"Take no card"):a==="imp"?`${TK.INAME[k]}: ${TK.IMPS[k]}`:`${TK.cname(k)}: ${TK.CARDS[k].tx(false)}`}
  return{id:m.id,tx:jnClean(tx)}})}
/** What is the same after the same moves. */
const jnDigest=C=>{const D=C.D&&{st:C.D.st,seed:C.D.seed,name:C.D.name};return TK.hash?TK.hash(JSON.stringify([C.rng,C.orng,C.credits,C.imps,C.impUp,C.crew,C.lostOps,C.screen,C.offer,C.S,C.run,D])):jnHash([C.rng,C.orng,C.credits,C.imps,C.impUp,C.crew,C.lostOps,C.screen,C.offer,C.S,C.run,D])};
function jnHash(v){const s=JSON.stringify(v);let h=2166136261;for(let i=0;i<s.length;i++)h=Math.imul(h^s.charCodeAt(i),16777619);return(h>>>0).toString(16)}
/** What a won street of this tier brings on average, by the bot (node bal.js streets): cards taken, cards upgraded, implants, credits. Only for the test buttons. */
/** What a won street brings on average: measured with the bot on tier 1 (bal.js, seeds 1-12, 11 wins). It won no street of tier 2 or 3, so those use the same numbers. */
const JN_HAUL=Object.fromEntries([1,2,3].map(t=>[t,{cards:7,ups:0,imps:1,credits:1}]));
function jnHaul(C,sign,tier){const h=JN_HAUL[tier],op=C.crew.find(o=>o.cs===sign);if(!h||!op||C.run)return;for(let i=0;i<h.cards;i++){const l=TK.rollOffer(C,[op.cls],3,false,CL.rewardClass,CL.rarity5Rule?{type:"normal",tier}:undefined).slice().sort((a,b)=>TKB.cardScore(op,b)-TKB.cardScore(op,a)||(a<b?-1:1));if(l[0])op.deck.push({id:C.uid++,k:l[0],up:false})}
  for(let i=0;i<h.ups;i++){const l=op.deck.filter(c=>!c.up);if(l.length)l[Math.floor(TK.rnd(C)*l.length)].up=true}for(let i=0;i<h.imps;i++){const k=TK.rollImps(C,1)[0];if(k)giveImp(C,k)}C.credits+=h.credits}
return{TK,CL,TKB,HAUL:JN_HAUL,haul:jnHaul,EVENTS,BOT:CMA_BOT,CSS:JN_CSS,UI:UI.jn,cell:jnCell,join:jnJoin,gone:jnGone,start:jnStart,moves:jnMoves,digest:jnDigest,hash:jnHash,node:jnNode,streetCfg,fightSeed,fightDeck,
  move(C,id){CUR=C;let ok=false;try{ok=tryMove(C,id)}catch(e){ok=false}return ok?"":(C.rmsg||"That is not possible now.")},
  /** The bot plays the street to its end (or to stop). */
  bot(C,stop){CUR=C;CMA_BOT.runOne(C.seed,{C,stop:c=>c.screen==="idle"||!!(stop&&stop(c))});return C},
  listen(f){jnTold=f},on(C){CUR=C}};
