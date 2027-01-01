/* ===== joined2: twenty more enemies (J2.2). make_net.js puts this file into the copied fight engine, right after its own ENEMIES, and calls the x... functions below from the places listed in FW_EDITS.
   An enemy with a rule names it (rule) and has its state in s.x: flat, numbers and lists of numbers only, all of it on screen. For every other enemy s.x is null and nothing here does anything.
   Extra words of an enemy: say = its rule in one line; open = the wheel's next turns are known; the rest are the numbers of its rule. */
Object.assign(ENEMIES,{
  /* tier 1 */
  waiting:{nm:"WAITING ROOM",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"waiting",sleep:[3,7,11],from:3,say:"Three of its wedges sleep. One wakes each turn, in the order shown: take them before they do.",
    layout:"PA CA PD CA PH CS PA CA PS CD PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[1,"AMP"]]],loop:[[["N","AMP"],[3,"AMP"]],[["N","AMP"],[7,"AMP"]],[["N","AMP"],[11,"RANGE"]]],enrageFrom:8},
  belt:{nm:"SPECIMEN BELT",tier:"NORMAL",hp:13,sig:"MARK",rule:"belt",open:true,ahead:3,say:"The wheel always turns two steps the same way. The marks show where the needles land next.",
    layout:"PA CA CA PD PH CD PA CS CA PS PD CH",spins:[2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],[1,"RANGE"]],[["N","AMP"],[8,"MARK"]]],enrageFrom:8},
  night:{nm:"NIGHT SHIFT",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"night",mul:2,say:"It attacks only every second turn, but twice as hard. Block then, hit it in between.",
    layout:"PA CA PD CD PH CA PA CH PS CA PD CS",spins:[2,-1,1,-2,3],opening:[[],[["N","AMP"]]],loop:[[[3,"RANGE"],[7,"AMP"]],[["N","AMP"],[5,"AMP"]],[[3,"AMP"],[7,"RANGE"]],[["N","AMP"],[1,"RANGE"]]],enrageFrom:8},
  /* tier 2 */
  transfusion:{nm:"TRANSFUSION LINE",tier:"NORMAL",hp:10,sig:"EXPOSED",rule:"transfusion",pairs:[[1,7],[5,11]],say:"Two pairs of wedges share their health when the turn ends: hurt both, or take one at once.",
    layout:"PA CA PD CD PH CA PA CA PS CH PD CA",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[11,"AMP"]]],enrageFrom:8},
  pill:{nm:"PILL DISPENSER",tier:"NORMAL",hp:11,sig:"WEAKENED",rule:"pill",weak:2,say:"You get a PILL each turn. Pay 1 energy to throw it out, or the marked wedge of yours is weakened by 2.",
    layout:"PA CA CS PD PH CA PA CD CA PS PD CH",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[8,"RANGE"]],[["N","AMP"],[5,"AMP"]]],enrageFrom:8},
  door:{nm:"ISOLATION DOOR",tier:"NORMAL",hp:10,sig:"JAM",rule:"door",door:1,say:"A door covers one of its wedges: nothing can target or hurt it. Each turn the door moves on to its next wedge.",
    layout:"PA CA PD CH PH CA PA CD PS CA PD CS",spins:[2,-1,1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[5,"AMP"]],[["N","AMP"],[9,"RANGE"]],[["N","AMP"],[1,"AMP"]]],enrageFrom:8},
  graft:{nm:"GRAFT LAB",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"graft",grow:3,say:"When you take a wedge, the corp wedges right beside it grow 3 health. Mind the order.",
    layout:"PA CA CD CA PH PD PA CA CS CA PS PD",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[7,"RANGE"]],[["N","AMP"],[3,"AMP"],[9,"AMP"]]],enrageFrom:8},
  /* tier 3 */
  dish:{nm:"CULTURE DISH",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"dish",grow:2,cap:8,say:"Every corp wedge you did not hurt this turn grows 2 health. Spread your damage.",
    layout:"PA CA PD CD PH CA PA CA PS CH PD CA",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[7,"AMP"]],[["N","AMP"],[5,"RANGE"],[11,"AMP"]]],enrageFrom:8},
  trial:{nm:"CLINICAL TRIAL",tier:"NORMAL",hp:13,sig:"EXPOSED",rule:"trial",say:"The first card you play each turn is copied onto the marked attacker, if it is one that sits on a wedge. Choose what you open with.",
    layout:"PA CA PD CA PH CD PA CS PS CA PD CH",spins:[2,1,-1,-2,3],opening:[[],[["N","AMP"],[1,"AMP"]]],loop:[[["N","AMP"],[3,"AMP"]],[["N","AMP"],[9,"AMP"]],[["N","AMP"],[1,"AMP"]]],enrageFrom:8},
  blood:{nm:"BLOOD BANK",tier:"NORMAL",hp:9,sig:"VIRUS",rule:"blood",bag:6,heal:3,say:"Each hit that hurts you fills the bag. When it is full, all corp wedges heal 3. Taking a HEAL wedge empties it.",
    layout:"PA CA PD CH PH CA PA CA PS CH PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[1,"RANGE"]]],loop:[[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[7,"RANGE"],[11,"AMP"]],[["N","AMP"],[1,"RANGE"]]],enrageFrom:8},
  centrifuge:{nm:"CENTRIFUGE",tier:"NORMAL",hp:10,sig:"MARK",rule:"centrifuge",open:true,ahead:3,say:"The wheel turns one step further every turn. The marks show where the needles land in the next three.",
    layout:"PA CA PD CA PH CD PA CA PS CS PD CA",spins:[1,2,3,4,5,6,7,8,9,10,11,12],opening:[[],[["N","AMP"],["N","AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],["N","AMP"],[7,"RANGE"]],[["N","AMP"],["N","RANGE"]]],enrageFrom:8},
  codeblue:{nm:"CODE BLUE",tier:"NORMAL",hp:7,walls:[1,7],sig:"VIRUS",rule:"codeblue",back:5,say:"A wedge you take is revived at the end of the next turn, unless a wedge beside it is yours then.",
    layout:"PA CD CA CA CH PH PD CD CA CA PS PD",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[2,"AMP"]],[["N","AMP"],[8,"RANGE"]],[["N","AMP"],[3,"AMP"],[9,"AMP"]]],enrageFrom:8},
  billing:{nm:"BILLING ENGINE",tier:"NORMAL",hp:13,sig:"WEAKENED",rule:"billing",free:3,say:"Every card after your third in a turn adds 1 to each hit of its next attack.",
    layout:"PA CA PD CA PH CA PA CD PS CA PD CS",spins:[2,-1,1,3,-2],opening:[[],[["N","AMP"],[5,"AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[9,"AMP"]],[["N","AMP"],[3,"RANGE"]]],enrageFrom:8},
  /* elites */
  ironlung:{nm:"IRON LUNG",tier:"ELITE",hp:14,sig:"CORRODE",rule:"ironlung",say:"It breathes: one turn all damage to it is halved (rounded up), the next turn doubled.",
    layout:"PA CA PD CH PH CA PA CD PS CA PD CA",spins:[1,-2,3,2,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],[5,"AMP"],[9,"AMP"]],[["N","AMP"],["N","AMP"],[1,"RANGE"]]],enrageFrom:7},
  rapid:{nm:"RAPID RESPONSE",tier:"ELITE",hp:24,sig:"VIRUS",rule:"rapid",step:5,say:"Each turn it claims the marked wedge of yours, unless that wedge has block when your side has acted.",
    layout:"PA CA PD PA PH PS CA PD PA CA PD PH",spins:[2,1,-1,-2,3],opening:[[],[["N","AMP"],[1,"AMP"]]],loop:[[["N","AMP"],[6,"AMP"]],[["N","AMP"],[9,"RANGE"],[9,"AMP"]],[["N","AMP"],[1,"AMP"],[6,"RANGE"]]],enrageFrom:7},
  nerve:{nm:"NERVE CENTER",tier:"ELITE",hp:9,walls:[2],sig:"JAM",rule:"nerve",head:2,boost:1,say:"While the corp holds its head wedge, all its other wedges act for 1 more. Go for it, or clear the way first.",
    layout:"PA CA CS CA PH PD PA CA PS CD PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[["N","AMP"],[7,"RANGE"]],[["N","AMP"],[11,"AMP"]]],enrageFrom:7},
  /* racks */
  culture:{nm:"CULTURE TANK",tier:"RACK",hp:14,sig:"VIRUS",rule:"culture",bud:3,ripe:2,say:"Each turn it splits off a bud onto the marked wedge of yours. Take the bud within two turns, or it becomes a full wedge.",
    layout:"PA PD CA CA PH PS PA PD CA CD PS PH",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[3,"AMP"]]],loop:[[["N","AMP"],[8,"AMP"]],[["N","AMP"],[2,"RANGE"]],[["N","AMP"],[3,"AMP"],[8,"VIRUS"]]],enrageFrom:6},
  overflow:{nm:"OVERFLOW WARD",tier:"RACK",hp:20,sig:"TOXIN",rule:"overflow",patient:6,step:7,ahead:3,say:"A patient arrives each turn at the marked place and takes that wedge, unless it has block when your side has acted.",
    layout:"PA CA PD PA PH CH PA CA PD PS CA PD",spins:[2,-1,1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[7,"AMP"]],[["N","AMP"],[1,"AMP"]],[["N","AMP"],[10,"RANGE"]]],enrageFrom:6},
  gene:{nm:"GENE VAULT",tier:"RACK",hp:9,sig:"MARK",rule:"gene",boost:1,say:"Wedges opposite each other act for 1 more while both are the corp's. Take one and the bond is broken.",
    layout:"PA CA PD CD PH CA PA CA PS CH PD CA",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[7,"AMP"],[11,"AMP"]]],enrageFrom:6},
  consent:{nm:"CONSENT DESK",tier:"RACK",hp:9,sig:"WEAKENED",rule:"consent",half:3,pay:3,say:"COPAY: your first card each turn costs 1 more. At half its wedges it offers to lift that, for 3 health on all of them.",
    layout:"PA CA PD CD PH CA PA CS PS CA PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[5,"AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],[9,"AMP"]],[["N","AMP"],[1,"RANGE"],[11,"AMP"]]],enrageFrom:6}
});
/* the old enemies in one line each, for the same places on the screen */
{const L={intake:"No tricks: attackers, and VIRUS under its needles.",sepsis:"Its STATUS wedges double the VIRUS on you. Cleanse it, or take them first.",firebreak:"Three walls with double health. A wedge you take gives block to the next corp wedge on each side.",purge:"Its HEAL wedges also strip your statuses off its wedges.",strike:"Under a needle its attackers aim at your wedge with the most cards.",
  warden:"JAM under its needles, VIRUS from its STATUS wedge.",contra:"TOXIN: the next heal on a marked wedge of yours is damage.",scar:"Its DEFEND wedges give THORNS: whoever hits those wedges is hurt.",crash:"An attacker sits out a turn, then counts double.",sedate:"WEAKENED on all your wedges, every turn.",lifesup:"A wall with double health, two HEAL wedges, and it speeds up early.",
  isolation:"Two walls with double health, and JAM under its needles.",surgical:"MARK on your wedges, and its needles aim at the one with the most cards.",dialysis:"TOXIN on you, and it turns one of your ATTACK wedges into a HEAL.",defib:"Its attackers charge up in turn: each sits out, then counts double.",sterile:"THORNS on its wedges, CORRODE on yours, and one of your ATTACK wedges is switched off each turn.",autoclave:"A wedge that crosses a barrier loses its statuses and block; most cards stay. Outlined wedges seal as the turn ends, for the turns they show.",training:"A training wheel."};for(const k in L)ENEMIES[k].say=L[k]}
const beside=j=>[mod(j+1),mod(j-1)];
/* corp wedge order for ties: clockwise from the top needle */
const topFirst=s=>s.w.map((w,i)=>i).sort((a,b)=>pos(s,a)-pos(s,b));
/* what a wedge the corp took from you costs: a shield, or health (s.toll; at 0 the old 1). LAST LINE: the last shield gives block. HAIR TRIGGER, TWINSOUL: the first one lost costs twice */
const tollOf=s=>s.toll||1;
function loses(s,j){if(s.mode!=="block")return;const pip=()=>{if(s.ib>0){s.ib--;if(!s.ib&&s.pk.I_LASTLINE)for(const u of s.w)if(u.o==="P"){const g=gb(u,pn(s,"I_LASTLINE"));u.blk+=g;u.kb+=g}}else{s.integ=s.toll?Math.max(0,s.integ-s.toll):s.integ-1;if(s.integ<=0)s.down=true}};pip();if(s.pk.I_RECLAIM)s.fk["L"+j]=1;if((s.pk.I_HAIRTRIGGER||uq(s,"TWINSOUL"))&&!s.fk.hair){s.fk.hair=1;pip()}}
/* a wedge changes sides by a rule: one of yours costs what every lost wedge costs (with the old rule, toll 0, nothing); no card, status or block stays on it, and it acts from the next turn */
function turnOver(s,j,o,hp){const t=s.w[j],was=t.o;t.o=o;t.max=Math.max(hp,o==="P"?CFG.pHp:cHp(s));t.hp=hp;t.blk=t.kb=0;t.b=[];t.res={};for(const k in STATUSES)t.st[k]=0;t.fl=true;t.rf=t.cm=t.mir=t.hw=false;t.sto=[];t.sd=false;t.sr=t.ch=t.fu=0;t.dr=false;if(s.toll&&was==="P"&&o==="C")loses(s,j)}
const grow=(t,n)=>{t.hp+=n;t.max=Math.max(t.max,t.hp)};
/* the next wedge of yours from place c on, in steps around the wheel; never the operative's own */
const yoursFrom=(s,c,step)=>{for(let q=0;q<N;q++){const j=mod(c+q*step);const w=s.w[j];if(w.o==="P"&&!w.core)return j}return -1};
/* RAPID RESPONSE, OVERFLOW WARD: the place marked now and the ones after it, as the wheel stands */
const route=(s,k)=>{const E=ENEMIES[s.eid],out=s.x.at>=0?[s.x.at]:[];let c=s.x.cur;while(out.length<k){const j=yoursFrom(s,c,E.step);if(j<0)break;out.push(j);c=mod(j+E.step)}return out};
const nextPlace=s=>{const E=ENEMIES[s.eid],j=yoursFrom(s,s.x.cur,E.step);s.x.at=j;s.x.ok=0;if(j>=0)s.x.cur=mod(j+E.step)};
/* where CULTURE TANK's next bud goes: a wedge of yours right beside a full wedge of its own, clockwise from the last one */
const budAt=(s,c)=>{if(owned(s,"P")<=2)return -1;for(let q=0;q<N;q++){const j=mod(c+q);const w=s.w[j];if(w.o==="P"&&!w.core&&beside(j).some(x=>s.w[x].o==="C"&&!s.x.b.some(b=>b[0]===x)))return j}return -1};
/* CLINICAL TRIAL: the attacker that hits hardest this turn (all jammed: the one with the biggest hit; ties: clockwise from the top) */
const strongest=s=>{let best=-1,v=-1;for(const i of topFirst(s)){const w=s.w[i];if(w.o!=="C"||w.t!=="ATTACK"||w.fl)continue;const I=info(s,i);const q=I.acts*I.val*100+I.val;if(q>v){v=q;best=i}}return best};
/* the turns of an open wheel: [this turn's, the next one's, ...] */
const spinsOf=(s,k)=>{const sp=ENEMIES[s.eid].spins;return Array.from({length:k},(_,q)=>q===0&&s.anchor?0:sp[(s.turn-1+q)%sp.length])};
/* the health of a corp wedge as last looked at: what is missing since then is damage */
const know=(s,t,j)=>{if(!s.x.k)return;if(xr(s).know)xr(s).know(s,t,j);else s.x.k[j]=t.hp};
/* what the end of a turn did to the wheel, for the replay on the screen */
const tellEnd=(s,ev,was)=>{const fx=[];s.w.forEach((w,j)=>{if(w.hp!==was[j][0]||w.o!==was[j][1]){const f={j,d:0,b:0,h:w.hp-was[j][0]};if(w.o!==was[j][1])f.flip=w.o;fx.push(f)}});if(fx.length)ev.push({k:"rule",i:-1,fx,snap:s.lite?null:clone(s.w)})};
/* one entry per rule. start: the fight begins; turn: a turn begins; hand: your hand was drawn; phase: a side starts to act; end: SEND IT is over (both sides still own a wedge); taken: a wedge changed sides (was = whose it was);
   hurt: a corp wedge lost n health, returns what it really loses; hit: a wedge hit for n; first: before a card is played; card: after it; off: the wedge does nothing; amp, mul: more for its action; shut: nothing of yours reaches it; idle: why a wedge does nothing, in words; look: what the screen shows */
const LOOK=(hub,marks,more)=>Object.assign({hub,marks:marks||[],links:[],shade:[]},more);
const RULE={
  waiting:{start(s,E){s.x.z=E.sleep.filter(j=>s.w[j].o==="C").map((j,q)=>[j,E.from+q])},turn(s){s.x.z=s.x.z.filter(q=>q[1]>s.turn)},taken(s,t,j){s.x.z=s.x.z.filter(q=>q[0]!==j)},off:(s,i)=>s.x.z.some(q=>q[0]===i),idle:(s,i)=>"asleep: does nothing until turn "+s.x.z.find(q=>q[0]===i)[1],
    look:s=>LOOK(s.x.z.length?[s.x.z.length+" ASLEEP"]:["ALL AWAKE"],s.x.z.map(q=>[q[0],"WAKES IN "+(q[1]-s.turn),"jam",1]),{shade:s.x.z.map(q=>[q[0],"jam"])})},
  belt:{look:s=>LOOK(["NEXT TURN OF THE WHEEL "+turnTo(spinsOf(s,1)[0])],lands(s,ENEMIES[s.eid].ahead))},
  centrifuge:{look:s=>LOOK(["NEXT TURNS "+spinsOf(s,ENEMIES[s.eid].ahead).map(turnTo).join("  ")],lands(s,ENEMIES[s.eid].ahead))},
  night:{off:(s,i,ty)=>ty==="ATTACK"&&s.turn%2===1,idle:()=>"rests: attacks next turn, twice as hard",mul:(s,i,ty)=>ty==="ATTACK"&&s.turn%2===0?ENEMIES[s.eid].mul:1,look:s=>LOOK([s.turn%2?"RESTS · ATTACKS NEXT TURN":"ATTACKS NOW, TWICE AS HARD"],[],{shade:s.turn%2?s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C"&&s.w[i].t==="ATTACK").map(i=>[i,"jam"]):[]})},
  transfusion:{end(s,E){for(const [a,b] of E.pairs){const u=s.w[a],v=s.w[b];if(u.o!=="C"||v.o!=="C")continue;const all=u.hp+v.hp;v.hp=Math.floor(all/2);u.hp=all-v.hp}},look:(s,E)=>{const l=E.pairs.filter(([a,b])=>s.w[a].o==="C"&&s.w[b].o==="C");return LOOK([l.length?"LINKED WEDGES SHARE HEALTH":"BOTH LINES CUT"],l.flatMap(p=>p.map(i=>[i,"LINE "+"AB"[E.pairs.indexOf(p)],"mark",1])),{links:l})}},
  pill:{start(s){s.x.at=pillAt(s)},turn(s){s.x.at=pillAt(s)},hand(s){s.hand.push("PILL")},end(s,E){const n=s.hand.filter(k=>k==="PILL").length;s.hand=s.hand.filter(k=>k!=="PILL");if(!n)return;const j=s.w[s.x.at]&&s.w[s.x.at].o==="P"?s.x.at:pillAt(s);const w=s.w[j];if(w&&!w.res.WEAKENED)w.st.WEAKENED=Math.min(CFG.stMax,w.st.WEAKENED+E.weak*n)},
    look:(s,E)=>LOOK([s.hand.includes("PILL")?"PILL IN HAND":"PILL THROWN OUT"],s.hand.includes("PILL")&&s.x.at>=0?[[s.x.at,"PILL W"+E.weak,"jam",1]]:[])},
  door:{start(s,E){s.x.at=nextCorp(s,E.door)},turn(s){s.x.at=nextCorp(s,s.x.at<0?0:mod(s.x.at+1))},shut:(s,j)=>s.x.at===j&&s.w[j].o==="C",
    look:s=>{const j=s.x.at,n=j<0?-1:nextCorp(s,mod(j+1));return LOOK([j<0?"NOTHING LEFT TO COVER":"DOOR SHUT"],j<0?[]:[[j,"DOOR","ink",0]].concat(n>=0&&n!==j?[[n,"DOOR NEXT","ink",1]]:[]),{shade:j<0?[]:[[j,"ink"]]})}},
  graft:{taken(s,t,j,was,E){if(was==="C")for(const x of beside(j))if(s.w[x].o==="C")grow(s.w[x],E.grow)},look:(s,E)=>LOOK(["TAKE ONE: +"+E.grow+" BESIDE IT"],s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C"&&s.w[i].max>cHp(s)).map(i=>[i,"GREW "+(s.w[i].max-cHp(s)),"virus",1]))},
  dish:{start(s){s.x.k=s.w.map(w=>w.hp);s.x.h=[]},hurt(s,j,n){if(!s.x.h.includes(j))s.x.h.push(j);return n},end(s,E){s.w.forEach((w,j)=>{if(w.o==="C"&&!w.fl&&!s.x.h.includes(j)){const n=Math.min(E.grow,cHp(s)+E.cap-w.hp);if(n>0)grow(w,n)}});s.x.h=[];s.x.k=s.w.map(w=>w.hp)},
    look:(s,E)=>LOOK(["UNHURT WEDGES GROW "+E.grow+" (AT MOST "+(cHp(s)+E.cap)+")"],s.x.h.filter(j=>s.w[j].o==="C").map(j=>[j,"HURT","virus",1]))},
  trial:{first:s=>strongest(s),card(s,k,np,at){if(np!==1||CARDS[k].k!=="buff"||at<0)return;const w=s.w[at];if(w.o==="C"){w.b.push(k);s.x.got=at}},start(s){s.x.got=-1},turn(s){s.x.got=-1},
    look:s=>{if(s.x.got>=0)return LOOK(["COPIED THIS TURN"],s.w[s.x.got].o==="C"?[[s.x.got,"COPIED","bad",0]]:[]);if(s.tk.plays)return LOOK(["NOTHING COPIED THIS TURN"]);const j=strongest(s);return LOOK(["COPIES YOUR FIRST CARD"],j>=0?[[j,"COPY HERE","bad",1]]:[])}},
  blood:{start(s){s.x.bag=0;s.x.full=0},hit(s,t,own,n,E){if(own==="C"&&t.o==="P"&&n>0)s.x.bag=Math.min(E.bag,s.x.bag+1)},taken(s,t,j,was){if(was==="C"&&t.t==="HEAL")s.x.bag=0},end(s,E){if(s.x.bag<E.bag)return;s.x.bag=0;s.x.full=s.turn;s.w.forEach((w,j)=>{if(w.o==="C"&&healOn(s,w,E.heal)<0)brk(s,w,j,null)});s.q=[]},
    look:(s,E,fc)=>LOOK(["BAG "+s.x.bag+" OF "+E.bag+(fc&&fc.x&&fc.x.full===s.turn?" ›FULL: ALL HEAL "+E.heal:fc&&fc.x&&fc.x.bag!==s.x.bag?" ›"+fc.x.bag:"")],s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C"&&s.w[i].t==="HEAL").map(i=>[i,"EMPTIES IT","drain",1]))},
  codeblue:{start(s){s.x.r=[]},taken(s,t,j,was){s.x.r=s.x.r.filter(q=>q[0]!==j);if(was==="C")s.x.r.push([j,s.turn+1])},end(s,E){for(const q of s.x.r.slice()){if(q[1]>s.turn)continue;s.x.r=s.x.r.filter(z=>z!==q);if(s.w[q[0]].o==="P"&&!s.w[q[0]].core&&!beside(q[0]).some(x=>s.w[x].o==="P"))turnOver(s,q[0],"C",E.back)}},
    look:s=>{const l=s.x.r.filter(q=>s.w[q[0]].o==="P"&&!beside(q[0]).some(x=>s.w[x].o==="P"));return LOOK([l.length?"REVIVED UNLESS ONE BESIDE IT IS YOURS":"NOTHING TO REVIVE"],l.map(q=>[q[0],q[1]>s.turn?"REVIVED +"+(q[1]-s.turn):"REVIVED NOW","bad",1]))}},
  billing:{start(s){s.x.bill=0;s.x.paid=0},card(s,k,np,at,E){if(np>E.free)s.x.bill++},amp:(s,i,ty)=>ty==="ATTACK"?s.x.bill:0,hit(s,t,own){if(own==="C")s.x.paid=1},end(s){if(s.x.paid)s.x.bill=0;s.x.paid=0},look:(s,E)=>LOOK([(s.tk.plays||0)<=E.free&&!s.x.bill?(E.free-(s.tk.plays||0))+" CARDS FREE":"BILL: +"+s.x.bill+" EACH HIT"])},
  ironlung:{start(s){s.x.k=s.w.map(w=>w.hp)},hurt:(s,j,n)=>s.turn%2?Math.ceil(n/2):n*2,look:s=>LOOK([s.turn%2?"BREATHES IN: HALF DAMAGE":"BREATHES OUT: DOUBLE DAMAGE","NEXT TURN: "+(s.turn%2?"DOUBLE":"HALF")],[],{shade:s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C").map(i=>[i,s.turn%2?"block":"bad"])})},
  rapid:{start(s,E,opt){s.x.cur=0;s.x.at=-1;s.x.ok=0;if(opt&&opt.wait===0)nextPlace(s)},turn(s){nextPlace(s)},phase(s,o){if(o==="C"&&s.x.at>=0)s.x.ok=s.w[s.x.at].blk>0?1:0},end(s){const j=s.x.at;if(j<0||s.x.ok)return;const w=s.w[j];if(w.o!=="P"||w.core||owned(s,"P")<2)return;w.hp=0;brk(s,w,j,null)},
    look:s=>{const now=s.x.at>=0,l=route(s,2);return LOOK([now?"CLAIMS THE MARKED WEDGE NOW":"CLAIMS FROM TURN 2 ON"],l.map((j,q)=>[j,now&&!q?"CLAIMED":"CLAIM "+(now?"+1":"+"+(q+1)),"bad",now&&!q?0:1]))}},
  nerve:{start(s,E){s.x.on=s.w[E.head].o==="C"?1:0},taken(s,t,j,was,E){if(was==="C"&&j===E.head)s.x.on=0},amp:(s,i,ty,E)=>s.x.on&&i!==E.head&&ty!=="STATUS"?E.boost:0,look:(s,E)=>s.x.on?LOOK(["THE HEAD: +"+E.boost+" FOR ALL OTHERS"],[[E.head,"HEAD","bad",0]],{links:s.w.map((w,i)=>i).filter(i=>i!==E.head&&s.w[i].o==="C"&&s.w[i].t!=="STATUS").map(i=>[E.head,i])}):LOOK(["THE HEAD IS OUT"])},
  culture:{start(s){s.x.b=[];s.x.at=-1;s.x.at=budAt(s,0)},off:(s,i)=>s.x.b.some(q=>q[0]===i),idle:(s,i)=>"a bud: does nothing yet. Take it, or it is a full wedge when turn "+s.x.b.find(q=>q[0]===i)[1]+" ends",turn(s){s.x.at=budAt(s,s.x.at<0?0:mod(s.x.at+1))},taken(s,t,j,was){const q=s.x.b.find(z=>z[0]===j);if(!q)return;s.x.b=s.x.b.filter(z=>z!==q);if(was==="C"){t.hp=Math.max(t.hp,q[2]);t.max=Math.max(t.max,t.hp)}},
    end(s,E){for(const q of s.x.b.slice())if(q[1]<=s.turn){s.x.b=s.x.b.filter(z=>z!==q);const w=s.w[q[0]];w.max=cHp(s);w.hp=w.max}const j=s.x.at;if(j<0||s.w[j].o!=="P"||s.w[j].core||owned(s,"P")<=2)return;const had=s.w[j].hp;turnOver(s,j,"C",E.bud);s.w[j].max=E.bud;s.x.b.push([j,s.turn+E.ripe,had])},
    look:s=>LOOK([s.x.b.length?s.x.b.length+(s.x.b.length===1?" BUD":" BUDS"):"NO BUD YET"],s.x.b.map(q=>[q[0],"BUD "+(q[1]-s.turn+1),"virus",0]).concat(s.x.at>=0?[[s.x.at,"BUD HERE","virus",1]]:[]),{shade:s.x.b.map(q=>[q[0],"virus"])})},
  overflow:{start(s){s.x.cur=0;s.x.at=-1;s.x.ok=0;nextPlace(s)},turn(s){nextPlace(s)},phase(s,o){if(o==="C"&&s.x.at>=0)s.x.ok=s.w[s.x.at].blk>0?1:0},end(s,E){const j=s.x.at;if(j<0||s.x.ok)return;const w=s.w[j];if(w.o!=="P"||w.core||owned(s,"P")<2)return;turnOver(s,j,"C",E.patient)},
    look:(s,E)=>LOOK(["A PATIENT EACH TURN"],route(s,E.ahead).map((j,q)=>[j,q?"PATIENT +"+q:"PATIENT","drain",q?1:0]))},
  gene:{amp:(s,i,ty,E)=>s.w[mod(i+N/2)].o==="C"&&ty!=="STATUS"?E.boost:0,look:(s,E)=>{const l=[];for(let i=0;i<N/2;i++)if(s.w[i].o==="C"&&s.w[i+N/2].o==="C")l.push([i,i+N/2]);return LOOK([l.length?l.length+(l.length===1?" BOND":" BONDS")+": +"+E.boost+" EACH":"ALL BONDS BROKEN"],l.flatMap((p,q)=>p.map(i=>[i,"BOND "+"ABCDEF"[q],"mark",1])),{links:l})}},
  consent:{offers:(s,E)=>!!s.x.on&&(!!s.x.open||owned(s,"C")<=E.half),deal(s,E){s.x.on=0;for(const w of s.w)if(w.o==="C")grow(w,E.pay)},offerSay:(s,E)=>"LIFT COPAY: ITS WEDGES +"+E.pay,start(s){s.x.on=1;s.x.open=0},turn(s,E){if(owned(s,"C")<=E.half)s.x.open=1},cost:(s,k)=>s.x.on&&!s.tk.plays&&k!=="SURGE"?1:0,look:s=>LOOK([s.x.on?"COPAY: FIRST CARD +1":"COPAY LIFTED",s.x.on&&canDeal(s)?"IT OFFERS TO LIFT IT":""].filter(t=>t))}
};
const turnTo=n=>n?(n>0?"↻":"↺")+Math.abs(n):"HOLDS";
/* where the needles land in the next k turns of an open wheel */
function lands(s,k){const out=[];let r=s.rot;spinsOf(s,k).forEach((n,q)=>{r=mod(r+n);for(const p of NEEDLES)out.push([mod(p-r),"+"+(q+1),"block",q?1:0])});return out}
/* PILL DISPENSER: your ATTACK wedge with the most health (none: any wedge; ties: clockwise from the top) */
function pillAt(s){let b=-1;for(const atk of [true,false]){for(const i of topFirst(s)){const w=s.w[i];if(w.o==="P"&&!w.core&&(!atk||w.t==="ATTACK")&&(b<0||w.hp>s.w[b].hp))b=i}if(b>=0)break}return b}
/* ISOLATION DOOR: the corp wedge at c or the next one clockwise; none if only one is left, so that a fight can always be won */
function nextCorp(s,c){if(owned(s,"C")<2)return -1;for(let q=0;q<N;q++){const j=mod(c+q);if(s.w[j].o==="C")return j}return -1}

/* the hooks: each one is called from one or a few places of the engine */
const xr=s=>RULE[ENEMIES[s.eid].rule];
/* the fight begins. J2.13: with opt.wait 0 the corp acts from turn 1; else its wedges are jammed already, and one that would not act on turn 1 anyway keeps no JAM */
function xStart(s,opt){const E=ENEMIES[s.eid];if(!E.rule)return;s.x={};if(MORE[s.eid])s.x.off=offBits(s.eid,opt&&opt.held);const R=xr(s);if(R.start)R.start(s,E,opt);s.w.forEach((w,i)=>{if(w.o==="C"&&xOff(s,i,w.t))w.st.JAM=0})}
function xHand(s){if(s.x&&xr(s).hand&&!s.outcome)xr(s).hand(s)}
/* turned = the wheel did turn (not held by ANCHOR) */
function xTurn(s,turned){if(s.x&&xr(s).turn)xr(s).turn(s,ENEMIES[s.eid],turned)}
const xOff=(s,i,ty)=>!!xr(s).off&&xr(s).off(s,i,ty);
/* more for each action of corp wedge i: its rule, and the lever for enemy damage (ATTACKs and HEALs turned into damage) */
function xAmp(s,i,ty,ofs){let n=ofs&&ty!=="STATUS"?s.dmg:0;if(s.x&&xr(s).amp)n+=xr(s).amp(s,i,ty,ENEMIES[s.eid]);return n}
const xMul=(s,i,ty)=>xr(s).mul?xr(s).mul(s,i,ty):1;
const xShut=(s,j)=>!!s.x&&!!xr(s).shut&&xr(s).shut(s,j);
/* a corp wedge may have lost health since it was last looked at: the rule sees it, and may change how much */
function xFelt(s,t,j,fx){if(!s.x.k)return;if(xr(s).soak){xr(s).soak(s,t,j,fx);return}if(t.o==="C"&&t.hp<s.x.k[j]&&xr(s).hurt){const n=s.x.k[j]-t.hp,m=xr(s).hurt(s,j,n);t.hp=s.x.k[j]-m;if(fx&&fx.d===n)fx.d=m}s.x.k[j]=t.hp}
const xAll=s=>{if(s.x.k)s.w.forEach((w,j)=>xFelt(s,w,j))};
function xHit(s,t,j,own,n){xFelt(s,t,j);if(xr(s).hit)xr(s).hit(s,t,own,n,ENEMIES[s.eid])}
function xTaken(s,t,j,was){if(!xr(s).know)know(s,t,j);if(xr(s).taken)xr(s).taken(s,t,j,was,ENEMIES[s.eid])}
const xFirst=s=>xr(s).first&&!s.tk.plays?xr(s).first(s):-1;
function xCard(s,k,np,at,i){if(xr(s).card)xr(s).card(s,k,np,at,ENEMIES[s.eid],i)}
const xCost=(s,k)=>xr(s).cost?xr(s).cost(s,k):0;
function xPhase(s,o){xAll(s);if(xr(s).phase)xr(s).phase(s,o)}
function xEnd(s,ev){xAll(s);if(s.down||xBeaten(s)||!owned(s,"P")||!xr(s).end)return;const was=s.w.map(w=>[w.hp,w.o]);xr(s).end(s,ENEMIES[s.eid]);s.q=[];tellEnd(s,ev,was)}
/* a wedge nothing of yours reaches: whatever happened, its health is what it was */
const xFreeze=s=>{const l=[];s.w.forEach((w,i)=>{if(xShut(s,i))l.push([i,w.hp])});return l.length?l:null};
const xThaw=(s,F)=>{for(const [j,hp] of F)s.w[j].hp=Math.max(s.w[j].hp,hp)};
/* an offer you can take now, for no energy and no card. CONSENT DESK: once its wedges are down to half it stands until you take it */
const canDeal=s=>!!s.x&&!s.outcome&&!!xr(s).offers&&xr(s).offers(s,ENEMIES[s.eid]);
function deal(s){if(!canDeal(s))return false;xr(s).deal(s,ENEMIES[s.eid]);return true}
/* the offer in words: what you get and what it costs */
const offerSay=s=>canDeal(s)?xr(s).offerSay(s,ENEMIES[s.eid]):"";
/* what the screen shows of the rule: {hub: lines, marks: [[wedge, words, color, 0 filled | 1 dashed]], links: [[wedge, wedge]], shade: [[wedge, color]]}; fc = the forecast */
const look=(s,fc)=>s.x&&!s.outcome&&xr(s).look?xr(s).look(s,ENEMIES[s.eid],fc):null;
/* why wedge i does nothing, in words */
const idle=(s,i)=>s.x&&xr(s).idle?xr(s).idle(s,i):"";
/* the turn of the wheel is known beforehand */
const openWheel=s=>!!ENEMIES[s.eid].open;
