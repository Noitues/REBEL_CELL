/* Made by make_net.js from the page part of four_wedge.html of 1b797efda and fight_glue.js. Do not edit. */
self.FightPage = { css: "\n/* layout: legend rail | wheel (the whole fight) | hand under the wheel; one dark look by choice (a game screen) */\n:host{color-scheme:dark;\n  --bg:#0a0e14;--panel:#111924;--line:#223044;--ink:#e9eff6;--dim:#8494a8;\n  --you:#ffb433;--corp:#35d6ee;--virus:#9be22e;--jam:#b594ff;--mark:#ff8a4a;--drain:#4fd1b0;--block:#9cc0ff;--good:#5fe08a;--bad:#ff5fa2;\n  --disp:\"Oxanium\",\"Segoe UI\",system-ui,sans-serif;--mono:\"IBM Plex Mono\",ui-monospace,Consolas,monospace}\n.body{height:100%}\n[hidden]{display:none!important}\n.body{background:var(--bg);color:var(--ink);font-family:var(--disp);font-size:15px;\n  padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));padding-block:10px}\n#app{display:grid;grid-template-columns:230px minmax(0,1fr) 230px;gap:14px;max-width:1280px;margin:0 auto;align-items:start}\n@media(max-width:980px){#app{grid-template-columns:minmax(0,1fr)}}\n.panel{background:var(--panel);border:1px solid var(--line);padding:10px 12px;display:flex;flex-direction:column;gap:8px}\nh1{font-size:19px;font-weight:800;letter-spacing:.06em;margin:0}\nh2{font-size:11px;font-weight:600;letter-spacing:.16em;color:var(--dim);margin:6px 0 0;text-transform:uppercase}\n.row{display:flex;gap:8px;align-items:center;min-width:0}\n.row b{font-weight:600}.row span{color:var(--dim);font-size:13px;min-width:0}\n.sw{display:inline-block;width:20px;text-align:center;font:600 12px var(--mono);border-radius:3px;color:#0a0e14;flex:none;font-style:normal}\n.sw.h{background:none;color:var(--block);outline:1.5px solid var(--block);outline-offset:-1.5px}\n#mid{display:flex;flex-direction:column;gap:8px;min-width:0}\n#wheel{width:100%;max-width:min(720px,calc(100vh - 245px));min-width:min(100%,420px);aspect-ratio:1;margin:0 auto;display:block;user-select:none}\n#tip{min-height:22px;text-align:center;color:var(--ink);font-size:14px}\n#guide{text-align:center;font-weight:800;font-size:20px;letter-spacing:.04em;color:var(--good);min-height:0;cursor:pointer}\n#guide:empty{display:none}\n#guide small{display:block;font:400 12px var(--mono);color:var(--dim);letter-spacing:.08em}\n.gpoint{outline:3px solid var(--good);outline-offset:3px;filter:drop-shadow(0 0 8px var(--good))}\n#tip i{color:var(--dim);font-style:normal}\n#hand{display:flex;gap:8px;justify-content:center;flex-wrap:wrap}\n.card{width:148px;background:#0e151f;border:1px solid var(--line);color:var(--ink);font-family:var(--disp);padding:7px 8px;text-align:left;cursor:pointer;display:flex;flex-direction:column;gap:5px;position:relative}\n.card:hover{border-color:var(--you)}.card.sel{border-color:var(--you);box-shadow:0 0 0 2px var(--you);transform:translateY(-6px)}\n.card.no{opacity:.45;cursor:not-allowed}\n.card:focus-visible,button:focus-visible{outline:2px solid var(--ink);outline-offset:2px}\n.card .nm{font-weight:800;letter-spacing:.04em;font-size:14px;padding-right:26px}\n.card .cost{position:absolute;top:6px;right:7px;font:600 12px var(--mono);color:var(--you)}\n.card .key{font:400 10px var(--mono);color:var(--dim)}\n.card .txt{font:400 11.5px var(--disp);color:var(--ink);white-space:normal;line-height:1.25}\n.fx{display:grid;grid-template-columns:1fr 1fr;gap:3px 4px;font:600 10px var(--mono)}\n.fx div{display:flex;align-items:center;gap:3px;white-space:nowrap}\n.build{width:230px}.build .fam{font:600 12px var(--mono);color:var(--ink)}.build .dk{font:400 11px var(--mono);color:var(--dim);white-space:normal}\n#bar{display:flex;gap:8px;justify-content:center;align-items:center;flex-wrap:wrap}\nbutton.b{background:#0e151f;border:1px solid var(--line);color:var(--ink);font:600 13px var(--disp);letter-spacing:.08em;padding:8px 12px;cursor:pointer}\nbutton.b:hover{border-color:var(--ink)}button.b.go{background:var(--you);color:#0a0e14;border-color:var(--you);font-weight:800;padding:8px 26px;font-size:15px}\nbutton.b.on{border-color:var(--corp);color:var(--corp)}button.b:disabled{opacity:.4;cursor:default}\ninput#seed{width:64px;background:#0e151f;border:1px solid var(--line);color:var(--ink);font:400 13px var(--mono);padding:6px}\n.step{font:600 12px var(--mono);color:var(--dim)}.step.on{color:var(--corp)}.step.ok{color:var(--good)}\n#over{font-size:22px;font-weight:800;letter-spacing:.1em;text-align:center}\nsvg text{font-family:var(--disp)}\n@media(prefers-reduced-motion:reduce){.card.sel{transform:none}}\n",
 run: function (env) {
"use strict";const FW=env.FW,document=env.document,window=env.window;const $=id=>document.getElementById(id);
const COL={P:"var(--you)",C:"var(--corp)",VIRUS:"var(--virus)",JAM:"var(--jam)",MARK:"var(--mark)",WEAKENED:"var(--jam)",TOXIN:"var(--drain)",EXPOSED:"var(--mark)",CORRODE:"var(--virus)"};
const SHORT={AMP:"AMP",RANGE:"RNG",ALL:"ALL",OVERCLOCK:"x2",VIRUS:"VIR",JAM:"JAM",MARK:"MRK",DELAY:"DLY",REFLECT:"RFL",CASCADE:"CSC",BOMB:"BMB",ARMED:"CHG",CORRODE:"COR",THORNS:"THN",FOLLOWUP:"F-UP",COUNTER:"CTR",HOT:"HOT",SALVO:"SLV",BLAST:"BLS",EXECUTE:"EXE",SCRAMBLE:"SCR",AIM:"AIM",LOCKON:"LCK",PROBE:"PRB",SURGE:"+1",DRAIN:"DRN",TURRET:"TUR",MEDIC:"MED",WALLMODE:"WAL",SIGMODE:"SIG",OVERDRAW:"OVD",RAMPAGE:"RMP",WEAKENED:"WKN",TOXIN:"TOX",EXPOSED:"EXP",EXPLOIT:"XPL"};
const KEYS=["Q","W","E","R","T","Y","U","I","O","P","[","]"];
const ICON={ATTACK:"M0,-12 L9,3 L3,1 L3,12 L-3,12 L-3,1 L-9,3 Z",DEFEND:"M0,-12 L10,-8 L10,1 C10,7 5,10 0,13 C-5,10 -10,7 -10,1 L-10,-8 Z",
  NULL:"M0,-12 A12,12 0 1 1 -0.01,-12 Z M0,-8.5 A8.5,8.5 0 1 0 0.01,-8.5 Z M-7.4,5.6 L5.6,-7.4 L7.4,-5.6 L-5.6,7.4 Z",
  HEAL:"M-3.5,-11 h7 v7.5 h7.5 v7 h-7.5 v7.5 h-7 v-7.5 h-7.5 v-7 h7.5 Z",STATUS:"M0,-12 L12,0 L0,12 L-12,0 Z M0,-5 L5,0 L0,5 L-5,0 Z"};
const ico=(t,sz,col)=>`<svg width="${sz}" height="${sz}" viewBox="-14 -14 28 28" aria-hidden="true"><path d="${ICON[t]}" fill="${col}" fill-rule="evenodd"/></svg>`;
/* card faces: four cells (ATTACK, DEFEND, HEAL, STATUS) or one line */
const CARDFX={AMP:["+1","+1","+1","+1"],RANGE:["2/side","2/side","2/side","2/side"],ALL:["all foes","all yours","all yours","all foes"],
  VIRUS:["add","immune","cleanse","double"],JAM:["add","immune","cleanse","double"],MARK:["add","immune","cleanse","double"],
  WEAKENED:["add","immune","cleanse","double"],TOXIN:["add","immune","cleanse","double"],EXPOSED:["add","immune","cleanse","double"],CORRODE:["add","immune","cleanse","double"],EXPLOIT:["+1/status","+1/status","+1/status","+1/status"],
  DELAY:["+late","+late","+late","+late"],REFLECT:["+its block","returns","→block","bounce"],CASCADE:["overkill","pass on","pass on","pass on"],
AIM:["threats","pointed","pointed","threats"],PROBE:["draw/hit","draw 1","draw 1","see spin"],
  FOLLOWUP:["wounded","has block","still hurt","same status"],DRAIN:["heals itself","block heals","damages foes","moves statuses"],TURRET:["·","→ ATTACK","→ ATTACK","→ ATTACK"],MEDIC:["heal now, → HEAL","heal now, → HEAL","·","heal now, → HEAL"],
  WALLMODE:["→ DEFEND","·","→ DEFEND","→ DEFEND"],SIGMODE:["→ STATUS","→ STATUS","→ STATUS","·"]};
const CARDTXT={OVERCLOCK:"The wedge acts once more.",DELAY:"Acts again after the corp.",REFLECT:"Defense that hits back.",CASCADE:"+1, and what a target does not need moves to the next one.",
  BOMB:"Sits out now and is CHARGED: next turn it counts double.",CORRODE:"A wedge gains no block. Fades by 1 each turn.",THORNS:"DEFEND only. Allies it guards get THORNS 1: a wedge that hits them takes 1. Fades by 1 each turn.",FOLLOWUP:"If the target already has it, the action repeats once.",COUNTER:"DEFEND only. A corp wedge that hits a guarded ally gets 1 jam.",
  PAYLOAD:"All virus on corp wedges ticks now.",DETONATE:"Your wedges holding DELAY act now.",BATTERY:"+1 energy.",BOOTSTRAP:"Draw 2.",FORTIFY:"3 block on one wedge. Holds through their turn.",
  INCUBATE:"Virus on corp wedges does not fade.",CARRIER:"A corp wedge that breaks passes its virus to its neighbors.",DEADLINE:"Late actions +1.",BULWARK:"Your block no longer clears.",
  BREACH:"Wedges you take act at once.",SPOILS:"+1 energy next turn per wedge you take.",AMPLIFIER:"Statuses you apply are +1.",HARDWIRE:"Buffs on one wedge are not used up.",
  ALL:"Reaches its whole side.",HOT:"If the wedge acts more than once this turn (needle, OVERCLOCK, DELAY): 2nd action +2, 3rd +3, 4th +4.",MOMENTUM:"FOLLOW-UP gives two more actions instead of one.",PILL:"Throws the pill out. Still in your hand at SEND IT: the marked wedge is weakened by 2.",TURNAWAY:"The patient coming to this wedge now does not land, and the corp HQ loses 5. Nobody lands: twice that. You always draw one.",FORM:"Paperwork. It does nothing but take a place in your hand.",MUTA:"Any wedge, yours or theirs, is an ATTACK for the rest of the fight. Used up.",MUTT:"Any wedge, yours or theirs, is a STATUS for the rest of the fight. Used up.",MUTC:"Any wedge, yours or theirs, is a HEAL for the rest of the fight. Used up.",MUTG:"Any wedge, yours or theirs, is a DEFEND for the rest of the fight. Used up.",SPIKE:"2 damage to a corp wedge now.",SALVO:"One more action per other buff on the wedge.",FIRENOW:"One of your wedges does its base action now.",BELT:"The first OVERCLOCK each turn costs 0.",
  BLAST:"+1 for each wedge it reaches beyond the first (max +3). Loves RANGE.",FIRESTORM:"1 damage to every corp wedge now.",WIDEBAND:"All your wedges reach 1 farther.",
  KILLLIST:"The first hit each turn does not use up a mark.",PAINT:"2 marks on a corp wedge now.",EXECUTE:"Take a corp wedge that has less than 3 health. Block does not stop it.",
  BLACKOUT:"A THREAT wedge loses one action.",SCRAMBLE:"A corp wedge's jam also lands on the corp wedge on each side of it.",SHORTCIRCUIT:"A jammed wedge takes +1.",
  AIM:"Reaches the wedges under the needles instead of its neighbors.",NUDGE:"Pick a wedge one step from a needle: the wheel turns it under.",LOCKON:"Counts as under a needle.",FOCUS:"Under a needle your wedges act three times.",ANCHOR:"The wheel does not turn this turn.",
  PROBE:"Draws cards next turn.",RECYCLE:"The first buff used each turn returns to your hand.",DEEPSCAN:"Dashed blue marks always show where the needles land next turn.",SURGE:"Spends all your energy: +1 per energy.",CAPACITOR:"Unspent energy carries over.",OVERDRIVE:"+2 energy. Gone for the rest of the fight.",
  HAYWIRE:"A corp wedge's next action lands on both its neighbors, either side. On a THREAT: both actions.",PUPPET:"A haywire corp wedge acts once now.",FEEDBACK:"Corp damage to corp wedges is +1.",
  DRAIN:"The action goes to the other side.",TRIAGE:"Heal 3 on one of your wedges.",LIFELINE:"+1 integrity shield for this fight.",
  TURRET:"Any wedge, yours or the corp's, acts as an ATTACK this turn.",MEDIC:"Your wedge heals now and acts as a HEAL this turn. A corp wedge: it acts as a HEAL this turn.",
  WALLMODE:"Any wedge, yours or the corp's, acts as a DEFEND this turn.",SIGMODE:"Any wedge, yours or the corp's, acts as a STATUS this turn.",SOLDER:"Mode cards you play on your own wedges are permanent.",
  OVERDRAW:"The wedge pays 2 of its own health now. Its action is +2.",
  WEAKENED:"A wedge's next n actions are 1 smaller.",TOXIN:"The next n heals on a wedge are damage instead.",EXPOSED:"A wedge takes +1 from everything. Fades by 1 each turn.",
  EXPLOIT:"+1 for each different status on the wedge it lands on.",SIDEEFFECT:"Each status you put on a corp wedge also deals 1 to it.",RAMPAGE:"On an ATTACK: acts again for each wedge it breaks."};
const PICKTIP={B:"pick a marked wedge",W:"pick a wedge of another type, yours or theirs",C:"pick a corp wedge",T:"pick a THREAT wedge",N:"pick a wedge one step from a needle",H:"pick a haywire corp wedge"};
const KCOL={buff:"var(--you)",now:"var(--good)",power:"var(--block)"};
const C=360,R1=262,R0=120;
const pol=(r,deg)=>{const a=deg*Math.PI/180;return[C+r*Math.cos(a),C+r*Math.sin(a)]};
const angOf=(i,rot)=>-90+(i+rot)*30;
function sector(a0,a1,r0,r1){const [x0,y0]=pol(r1,a0),[x1,y1]=pol(r1,a1),[x2,y2]=pol(r0,a1),[x3,y3]=pol(r0,a0);
  return `M${x0},${y0} A${r1},${r1} 0 0 1 ${x1},${y1} L${x2},${y2} A${r0},${r0} 0 0 0 ${x3},${y3} Z`}
const pkeys=()=>{const m={};let n=0;S.w.forEach((w,i)=>{if(w.o==="P")m[i]=KEYS[n++]});return m};
const fighting=()=>!!S;
/* the state on screen: the real one, or the real one plus the selected card on the hovered wedge (ghost) */
function viewState(){if(fighting()&&sel>=0&&hov>=0&&S.hand[sel]!=="NUDGE"&&FW.canPlay(S,sel,hov)){/* no ghost for NUDGE: a turned wheel would slide the wedge from under the cursor */const g=FW.clone(S);FW.play(g,sel,hov);return{V:g,ghost:true}}return{V:S,ghost:false}}
/* style 0 = filled (harms the wedge / a buff), 1 = dashed, 2 = hollow (helps the wedge) */
function chip(x,y,txt,col,style){const w=txt.length*7.4+8;return `<g pointer-events="none"><rect x="${x-w/2}" y="${y-9}" width="${w}" height="18" rx="3" fill="${style?"#0a0e14":col}" stroke="${col}" stroke-width="1.5" ${style===1?'stroke-dasharray="3 2"':""}/><text x="${x}" y="${y+4.5}" text-anchor="middle" font-size="12" font-weight="800" fill="${style?col:"#0a0e14"}" style="font-family:var(--mono)">${txt}</text></g>`}
function drawWheel(V,opt){opt=opt||{};const rot=opt.rot!=null?opt.rot:V.rot;const E=FW.ENEMIES[V.eid];let h="";const live=fighting();
  const pv=opt.noFc||V.outcome||!live?null:FW.preview(V);const fc=pv?pv.after:null;const ord=FW.order(V);const keys=pkeys();
  /* exact damage each wedge deals this turn (the threat number at a corp needle) */
  const dealt={};if(pv)for(const e of pv.ev)if(e.k==="act")dealt[e.i]=(dealt[e.i]||0)+e.fx.reduce((a,f)=>a+(f.j!==e.i?f.d||0:0),0);
  const rank={};let np=0,nc=0;for(const i of ord)rank[i]=V.w[i].o==="P"?++np:++nc;
  h+=`<circle cx="${C}" cy="${C}" r="${R1+3}" fill="#070a0f" stroke="#1a2534"/>`;
  V.w.forEach((w,i)=>{const a=angOf(i,rot);const col=COL[w.o];const I=FW.info(V,i);
    const act=opt.actor===i,hit=opt.hits&&opt.hits.includes(i);const can=live&&(selA?FW.canAssist(S,selA,i):sel>=0&&FW.canPlay(S,sel,i));const threat=I.enh&&I.acts>0;
    h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="${w.o==="P"?"#2a1f0a":"#0a2229"}" stroke="${threat&&!can?"var(--bad)":col}" stroke-width="${act?5:can?3.5:threat?3.5:hov===i?3:1.6}" ${can?'stroke-dasharray="7 4"':""} data-i="${i}" style="cursor:${can?"pointer":"default"}"/>`;
    /* the core wedge (the operative): a white inner band; its health is the run's integrity */
    if(w.core)h+=`<path d="${sector(a-14.2,a+14.2,R0,R0+9)}" fill="var(--ink)" pointer-events="none"/><path d="${sector(a-13.2,a+13.2,R0+1,R1-1)}" fill="none" stroke="var(--ink)" stroke-width="1.5" stroke-dasharray="2 5" pointer-events="none"/>`;
    if(act)h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="${col}" opacity=".28" pointer-events="none"/>`;
    if(hit)h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="#ffffff" opacity=".2" pointer-events="none"/>`;
    const g=`pointer-events="none"`;
    if(I.t==="NULL")h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="#8f86ad" opacity=".42" pointer-events="none"/>`;
    {const [x,y]=pol(196,a);const nl=I.t==="NULL";h+=`<path ${g} d="${ICON[I.t]}" transform="translate(${x},${y}) scale(1.35)" fill="${nl?"#c9bfe8":I.idle||!I.acts?"none":col}" stroke="${nl?"#c9bfe8":col}" stroke-width="${nl?0:1.2}" fill-rule="evenodd"/>`}
    /* intent: value x times (L = again after the corp) */
    {const [x,y]=pol(238,a);const wv=Math.max(0,I.val-(I.weak?FW.CFG.weakened:0));let t=w.fl?"new":I.bomb?"arming":!I.acts?"zz":I.idle?"·":I.t==="ATTACK"||(I.t==="HEAL"&&I.drain)?String(wv):I.t==="STATUS"?(I.sts.length?"×2"+(I.amp?"+"+I.amp:""):"mirror"):"+"+wv;if(I.acts>1&&!I.idle)t+=" ×"+I.acts;if(I.delay&&I.acts)t+=" +L";
      h+=`<text ${g} x="${x}" y="${y+6}" text-anchor="middle" font-size="${t.length>6?14:18}" font-weight="800" fill="${!I.acts?COL.JAM:threat?"var(--bad)":"var(--ink)"}">${t}</text>`}
    {const [x,y]=pol(249,a-10.5);h+=`<text ${g} x="${x}" y="${y+4}" text-anchor="middle" font-size="11" fill="${col}" opacity=".85" style="font-family:var(--mono)">${rank[i]}</text>`}
    if(w.o==="P"){const [x,y]=pol(249,a+10.5);h+=`<text ${g} x="${x}" y="${y+4}" text-anchor="middle" font-size="11" fill="var(--dim)" style="font-family:var(--mono)">${keys[i]}</text>`}
    /* health, with the forecast (a flip shows the new owner's color) */
    {const [x,y]=pol(160,a);let f="";if(fc){const n=fc.w[i];if(n.o!==w.o)f=`<tspan font-size="15" font-weight="800" fill="${COL[n.o]}"> ›⇄</tspan>`;else if(n.hp!==w.hp)f=`<tspan font-size="15" fill="${(n.hp<w.hp)===(w.o==="P")?"var(--bad)":"var(--good)"}"> ›${n.hp}</tspan>`}
      h+=`<text ${g} x="${x}" y="${y+7}" text-anchor="middle" font-size="22" font-weight="800" fill="var(--ink)">${w.core?"♥":""}${w.hp}${f}</text>`}
    /* inner chips: hollow blue helps this wedge, filled harms it */
    {const cs=[];if(w.blk>0)cs.push(["▮"+w.blk,"var(--block)",2]);if(w.rf)cs.push(["RFL","var(--block)",2]);if(w.dr)cs.push(["DRN","var(--block)",2]);if(w.cm)cs.push(["CTR","var(--block)",2]);if(w.mir)cs.push(["MIR","var(--block)",2]);if(w.st.THORNS>0)cs.push(["TH"+w.st.THORNS,"var(--block)",2]);
      for(const k of FW.STAT)if(w.res[k])cs.push(["no"+k[0],"var(--block)",2]);
      for(const k of FW.STAT)if(w.st[k]>0)cs.push([k[0]+w.st[k],COL[k],0]);
      if(w.st.HAYWIRE>0)cs.push(["HY"+w.st.HAYWIRE,"var(--good)",0]);if(w.sd)cs.push([{2:"MED",3:"TUR",4:"SIG"}[w.sd]||"SD","var(--good)",0]);
      cs.forEach((c,n)=>{const [x,y]=pol(134,a+(n-(cs.length-1)/2)*11.5);h+=chip(x,y,c[0],c[1],c[2])})}
    /* buffs on the rim (corp needle = its signature, dashed; HW = hardwired) */
    {const bs=w.b.map(k=>[SHORT[k],FW.CARDS[k]&&FW.CARDS[k].st?COL[k]:col,0]);if(I.enh)bs.push([SHORT[E.sig],COL[E.sig],1]);if(w.hw)bs.push(["HW","var(--block)",2]);
      bs.forEach((b,n)=>{const [x,y]=pol(R1+15,a+(n-(bs.length-1)/2)*8.6);h+=chip(x,y,b[0],b[1],b[2])})}
  });
  /* reach arcs: who each wedge touches this turn (TARGET ALL: a ring instead of 6 arcs) */
  V.w.forEach((w,i)=>{const I=FW.info(V,i);if(I.idle||!I.acts)return;const tg=I.tg.filter(j=>j!==i);if(!tg.length)return;
    const on=hov===i||opt.actor===i;if(!I.ofs&&!on&&hov>=0)return;const a=angOf(i,rot);const [x0,y0]=pol(R0-4,a);const op=on?1:hov>=0?.15:.6;
    if(I.all){h+=`<circle cx="${C}" cy="${C}" r="${R0-10-(w.o==="P"?0:7)}" fill="none" stroke="${COL[w.o]}" stroke-width="${on?4:2.4}" opacity="${op}" ${I.ofs?"":'stroke-dasharray="4 4"'} pointer-events="none"/><circle cx="${x0}" cy="${y0}" r="5" fill="${COL[w.o]}" opacity="${op}" pointer-events="none"/>`;return}
    for(const j of tg){const b=angOf(j,rot);const [x1,y1]=pol(R0-4,b);let d=((b-a)%360+540)%360-180;const [mx,my]=pol(Math.max(20,92-Math.abs(d)*.5),a+d/2);
      h+=`<path d="M${x0},${y0} Q${mx},${my} ${x1},${y1}" fill="none" stroke="${COL[w.o]}" stroke-width="${on?4:2.2}" opacity="${op}" ${I.ofs?"":'stroke-dasharray="4 4"'} pointer-events="none"/><circle cx="${x1}" cy="${y1}" r="${on?5.5:4}" fill="${COL[w.o]}" opacity="${on?1:hov>=0?.15:.75}" pointer-events="none"/>`}});
  /* needles: yours = x2, corp = THREAT with the exact damage; where the wheel turns next is NOT shown */
  const settled=Math.abs(rot-Math.round(rot))<.01;
  /* earned knowledge (DEEP SCAN, PROBE on a STATUS wedge): dashed blue marks where the needles land next turn */
  if(settled&&live&&!V.outcome&&(V.show||V.pw.DEEPSCAN)&&!V.anchor){const r=FW.mod(V.rot+FW.spinOf(V));for(const p of FW.needles(V)){const a=angOf(FW.mod(p-r),rot);const [x,y]=pol(R1+31,a),[xa,ya]=pol(R1+52,a-3.4),[xb,yb]=pol(R1+52,a+3.4);
    h+=`<path d="M${x},${y} L${xa},${ya} L${xb},${yb} Z" fill="none" stroke="var(--block)" stroke-width="2.2" stroke-dasharray="4 2"/>`}}
  for(const p of FW.needles(V)){const a=-90+p*30;const i=V.w.findIndex((w,k)=>FW.mod(k+Math.round(rot))===p);const I=settled&&i>=0?FW.info(V,i):null;const corp=I&&V.w[i].o==="C";
    const [x,y]=pol(R1+30,a),[xa,ya]=pol(R1+62,a-4.2),[xb,yb]=pol(R1+62,a+4.2);
    h+=`<path d="M${x},${y} L${xa},${ya} L${xb},${yb} Z" fill="${corp&&I.acts>0?"var(--bad)":"var(--ink)"}"/>`;
    if(I){let [tx,ty]=pol(R1+80,a);tx=Math.max(84,Math.min(636,tx));if(Math.abs(Math.cos(a*Math.PI/180))>.5)ty+=Math.sin(a*Math.PI/180)>0?26:-24;const bot=Math.sin(a*Math.PI/180)>.3;
      if(!corp)h+=`<text x="${tx}" y="${ty+5}" text-anchor="middle" font-size="14" font-weight="800" fill="var(--you)">×2</text>`;
      else{const d=dealt[i]||0;const quiet=!I.acts;h+=`<text x="${tx}" y="${ty+(bot?-2:2)}" text-anchor="middle" font-size="12" font-weight="800" letter-spacing="1" fill="${quiet?"var(--dim)":"var(--bad)"}">${quiet?I.off?"QUIET":"JAMMED":"THREAT"}</text>`;
        if(!quiet)h+=`<text x="${tx}" y="${ty+(bot?-2:2)+15}" text-anchor="middle" font-size="13" font-weight="800" fill="var(--bad)">×2 +${SHORT[E.sig]}${pv&&V.w[i].t==="ATTACK"?" · "+d+" dmg":""}</text>`}}}
  /* GHOST POINTER: a fourth needle that counts only for your wedges (hollow, your color) */
  if(V.pk&&V.pk.I_GHOSTPTR){const p=FW.PERKS.I_GHOSTPTR.n;const a=-90+p*30;const [x,y]=pol(R1+30,a),[xa,ya]=pol(R1+62,a-4.2),[xb,yb]=pol(R1+62,a+4.2);
    h+=`<path d="M${x},${y} L${xa},${ya} L${xb},${yb} Z" fill="none" stroke="var(--you)" stroke-width="2.2" stroke-dasharray="4 2"/>`;
    const i=V.w.findIndex((w,k)=>FW.mod(k+Math.round(rot))===p);if(settled&&i>=0&&V.w[i].o==="P"){const [tx,ty]=pol(R1+80,a);h+=`<text x="${tx}" y="${ty+5}" text-anchor="middle" font-size="14" font-weight="800" fill="var(--you)">×2</text>`}}
  /* hub */
  h+=`<text x="${C}" y="${C-50}" text-anchor="middle" font-size="12" letter-spacing="2" fill="var(--dim)">${E.tier} · TURN ${V.turn}</text>`;
  if(V.mode){const nf=fc?fc.integ:V.integ;h+=`<text x="${C}" y="${C-72}" text-anchor="middle" font-size="13" font-weight="800" fill="var(--ink)">♥ ${V.integ}${nf<V.integ?`<tspan fill="var(--bad)"> ›${nf}</tspan>`:""}${V.mode==="block"?`<tspan fill="var(--block)">  ${"▮".repeat(V.ib)}${"▯".repeat(Math.max(0,FW.CFG.intBlock-V.ib))}</tspan>`:""}</text>`}
  h+=`<text x="${C}" y="${C-27}" text-anchor="middle" font-size="17" font-weight="800" fill="var(--corp)">${E.nm}</text>`;
  if(V.outcome)h+=`<text x="${C}" y="${C+16}" text-anchor="middle" font-size="26" font-weight="800" fill="${V.outcome==="win"?"var(--good)":"var(--bad)"}">${V.outcome==="win"?"WHEEL TAKEN":V.down?"OPERATIVE DOWN":"LOCKED OUT"}</text>`;
  else{const ne=Math.max(FW.CFG.energy,V.en);for(let n=0;n<ne;n++)h+=`<rect x="${C-8-(ne-1)*13+n*26}" y="${C-12}" width="14" height="14" transform="rotate(45 ${C-1-(ne-1)*13+n*26} ${C-5})" fill="${n<V.en?"var(--you)":"none"}" stroke="var(--you)" stroke-width="1.5"/>`;
    h+=`<text x="${C}" y="${C+30}" text-anchor="middle" font-size="13" font-weight="800" fill="var(--ink)"><tspan fill="var(--you)">${FW.owned(V,"P")}</tspan> : <tspan fill="var(--corp)">${FW.owned(V,"C")}</tspan>${FW.poolSay(V,fc)}</text>`;
    if(V.enr>0)h+=`<text x="${C}" y="${C+52}" text-anchor="middle" font-size="12" font-weight="800" fill="var(--bad)">ENRAGE +${V.enr}</text>`;
    /* the next spin is hidden unless a card earned it (PROBE on a STATUS wedge, DEEP SCAN) or ANCHOR holds the wheel */
    if(V.show||V.pw.DEEPSCAN||V.anchor||FW.openWheel(V)){const sp=V.anchor?0:FW.spinOf(V);h+=`<text x="${C}" y="${C+70}" text-anchor="middle" font-size="14" font-weight="800" letter-spacing="1.5" fill="var(--block)">${sp?"NEXT SPIN "+(sp>0?"↻":"↺")+" "+Math.abs(sp):"WHEEL HOLDS"}</text>`}}
  if(V.bz){const WH="#dfe9f5",BR="#7fe3ff";const plan=FW.bossPlan(V,V.bz.ph>=2?3:1);
    V.w.forEach((w,i)=>{const a=angOf(i,rot);
      if(w.sl>0){h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="${WH}" opacity=".45" pointer-events="none"/>`;const [x,y]=pol(R0+34,a);h+=chip(x,y,"SEALED "+w.sl,WH,0)}
      if(w.ch>0){const [x,y]=pol(R0+56,a);h+=chip(x,y,"CHARGE "+w.ch,"var(--bad)",0)}
      plan.forEach((o,q)=>{if(!o.includes(i))return;if(q===0)h+=`<path d="${sector(a-12.6,a+12.6,R0+5,R1-5)}" fill="none" stroke="${WH}" stroke-width="3" stroke-dasharray="10 6" pointer-events="none"/>`;const [x,y]=pol(R1+16,a+(q?q*8-4:-8));h+=chip(x,y,q?"+"+q:"SEAL",WH,q?1:0)})});
    for(const b of FW.bars(V)){const a=-90+b*30-15;const [x0,y0]=pol(R0-10,a),[x1,y1]=pol(R1+26,a);h+=`<line x1="${x0}" y1="${y0}" x2="${x1}" y2="${y1}" stroke="${BR}" stroke-width="6" stroke-linecap="round" pointer-events="none"/>`;const [x,y]=pol(R1+40,a);h+=chip(x,y,"BARRIER",BR,2)}}
  h+=ruleSvg(V,rot,settled,fc,!opt.noFc);$("wheel").innerHTML=h}
function sentence(V,i){const w=V.w[i];const I=FW.info(V,i);const who=w.o==="P"?"Your":"Corp";const E=FW.ENEMIES[V.eid];
  let t=`<b>${who} ${w.t}</b> <i>·</i> `;
  if(w.sl>0)return t+`SEALED for ${w.sl} more turn${w.sl>1?"s":""}: it does nothing and nothing can target or hurt it`;if(V.bz&&V.bz.out.includes(i))t+="<b>outlined: sealed when this turn ends</b> · ";if(w.ch>0)t+=`charged: ${w.ch} damage when SEND IT ends · `;
  if(I.t==="NULL")return t+"<b>NULL this turn</b>: the corp disabled it, it does nothing. A mode card on it ends this.";if(FW.xShut(V,i))t+="<b>"+FW.whyShut(V,i)+": nothing of yours can target or hurt it this turn</b> · ";if(w.o==="P"&&w.sd)t+="<b>the corp changed it to "+I.t+" this turn</b> (a mode card on it ends this) · ";
  if(w.fl)t+="just changed sides: acts from next turn";else if(I.bomb)t+="arming: sits out now, counts double next turn";else if(I.off)t+=FW.idle(V,i);else if(!I.acts)t+="jammed: skips this turn";else if(I.idle)t+="does nothing (needs a status card)";
  else{const st=I.sts.join(" + ");const foes=I.all?"every enemy wedge":I.aim?"the enemy wedges under the needles":(I.reach>1?"the "+I.reach+" nearest enemies on each side":"the nearest enemy on each side");const own=I.all?"every wedge of its side":I.aim?"its allies under the needles":(I.reach>1?"the "+I.reach+" nearest allies on each side":"the nearest ally on each side");
    if(I.t==="ATTACK")t+=`${I.val} damage to ${foes}${st?", adds "+st:""}${I.reflect?", plus the block it holds when it fires":""}${I.cascade?", overkill carries on":""}`;
    if(I.t==="DEFEND")t+=`${I.val} block to ${own}${st?", immune to "+st:""}${I.reflect?", blocked damage goes back":""}${I.counter?", attackers get jammed":""}${I.thorns?", attackers take "+FW.CFG.thorns:""}${I.cascade?", skips allies that have block":""}`;
    if(I.t==="HEAL"&&I.drain)t+=`${I.val} damage to ${foes}, block does not stop it`;else if(I.t==="HEAL")t+=`heals ${I.val} on ${own}${st?", cleanses "+st:""}${I.reflect?", overheal becomes block":""}${I.cascade?", skips full allies":""}`;
    if(I.t==="STATUS")t+=I.sts.length?`doubles ${st} on ${foes}${I.amp?" +"+I.amp:""}${I.cascade?", moves on from wedges that have it":""}`:"mirrors statuses back at the sender";
    if(I.acts>1)t+=`, ${I.acts} times`;if(I.delay)t+=", then once more after the corp";
    if(I.pt)t+=I.enh?` <i>(needle: twice + ${E.sig})</i>`:" <i>(needle: twice)</i>";if(I.hay)t+=" <i>(haywire: lands on both neighbors, either side)</i>";if(I.weak)t+=` <i>(weakened: its next ${I.weak>1?I.weak+" actions are":"action is"} 1 smaller)</i>`;if(I.exploit)t+=" <i>(exploit: +1 per different status on each target)</i>"}
  if(w.st.TOXIN>0)t+=` <i>· toxin: the next ${w.st.TOXIN>1?w.st.TOXIN+" heals":"heal"} on it ${w.st.TOXIN>1?"are":"is"} damage</i>`;if(w.st.EXPOSED>0)t+=" <i>· exposed: takes +1 from everything</i>";if(w.st.CORRODE>0)t+=" <i>· corrode: gains no block</i>";if(w.st.THORNS>0)t+=" <i>· thorns: a wedge that hits it takes "+w.st.THORNS+"</i>";if(w.b.includes("ARMED"))t+=" <i>· charged: counts double</i>";
  return t}
function cardHtml(k,h,attr){const c=FW.CARDS[k];const col=c.st?COL[k]:KCOL[c.k];const no=!attr&&fighting()&&(FW.costOf(S,k)>S.en||!!S.outcome||!!anim);const fx=CARDFX[k];
  return `<button class="card${!attr&&h===sel&&fighting()?" sel":""}${attr&&attr.on?" sel":""}${no?" no":""}" ${attr?attr.a:`data-h="${h}" id="card${h}"`} style="border-top:3px solid ${col}">
    <span class="cost">${k==="SURGE"?"X":(q=>q?"◆".repeat(q):"0")(!attr&&fighting()?FW.costOf(S,k):c.cost)}</span><span class="nm" style="color:${col}">${FW.cname(k)}</span>
    ${CARDTXT[k]?`<span class="txt">${CARDTXT[k]}</span>`:""}
    ${fx?`<span class="fx">${["ATTACK","DEFEND","HEAL","STATUS"].map((t,n)=>`<div>${ico(t,13,"var(--dim)")}${fx[n]}</div>`).join("")}</span>`:""}
    <span class="key">${c.k.toUpperCase()} · ${{C:"common",U:"uncommon",R:"rare",Q:"unique",J:"junk",B:"this fight only"}[c.r]}${c.k!=="buff"&&!c.tg?" · plays at once":""} · ${h+1}</span></button>`}
function bossHtml(){const B=FW.BOSS[FW.ENEMIES[S.eid].boss];const z=S.bz;const left=S.w.filter(w=>w.o==="C").length;
  return `<h2>AUTOCLAVE · phase ${z.ph} of 3</h2><span style="color:var(--dim);font-size:13px">${z.ph===1?"phase 2 at "+B.ph2+" corp wedges left":z.ph===2?"phase 3 at "+B.ph3+" corp wedges left":"final phase"} · ${left} left. A wedge that crosses a BARRIER is cleansed (statuses and block, either side). Outlined wedges are SEALED when the turn ends.</span>`
    +B.abilities.map(a=>`<div class="row"><b style="color:${z.off[a]?"var(--dim)":"var(--bad)"}">${B.names[a]}</b><span>${z.off[a]?"OFF · site held":"ON"}</span></div><span style="color:var(--dim);font-size:12px">${B.lines[a]}</span>`).join("")}
function tip(){let t="";if(!S)t="";else if(anim&&anim.txt)t=anim.txt;else if(selA&&hov<0)t=`<b>${selA} ASSIST</b> <i>· ${FW.ASSIST[selA].line} · pick a wedge</i>`;else{const {V}=viewState();if(sel>=0&&S.hand[sel]==="NUDGE"&&hov>=0&&FW.nudge(S,hov))t=`<b>NUDGE</b> <i>·</i> click: the wheel turns one step ${FW.nudge(S,hov)>0?"↻":"↺"} and this wedge goes under the needle`;else if(hov>=0)t=sentence(V,hov);else if(sel>=0)t=`<b>${FW.cname(S.hand[sel])}</b> <i>· ${PICKTIP[FW.CARDS[S.hand[sel]].tg]||"pick one of your wedges"}</i>`;else if(!S.outcome)t="<i>Pick a card, then one of your wedges. › shows health after SEND IT, ⇄ a wedge that changes sides.</i>"}$("tip").innerHTML=t}
function render(){if(!S)return;if(anim){tip();drawBar();drawHand();return}const {V}=viewState();drawWheel(V);drawHand();drawBar();tip()}
function full(){drawSide();render()}
function stop(){if(timer){clearTimeout(timer);cancelAnimationFrame(timer);timer=null}anim=null}
/* a card with no target plays at once; any other is selected, then a wedge is picked */
function cardKey(h){hello=false;selA="";if(!fighting()||anim||!S.hand[h]||FW.costOf(S,S.hand[h])>S.en)return;if(!FW.needsWedge(S.hand[h])){playCard(h,-1);return}sel=sel===h?-1:h;render()}
function evText(pre,e){if(e.k==="rule")return`<b>${FW.ENEMIES[pre.eid].nm}</b> <i>· its rule, as the turn ends</i>`;if(e.k==="late")return`<b>TOO LATE</b> <i>· from turn ${FW.LATE.from} on every turn costs ${FW.LATE.cost} health</i>`;if(e.k==="tick")return"<b>VIRUS</b> <i>· ticks</i>";if(e.k==="perk")return`<b>${FW.PERKS[e.id]?FW.PERKS[e.id].nm:e.id==="AS_SAPPER"?"SAPPER CHARGE":FW.cname(e.id)}</b> <i>· ${e.fx.reduce((a,f)=>a+(f.d||0),0)} damage</i>`;const w=pre.w[e.i];const who=e.o==="P"?"Your":"Corp";if(e.k==="skip")return`<b>${who} ${w.t}</b> <i>· ${e.arm?"arming":"jammed, skips"}</i>`;
  const d=e.fx.reduce((a,f)=>a+(f.j!==e.i?f.d||0:0),0);const fl=e.fx.filter(f=>f.flip).length;const rf=e.fx.reduce((a,f)=>a+(f.rf||0),0);
  return`<b>${who} ${w.t}</b> <i>·${e.late?" late ·":""}</i> ${w.t==="ATTACK"?d+" damage":w.t==="DEFEND"?"block":w.t==="HEAL"?"heal":e.fx.length?"status":"mirror"}${rf?" · "+rf+" reflected":""}${fl?" · "+fl+" wedge"+(fl>1?"s":"")+" change sides":""}`}
function step(){const A=anim;if(!A)return;if(A.k>=A.ev.length){if(S.outcome){finish();return}spin(A);return}
  const e=A.ev[A.k++];const V=FW.clone(A.pre);V.w=e.snap;A.txt=evText(A.pre,e);drawWheel(V,{noFc:true,actor:e.i,hits:e.fx.map(f=>f.j)});render();timer=setTimeout(step,e.k==="tick"?520:340)}
function spin(A){const t0=performance.now();const V=FW.clone(A.pre);V.w=A.ev[A.ev.length-1].snap;A.txt="<i>the wheel turns</i>";render();
  const f=t=>{const u=Math.min(1,(t-t0)/460);const e=u<.5?2*u*u:1-Math.pow(-2*u+2,2)/2;drawWheel(V,{noFc:true,rot:A.pre.rot+A.sp*e});if(u<1&&anim===A)timer=requestAnimationFrame(f);else if(anim===A)startFx(A,V)};timer=requestAnimationFrame(f)}
/* what happens as the turn starts (TARGETING SUITE when the wheel turned, QUICK DRAW): the wheel as it stopped with the wedges about to change lit, then the result */
function startFx(A,V){const nm=[];if(S.pw.TSUITE&&A.sp)nm.push("TARGETING SUITE");if(S.pk.QUICK)nm.push("QUICK DRAW");
  const hits=[];S.w.forEach((w,i)=>{const p=V.w[i];if(p.o!==w.o||p.hp!==w.hp)hits.push(i)});if(!nm.length||!hits.length){finish();return}
  A.txt=`<b>${nm.join(" + ")}</b> <i>· as the turn starts</i>`;drawWheel(V,{noFc:true,rot:S.rot,hits});render();
  timer=setTimeout(()=>{if(anim!==A)return;drawWheel(S,{noFc:true,hits});timer=setTimeout(()=>{if(anim===A)finish()},460)},560)}
function finish(){stop();full()}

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

} };
