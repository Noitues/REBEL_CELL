/* ---- J2.12: talents. Those of level 2 change what the one signature card of a class does (FOLLOW-UP, BLAST, JAM, REFLECT), on every type of wedge; two new majors stand here too. With none of them a fight is what it was: nothing here is kept in a state unless it is needed.
   State of theirs: s.tl = the talent of level 2 of whoever runs; on a wedge jm = how much of its JAM came from a changed card, fs = what is stored for its next action, ft = what is stopped by its block is stored (1), the statuses too (2), what its block stops is paid (4), the statuses too (3), pd = credits it paid this turn, cw = healed to full in the last turn. */
const TAL=["W_DEADSHOT","RANGEFINDER","VETHANDS","W_WRECK","SHRAPNEL","CQB","STATIC","SWARMTAC","W_GHOST","W_FOREMAN","OVERSEER","HAGGLE"];
for(const k of TAL)PERKS[k]={nm:k,kind:"SIGNATURE",st:"FIGHT",n:0,line:"",hook:{trigger:"",filters:[]},n2:0};
/* their numbers: SHRAPNEL, CLOSE QUARTERS, RANGE FINDER: added to what it does; VETERAN HANDS: how many repeats are at full strength; FOREMAN: times what block stopped; HAGGLER: so much stopped by block pays one credit, most: credits a fight; WRECKER: 1 = an ATTACK uses up the block of your own wedges in reach too; SWARM TACTICS: more on every hit than MARK; OVERSEER: more goes back. n2 of FOREMAN and HAGGLER: 1 = an ATTACK does not add its own block to its hit. All measured with bal_talents.js */
Object.assign(PERKS.SHRAPNEL,{n:8});Object.assign(PERKS.RANGEFINDER,{n:1});Object.assign(PERKS.SWARMTAC,{n:5});Object.assign(PERKS.VETHANDS,{n:1});Object.assign(PERKS.W_FOREMAN,{n:3});Object.assign(PERKS.HAGGLE,{n:1,most:8});Object.assign(PERKS.OVERSEER,{n:2}),Object.assign(PERKS.CQB,{n:1});Object.assign(PERKS.W_WRECK,{n:1});
PERKS.W_LINES={nm:"EXPOSED LINES",kind:"MAJOR",st:"FIGHT",n:2,line:"A debuff you put on a corp wedge that already has another one counts double.",hook:{trigger:"",filters:[]},n2:0};
PERKS.W_COUNTER={nm:"COUNTERWEIGHT",kind:"MAJOR",st:"FIGHT",n:1,line:"A wedge of yours that was healed to full health this turn acts once at the start of your next turn, before you play.",hook:{trigger:"",filters:[]},n2:0};
const keep=(w,k,n)=>{if(n>0)w[k]=n;else delete w[k]};
/* the JAM on a wedge that came from a changed card */
const jmOf=w=>Math.min(w.jm||0,w.st.JAM);
/* SWARM TACTICS: such a wedge counts as marked for every hit of yours */
const swarmed=(s,t)=>s.tl==="SWARMTAC"&&t.o==="C"&&jmOf(t)>0;
/* GHOST: whom the action of a jammed corp wedge reaches: its own side, whatever it does */
const turned=(s,i,I)=>reachOf(s,i,I.reach,I.ofs,I.all);
const nears=(s,i,o)=>reachOf(s,i,1,s.w[i].o===o,false);
/* what is left of a wedge's own when it changes sides */
function xClean(t){delete t.jm;delete t.fs;delete t.ft;delete t.cw;delete t.pd}
/* what the marker on a wedge and the resolver read: the changed card on a wedge of yours, a changed JAM on a corp wedge */
function xTal(s,i,R){const w=s.w[i];
  if(w.o==="C"){const j=jmOf(w);if(j>0&&s.tl!=="STATIC"&&R.acts!==undefined){if(!w.fl&&!R.bomb&&!w.sl&&!R.off&&R.t!=="NULL")R.acts=Math.max(0,R.times-(w.st.JAM-j));if(s.tl==="W_GHOST"&&R.ofs&&w.st.JAM===j){R.gh=true;R.tg=turned(s,i,R)}}return R}
  if(w.fs>0&&(R.t!=="STATUS"||R.sts.length))R.fs=w.fs;
  if(!R.sg)return R;R.tl=s.tl;
  if(s.tl==="SHRAPNEL"){const own=Math.max(0,Math.min(CFG.blastMax+R.shot,Math.max(0,R.tg.length-1)));R.blast-=own;R.val=Math.max(0,R.val+(R.shot-own+PERKS.SHRAPNEL.n)*(R.armed?2:1));const foe=R.t==="ATTACK"||R.t==="STATUS"||R.drain,on=[];s.w.forEach((x,j)=>{if(x.o!=="C")return;const q=info(s,j);if(!q.acts||q.idle)return;if(foe)on.push(j);else for(const y of q.tg)if(s.w[y].o==="P"&&!on.includes(y))on.push(y)});R.tg=on.sort((a,b)=>a-b)}
  if(s.tl==="W_WRECK"&&!R.hay){const l=R.ofs?R.tg:reachOf(s,i,R.reach,false,R.all);R.broke=l.reduce((a,j)=>a+(s.w[j].o==="C"?s.w[j].blk:0),0);if(!R.ofs)R.fo=l;if(R.ofs&&R.t!=="STATUS"&&PERKS.W_WRECK.n){R.own=reachOf(s,i,R.reach,true,R.all).concat(i)}/* what your DEFEND wedges put up first is not up yet: the forecast shows it */if(R.t==="STATUS")R.idle=R.idle&&!R.broke}
  if(s.tl==="CQB"&&!R.hay){R.val+=PERKS.CQB.n*(R.armed?2:1);R.fo=reachOf(s,i,R.reach,R.t!=="DEFEND",R.all);if(R.t==="STATUS")R.idle=R.idle&&!R.fo.length}
  return R}
/* before an action: who it reaches with the changed card (tg is changed in place) and what becomes of its number: (number * mul) + add. rpt = 0, or which repeat this is */
function xAim(s,i,I,tg,rpt,late){const w=s.w[i],T=I.t,L={tl:"",mul:1,add:0,foe:T==="ATTACK"||T==="STATUS"||I.drain};if(w.o!=="P"||s.w[i].st.HAYWIRE>0&&!w.fs)return null;
  if(w.fs>0&&(T!=="STATUS"||I.sts.length)){L.add+=w.fs;delete w.fs}
  if(!I.tl||w.st.HAYWIRE>0)return L.add?L:null;L.tl=I.tl;const put=l=>{tg.length=0;tg.push(...l)},ok=j=>(s.w[j].o==="C")===L.foe&&!s.w[j].sl&&j!==i&&!(L.foe&&xShut(s,j));
  if(L.tl==="W_DEADSHOT"&&rpt&&tg.length>1){const n=tg.length,b=tg.slice().sort((x,y)=>s.w[x].hp-s.w[y].hp||x-y)[0];put([b]);if(T==="STATUS")L.add+=n-1;else L.mul=n}
  if(L.tl==="RANGEFINDER"&&rpt){const l=s.w.map((_,j)=>j).filter(j=>pointed(s,j)&&ok(j));if(l.length)put(l);L.add+=PERKS.RANGEFINDER.n}
  if(L.tl==="VETHANDS"&&rpt>PERKS.VETHANDS.n)L.add-=rpt-PERKS.VETHANDS.n;
  if(L.tl==="SHRAPNEL")put(s.w.map((_,j)=>j).filter(j=>(L.foe?s.ac:s.hu)&&(L.foe?s.ac:s.hu)[j]&&(ok(j)||j===i&&!L.foe)));
  if(L.tl==="W_WRECK"&&!L.foe)for(const j of I.fo||[])L.add+=xBreak(s.w[j]);
  if(L.tl==="W_WRECK"&&L.foe)for(const j of I.own||[]){const t=s.w[j];if(t.o==="P"){L.add+=t.blk;t.blk=0;t.kb=0}}
  L.rk=I.reflect&&!!PERKS[L.tl].n2;return L}
const xNum=(L,v)=>Math.max(0,v*L.mul+L.add);
/* WRECKER: the block of a corp wedge breaks; how much it was */
function xBreak(t){if(t.o!=="C")return 0;const b=t.blk;t.blk=0;t.kb=0;return b}
/* before one wedge is touched */
function xPre(s,i,I,L,j,fx){const w=s.w[i],t=s.w[j];
  if(L.tl==="W_WRECK"&&I.t==="STATUS"){const b=xBreak(t);if(b){const d=b+ex(t);t.hp-=d;fx.push({j,d,b:0,wr:1})}}
  if(L.tl==="STATIC"&&!L.foe&&s.jq&&I.sts.includes("JAM")&&t.st.JAM>0)s.jq.push(j);
  if(L.tl==="OVERSEER"&&I.reflect){const from=I.t==="ATTACK"?w:I.t==="HEAL"?t:null,to=I.t==="ATTACK"?j:I.t==="HEAL"?nears(s,j,"C")[0]:-1;if(from&&to>=0&&s.w[to].o==="C")for(const k of STAT)if(from.st[k]>0&&STATUSES[k]&&!STATUSES[k].helps){const n=from.st[k];from.st[k]=0;applySt(s,s.w[to],k,n,w)}}}
/* a JAM of the card landed on corp wedge t, which had was of it before */
function xJammed(s,t,was){if(t.o==="C"&&(s.tl==="STATIC"||s.tl==="SWARMTAC"||s.tl==="W_GHOST"))keep(t,"jm",(t.jm||0)+Math.max(0,t.st.JAM-was))}
/* a wedge that holds a changed JAM is about to act: what it acts with, or I itself when it skips */
function xJam(s,w,i,I){if(w.jm>w.st.JAM)keep(w,"jm",w.st.JAM);if(!w.jm||w.st.JAM>w.jm)return I;keep(w,"jm",w.jm-1);if(s.tl==="STATIC"){if(s.jq)s.jq.push(i);return I}
  w.st.JAM--;ovr(s,w,i);return Object.assign({},I,s.tl==="W_GHOST"&&I.ofs?{gh:1}:{})}
/* REFLECT on a DEFEND: what the guarded wedge does with what its block stops */
function xGuard(s,L,t){if(L.tl==="W_FOREMAN")t.ft=1;else if(L.tl==="HAGGLE")t.ft=4;else{t.rf=true;if(L.tl==="OVERSEER")t.mir=true}}
/* HEAL with REFLECT: more health than was needed */
function xOver(L,t,n){if(L&&L.tl==="W_FOREMAN")t.fs=(t.fs||0)+n;else t.blk+=gb(t,n);if(L&&L.tl==="HAGGLE")t.ft=4}
/* after the wedges are done: what the wedge itself keeps up, and the other side of CLOSE QUARTERS */
function xDone(s,i,I,L,v,hit,fx){const w=s.w[i];if(w.o!=="P")return;
  if(I.reflect){if(I.t==="ATTACK"){if(L.tl==="W_FOREMAN")w.ft=1;if(L.tl==="HAGGLE")w.ft=4}if(I.t==="STATUS"){w.mir=L.tl!=="W_FOREMAN"&&L.tl!=="HAGGLE";if(L.tl==="W_FOREMAN")w.ft=2;if(L.tl==="HAGGLE")w.ft=3;if(L.tl==="OVERSEER")w.rf=true}}
  if(L.tl==="CQB"){const n=I.t==="STATUS"?1+v:v;for(const j of I.fo||[]){const t=s.w[j];if(w.o!=="P"||w.hp<=0)break;if(I.t==="DEFEND"){if(t.o==="C")hit(j,n,0)}else if(t.o==="P"){const g=gb(t,n);t.blk+=g;fx.push({j,blk:g})}}}}
/* block of a wedge stopped b */
const xStop=(s,t,b)=>{if(b<=0)return;if(t.ft>2)xPay(s,t,b);else t.fs=(t.fs||0)+b*PERKS.W_FOREMAN.n};
/* HAGGLER: n stopped are paid for, one credit for every so many of the fight, up to its limit. fk.hag = how many so far */
function xPay(s,t,n){const P=PERKS.HAGGLE,was=paid(s);s.fk.hag=Math.min(P.n*P.most,(s.fk.hag||0)+n);const d=paid(s)-was;if(d>0){s.cred+=d;t.pd=(t.pd||0)+d}}
const paid=s=>Math.floor((s.fk.hag||0)/PERKS.HAGGLE.n);
/* a status thrown at a wedge that stops them: stored, or paid for */
const xCatch=(s,t,n)=>{if(t.ft===2)t.fs=(t.fs||0)+n;else xPay(s,t,n)};
/* who acted, and whom they touched: what SHRAPNEL goes off at */
function xNote(s,i,own,fx){if(own!=="C")return;s.ac[i]=1;for(const f of fx)if(f.j!==i)s.hu[f.j]=1}
/* SEND IT begins and ends */
function xBegin(s){s.jq=[];s.ac={};s.hu={};if(s.pk.W_COUNTER)s.h0=s.w.map(w=>w.o==="P"&&w.hp<w.max?1:0)}
function xAfter(s,ev){
  /* STATIC BURST: the JAM that made a wedge skip goes on to the next corp wedge clockwise, once: there it is a plain JAM */
  if(s.tl==="STATIC")for(const i of s.jq)for(let k=1;k<N;k++){const u=s.w[mod(i+k)];if(u.o!=="C"||u.sl||xShut(s,mod(i+k))||u.res.JAM)continue;const z=u.st.JAM;u.st.JAM=Math.min(CFG.stMax,z+1);break}
  if(s.pk.W_COUNTER)s.w.forEach((w,i)=>{if(w.o==="P"&&s.h0[i]&&!w.fl&&w.hp>=w.max)w.cw=1;else delete w.cw});
  delete s.jq;delete s.ac;delete s.hu;delete s.h0}
/* COUNTERWEIGHT: who was healed to full acts once before you play, a plain action as with QUICK DRAW */
function xFirstActs(s){if(!s.pk.W_COUNTER||s.outcome)return;for(let i=0;i<N;i++){const w=s.w[i];if(!w.cw)continue;delete w.cw;if(w.o!=="P"||s.outcome||w.sl>0)continue;const sv=w.b;w.b=[];const I=info(s,i);w.b=sv;if(!I.acts&&!w.st.JAM)continue;if(w.st.JAM>0)w.st.JAM--;else doAct(s,i,I,[],false,0);s.q=[];for(const t of s.w)if(t.o==="P")t.fl=false;settle(s)}}
/* EXPOSED LINES: what was just put on counts double where another debuff is already */
const xMore=(s,t,k,n,src)=>s.pk.W_LINES&&src.o==="P"&&t.o==="C"&&Object.keys(STATUSES).some(q=>q!==k&&!STATUSES[q].helps&&t.st[q]>0)?n*PERKS.W_LINES.n:n;
/* ---- end of the talents ---- */
