/* ===== joined2: the fight page inside the joined game. Added by make_net.js after the drawing code of four_wedge.html. env: FW, document, window, state() the fight, about() {step, cs, cls, deck, perks}, move(id) plays it in the game and returns why not or "", last() what the last SEND IT did, canUndo(). ===== */
let S=null,sel=-1,hov=-1,anim=null,fast=false,timer=null,selA="";
const pull=()=>{S=env.state()};
/** A card face for the screens beside the fight: a reward, a shop, a deck. */
function face(k,n,attr,note){const s0=S;S=null;let h=cardHtml(k,n,{a:attr||"",on:false});S=s0;h=h.replace(/ · \d+<\/span><\/button>$/,"</span></button>");return note?h.replace("</button>",`<span class="note">${note}</span></button>`):h}
function drawHand(){$("hand").innerHTML=!S.outcome&&!anim?S.hand.map((k,n)=>cardHtml(k,n)).join(""):""}
function drawBar(){const busy=!!anim,A=env.about(),won=S.outcome==="win";
  $("bar").innerHTML=S.outcome&&!busy?`<span id="over" style="color:${won?"var(--good)":"var(--bad)"}">${won?"WHEEL TAKEN":A.cs+" IS LOST"} · turn ${S.turn}</span><button class="b go" data-a="end">GO ON (SPACE)</button>`
    :`<button class="b" data-a="undo" ${env.canUndo()&&!busy?"":"disabled"}>UNDO (Z)</button><button class="b go" data-a="end">${busy?"SKIP":"SEND IT"} (SPACE)</button>${Object.keys(S.as).filter(c=>S.as[c]>0).map(c=>`<button class="b${selA===c?" on":""}" data-as="${c}" title="${FW.ASSIST[c].line}">${c} HELPS${S.as[c]>1?" ×"+S.as[c]:""}</button>`).join("")}<button class="b${fast?" on":""}" data-a="fast">FAST</button><span style="color:var(--dim);font:400 12px var(--mono)">draw ${S.draw.length} · discard ${S.discard.length}</span>`}
const mono=(l,none)=>`<span style="color:${l.length?"var(--ink)":"var(--dim)"};font:400 12px var(--mono);line-height:1.5">${l.length?l.join(" · "):none}</span>`;
const count=l=>{const c={};for(const k of l)c[k]=(c[k]||0)+1;return Object.keys(c).sort().map(k=>`<span title="${(CARDTXT[k]||"").replace(/"/g,"&quot;")}">${FW.cname(k)}${c[k]>1?" ×"+c[k]:""}</span>`)};
const EPW={STERILE:"its HEALs also strip 1 of every status",PREDATOR:"its THREAT ATTACK aims at your wedge with the most buffs",BULKHEAD:"a broken corp wedge gives 1 block to the corp wedge on each side"};
function drawSide(){const E=FW.ENEMIES[S.eid],A=env.about(),pw=Object.keys(S.pw),pk=Object.keys(S.pk).filter(k=>FW.PERKS[k]),chip=(c,t,s)=>`<div class="row"><i class="sw${c==="h"?" h":""}" ${c==="h"?"":`style="background:${c}"`}>${t}</i><span>${s}</span></div>`;
  $("side").innerHTML=`<h2>${A.step}</h2><h1>${E.nm}</h1>${E.pw?`<div class="row"><b style="color:var(--bad)">${E.pw}</b><span>${EPW[E.pw]||""}</span></div>`:""}${S.bz?bossHtml():""}
  <h2>Runner</h2><div class="row"><b style="color:var(--you)">${A.cs}</b><span>${A.cls}</span></div><span style="color:var(--dim);font-size:13px">♥ ${S.integ} of ${A.scale}. A wedge the corp takes costs 1; ▮ are free. At 0 ${A.cs} is lost.</span>
  <h2>Implants, talents</h2>${mono(pk.map(k=>`<span title="${FW.PERKS[k].line.replace(/"/g,"&quot;")}">${FW.PERKS[k].nm}</span>`),"none")}<h2>Powers in play</h2>${mono(pw.map(FW.cname),"none")}<h2>Deck ${A.deck.length}</h2>${mono(count(A.deck),"empty")}`;
  $("legend").innerHTML=`<h2>Wedges</h2>${[["ATTACK","1 damage to the next enemy on each side"],["DEFEND","1 block to the next ally on each side"],["HEAL","heals the next ally on each side 1"],["STATUS","nothing until it holds a status"]].map(r=>`<div class="row">${ico(r[0],20,"var(--ink)")}<span><b style="color:var(--ink)">${r[0]}</b> ${r[1]}</span></div>`).join("")}
  <h2>Needles</h2><div class="row"><b style="color:var(--you)">×2</b><span>your wedge acts twice</span></div><div class="row"><b style="color:var(--bad)">THREAT</b><span>twice, and adds ${E.sig}</span></div>
  <h2>On a wedge</h2>${chip("h","▮","blue helps it")}${chip("var(--virus)","V","damage each turn, −1")}${chip("var(--jam)","J","skips actions")}${chip("var(--mark)","M","hits on it +2")}${chip("var(--jam)","W","its actions −1")}${chip("var(--drain)","T","its heals hurt")}${chip("var(--mark)","E","takes +1")}${chip("var(--virus)","C","gains no block")}
  <h2>Order</h2><span style="color:var(--dim);font-size:13px">Yours, theirs, then the wheel turns.</span><h2>Keys</h2>${mono(["1-9 card","Q-] wedge","Space send","Z undo","Esc cancel"],"")}`}
function done8(){pull();sel=-1;full()}
function assistDo(c,i){if(anim||!FW.canAssist(S,c,i))return;selA="";env.move("assist:"+c+"@"+i);done8()}
function playCard(h,i){if(anim||!FW.canPlay(S,h,i))return;env.move("play:"+h+(i<0?"":"@"+i));done8()}
function endTurn(){if(!S)return;if(anim){finish();return}if(S.outcome){env.move("continue");return}const pre=FW.clone(S),sp=S.anchor?0:FW.spinOf(S);if(env.move("end"))return;const r=env.last();pull();sel=-1;hov=-1;selA="";
  if(fast||!r||!r.ev.length||!r.ev[0].snap){full();return}anim={pre,ev:r.ev,k:0,sp,txt:""};step()}
/* input */
$("wheel").addEventListener("mousemove",e=>{if(anim||!S)return;const t=e.target.closest("[data-i]");const i=t?+t.dataset.i:-1;if(i!==hov){hov=i;render()}});
$("wheel").addEventListener("mouseleave",()=>{if(hov>=0&&!anim){hov=-1;render()}});
$("wheel").addEventListener("click",e=>{if(anim){finish();return}const t=e.target.closest("[data-i]");if(t&&selA){assistDo(selA,+t.dataset.i);return}if(t&&sel>=0)playCard(sel,+t.dataset.i)});
$("hand").addEventListener("click",e=>{const b=e.target.closest("[data-h]");if(b)cardKey(+b.dataset.h)});
$("bar").addEventListener("click",e=>{const x=e.target.closest("[data-as]");if(x){selA=selA===x.dataset.as?"":x.dataset.as;sel=-1;render();return}const b=e.target.closest("[data-a]");if(b)action(b.dataset.a)});
function action(a){if(a==="end")endTurn();else if(a==="undo"){if(!anim&&env.canUndo()){env.move("undo");done8()}}else if(a==="fast"){fast=!fast;render()}}
/** A key in a fight. */
function key(e){const k=e.key.toUpperCase();if(k===" "||k==="ENTER"){e.preventDefault();endTurn();return}if(k==="Z"){action("undo");return}if(k==="ESCAPE"){sel=-1;selA="";render();return}if(anim)return;if(k>="1"&&k<="9"){cardKey(+k-1);return}
  const n=KEYS.indexOf(k);if(n>=0){const ks=pkeys(),i=Object.keys(ks).map(Number).find(j=>ks[j]===k);if(i==null)return;if(sel>=0)playCard(sel,i);else{hov=hov===i?-1:i;render()}}}
return{
  /** Puts the fight of the game on the page. */
  show(){stop();sel=-1;hov=-1;selA="";pull();if(S)full()},
  leave(){stop();S=null},key,face,cardText:k=>CARDTXT[k]||"",select:h=>{sel=h;render()},hover:i=>{hov=i;render()},end:endTurn,play:playCard,assist:assistDo,fast:v=>{fast=!!v},busy:()=>!!anim,state:()=>S};
