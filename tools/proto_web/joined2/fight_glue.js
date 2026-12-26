/* ===== joined2: the fight page inside the joined game. Added by make_net.js after the drawing code of four_wedge.html. env: FW, document, window, state() the fight, about() {step, cs, cls, deck, perks}, move(id) plays it in the game and returns why not or "", last() what the last SEND IT did, canUndo(). ===== */
let S=null,sel=-1,hov=-1,anim=null,fast=false,timer=null,selA="",hello=false;
const pull=()=>{S=env.state()};
/** A card face for the screens beside the fight: a reward, a shop, a deck. */
function face(k,n,attr,note){const s0=S;S=null;let h=cardHtml(k,n,{a:attr||"",on:false});S=s0;h=h.replace(/ · \d+<\/span><\/button>$/,"</span></button>");return note?h.replace("</button>",`<span class="note">${note}</span></button>`):h}
/** What an enemy's own rule shows on the wheel (FW.look): shaded wedges, links, words at the rim, and, the first time it is met, the rule large in the middle until the first card or key. */
function ruleSvg(V,rot,settled,fc,quiet){const L=settled?FW.look(V,fc):null;let h="";const col=c=>c==="ink"?"#dfe9f5":`var(--${c})`;
  if(L){for(const [i,c] of L.shade){const a=angOf(i,rot);h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="${col(c)}" opacity="${c==="ink"?.5:.2}" pointer-events="none"/>`}
    for(const [i,j] of L.links){const a=angOf(i,rot),b=angOf(j,rot),[x0,y0]=pol(R0-2,a),[x1,y1]=pol(R0-2,b);const d=((b-a)%360+540)%360-180,[mx,my]=pol(Math.abs(d)>170?86:40,a+d/2);h+=`<path d="M${x0},${y0} Q${mx},${my} ${x1},${y1}" fill="none" stroke="var(--mark)" stroke-width="3" stroke-dasharray="2 5" opacity=".7" pointer-events="none"/>`}
    const at={};for(const [i,t,c,s] of L.marks){const n=at[i]=(at[i]||0)+1,a=angOf(i,rot),needle=FW.needles(V).includes(FW.mod(i+Math.round(rot))),w=t.length*7.4+8,b=a+(needle?(w>60?13:10)*(Math.sin(a*Math.PI/90)>.1?-1:1):0),cs=Math.abs(Math.cos(b*Math.PI/180)),sn=Math.sqrt(1-cs*cs);let [x,y]=pol(R1+34+cs*w/2+sn*8+(n-1)*(cs*(w+3)+sn*20),b);x=Math.max(w/2+2,Math.min(718-w/2,x));h+=chip(x,y,t,col(c),s)}}
  if(hello&&!V.outcome&&quiet){const E=FW.ENEMIES[V.eid],l=[""];for(const w of E.say.split(" "))if((l[l.length-1]+" "+w).length>40)l.push(w);else l[l.length-1]=(l[l.length-1]+" "+w).trim();const y=C-40-l.length*15,H=74+l.length*30;
    h+=`<g id="hello" pointer-events="none"><rect x="${C-250}" y="${y}" width="500" height="${H}" rx="6" fill="#0a0e14" fill-opacity=".96" stroke="var(--corp)" stroke-width="3"/><text x="${C}" y="${y+38}" text-anchor="middle" font-size="26" font-weight="800" fill="var(--corp)">${E.nm}</text>${l.map((t,n)=>`<text x="${C}" y="${y+72+n*28}" text-anchor="middle" font-size="21" font-weight="600" fill="var(--ink)">${t}</text>`).join("")}</g>`}
  return h}
/** The rule in one line, and how it stands now. */
function ruleHtml(){const E=FW.ENEMIES[S.eid],L=FW.look(S,S.outcome?null:FW.preview(S).after);return `<div id="rule" style="color:var(--ink);font-size:15px;line-height:1.35;margin:4px 0">${E.say}</div>${L?L.hub.map(t=>`<div style="color:var(--mark);font:700 13px var(--mono);line-height:1.5">${t}</div>`).join(""):""}${E.tier==="BOSS"?`<div style="color:var(--${S.turn>=FW.LATE.from?"bad":"dim"});font-size:13px">From turn ${FW.LATE.from} on every turn costs ${FW.LATE.cost} health.</div>`:""}`}
/** What a boss of the corp HQ can do, and what a won tier 3 netrun took from it. */
function abilitiesHtml(){const B=FW.BOSS[S.eid];if(!B||!S.x)return"";return `<h2>PHASE ${S.x.ph} OF 3</h2>`+B.abilities.map((a,i)=>{const off=S.x.off>>i&1,up=S.x.of&&!off&&!(S.x.on>>i&1);return `<div class="row"><b style="color:${off||up?"var(--dim)":"var(--bad)"}">${B.names[a]}</b><span>${off?"OFF · site held":up?"LIFTED":"ON"}</span></div><span style="color:var(--dim);font-size:12px">${B.lines[a]}</span>`}).join("")}
function drawHand(){$("hand").innerHTML=!S.outcome&&!anim?S.hand.map((k,n)=>cardHtml(k,n)).join(""):""}
function drawBar(){const busy=!!anim,A=env.about(),won=S.outcome==="win";
  $("bar").innerHTML=S.outcome&&!busy?`<span id="over" style="color:${won?"var(--good)":"var(--bad)"}">${won?"WHEEL TAKEN":A.cs+" IS LOST"} · turn ${S.turn}</span><button class="b go" data-a="end">GO ON (SPACE)</button>`
    :`<button class="b" data-a="undo" ${env.canUndo()&&!busy?"":"disabled"}>UNDO (Z)</button><button class="b go" data-a="end">${busy?"SKIP":"SEND IT"} (SPACE)</button>${Object.keys(S.as).filter(c=>S.as[c]>0).map(c=>`<button class="b${selA===c?" on":""}" data-as="${c}" title="${FW.ASSIST[c].line}">${c} HELPS${S.as[c]>1?" ×"+S.as[c]:""}</button>`).join("")}${FW.canDeal(S)&&!busy?`<button class="b" data-a="deal" title="${FW.ENEMIES[S.eid].say}">${FW.offerSay(S)}</button>`:""}<button class="b${fast?" on":""}" data-a="fast">FAST</button><span style="color:var(--dim);font:400 12px var(--mono)">draw ${S.draw.length} · discard ${S.discard.length}</span>`}
const mono=(l,none)=>`<span style="color:${l.length?"var(--ink)":"var(--dim)"};font:400 12px var(--mono);line-height:1.5">${l.length?l.join(" · "):none}</span>`;
const count=l=>{const c={};for(const k of l)c[k]=(c[k]||0)+1;return Object.keys(c).sort().map(k=>`<span title="${(CARDTXT[k]||"").replace(/"/g,"&quot;")}">${FW.cname(k)}${c[k]>1?" ×"+c[k]:""}</span>`)};
function drawSide(){const E=FW.ENEMIES[S.eid],A=env.about(),pw=Object.keys(S.pw),pk=Object.keys(S.pk).filter(k=>FW.PERKS[k]),chip=(c,t,s)=>`<div class="row"><i class="sw${c==="h"?" h":""}" ${c==="h"?"":`style="background:${c}"`}>${t}</i><span>${s}</span></div>`;
  $("side").innerHTML=`<h2>${A.step}</h2><h1>${E.nm}</h1>${ruleHtml()}${S.bz?bossHtml():abilitiesHtml()}
  <h2>Runner</h2><div class="row"><b style="color:var(--you)">${A.cs}</b><span>${A.cls}</span></div><span style="color:var(--dim);font-size:13px">♥ ${S.integ} of ${A.scale}. A wedge the corp takes costs 1; ▮ are free. At 0 ${A.cs} is lost.</span>
  <h2>Implants, talents</h2>${mono(pk.map(k=>`<span title="${FW.PERKS[k].line.replace(/"/g,"&quot;")}">${FW.PERKS[k].nm}</span>`),"none")}<h2>Powers in play</h2>${mono(pw.map(FW.cname),"none")}<h2>Deck ${A.deck.length}</h2>${mono(count(A.deck),"empty")}`;
  $("legend").innerHTML=`<h2>Wedges</h2>${[["ATTACK","1 damage to the next enemy on each side"],["DEFEND","1 block to the next ally on each side"],["HEAL","heals the next ally on each side 1"],["STATUS","nothing until it holds a status"]].map(r=>`<div class="row">${ico(r[0],20,"var(--ink)")}<span><b style="color:var(--ink)">${r[0]}</b> ${r[1]}</span></div>`).join("")}
  <h2>Needles</h2><div class="row"><b style="color:var(--you)">×2</b><span>your wedge acts twice</span></div><div class="row"><b style="color:var(--bad)">THREAT</b><span>twice, and adds ${E.sig}</span></div>
  <h2>On a wedge</h2>${chip("h","▮","blue helps it")}${chip("var(--virus)","V","damage each turn, −1")}${chip("var(--jam)","J","skips actions")}${chip("var(--mark)","M","hits on it +2")}${chip("var(--jam)","W","its actions −1")}${chip("var(--drain)","T","its heals hurt")}${chip("var(--mark)","E","takes +1")}${chip("var(--virus)","C","gains no block")}
  <h2>Order</h2><span style="color:var(--dim);font-size:13px">Yours, theirs, then the wheel turns.</span><h2>Keys</h2>${mono(["1-9 card","Q-] wedge","Space send","Z undo","Esc cancel"],"")}`}
function done8(){hello=false;pull();sel=-1;full()}
function assistDo(c,i){if(anim||!FW.canAssist(S,c,i))return;selA="";env.move("assist:"+c+"@"+i);done8()}
function playCard(h,i){if(anim||!FW.canPlay(S,h,i))return;env.move("play:"+h+(i<0?"":"@"+i));done8()}
function endTurn(){if(!S)return;if(hello){hello=false;render();return}if(anim){finish();return}if(S.outcome){env.move("continue");return}const pre=FW.clone(S),sp=S.anchor?0:FW.spinOf(S);if(env.move("end"))return;const r=env.last();pull();sel=-1;hov=-1;selA="";
  if(fast||!r||!r.ev.length||!r.ev[0].snap){full();return}anim={pre,ev:r.ev,k:0,sp,txt:""};step()}
/* input */
$("wheel").addEventListener("mousemove",e=>{if(anim||!S)return;const t=e.target.closest("[data-i]");const i=t?+t.dataset.i:-1;if(i!==hov){hov=i;render()}});
$("wheel").addEventListener("mouseleave",()=>{if(hov>=0&&!anim){hov=-1;render()}});
$("wheel").addEventListener("click",e=>{if(hello){hello=false;render();return}if(anim){finish();return}const t=e.target.closest("[data-i]");if(t&&selA){assistDo(selA,+t.dataset.i);return}if(t&&sel>=0)playCard(sel,+t.dataset.i)});
$("hand").addEventListener("click",e=>{const b=e.target.closest("[data-h]");if(b)cardKey(+b.dataset.h)});
$("bar").addEventListener("click",e=>{const x=e.target.closest("[data-as]");if(x){hello=false;selA=selA===x.dataset.as?"":x.dataset.as;sel=-1;render();return}const b=e.target.closest("[data-a]");if(b)action(b.dataset.a)});
function action(a){if(a==="end")endTurn();else if(a==="undo"){if(!anim&&env.canUndo()){env.move("undo");done8()}}else if(a==="fast"){fast=!fast;render()}else if(a==="deal"&&!anim){env.move("deal");done8()}}
/** A key in a fight. */
function key(e){const k=e.key.toUpperCase();if(k===" "||k==="ENTER"){e.preventDefault();endTurn();return}if(k==="Z"){action("undo");return}if(k==="ESCAPE"){sel=-1;selA="";render();return}if(anim)return;if(k>="1"&&k<="9"){cardKey(+k-1);return}
  const n=KEYS.indexOf(k);if(n>=0){const ks=pkeys(),i=Object.keys(ks).map(Number).find(j=>ks[j]===k);if(i==null)return;if(sel>=0)playCard(sel,i);else{hov=hov===i?-1:i;render()}}}
return{
  /** Puts the fight of the game on the page. */
  show(){stop();sel=-1;hov=-1;selA="";pull();if(S){hello=!!env.about().first&&S.turn===1&&!S.outcome&&!S.tk.plays;full()}},
  leave(){stop();S=null},key,face,cardText:k=>CARDTXT[k]||"",select:h=>{sel=h;render()},hover:i=>{hov=i;render()},end:endTurn,play:playCard,assist:assistDo,fast:v=>{fast=!!v},busy:()=>!!anim,state:()=>S};
