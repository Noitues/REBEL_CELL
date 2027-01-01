/* ===== joined2: the bosses of the corp HQ beside AUTOCLAVE (J2.3). make_net.js puts this file into the copied fight engine, right after fw_rules.js. Each is an enemy with a rule of that kind (its state in s.x) and, in MORE, what BOSS.autoclave has: five abilities, each on unless its tier 3 site was won.
   s.x.ph = its phase, which never goes back; s.x.off = the abilities switched off, one bit each in the order of the list. */
const MORE={};
const offBits=(id,held)=>(held||[]).reduce((b,x)=>{const k=MORE[id].abilities.indexOf(MORE[id].sites[x]||x);return k<0?b:b|1<<k},0);
/* whether the boss still has ability k */
const can=(s,k)=>!(s.x.off>>MORE[s.eid].abilities.indexOf(k)&1);
/* LATE: every boss fight ends. From turn "from" on the operative loses 1 health whenever a turn ends, shields do not help. Enrage alone does not end a fight in which the corp has no attacker left or all of them are sealed. */
const LATE={from:40,cost:1};
function xLate(s,ev){if(ENEMIES[s.eid].tier!=="BOSS"||s.turn<LATE.from||s.down||s.mode!=="block"||(s.x?xBeaten(s):!owned(s,"C"))||!owned(s,"P"))return;s.integ-=LATE.cost;if(s.integ<=0){s.integ=0;s.down=true}ev.push({k:"late",i:-1,fx:[],snap:s.lite?null:clone(s.w)})}
/* why nothing of yours reaches wedge j */
const whyShut=(s,j)=>xr(s).shutSay||"behind the door";
/* the hooks only bosses use */
const xBeaten=s=>xr(s).beaten?xr(s).beaten(s):!owned(s,"C");
const xDeck=(s,d)=>s.x&&xr(s).deck?xr(s).deck(s,d,ENEMIES[s.eid]):d;
const xLess=s=>xr(s).less?xr(s).less(s):0;
const xSleeps=(s,i)=>!!xr(s).sleeps&&xr(s).sleeps(s,i);
const xOwn=(s,i,ty)=>xr(s).own?xr(s).own(s,i,ty,ENEMIES[s.eid]):0;
const xHeld=s=>xr(s).held?xr(s).held(s):0;
const xSts=(s,i,k)=>!!xr(s).sts&&xr(s).sts(s,i,k);
const xCan=(s,k,i)=>!!s.x&&!!xr(s).can&&xr(s).can(s,k,i);
const needles=s=>s.x&&s.x.nd&&s.x.nd.length?NEEDLES.concat(s.x.nd):NEEDLES;
/* health of the corp that is not on any wedge */
const apart=s=>s.x&&xr(s).beaten?s.x.hp:0;
/* the health of a pool for the middle of the wheel, now and after SEND IT */
const poolSay=(s,fc)=>!s.x||!xr(s).pool?"":" · "+xr(s).pool+" "+s.x.hp+(fc&&fc.x.hp!==s.x.hp?" ›"+fc.x.hp:"");
/* what a corp wedge counts for when health is added up: its own, or its part of a pool it shares */
const share=(s,j)=>s.x&&xr(s).share?xr(s).share(s,j):s.w[j].hp;
/* health the corp still has against what it began with, in thirds: the phase of a boss with a pool (a phase never goes back). Returns true when a new one begins */
function phaseOf(s,left,top){const p=left*3<=top?3:left*3<=top*2?2:1;if(p<=s.x.ph)return false;s.x.ph=p;return true}
/* a wedge of yours the rule takes: it costs what every lost wedge costs. Never the last one, never the operative's. Returns whether it was taken */
function seize(s,j){const w=s.w[j];if(w.o!=="P"||w.core||owned(s,"P")<2)return false;w.hp=0;brk(s,w,j,null);return w.o==="C"}

/* ---- THE BLOOM: one mass with one pool of health (x.hp of x.top) over all its wedges; every wedge of it shows the pool. x.b = its buds [wedge, turns to the bang (0: none), the turn it came]; they have health of their own.
   x.re = the wedges of yours it reaches for next, x.need = what each of them needs. x.k = the health as last looked at (see xFelt). */
Object.assign(ENEMIES,{bloom:{nm:"THE BLOOM",tier:"BOSS",hp:9,sig:"VIRUS",rule:"bloom",dense:2,bud:5,grow:1,cap:9,buds:[1,2,2],reach:[1,2,2],need:[8,10,12],feed:6,fuse:3,bang:10,rest:2,
  say:"One mass, one health. It divides, consumes, rests. A bud takes its health from the mass; taking the bud costs it no more. Mass 0: all is yours.",
  layout:"PD PA CS CA CD CH CA CS CD PH PA PA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[[7,"VIRUS"]],[[3,"AMP"]]],enrageFrom:10}});
MORE.bloom={abilities:["MORE","FEED","SHORT","SHIELD","DEEP"],sites:{A3:"MORE",B3:"FEED",C3:"SHORT",D3:"SHIELD",E3:"DEEP"},
  names:{MORE:"ONE MORE BUD",FEED:"FULL MEAL",SHORT:"SHORT REST",SHIELD:"SHIELDED BUDS",DEEP:"DEEP REACH"},
  lines:{MORE:"each time it divides it makes one more bud",FEED:"a wedge it consumes heals it to full",SHORT:"it rests only every second time",SHIELD:"nothing can hurt a bud on the turn it appears",DEEP:"it also reaches for the wedge behind one it consumed"}};
const STEP={D:"DIVIDES",C:"CONSUMES",R:"RESTS"};
/* what it does when turn t ends (it rests all through its turn): D divide, C consume, R rest */
const stepAt=(s,t)=>can(s,"SHORT")?"DCDCR"[(t-1)%5]:"DCR"[(t-1)%3];
const bud=(s,j)=>s.x.b.find(q=>q[0]===j);
const massy=(s,j)=>s.w[j].o==="C"&&!bud(s,j);
const mass=s=>s.w.map((w,j)=>j).filter(j=>massy(s,j));
const level=s=>{for(const j of mass(s)){const w=s.w[j];w.hp=s.x.k[j]=s.x.hp;w.max=s.x.top}};
/* a wedge becomes part of the mass, or goes on being it */
const feed=(s,n)=>{s.x.hp=Math.min(s.x.top,s.x.hp+n);level(s)};
/* the wedges of the mass nearest to your ground, clockwise from the last bud; far = the farthest first */
function budPlaces(s,n,far){const mine=s.w.map((w,j)=>j).filter(j=>s.w[j].o==="P"),d=j=>Math.min(...mine.map(m=>Math.min(mod(m-j),mod(j-m))));const l=mass(s),by=l.slice().sort((a,b)=>d(a)-d(b)||mod(a-s.x.cur)-mod(b-s.x.cur));n=Math.max(0,Math.min(n,l.length-1));const out=by.slice(0,n);if(far&&n>1)out[n-1]=by[by.length-1];return out}
const budCount=s=>ENEMIES[s.eid].buds[s.x.ph-1]+(can(s,"MORE")?1:0);
/* the wedges of yours beside it (its buds count: they would wall it in) that it reaches for when it consumes next, clockwise from the last one */
function reaches(s){const E=ENEMIES[s.eid];const l=[];for(let q=0;q<N&&l.length<E.reach[s.x.ph-1];q++){const j=mod(s.x.at+q);if(s.w[j].o==="P"&&!s.w[j].core&&beside(j).some(x=>s.w[x].o==="C"))l.push(j)}s.x.re=l;s.x.need=E.need[s.x.ph-1]+s.dmg;if(l.length)s.x.at=mod(l[l.length-1]+1)}
function consume(s,j){const w=s.w[j];const h=w.hp;if(w.o!=="P"||h+w.blk>=s.x.need||!seize(s,j))return false;const E=ENEMIES[s.eid];s.x.hp+=h-CFG.flipHp;feed(s,can(s,"FEED")?s.x.top:s.x.ph>1?E.feed:0);return true}
/* the mass is dead: all of it is yours, and what budded off dies with it */
function wither(s){if(s.x.hp>0||!mass(s).length&&!s.x.b.length&&!owned(s,"C"))return;s.w.forEach((w,j)=>{if(w.o==="C")turnOver(s,j,"P",CFG.flipHp)});s.x.b=[]}
RULE.bloom={pool:"MASS",
  start(s,E){s.x.ph=1;s.x.cur=0;s.x.at=0;s.x.b=[];s.x.k=s.w.map(w=>w.hp);s.x.hp=s.x.top=Math.round(E.dense*s.w.reduce((a,w)=>a+(w.o==="C"?w.hp:0),0));level(s);reaches(s)},
  share:(s,j)=>massy(s,j)?s.x.hp/mass(s).length:s.w[j].hp,
  /* damage to any wedge of the mass comes off the pool, twice as much while it rests; what several wedges lost before anybody looked is added up */
  soak(s,t,j,fx){const E=ENEMIES[s.eid],R=stepAt(s,s.turn)==="R"?E.rest:1;let lost=0;for(const i of mass(s)){const n=s.x.k[i]-s.w[i].hp;if(n===0||s.x.k[i]===0&&s.x.hp>0)continue;lost+=n>0?n*R:n;if(i===j&&fx&&fx.d===n)fx.d=n*R}for(const q of s.x.b)s.x.k[q[0]]=s.w[q[0]].hp;if(lost){s.x.hp=Math.max(0,Math.min(s.x.top,s.x.hp-lost));level(s)}},
  /* a heal counts for the pool; what takes a wedge outright (health set to 0) takes that wedge and leaves the pool, unless the pool is down to 3 */
  know(s,t,j){if(!massy(s,j)){s.x.k[j]=t.hp;return}if(t.hp===0){if(s.x.hp<=CFG.execHp){s.x.hp=0;level(s)}s.x.k[j]=0}else if(t.hp>s.x.k[j])feed(s,t.hp-s.x.k[j]);else s.x.k[j]=t.hp},
  taken(s,t,j,was){if(was==="C"){s.x.b=s.x.b.filter(q=>q[0]!==j);if(s.x.hp<=0)wither(s)}else feed(s,CFG.flipHp)},
  phase(s){wither(s)},
  off:(s,i)=>stepAt(s,s.turn)==="R"&&massy(s,i),idle:()=>"rests: does nothing this turn, and takes double damage",
  shut:(s,j)=>can(s,"SHIELD")&&s.w[j].o==="C"&&s.x.b.some(q=>q[0]===j&&q[2]===s.turn),shutSay:"a bud on its first turn",
  turn(s){if(stepAt(s,s.turn)==="D")reaches(s)},
  end(s,E){const x=s.x;wither(s);if(!owned(s,"C"))return;
    for(const q of x.b.slice()){const w=s.w[q[0]];if(!q[1]){if(q[2]<=s.turn&&w.hp<E.cap+(cHp(s)-E.hp)){grow(w,E.grow);x.k[q[0]]=w.hp}continue}
      if(q[1]>1){q[1]--;continue}const j=[mod(q[0]+1),mod(q[0]-1)].find(i=>s.w[i].o==="P"&&!s.w[i].core);if(j===undefined)continue;
      const u=s.w[j],v=E.bang+s.dmg;if(v<=u.hp+u.blk||!seize(s,j)){u.hp=Math.max(1,u.hp-Math.max(0,v-u.blk))}const h=w.hp;x.b=x.b.filter(z=>z!==q);feed(s,h)}
    const k=stepAt(s,s.turn);
    if(k==="D"){const l=budPlaces(s,budCount(s),x.ph>2);for(const j of l){const w=s.w[j];const h=Math.min(E.bud+cHp(s)-E.hp,x.hp-1);if(h<1)break;x.b.push([j,x.ph>2?E.fuse:0,s.turn+1]);w.hp=w.max=x.k[j]=h;x.hp-=h;x.cur=mod(j+1)}level(s)}
    if(k==="C"){for(const j of x.re){const from=beside(j).find(i=>s.w[i].o==="C");if(from===undefined||!consume(s,j)||!can(s,"DEEP"))continue;const d=mod(j-from)===1?1:-1;const b=mod(j+d);if(s.w[b].o==="P"&&!s.w[b].core)consume(s,b)}x.re=[]}
    phaseOf(s,x.hp+x.b.reduce((a,q)=>a+s.w[q[0]].hp,0),x.top)},
  look(s,E,fc){const x=s.x,k=stepAt(s,s.turn),marks=[],n=fc&&fc.x&&fc.x.hp!==x.hp?" ›"+(fc.outcome==="win"?0:fc.x.hp):"";
    for(const q of x.b){const u=q[1]?"BANG "+(E.bang+s.dmg)+(q[1]>1?" IN "+(q[1]-1):" NOW"):can(s,"SHIELD")&&q[2]===s.turn?"NEW BUD, SHIELDED":"BUD";marks.push([q[0],u,"virus",0])}
    if(k==="D")for(const j of budPlaces(s,budCount(s),x.ph>2))marks.push([j,"BUDS","virus",1]);if(k!=="R")for(const j of x.re)if(s.w[j].o==="P")marks.push([j,"NEEDS "+x.need+(k==="C"?" NOW":" NEXT TURN"),"bad",k==="C"?0:1]);
    return LOOK(["MASS "+x.hp+" OF "+x.top+n+(mass(s).length>1?" ON "+mass(s).length+" WEDGES":""),"NOW IT "+STEP[k]+(k==="R"?": DAMAGE ×"+E.rest:""),"THEN "+STEP[stepAt(s,s.turn+1)]+", "+STEP[stepAt(s,s.turn+2)]],marks,{shade:x.b.map(q=>[q[0],"virus"]).concat(k==="R"?mass(s).map(j=>[j,"jam"]):[])})}
};

/* ---- TRIAGE: the wheel is yours but for a few patients; the corp HQ has its health beside it (x.hp of x.top) and 0 of that wins. x.q = the patients on their way [wedge, the turn whose end they land, 1 if readmitted], x.to = the last turn planned, x.cur = the wedge the last one was sent to.
   x.away = the wedges a TURN AWAY was played on this turn; x.old = wedges with a patient who was here before. A new phase begins behind what is already on its way, so nothing shown ever changes. */
Object.assign(ENEMIES,{triage:{nm:"TRIAGE",tier:"BOSS",hp:8,sig:"TOXIN",rule:"triage",hq:97,cards:6,least:1,hit:5,step:5,ahead:2,trickle:1,rush:3,every:3,quiet:1,mass:2,seal:8,virus:1,
  say:"Its patients land on your wedges. TURN AWAY those on their way: that hurts the corp HQ, twice as much if nobody lands. Block keeps them out, no more.",
  layout:"PA PD PH CA PS PA PA PD PH CS PA PA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[["N","AMP"]],[["N","RANGE"]]],enrageFrom:10}});
MORE.triage={abilities:["WAVE","CONTACT","SHORTAGE","SEALED","RETURN"],sites:{A3:"WAVE",B3:"CONTACT",C3:"SHORTAGE",D3:"SEALED",E3:"RETURN"},
  names:{WAVE:"FULL WARDS",CONTACT:"CONTAGION",SHORTAGE:"SHORTAGE",SEALED:"SEALED IN",RETURN:"READMITTED"},
  lines:{WAVE:"one patient more in every wave",CONTACT:"patients spread virus two wedges far",SHORTAGE:"one TURN AWAY less in your deck",SEALED:"patients land with block",RETURN:"a patient you got rid of comes back once"}};
/* how many patients turn t ends with, as the phase is now */
function patients(s,t){const E=ENEMIES[s.eid],x=s.x,m=can(s,"WAVE")?1:0;return x.ph===1?E.trickle:x.ph===2?(t-x.from)%E.every?0:E.rush+m:E.mass+m}
/* sends patients out for the turns not planned yet: each to the next wedge of yours in steps of 5 nobody is on the way to */
function admit(s){const E=ENEMIES[s.eid],x=s.x;while(x.to<s.turn+(x.ph>2?1:E.ahead)){x.to++;for(let n=patients(s,x.to);n>0;n--)sendTo(s,x.to,0)}}
function sendTo(s,t,old){const E=ENEMIES[s.eid],x=s.x,busy=x.q.filter(q=>q[1]>=s.turn);if(owned(s,"P")-busy.length<2)return;for(let k=1;k<=N;k++){const j=mod(x.cur+k*E.step);if(s.w[j].o!=="P"||s.w[j].core||busy.some(q=>q[0]===j))continue;x.cur=j;x.q.push([j,t,old]);return}}
const due=s=>s.x.q.filter(q=>q[1]===s.turn);
/* what becomes of the patient due at wedge j: 0 turned away, else the health it lands with. Block on the wedge holds off as much of it */
const landing=(s,q)=>{const E=ENEMIES[s.eid],w=s.w[q[0]];return s.x.away.includes(q[0])?0:Math.max(0,cHp(s)-(w.o==="P"?w.blk:0))};
RULE.triage={pool:"HQ",
  start(s,E){const x=s.x;x.ph=1;x.from=0;x.q=[];x.to=0;x.cur=0;x.away=[];x.old=[];x.hp=x.top=Math.round(E.hq*cHp(s)/E.hp);admit(s)},
  beaten:s=>s.x.hp<=0,
  deck:(s,d,E)=>d.concat(Array(E.cards-(can(s,"SHORTAGE")?1:0)).fill("TURNAWAY")),
  /* a big deck must not bury them: fewer than E.least in a new hand, and the next ones come out of the draw pile, else the discard pile, on top of the hand */
  hand(s,E=ENEMIES[s.eid]){let n=s.hand.filter(k=>k==="TURNAWAY").length;for(const [l,at] of [[s.draw,l=>l.lastIndexOf("TURNAWAY")],[s.discard,l=>l.indexOf("TURNAWAY")]])for(let i=at(l);n<E.least&&i>=0;i=at(l)){s.hand.push(...l.splice(i,1));n++}},
  can:(s,k,i)=>k==="TURNAWAY"&&!!s.w[i]&&!s.x.away.includes(i)&&due(s).some(q=>q[0]===i),
  card(s,k,np,at,E,i){if(k==="TURNAWAY")s.x.away.push(i)},
  turn(s){s.x.away=[];s.x.q=s.x.q.filter(q=>q[1]>=s.turn);admit(s)},
  taken(s,t,j,was){const x=s.x,had=x.old.includes(j);x.old=x.old.filter(i=>i!==j);if(was==="C"&&!had&&can(s,"RETURN"))sendTo(s,s.turn+ENEMIES[s.eid].ahead,1)},
  end(s,E){const x=s.x,l=due(s);let in0=0;
    if(x.ph>1){const far=can(s,"CONTACT")?2:1,sick=s.w.map((w,j)=>j).filter(j=>s.w[j].o==="C");s.w.forEach((w,j)=>{if(w.o!=="P"||w.res.VIRUS)return;const n=sick.filter(i=>Math.min(mod(i-j),mod(j-i))<=far).length;if(n)w.st.VIRUS=Math.min(CFG.stMax,Math.max(w.st.VIRUS,E.virus+(n>1?1:0)))})}
    for(const q of l){const j=q[0],w=s.w[j],h=landing(s,q);if(!h)continue;in0++;if(w.o==="C"){grow(w,h);continue}if(s.down||!seize(s,j))continue;w.hp=w.max=h;if(can(s,"SEALED"))w.blk=w.kb=E.seal;if(q[2])x.old.push(j)}
    x.hp=Math.max(0,x.hp-x.away.length*(E.hit)*(in0?1:2));if(phaseOf(s,x.hp,x.top)&&x.ph===2)x.from=x.to+E.quiet+1},
  look(s,E,fc){const x=s.x,l=due(s),stay=l.filter(q=>landing(s,q)).length,n=x.away.length*E.hit*(stay?1:2),marks=[];
    for(const q of x.q){if(q[1]<s.turn)continue;const d=q[1]-s.turn,h=landing(s,q);marks.push(d?[q[0],(q[2]?"BACK ":"")+(d>1?"IN "+d+" TURNS":"NEXT TURN"),"drain",1]:h?[q[0],"PATIENT NOW, "+h,"bad",0]:[q[0],"TURNED AWAY","good",0])}
    return LOOK(["CORP HQ "+x.hp+" OF "+x.top+(n?" ›"+Math.max(0,x.hp-n):""),l.length?stay?stay+" LAND"+(stay>1?"":"S")+" NOW":"NOBODY LANDS: DAMAGE ×2":"QUIET THIS TURN"].concat(x.ph>1?["PATIENTS SPREAD VIRUS "+(can(s,"CONTACT")?"2 FAR":"TO THEIR NEIGHBORS")]:[]),marks,{shade:x.old.map(j=>[j,"jam"])})}
};

/* ---- INFORMED CONSENT: the fight opens with conditions on you, x.on, one bit each in the order of COND (the first five are its abilities; PAPERWORK no site takes away). x.of = the ones it will offer to lift, drawn at the start from those still on; x.nx = how many offers were made, x.next = the turn of the next, x.open = the condition on offer + 1.
   x.took = offers taken, x.owe = wedges still to be billed for them, x.bill = the billed wedges. */
const COND=["HANDS","COPAY","SEDATE","RINSE","RESTRAIN","PAPER"];
Object.assign(ENEMIES,{informed:{nm:"INFORMED CONSENT",tier:"BOSS",hp:14,sig:"WEAKENED",rule:"informed",ph2:6,ph3:3,offers:3,gap:2,bill:6,step:5,
  say:"It opens with conditions on you. Three times it offers to lift one. Each you accept gives the corp your weakest wedge when phase 3 starts.",
  layout:"PA CA PD PS CH CA PD CS CA PH CD PA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[7,"WEAKENED"]],[["N","AMP"],[1,"AMP"]]],enrageFrom:14}});
MORE.informed={abilities:COND.slice(0,5),sites:{A3:"HANDS",B3:"COPAY",C3:"SEDATE",D3:"RINSE",E3:"RESTRAIN"},
  names:{HANDS:"SHORT HAND",COPAY:"COPAY",SEDATE:"SEDATION",RINSE:"RINSE",RESTRAIN:"RESTRAINT",PAPER:"PAPERWORK"},
  lines:{HANDS:"you draw one card less each turn",COPAY:"your first card each turn costs 1 more",SEDATE:"one of your wedges sleeps each turn",RINSE:"every turn ends with your statuses washed off the corp",RESTRAIN:"your wedges under a needle act once less",PAPER:"a FORM that does nothing takes a place in your hand"}};
const has=(s,k)=>!!(s.x.on>>COND.indexOf(k)&1);
/* the wedge that sleeps this turn; the last one never does */
function sedate(s){const x=s.x;x.sl=-1;if(!has(s,"SEDATE")||owned(s,"P")<2)return;for(let q=0;q<N;q++){const j=mod(x.cur+q*ENEMIES[s.eid].step);if(s.w[j].o==="P"&&!s.w[j].core){x.sl=j;x.cur=mod(j+ENEMIES[s.eid].step);return}}}
/* the wedge the next bill takes: yours with the least health, the first of equal ones; -1: none, it is your last */
function billed(s,but){let b=-1;if(owned(s,"P")<2)return-1;s.w.forEach((w,j)=>{if(w.o==="P"&&!w.core&&!(but||[]).includes(j)&&(b<0||w.hp<s.w[b].hp))b=j});return b}
const others=s=>s.w.some((w,j)=>w.o==="C"&&!s.x.bill.includes(j));
RULE.informed={
  start(s,E){const x=s.x,r={rng:Math.imul(s.seed,1597334677)|0},l=COND.map((k,i)=>i).filter(i=>!(x.off>>i&1));x.ph=1;x.on=l.reduce((b,i)=>b|1<<i,0);x.of=[];while(l.length&&x.of.length<E.offers)x.of.push(l.splice(Math.floor(rnd(r)*l.length),1)[0]);x.nx=0;x.next=0;x.open=0;x.took=0;x.owe=0;x.bill=[];x.cur=0;sedate(s)},
  less:s=>(has(s,"HANDS")?1:0)+(has(s,"PAPER")?1:0),
  hand(s){if(has(s,"PAPER"))s.hand.push("FORM")},can:()=>false,
  cost:(s,k)=>has(s,"COPAY")&&!s.tk.plays&&k!=="SURGE"&&k!=="FORM"?1:0,
  sleeps:(s,i)=>s.x.sl===i,
  held:s=>has(s,"RESTRAIN")?1:0,
  idle:()=>"asleep: does nothing this turn, no card and no help goes there",
  offers:s=>s.x.open>0,deal(s){const x=s.x;x.on&=~(1<<x.open-1);if(x.open-1===COND.indexOf("SEDATE"))x.sl=-1;if(x.open-1===COND.indexOf("PAPER"))s.hand=s.hand.filter(k=>k!=="FORM");x.open=0;x.took++;x.owe++;s.ens++},
  offerSay:s=>"LIFT "+MORE.informed.names[COND[s.x.open-1]]+": COSTS A WEDGE"+(s.toll?" AND "+s.toll+" HEALTH":"")+" IN PHASE 3",
  shut:(s,j)=>s.x.bill.includes(j)&&others(s),shutSay:"billed, it dies last",
  taken(s,t,j){s.x.bill=s.x.bill.filter(i=>i!==j)},
  turn(s,E){const x=s.x;sedate(s);if(x.nx<x.of.length&&x.ph>1&&(x.ph>2||s.turn>=x.next)){x.open=x.of[x.nx++]+1;x.next=s.turn+E.gap}},
  end(s,E){const x=s.x;x.open=0;s.hand=s.hand.filter(k=>k!=="FORM");
    if(has(s,"RINSE"))for(const w of s.w)if(w.o==="C")for(const k in STATUSES)if(!STATUSES[k].helps)w.st[k]=0;
    const n=owned(s,"C"),p=n<=E.ph3?3:n<=E.ph2?2:1;if(p>x.ph)x.ph=p;
    if(x.ph>2)while(x.owe>0){const j=billed(s);if(j<0)break;turnOver(s,j,"C",E.bill+cHp(s)-E.hp);x.bill.push(j);x.owe--}},
  look(s,E){const x=s.x,M=MORE.informed,marks=[],l=COND.filter(k=>has(s,k)).map(k=>M.names[k]);if(x.sl>=0)marks.push([x.sl,"ASLEEP","jam",1]);for(const j of x.bill)marks.push([j,others(s)?"BILLED: DIES LAST":"BILLED","bad",0]);
    if(x.owe&&owned(s,"C")<=E.ph3){const g=[];for(let k=0;k<x.owe;k++){const j=billed(s,g);if(j<0||owned(s,"P")-g.length<2)break;g.push(j);marks.push([j,"THE BILL","bad",1])}}
    const left=x.of.length-x.nx;
    return LOOK(["ON YOU: "+(l.join(", ")||"NOTHING"),x.open?"IT OFFERS TO LIFT "+M.names[COND[x.open-1]]+". PRICE: YOUR WEDGE WITH THE LEAST HEALTH GOES TO THE CORP WHEN PHASE 3 STARTS ("+E.ph3+" CORP WEDGES LEFT)"+(s.toll?" AND COSTS "+s.toll+" HEALTH":"")+", AND ENRAGE COMES A TURN SOONER. SEND IT DECLINES.":left?left+(left>1?" OFFERS":" OFFER")+" TO COME":"NO MORE OFFERS"].concat(x.owe?["YOU OWE "+x.owe+(x.owe>1?" WEDGES":" WEDGE")+(x.ph<3?" WHEN "+E.ph3+" OF ITS WEDGES ARE LEFT":"")]:[]),marks,{shade:x.sl>=0?[[x.sl,"jam"]]:[]})}
};

/* ---- HELIX: twelve wedges are six pairs, each wedge with the one straight across. A letter is what the wedge does: ATTACK fits STATUS, HEAL fits DEFEND. A fitting pair one side owns acts stronger, yours too; its STATUS wedges carry the boss's status by themselves. The letter is the wedge's own (w.t): a mode card for one turn changes the action, not the letter.
   plus = what an ability adds, by phase. x.nd = the needles more than three, x.nx = the turn the next one comes, x.rw = the letters it rewrites when this turn ends [wedge, letter, whose it was], x.cur = where it looks first, x.gv = the MUTATE cards that come with the next hand (one of each phase; the others are in the discard pile). x.k: see xFelt. */
const LETTER=["ATTACK","STATUS","HEAL","DEFEND"],FIT={ATTACK:"STATUS",STATUS:"ATTACK",HEAL:"DEFEND",DEFEND:"HEAL"};
Object.assign(ENEMIES,{helix:{nm:"HELIX",tier:"BOSS",hp:17,sig:"VIRUS",rule:"helix",ph2:7,ph3:5,two:1,three:2,plus:[5,10,20],slots:[2,6,10],gap:2,soon:1,muts:[["MUTA","MUTG","MUTC"],["MUTT","MUTA","MUTG"]],bare:2,
  say:"ATTACK and STATUS, HEAL and DEFEND straight across pair up, act stronger. Take or MUTATE one to break it, MODE does not. No corp pair: double damage.",
  layout:"PA PA CD CA CA CH PS PS CH CS CS CD",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[["N","AMP"],[7,"AMP"]],[["N","RANGE"]]],enrageFrom:6}});
MORE.helix={abilities:["TRIPLE","EARLY","TWICE","WIDE","SCARCE"],sites:{A3:"TRIPLE",B3:"EARLY",C3:"TWICE",D3:"WIDE",E3:"SCARCE"},
  names:{TRIPLE:"THIRD BOND",EARLY:"FAST SPLICING",TWICE:"DOUBLE EDIT",WIDE:"STRONG BONDS",SCARCE:"SCARCE SAMPLES"},
  lines:{TRIPLE:"its HEAL and DEFEND pairs act for 5 more, 10 and 20 in later phases",EARLY:"new needles come sooner",TWICE:"it changes the type of two wedges a turn",WIDE:"all its pairs act for 5 more, 10 and 20 in later phases",SCARCE:"you get one MUTATE card less each time"}};
const across=i=>mod(i+N/2);
/* wedge i is half of a fitting pair of side o */
const bonded=(s,i,o)=>s.w[i].o===o&&s.w[across(i)].o===o&&FIT[s.w[i].t]===s.w[across(i)].t;
const pairsOf=(s,o)=>{let n=0;for(let i=0;i<N/2;i++)if(bonded(s,i,o))n++;return n};
const bondOf=(s,i)=>{const E=ENEMIES[s.eid],cg=s.w[i].t==="HEAL"||s.w[i].t==="DEFEND";return cg?E.three:E.two};
/* what it rewrites next: first the misfits it owns whole, so that they fit again, then a letter of one of your fitting pairs, so that it does not */
function rewrites(s){const E=ENEMIES[s.eid],x=s.x;x.rw=[];if(x.ph<3)return;const n=can(s,"TWICE")?2:1,free=i=>!x.rw.some(q=>q[0]===i||q[0]===across(i));
  for(const o of ["C","P"])for(let q=0;q<N&&x.rw.length<n;q++){const i=mod(x.cur+q),t=s.w[i].t,f=s.w[across(i)].t;if(!free(i)||s.w[i].o!==o||s.w[across(i)].o!==o||s.w[i].core)continue;if(o==="C"?FIT[f]!==t:FIT[f]===t)x.rw.push([i,LETTER.indexOf(o==="C"?FIT[f]:LETTER[(LETTER.indexOf(t)+2)%4]),o==="C"?0:1])}
  if(x.rw.length)x.cur=mod(x.rw[x.rw.length-1][0]+1)}
RULE.helix={
  start(s,E){const x=s.x;x.ph=1;x.nd=[];x.nx=0;x.rw=[];x.gv=[];x.cur=0;x.k=s.w.map(w=>w.hp)},
  hand(s){s.hand.push(...s.x.gv);s.x.gv=[]},
  amp:(s,i,ty,E)=>!bonded(s,i,"C")||ty==="STATUS"?0:bondOf(s,i)+(can(s,"WIDE")?E.plus[s.x.ph-1]:0)+(can(s,"TRIPLE")&&bondOf(s,i)===E.three?E.plus[s.x.ph-1]:0),
  own:(s,i,ty)=>bonded(s,i,"P")&&ty!=="STATUS"?bondOf(s,i):0,
  sts:(s,i,k)=>k===ENEMIES[s.eid].sig&&s.w[i].t==="STATUS"&&bonded(s,i,s.w[i].o),
  hurt:(s,j,n)=>pairsOf(s,"C")?n:n*ENEMIES[s.eid].bare,
  can:(s,k,i)=>!!CARDS[k].to&&!!s.w[i]&&s.w[i].t!==CARDS[k].to,
  card(s,k,np,at,E,i){if(CARDS[k].to)s.w[i].t=CARDS[k].to},
  turn(s,E){const x=s.x;if(x.nx&&s.turn>=x.nx&&x.nd.length<E.slots.length){x.nd.push(E.slots[x.nd.length]);x.nx=s.turn+(can(s,"EARLY")?E.soon:E.gap)}},
  end(s,E){const x=s.x;for(const [i,l,o] of x.rw)if(s.w[i].o===(o?"P":"C")&&s.w[across(i)].o===s.w[i].o)s.w[i].t=LETTER[l];
    const n=owned(s,"C"),p=n<=E.ph3?3:n<=E.ph2?2:1;while(x.ph<p){x.ph++;const l=E.muts[x.ph-2];const g=l.slice(0,l.length-(can(s,"SCARCE")?1:0));x.gv.push(g[0]);s.discard.push(...g.slice(1));if(!x.nx)x.nx=s.turn+1}
    rewrites(s)},
  look(s,E){const x=s.x,links=[],marks=[],shade=[];for(let i=0;i<N/2;i++)for(const o of ["P","C"])if(bonded(s,i,o)){links.push([i,i+N/2]);for(const j of [i,i+N/2]){if(x.rw.some(q=>q[0]===j))continue;const n=o==="C"?RULE.helix.amp(s,j,s.w[j].t,E):RULE.helix.own(s,j,s.w[j].t);marks.push([j,n?"PAIR +"+n:"PAIR "+E.sig,o==="C"?"corp":"you",1])}}
    for(const [i,l,o] of x.rw)if(s.w[i].o===(o?"P":"C"))marks.push([i,"BECOMES "+LETTER[l],"bad",0]);
    const n=pairsOf(s,"C"),d=x.nx-s.turn;return LOOK([n?"ITS FITTING PAIRS: "+n:"NO FITTING PAIR: DAMAGE TO IT ×"+E.bare].concat(x.nx&&x.nd.length<E.slots.length?["ONE MORE NEEDLE "+(d>1?"IN "+d+" TURNS":"NEXT TURN")]:x.ph<2?["MORE NEEDLES FROM PHASE 2 ON"]:[],x.ph<3?["CHANGES WEDGE TYPES FROM PHASE 3 ON"]:[]),marks,{links,shade})}
};

/* ---- what the screen says before a move (J2.8): why something is refused, what a play would add, what a hit comes to. Nothing here changes a fight. ---- */
/* what n damage to corp wedge j comes to under the enemy's rule as it stands now */
function felt(s,j,n){const w=s.w[j];if(!s.x||!w||w.o!=="C")return n;const R=xr(s);if(R.hurt)return R.hurt(clone(s),j,n);return s.eid==="bloom"&&massy(s,j)&&stepAt(s,s.turn)==="R"?n*ENEMIES.bloom.rest:n}
/* why no card of yours and no help goes on wedge i, or "" */
const closed=(s,i)=>{const w=s.w[i];return w.sl>0?"This wedge is SEALED: nothing goes there.":xShut(s,i)?"Nothing goes there this turn: "+whyShut(s,i)+".":s.x&&xSleeps(s,i)?"This wedge is asleep: no card and no help goes there.":""};
/* how long a helper still rests, the fight at hand counted */
const restSay=n=>n+" more "+(n===1?"fight":"fights");
/* why helper id cannot help on wedge i, or "" */
function whyHelp(s,id,i){if(canAssist(s,id,i))return"";if(guideStep(s))return"This fight shows you another move first.";const H=helperOf(s,id),w=s.w[i];if(!(id in s.as)||!w)return"Nobody of that name helps here.";if(s.outcome)return"The fight is over.";if((s.as[id]||0)<1)return H.rest?id+" RESTS: "+restSay(H.rest)+".":H.pause?id+" has helped in this fight and rests for the next "+restSay(H.pause).replace(" more","").replace(/^1 /,"")+".":id+" has no help left in this fight.";
  const c=closed(s,i);if(c)return c;if(w.o!==ASSIST[H.c].tg)return id+({GUNNER:" shoots corp wedges only.",SAPPER:" puts a charge on corp wedges only.",HACKER:" jams corp wedges only.",FIXER:" gives block to your wedges only."})[H.c];
  if(H.c==="SAPPER"&&w.ch>0)return"There is a charge on this wedge already: "+w.ch+". One a wedge at a time.";if(H.c==="HACKER"&&w.res.JAM)return"This wedge cannot be jammed this turn.";return id+" cannot help there."}
/* why card h of the hand cannot be played on wedge i (-1: on none), or "" */
function whyPlay(s,h,i){if(canPlay(s,h,i))return"";const k=s.hand[h],c=CARDS[k],w=s.w[i];if(s.outcome)return"The fight is over.";if(guideStep(s))return"This fight shows you another move first.";if(!k)return"No such card in your hand.";const nm=cname(k);if(costOf(s,k)>s.en)return nm+" costs "+costOf(s,k)+" energy, you have "+s.en+".";
  if(!needsWedge(k))return i>=0?nm+" goes on no wedge: play it by itself.":nm+" is in play already.";if(!w)return nm+" needs a wedge.";const z=closed(s,i);if(z)return z;
  if(k==="TURNAWAY")return"No patient is on the way to this wedge.";if(k==="PILL")return"Click the card itself to throw it out.";if(c.bs)return c.to&&w.t===c.to?"This wedge is "+(/^[AEIOU]/.test(c.to)?"an ":"a ")+c.to+" already.":nm+" does not go on this wedge.";
  if(CONV[k]){if(w.sd)return"The corp changed this wedge already this turn.";if(w.t===CONV[k])return"This wedge is "+(/^[AEIOU]/.test(CONV[k])?"an ":"a ")+CONV[k]+" already."}
  if(c.k==="buff"||c.tg===1){if(w.o!=="P")return nm+" goes on one of your wedges"+(c.st?": its action then puts "+nm+" on the wedges it reaches.":".");if(c.only&&w.t!==c.only)return nm+" goes on your "+c.only+" wedges only.";if(k==="TRIAGE")return"This wedge has full health.";if(k==="HARDWIRE")return"This wedge has HARDWIRE already.";if(k==="FIRENOW")return"This wedge just changed sides: it acts from the next turn on.";if(k==="OVERDRAW")return"This wedge has too little health to pay for it."}
  if(c.tg==="N")return"The wheel cannot bring this wedge under a needle: it is not "+(s.pk.I_LONGNUDGE?"one or two steps":"one step")+" away from one.";if(w.o!=="C")return nm+" goes on a corp wedge.";
  if(c.tg==="X")return nm+" takes only a corp wedge with less than "+CFG.execHp+" health.";if(c.tg==="H")return"This wedge has no HAYWIRE.";if(c.tg==="T")return nm+" goes only on a THREAT wedge, a corp wedge under a needle.";return nm+" cannot be played on this wedge."}
/* what a card that may be played on wedge i would not do there, as the wheel stands, or "". Found by playing it on a copy: a second one of a kind that changes nothing, an action that reaches nobody */
function idlePlay(s,h,i){const k=s.hand[h],w=s.w[i];if(!w||CARDS[k].k!=="buff"||!canPlay(s,h,i))return"";const z=clone(s);z.lite=true;const wheel=(q,own)=>JSON.stringify(q.w.map((u,j)=>{const b=u.b.slice();if(own&&j===i){const at=b.lastIndexOf(k);if(at>=0)b.splice(at,1)}return[u.o,u.hp,u.max,u.blk,u.kb,u.st,u.res,b,u.t,u.sd,u.hw,u.ch,info(q,j)]}));
  play(z,h,i);if(w.b.includes(k)&&wheel(s)===wheel(z,1))return cname(k)+" does nothing more here: this wedge has it already.";const a=info(s,i),b=info(z,i);if(w.o!=="P"||!b.acts||b.idle)return w.o==="P"&&b.acts&&b.idle?"It does nothing yet: a STATUS wedge needs a status card first.":"";
  if(!b.tg.length)return b.aim?"It would do nothing: "+(b.ofs?"no corp wedge":"no other wedge of yours")+" is under a needle now.":a.tg.length?"It would reach nobody.":"";return""}
/* what is added to every hit or block of wedge i beyond the number of info: {n: always, may: talents and implants that add to some of its hits} */
function added(s,i,I){const w=s.w[i];if(w.o!=="P")return{n:0,may:[]};return{n:(I.t==="DEFEND"?pn(s,"W_PATCH")+pn(s,"I_BLASTDOORS"):0)+(I.fs||0)+(I.fo&&I.broke||0),may:(I.t==="ATTACK"?["W_EDGE","DMG","SKEET","TANK","FAR","SCOPE","RESON","I_HOLLOWPOINT","I_MARKSMAN","STEADY","REDLINE"]:["STEADY","REDLINE"].concat(I.t==="HEAL"?"DEEP":[])).filter(k=>s.pk[k])}}
/* the turn a jammed corp wedge acts again at the latest, as long as nobody jams it again; 0 where the enemy's rule or a seal may keep it still as well */
const wakes=(s,i)=>{const w=s.w[i],I=info(s,i);return w.o!=="C"||!(w.st.JAM>0)||s.bz||s.x&&xr(s).off?0:s.turn+(w.st.JAM<I.times?0:1+w.st.JAM-I.times)};
/* what the help of id comes to: on wedge i, with its block, EXPOSED and the enemy's rule; and on the wedges it may go on, before any of these but the rule: [least, most] */
const helpHit=(s,id,i)=>{const H=helperOf(s,id),w=s.w[i];return H.c==="GUNNER"?felt(s,i,Math.max(0,H.n+ex(w)-w.blk)):H.c==="SAPPER"?felt(s,i,H.n+ex(w)):H.n};
const helpSpan=(s,id)=>{const H=helperOf(s,id);if(H.c!=="GUNNER"&&H.c!=="SAPPER")return[H.n,H.n];const l=s.w.map((w,j)=>j).filter(j=>canAssist(s,id,j)).map(j=>felt(s,j,H.n));return l.length?[Math.min(...l),Math.max(...l)]:[H.n,H.n]};
