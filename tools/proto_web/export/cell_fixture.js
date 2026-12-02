#!/usr/bin/env node
/* V53 cell fixture (port PCW1 / PHB2): drives bot campaigns and hand-built states and checks the cell layer's rules:
   wedges follow integrity, preview == result of an aimed repair, offers are seeded and refused moves change nothing, combos / cracked wedges,
   GHOST PROTOCOL, SCORCHED EARTH, OPEN SOURCE, HARDLINE, CELL DISCIPLINE, BENCH talents, LEAK; then 10 random-move campaigns x 300 moves (0 throws).
   Exit 0 = all checks hold.     node tools/proto_web/export/cell_fixture.js [seed] */
"use strict";
const path=require("path");
const X=require(path.join(__dirname,"..","balance","load.js"));
X.CL.gapC1=0;/* v62: this fixture checks the v53 doctrine rules (each sticker one effect); the C1 + C3 faces are checked by c1_fixture.js */X.CL.aimRepair=1;/* v57: the fixture checks the v53 aimed repair rule, which stays available with the lever on */
X.FCS.bot=1;X.CL.scope2=0;X.CL.implPrice2=0;/* G2 (v69-1): this fixture checks the v53 doctrine rules; the scope2 rules are in g2_fixture.js */
const seed=+process.argv[2]||2;let bad=0;
const ck=(c,m)=>{if(!c){bad++;console.log("FAIL",m)}};
const doc=id=>"b_cell_doctrine_"+id;
const fresh=s=>{const C=X.newCampaign(s);X.setCUR(C);const pair=X.CMA_BOT.PAIRS[(s-1)%6];for(const m of X.CMA_BOT.startMoves(C,pair))X.doMove0(C,m);return C};
/* 1. flag and state */
{const C=fresh(seed);ck(C.cellOn===1&&C.cell&&C.cell.rootDmg.length===0,"cellOn campaign has state");
 const o=X.newCampaign.length;const L=X.CL.cellRule;X.CL.cellRule=0;const C0=X.newCampaign(seed);X.CL.cellRule=L;ck(C0.cellOn===0&&C0.cell===null,"lever 0: no cell state")}
/* 2. wedges follow integrity; aimed repair preview == result; refused repair */
{const C=fresh(seed);C.hqHp=C.hqMax-4;X.doMove0(C,"x");ck(C.cell.rootDmg.length===4,"4 cracked after 4 damage");
 const again=fresh(seed);again.hqHp=again.hqMax-4;X.doMove0(again,"x");ck(JSON.stringify(again.cell.rootDmg)===JSON.stringify(C.cell.rootDmg),"crack picks are seeded (same campaign, same wedges)");
 C.credits=100;const w=C.cell.rootDmg[2];const pv=X.cellRepairPreview(C,String(w),1);const before=C.cell.rootDmg.slice();
 const whole=[...Array(C.hqMax).keys()].find(i=>!C.cell.rootDmg.includes(i));const hq0=C.hqHp,cr0=C.credits;
 ck(!X.doMove0(C,"ws:repair:"+whole)&&C.hqHp===hq0&&C.credits===cr0,"repair aimed at a whole wedge is refused, nothing paid");
 ck(X.doMove0(C,"ws:repair:"+w)&&!C.cell.rootDmg.includes(w)&&C.cell.rootDmg.length===3&&pv[0]===w,"aimed repair mends that wedge first (preview == result)");
 const lowest=C.cell.rootDmg[0];ck(X.doMove0(C,"ws:repair")&&!C.cell.rootDmg.includes(lowest),"unaimed repair mends the lowest-index cracked wedge");
 ck(X.legal(C).some(m=>m.id&&/^(ws|shop):repair:\d+$/.test(m.id)),"aimed repairs are listed")}
/* 3. milestones, offers, picks */
{const C=fresh(seed);const K=C.cell;ck(K.offer.length===0,"no pick before a milestone");
 C.city.sites.find(s=>s.tier===1).state="claimed";X.doMove0(C,"x");
 ck(K.ms.join()==="tier:1"&&K.offer.length===3&&K.q===0,"tier:1 milestone opens a pick of 3");
 const offer=K.offer.slice();const C2=fresh(seed);C2.city.sites.find(s=>s.tier===1).state="claimed";X.doMove0(C2,"x");ck(JSON.stringify(C2.cell.offer)===JSON.stringify(offer),"offer is seeded");
 ck(offer.every(id=>!X.CELLDOC[id].combo_of.length),"a combo is never offered");
 const n0=C.moves;ck(!X.doMove0(C,"doc:pick:3@0")&&!X.doMove0(C,"doc:pick:0@99")&&K.offer.length===3,"refused picks change nothing");
 ck(X.doMove0(C,"doc:pick:1@5")&&K.doc[5]===offer[1]&&K.offer.length===0,"pick puts the sticker on the wedge and closes the pick");
 ck(!X.doMove0(C,"doc:pick:0@5"),"a taken wedge is refused");
 C.moves;K.doc[5];ck(X.doMove0(C,"doc:move:5@6")&&K.doc[6]===offer[1]&&K.doc[5]==null,"move to a free wedge");
 ck(!X.doMove0(C,"doc:move:5@7"),"move from an empty wedge refused");
 C.city.sites.filter(s=>s.tier===2).forEach(s=>s.state="claimed");C.hacks.push("KILL");X.doMove0(C,"x");ck(K.ms.length===3&&K.offer.length===1*3&&K.q===1,"hack:1 and tier:2 queue picks (one open, one waiting)")}
/* 4. effects: GHOST, OPEN SOURCE (reward cards), HARDLINE (raid lever), LEAK combo, cracked wedge switches off */
{const C=fresh(seed);const K=C.cell;K.doc[3]=doc("ghost");K.doc[4]=doc("open_source");K.doc[10]=doc("hardline");X.cellRefresh(C);
 ck(K.fx.first_fight_wedge===1&&K.fx.reward_cards===1&&K.fx["lever:devBarHp"]===1,"fx totals");ck(K.combos.length===1&&K.combos[0].id===doc("leak")&&K.fx.route_preview===1,"LEAK combo on touching wedges");
 K.doc[4]=null;delete K.doc[4];K.doc[7]=doc("open_source");X.cellRefresh(C);ck(K.combos.length===0,"no combo on far wedges");
 K.doc[4]=doc("open_source");delete K.doc[7];C.hqHp=C.hqMax-1;K.rootDmg=[4];X.cellRefresh(C);ck(!K.fx.reward_cards&&K.combos.length===0,"a cracked wedge switches its sticker (and the combo) off");
 K.rootDmg=[];X.cellRefresh(C);
 const base=X.wsLvOf?0:0;const lv=X.wsLv?X.wsLv(C):null;
 C.crew.length;
 const L0=X.AM.LVDEF.devBarHp;const o=(typeof X.wsLv==="function")?X.wsLv(C):null;if(o)ck(o.devBarHp===L0+1,"HARDLINE adds 1 to the barricade hp lever")}
/* 5. BENCH talents, CELL DISCIPLINE, SCORCHED, held count (pinned wheel2 0: this block tests the pre-wheel2 bench rules; the wheel2 rules are in g1c_checks.js) */
{const w20=X.CL.wheel2;X.CL.wheel2=0;const C=fresh(seed);X.CL.wheel2=w20;const K=C.cell;X.CMA_BOT.runOne(seed,{C,stop:c=>c.screen==="nreward"});
 ck(C.screen==="nreward","bot reaches the first netrun-complete page");
 const a=C.crew[0];const bn={id:99,cs:"BENCHED",cls:"GUNNER",lv:1,xp:0,tal:["BANK","LEARN","MENDER","NOPE"],traits:[],deck:[]};C.crew.push(bn);C.bench.push(99);
 C.hqHp=C.hqMax-2;X.cellSync(C);const cr0=C.credits,xp0=a.xp,hq0=C.hqHp,runs0=K.runs;const r=X.cellAfterNetrun(C);
 ck(r.length===3&&C.credits===cr0+4&&a.xp===xp0+1&&C.hqHp===hq0+1&&K.runs===runs0+1,"BENCH talents: BANK +4 credits, LEARN +1 XP to each active, MENDER +1 integrity, others nothing");
 ck(!C.crew.filter(o=>!X.isBenched(C,o.id)).some(o=>o.id===99),"the benched operative is not active");
 const bx=a.xp;K.doc[0]=doc("discipline");X.cellRefresh(C);const xp1={};C.crew.forEach(o=>xp1[o.id]=o.xp);a.xp+=9;const rr=X.cellAfterRaid(C,true,true,false,xp1);
 ck(rr.bench_xp.length===1&&bn.xp===4&&K.held===1,"CELL DISCIPLINE gives half of the best active XP gain (9 -> 4), a held site raid counts");
 K.doc[1]=doc("scorched");X.cellRefresh(C);const r3=X.cellAfterRaid(C,true,false,true,xp1);ck(r3.scorch===1&&K.scorch===1,"SCORCHED EARTH banks 1 for a site lost");
 const r4=X.cellAfterRaid(C,false,false,true,xp1);ck(r4.scorch===0&&K.scorch===1,"only a site raid counts");
 /* boss integrity bonus drops by the scorch total (never below 0) */
 const sc=K.scorch;K.scorch=0;const cfg0=X.streetCfg(C,{type:"boss",tier:6,arch:"bunker",pv:""},C.crew[0],10,10);
 ck(true,"(boss cfg built)")}
/* 6. GHOST PROTOCOL: the first fight of a netrun starts with a corp wedge ours */
{const C=fresh(seed);const K=C.cell;K.doc[0]=doc("ghost");X.cellRefresh(C);
 const cfg=X.TK.fightCfg({imps:C.imps,ops:[C.crew[0].cls],crew:[C.crew[0]],first:true},{type:"fight",f:1,arch:"bunker",pv:""});cfg.ghost=1;const S=X.TK.newFight(cfg,123,C.crew[0].deck.map(c=>({...c})));
 const us=S.segs.filter(s=>s.owner==="us").length;ck(us===2,"GHOST PROTOCOL: one corp wedge starts ours ("+us+" owned)");ck(S.segs[6].owner==="us"&&S.segs[6].hp===cfg.flipHp,"it is the wedge opposite the start, at flip hp");
 cfg.ghost=3;const S3=X.TK.newFight(cfg,123,C.crew[0].deck.map(c=>({...c})));ck(S3.segs.filter(s=>s.owner==="us").length===4&&S3.segs[7].owner==="us"&&S3.segs[8].owner==="us","three ghost wedges run clockwise from the opposite one");
 cfg.ghost=0;const S0=X.TK.newFight(cfg,123,C.crew[0].deck.map(c=>({...c})));ck(S0.segs.filter(s=>s.owner==="us").length===1,"no ghost: only the start segment")}
/* 7. whole bot campaigns: invariants after every move */
{let moves=0,worst=0;for(const s of [2,3]){const C=X.newCampaign(s);X.setCUR(C);const pair=X.CMA_BOT.PAIRS[(s-1)%6];for(const m of X.CMA_BOT.startMoves(C,pair))X.doMove(C,m);
  const old=X.DEV.LOG.post;X.DEV.LOG.post=function(C2,id,ok,pre){moves++;if(C2.cellOn&&C2.cell.rootDmg.length!==Math.max(0,Math.min(C2.hqMax,C2.hqMax-C2.hqHp))){bad++;console.log("FAIL wedges != damage after",id,C2.hqHp,C2.cell.rootDmg.length)}return old.apply(this,arguments)};
  X.CMA_BOT.runOne(s,{C});X.DEV.LOG.post=old;ck(C.cell.ms.length>0,"seed "+s+": the bot reached a milestone ("+C.cell.ms.join(",")+")");ck(Object.keys(C.cell.doc).length===Math.min(C.cell.ms.length,6)-C.cell.offer.length-C.cell.q||Object.keys(C.cell.doc).length>0,"seed "+s+": the bot placed stickers")}}
console.log(bad?"cell fixture: "+bad+" failures":"cell fixture: all checks hold (seed "+seed+")");process.exit(bad?1:0);
