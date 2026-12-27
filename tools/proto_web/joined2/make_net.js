#!/usr/bin/env node
/* Takes the parts of the joined game from their own prototypes, none of which is changed:
     fw.js         the engine block of ../four_wedge.html (v28) from the commit in SOURCE (the four-wedge page lives on another branch), word for word but for FW_EDITS: the hooks of the new enemies, whose rules are in fw_rules.js, and of the bosses, whose rules are in fw_bosses.js
     fight_ui.js   the drawing, styles and controls of that page, made to play the fight of the joined game
     goldens.gz    its golden fights, packed (../export_fourwedge/golden of the same commit)
     streetgen.js  from ../campaign_auto.html (Campaign B): how a street is drawn
     raid.js       maps.js and ground.js from ../raid_mock_slowburn13/ word for word, and raid_rules.js from here
     raid_api.js   from ../raid_mock_slowburn13/node_api.js: the raid moves by name, on the rules here
     raid_ui.js    from ../raid_mock_slowburn13/index.html: its page script inside one function, its styles and its body
   node tools/proto_web/joined2/make_net.js [--check]     --check writes nothing and says whether the files are up to date */
'use strict';
const fs = require('fs'), path = require('path'), zlib = require('zlib'), { execFileSync } = require('child_process'), HERE = __dirname, WEB = path.join(HERE, '..'), RAID = path.join(WEB, 'raid_mock_slowburn13');
/** The commit the four-wedge fight is taken from (branch claude/four-wedge-proto-abf076). */
const SOURCE = '1b797efda';
const lf = t => t.replace(/\r\n/g, '\n'), read = f => lf(fs.readFileSync(f, 'utf8')), show = f => lf(execFileSync('git', ['show', SOURCE + ':tools/proto_web/' + f], { cwd: HERE, encoding: 'utf8', maxBuffer: 1 << 28 }));
/** Replaces one piece of source, which has to be there exactly once: a changed prototype then fails here and not in the game. */
function swap(text, from, to) { const n = text.split(from).length - 1; if (n !== 1) throw new Error('found ' + n + ' times, not once: ' + from.slice(0, 90)); return text.replace(from, () => to); }
/** The text from one mark up to another, each there exactly once. */
function cut(text, from, to) { [from, to].forEach(q => { const n = text.split(q).length - 1; if (n !== 1) throw new Error('found ' + n + ' times, not once: ' + q.slice(0, 90)); }); const a = text.indexOf(from), b = text.indexOf(to); if (b < a) throw new Error('in the wrong order: ' + from.slice(0, 60)); return text.slice(a, b); }
/** The whole line that starts with this. */
function line(text, from) { const l = text.split('\n').filter(x => x.startsWith(from)); if (l.length < 1) throw new Error('no line starts with ' + from); return l[0]; }
/** Styles for a shadow root: the variables on the host, what was meant for the page's body on an element of the class body. */
const scoped = css => css.replace(/:root\b/g, ':host').replace(/(^|[\s,}>])html\s*,\s*body\b/g, '$1.body').replace(/(^|[\s,}])body(?=[\s,{.:\[])/g, '$1.body');
let page = null; const wedge = () => page || (page = show('four_wedge.html'));

/** Where the rules of the new enemies (fw_rules.js) are called in the engine. Each hook does nothing in a fight without such a rule and without more enemy damage. */
const FW_EDITS = [
  // one more card: PILL, never offered, gone from the fight when it is played
  ['GLITCH:{cost:1,k:"now",junk:1}};', 'GLITCH:{cost:1,k:"now",junk:1},PILL:{cost:1,k:"now",junk:1,x:1},TURNAWAY:{nm:"TURN AWAY",cost:1,k:"now",bs:1,tg:"B"},FORM:{cost:0,k:"now",bs:1,tg:"B"},MUTA:{nm:"MUTATE: ATTACK",cost:1,k:"now",bs:1,tg:"W",x:1,to:"ATTACK"},MUTT:{nm:"MUTATE: STATUS",cost:1,k:"now",bs:1,tg:"W",x:1,to:"STATUS"},MUTC:{nm:"MUTATE: HEAL",cost:1,k:"now",bs:1,tg:"W",x:1,to:"HEAL"},MUTG:{nm:"MUTATE: DEFEND",cost:1,k:"now",bs:1,tg:"W",x:1,to:"DEFEND"}};'],
  // cards of a boss fight only (bs): never offered, the rule says where they may go
  ['CARDS[k].junk?"J":', 'CARDS[k].junk?"J":CARDS[k].bs?"B":'], ['if(costOf(s,k)>s.en)return false;const w=s.w[i];', 'if(costOf(s,k)>s.en)return false;const w=s.w[i];if(c.bs)return xCan(s,k,i);'],
  // the state: x = of the enemy's rule, dmg = the lever for enemy damage
  ['as:{},bz:null};', 'as:{},bz:null,x:null,dmg:Math.trunc(+opt.corpDamage)||0,hlp:null,toll:Math.max(0,Math.trunc(+opt.toll)||0)};'],
  // J2.9: what a lost wedge costs is in fw_rules.js (loses). toll = health for every wedge of yours the corp takes, in whatever way; 0 = the old rule: 1 for a wedge that is broken, nothing for one an enemy's rule turns over
  ["  if(was===\"P\"&&s.mode===\"block\"){const pip=()=>{if(s.ib>0){s.ib--;/* LAST LINE */if(!s.ib&&s.pk.I_LASTLINE)for(const u of s.w)if(u.o===\"P\"){const g=gb(u,pn(s,\"I_LASTLINE\"));u.blk+=g;u.kb+=g}}else if(--s.integ<=0)s.down=true};pip();if(s.pk.I_RECLAIM)s.fk[\"L\"+j]=1;if((s.pk.I_HAIRTRIGGER||uq(s,\"TWINSOUL\"))&&!s.fk.hair){s.fk.hair=1;pip()}}/* HAIR TRIGGER: the first wedge lost costs 2 pips */", '  if(was==="P")loses(s,j);'],
  ['  s.draw=s.gd?', '  xStart(s,opt);s.draw=s.gd?'], ['shuffle(s,(deck||STARTER(FAMILIES[fam].sig)).slice())', 'shuffle(s,xDeck(s,(deck||STARTER(FAMILIES[fam].sig)).slice()))'], ['-(s.pw.TWINSOUL?CFG.twinHand:0);', '-(s.pw.TWINSOUL?CFG.twinHand:0)-(s.x?xLess(s):0);'], ['+(opt.enBonus||0);dossier(s);', '+(opt.enBonus||0);xHand(s);dossier(s);'], ['s.tk={};dossier(s);', 's.tk={};xHand(s);dossier(s);'], ['thaw(s,F0);bossTurn(s);', 'thaw(s,F0);bossTurn(s);xTurn(s,turned);'],
  // what a corp wedge does: more, twice as much, nothing
  ['i===(s.sn?s.sn.c:firstAtk(s))?CFG.nexusCost:0);', 'i===(s.sn?s.sn.c:firstAtk(s))?CFG.nexusCost:0)+(corp?s.x||s.dmg?xAmp(s,i,ty,ofs):0:s.x?xOwn(s,i,ty):0);'], ['(!corp&&s.pw.FOCUS?CFG.focus:1)', '(!corp&&s.pw.FOCUS?CFG.focus:1)-(!corp&&s.x?xHeld(s):0)'], ['(corp&&pt&&E.sig===k));', '(corp&&pt&&E.sig===k)||(!!s.x&&xSts(s,i,k)));'],
  // where the needles are: a boss may add some
  ['NEEDLES.includes(pos(s,i))||(!!s.pk.I_GHOSTPTR', 'needles(s).includes(pos(s,i))||(!!s.pk.I_GHOSTPTR'], ['NEEDLES.some(nd=>', 'needles(s).some(nd=>'], ['w.o==="C"&&NEEDLES.includes(pos(s,j))', 'w.o==="C"&&needles(s).includes(pos(s,j))'],
  ['const nudge=(s,i)=>NEEDLES.includes(mod(i+s.rot+1))?1:NEEDLES.includes(mod(i+s.rot-1))?-1:!s.pk.I_LONGNUDGE?0:NEEDLES.includes(mod(i+s.rot+2))?2:NEEDLES.includes(mod(i+s.rot-2))?-2:0;', 'const nudge=(s,i)=>{const L=needles(s),at=k=>L.includes(mod(i+s.rot+k));return at(1)?1:at(-1)?-1:!s.pk.I_LONGNUDGE?0:at(2)?2:at(-2)?-2:0};'],
  ['const acts=w.fl||bomb||w.sl>0||ty==="NULL"?0:', 'const off=!!s.x&&(corp?xOff(s,i,ty):xSleeps(s,i));const acts=w.fl||bomb||w.sl>0||off||ty==="NULL"?0:'], ['return{t:ty,drain,hay,', 'return{t:ty,off,drain,hay,'], ['*(armed?2:1),tg,sg,', '*(armed?2:1)*(corp&&s.x?xMul(s,i,ty):1),tg,sg,'],
  ['if(I.t==="NULL")return;/* v28', 'if(I.t==="NULL"||I.off)return;/* v28'], ['if(!SDV[k])w.b.push(k)}', 'if(!SDV[k]&&!(s.x&&xOff(s,i,w.t)))w.b.push(k)}'],
  // what nothing of yours reaches
  ['(w.o===me)===ally&&!w.sl)out.push(j)', '(w.o===me)===ally&&!w.sl&&!(me==="P"&&xShut(s,j)))out.push(j)'], ['!==ally||s.w[j].sl>0)continue;', '!==ally||s.w[j].sl>0||(me==="P"&&xShut(s,j)))continue;'], ['===!ofs&&!s.w[j].sl)}', '===!ofs&&!s.w[j].sl&&!(me==="P"&&xShut(s,j)))}'], ['w.st.VIRUS>0&&!w.sl&&!out.includes(j)', 'w.st.VIRUS>0&&!w.sl&&!xShut(s,j)&&!out.includes(j)'],
  ['if(j!==i&&!s.w[j].sl&&!out.includes(j))', 'if(j!==i&&!s.w[j].sl&&!xShut(s,j)&&!out.includes(j))'], ['(s.w[x].o===own)!==ally)continue;if(ok(', '(s.w[x].o===own)!==ally||(own==="P"&&xShut(s,x)))continue;if(ok('], ['if(t.o!=="C")return;const F=', 'if(t.o!=="C"||xShut(s,j))return;const F='], ['if(s.w[i]&&s.w[i].sl>0)return false;const c=', 'if(s.w[i]&&(s.w[i].sl>0||xShut(s,i)||(s.x&&xSleeps(s,i))))return false;const c='], ['!!w&&!w.sl&&w.o===ASSIST[c].tg', '!!w&&!w.sl&&!xShut(s,i)&&!(s.x&&xSleeps(s,i))&&w.o===ASSIST[c].tg'],
  ['if(w.st.VIRUS>0){const d=w.st.VIRUS+', 'if(w.st.VIRUS>0&&!xShut(s,j)){const d=w.st.VIRUS+'], ['const freeze=s=>s.bz?', 'const freeze=s=>s.x?xFreeze(s):s.bz?'], ['const thaw=(s,F)=>{if(F)', 'const thaw=(s,F)=>{if(F&&s.x)xThaw(s,F);else if(F)'],
  // damage to a corp wedge, a hit, a wedge that changes sides
  ['if(t.hp>0||t.sl>0)return false;', 'if(s.x)xFelt(s,t,j,fx);if(t.hp>0||t.sl>0||xShut(s,j))return false;'], ['t.hp-=d-b;dealt+=Math.min(hp0,d-b);', 't.hp-=d-b;if(s.x)xHit(s,t,j,own,d-b);dealt+=Math.min(hp0,hp0-t.hp);'], ['const f={j,d:d-b,b};fx.push(f);', 'const f={j,d:hp0-t.hp,b};fx.push(f);'], ['PERKS.EXEC.n2:0))t.hp=0;', 'PERKS.EXEC.n2:0)){t.hp=0;if(s.x)know(s,t,j)}'],
  ['{if(!c.off){w.hp=0;brk(', '{if(!c.off){w.hp=0;if(s.x)know(s,w,i);brk('], ['k==="EXECUTE"){w.hp=0;', 'k==="EXECUTE"){w.hp=0;if(s.x)know(s,w,i);'], ['const hl=Math.min(t.max-t.hp,n);t.hp+=hl;', 'if(s.x)xFelt(s,t,s.w.indexOf(t));const hl=Math.min(t.max-t.hp,n);t.hp+=hl;if(s.x)know(s,t,s.w.indexOf(t));'], ['if(fx)fx.flip=t.o;', 'if(fx)fx.flip=t.o;if(s.x)xTaken(s,t,j,was);'],
  // a card, its price; each side's part of SEND IT, and its end
  ['play0(s,h,i);if(du)s.disc--;const np=s.tk.plays=(s.tk.plays||0)+1;', 'const xa=s.x?xFirst(s):-1;play0(s,h,i);if(du)s.disc--;const np=s.tk.plays=(s.tk.plays||0)+1;if(s.x)xCard(s,k,np,xa,i);'], ['return k==="SURGE"||c<=0?c:Math.max(0,c-perkCut(s,k)-(discUsed(s,k)?1:0))};', 'return (k==="SURGE"||c<=0?c:Math.max(0,c-perkCut(s,k)-(discUsed(s,k)?1:0)))+(s.x?xCost(s,k):0)};'],
  ['for(const o of ["P","C"]){s.done={};', 'for(const o of ["P","C"]){s.done={};if(s.x)xPhase(s,o);'], ['  s.predT=-2;s.sn=null;thaw(s,FZ);', '  if(s.x)xEnd(s,ev);xLate(s,ev);s.predT=-2;s.sn=null;thaw(s,FZ);'], ['s.outcome=s.down?"lose":!owned(s,"C")?"win":', 's.outcome=s.down?"lose":(s.x?xBeaten(s):!owned(s,"C"))?"win":'],
  // J2.6: the crew at the runner's back: each helps by name, with a number of their own (opt.bench: [{id, c: class, n: how much, times}]); a class alone is the old help
  ['function canAssist(s,c,i){const w=s.w[i];return !!ASSIST[c]&&', 'const helperOf=(s,id)=>s.hlp&&s.hlp[id]||{c:id,n:{GUNNER:CFG.asGun,SAPPER:CFG.asCharge,HACKER:CFG.asJam,FIXER:CFG.asBlock}[id]};\nfunction canAssist(s,id,i){const c=helperOf(s,id).c,w=s.w[i];return !!ASSIST[c]&&'], ['(s.as[c]||0)>0&&', '(s.as[id]||0)>0&&'],
  ['function assist(s,c,i){if(!canAssist(s,c,i))return false;const w=s.w[i];s.as[c]--;', 'function assist(s,id,i){if(!canAssist(s,id,i))return false;const w=s.w[i],H=helperOf(s,id),c=H.c;s.as[id]--;'],
  ['const d=CFG.asGun+ex(w);', 'const d=H.n+ex(w);'], ['w.ch=CFG.asCharge;', 'w.ch=H.n;'], ['w.st.JAM+CFG.asJam);', 'w.st.JAM+H.n);'], ['gb(w,CFG.asBlock);', 'gb(w,H.n);'],
  // J2.7: from some level on JAM and block go on the next wedge of the same side to the left and to the right too
  ['const assists=s=>{', 'const besides=(s,i,o)=>[...new Set([-1,1].map(d=>{for(let n=1;n<N;n++)if(s.w[mod(i+d*n)].o===o)return mod(i+d*n);return i}))].filter(k=>{const w=s.w[k];return k!==i&&!w.sl&&!xShut(s,k)&&!(s.x&&xSleeps(s,k))});\nconst assists=s=>{'], ['w.blk+=g;w.kb+=g}\n  s.q=[];for(const u of s.w)if(u.o==="P")u.fl=false;settle(s);return true}', 'w.blk+=g;w.kb+=g}\n  if(H.wide)for(const k of besides(s,i,w.o)){const v=s.w[k];if(c==="HACKER"){if(!v.res.JAM)v.st.JAM=Math.min(CFG.stMax,v.st.JAM+H.n)}else if(c==="FIXER"){const g=gb(v,H.n);v.blk+=g;v.kb+=g}}\n  s.q=[];for(const u of s.w)if(u.o==="P")u.fl=false;settle(s);return true}'],
  ['for(const c of opt.bench||[])if(ASSIST[c])', 'for(const c of opt.bench||[])if(c.c){if(!s.hlp)s.hlp={};s.hlp[c.id]={c:c.c,n:c.n};if(c.wide)s.hlp[c.id].wide=1;if(c.rest)s.hlp[c.id].rest=c.rest;if(c.pause)s.hlp[c.id].pause=c.pause;s.as[c.id]=c.times}else if(ASSIST[c])'],
  // the state is in what two fights are compared by
  ['w.sr,w.sl||0,w.ch||0])]);', 'w.sr,w.sl||0,w.ch||0])].concat(s.x?[s.x,s.hand]:[]));'], ['.sort().join(".")].join("/"):"",board(s)]);', '.sort().join(".")].join("/"):"",board(s)].concat(s.x?[s.x]:[],s.dmg?[s.dmg]:[],s.toll?["toll"+s.toll]:[]));'],
  ['return{UNIQUES,PERKS,', 'Object.assign(BOSS,MORE);return{felt,whyHelp,whyPlay,idlePlay,added,wakes,helpHit,helpSpan,helperOf,LATE,tollOf,restSay,whyShut,fits:(a,b)=>FIT[a]===b,apart,poolSay,needles,share,offerSay,look,idle,spinsOf,openWheel,canDeal,deal,xShut,UNIQUES,PERKS,']
];
/** The place after which fw_rules.js stands: right after the engine's own enemies. */
const FW_MARK = '/* v26 HQ boss AUTOCLAVE. bars = ';
/** The rules of the new enemies and of the bosses. */
const ruleText = () => read(path.join(HERE, 'fw_rules.js')) + read(path.join(HERE, 'fw_bosses.js'));
/** The engine block of the four-wedge page, untouched. */
const engine = () => cut(wedge(), '/*ENGINE-BEGIN*/', '/*ENGINE-END*/');
/** The engine with the hooks and the new enemies. */
function hooked() { let t = engine(); FW_EDITS.forEach(([from, to]) => { t = swap(t, from, to); }); return swap(t, FW_MARK, ruleText() + FW_MARK); }
/** The engine block out of a made fw.js, with the new enemies and every hook taken out again. */
function unhooked(text) { let t = swap(text, ruleText(), ''); FW_EDITS.slice().reverse().forEach(([from, to]) => { t = swap(t, to, from); }); return t; }
function fw() { return '/* Made by make_net.js from four_wedge.html of ' + SOURCE + ', the block between ENGINE-BEGIN and ENGINE-END word for word but for the hooks of fw_rules.js and fw_bosses.js, which are in it too. Do not edit. */\n' + hooked() + '/*ENGINE-END*/\nif (typeof module === "object" && module.exports) module.exports = FW;\n'; }

function fightUi() {
  const html = wedge(), css = html.match(/<style>([\s\S]*?)<\/style>/)[1]; let code = cut(html, 'const COL={P:', 'RUNS=FW.newRun("virus",1);');
  const gone = (from, to) => { code = code.replace(cut(code, from, to), () => ''); };
  gone('/* the loadout picked on the operative screen', 'let bossMode=false'); gone('let bossMode=false', 'const pol='); gone('function famHtml(', 'function drawHand('); gone('function drawHand(', 'function bossHtml('); gone('function drawSide(', 'function tip('); gone('function gline(', 'function render('); gone('function fight(){', 'function assistDo('); gone('function assistDo(', '/* a card with no target'); gone('function endTurn(){', 'function step('); code = code.slice(0, code.indexOf('/* input */'));
  FIGHT_EDITS.forEach(([from, to]) => { code = swap(code, from, to); });
  return '/* Made by make_net.js from the page part of four_wedge.html of ' + SOURCE + ' and fight_glue.js. Do not edit. */\nself.FightPage = { css: ' + JSON.stringify(scoped(css)) + ',\n run: function (env) {\n"use strict";const FW=env.FW,document=env.document,window=env.window;const $=id=>document.getElementById(id);\n' + code + '\n' + read(path.join(HERE, 'fight_glue.js')) + '\n} };\n';
}
/** What the page of the fight does differently here: no run, no guide, no loadout of its own; every move goes to the joined game. */
const FIGHT_EDITS = [
  ['<span class="nm" style="color:${col}">', '<span class="nm" style="color:${col}${FW.cname(k).split(/[ -]/).some(w=>w.length>9)?";letter-spacing:0;"+(FW.cname(k).split(/[ -]/).some(w=>w.length>12)?"font-size:11px;padding-right:0;margin-top:14px":"font-size:12px;padding-right:20px"):""}">'],
  ['MEDIC:["heal now, → HEAL","heal now, → HEAL","·","heal now, → HEAL"]', 'MEDIC:["→ HEAL","→ HEAL","·","→ HEAL"]'],
  ['LIFELINE:"+1 integrity shield for this fight."', 'LIFELINE:"One more shield (▮) for this fight."'],
  // J2.5: what stands on the wheel is explained beside it; a long line under the wheel moves nothing
  ['const fighting=()=>mode==="fight";', 'const fighting=()=>!!S;'],
  ['CARDTXT[k]||utxt(k)?`<span class="txt">${CARDTXT[k]||utxt(k)}</span>`:""', 'CARDTXT[k]?`<span class="txt">${CARDTXT[k]}</span>`:""'],
  ['if(mode==="pick"||mode==="done")t="";else if(mode==="reward")t="<i>Pick two cards to add to your deck.</i>";else if(anim&&anim.txt)', 'if(!S)t="";else if(anim&&anim.txt)'],
  ['function render(){if(anim){tip();drawBar();drawHand();drawGuide();return}const {V}=viewState();drawWheel(V);drawHand();drawBar();tip();drawGuide()}', 'function render(){if(!S)return;if(anim){tip();drawBar();drawHand();return}const {V}=viewState();drawWheel(V);if(V===S)drawNow();drawHand();drawBar();tip()}'],
  // the rules of the new enemies: fight_glue.js draws them
  ['${FW.owned(V,"C")}</tspan></text>`;', '${FW.owned(V,"C")}</tspan>${FW.poolSay(V,fc)}</text>`;'], ['Q:"unique",J:"junk"}', 'Q:"unique",J:"junk",B:"this fight only"}'], ['if(settled&&live&&!V.outcome&&(V.show||V.pw.DEEPSCAN)&&!V.anchor){const r=FW.mod(V.rot+FW.spinOf(V));for(const p of FW.NEEDLES)', 'if(settled&&live&&!V.outcome&&(V.show||V.pw.DEEPSCAN)&&!V.anchor){const r=FW.mod(V.rot+FW.spinOf(V));for(const p of FW.needles(V))'], ['  for(const p of FW.NEEDLES){const a=-90+p*30;', '  for(const p of FW.needles(V)){const a=-90+p*30;'], ['if(I){let [tx,ty]=pol(R1+80,a);tx=Math.max(84,Math.min(636,tx));', 'if(I){let [tx,ty]=pol(R1+80,a);tx=Math.max(84,Math.min(636,tx));if(Math.abs(Math.cos(a*Math.PI/180))>.5)ty+=Math.sin(a*Math.PI/180)>0?26:-24;'], ['  $("wheel").innerHTML=h}', '  h+=ruleSvg(V,rot,settled,fc,!opt.noFc);$("wheel").innerHTML=h}'], ['if(V.show||V.pw.DEEPSCAN||V.anchor){const sp=', 'if(V.show||V.pw.DEEPSCAN||V.anchor||FW.openWheel(V)){const sp='], ['quiet?"JAMMED":"THREAT"', 'quiet?I.off?"QUIET":"JAMMED":"THREAT"'],
  ['else if(!I.acts)t+="jammed: skips this turn"', 'else if(I.off)t+=FW.idle(V,i);else if(!I.acts)t+="jammed: skips this turn"'], ['if(w.o==="P"&&w.sd)t+=', 'if(FW.xShut(V,i))t+="<b>"+FW.whyShut(V,i)+": nothing of yours can target or hurt it this turn</b> · ";if(w.o==="P"&&w.sd)t+='],
  ['function evText(pre,e){', 'function evText(pre,e){if(e.k==="rule")return`<b>${FW.ENEMIES[pre.eid].nm}</b> <i>· its rule, as the turn ends</i>`;if(e.k==="late")return`<b>TOO LATE</b> <i>· from turn ${FW.LATE.from} on every turn costs ${FW.LATE.cost} health</i>`;'], ['SPIKE:"2 damage to a corp wedge now."', 'PILL:"Throws the pill out. Still in your hand at SEND IT: the marked wedge is weakened by 2.",get TURNAWAY(){return "The patient coming to this wedge now does not land, and the corp HQ loses "+FW.ENEMIES.triage.hit+". Nobody lands: twice that. You always draw one."},FORM:"Paperwork. It does nothing but take a place in your hand.",MUTA:"Any wedge, yours or theirs, is an ATTACK for the rest of the fight. Used up.",MUTT:"Any wedge, yours or theirs, is a STATUS for the rest of the fight. Used up.",MUTC:"Any wedge, yours or theirs, is a HEAL for the rest of the fight. Used up.",MUTG:"Any wedge, yours or theirs, is a DEFEND for the rest of the fight. Used up.",SPIKE:"2 damage to a corp wedge now."'], ['const PICKTIP={', 'const PICKTIP={B:"pick a marked wedge",W:"pick a wedge of another type, yours or theirs",'],
  ['function cardKey(h){selA="";', 'function cardKey(h){hello=false;selA="";'],
  ['function full(){$("wheel").style.display=mode==="pick"?"none":"block";drawSide();render()}', 'function full(){drawSide();render()}'],
  // J2.5, second part: how a runner is lost, wedges lost and taken back, no part of a wedge over another, words for everything
  ['nf<V.integ?`<tspan fill="var(--bad)"> ›${nf}</tspan>`:""}', 'nf<V.integ||doomOf(fc)?`<tspan fill="var(--bad)"> ›${doomOf(fc)?"LOST":nf}</tspan>`:""}'],
  ['V.down?"OPERATIVE DOWN":"LOCKED OUT"', 'doomOf(V)'],
  ['`<b>${selA} ASSIST</b> <i>· ${FW.ASSIST[selA].line} · pick a wedge</i>`', '`<b>${helpName8(selA)}</b> <i>· ${helpLong8(selA)} · pick a wedge</i>`'],
  // J2.8: a refusal says why, a play that would do nothing says so before it is played
  ['else{const {V}=viewState();if(sel>=0&&S.hand[sel]==="NUDGE"', 'else if(selA)t=helpTip8(selA,hov);else{const {V}=viewState();if(sel>=0&&S.hand[sel]==="NUDGE"'], ['else if(hov>=0)t=sentence(V,hov);', 'else if(sel>=0&&hov>=0&&FW.whyPlay(S,sel,hov))t=`<b style="color:var(--bad)">${FW.whyPlay(S,sel,hov)}</b>`;else if(hov>=0)t=idleTip8()+sentence(V,hov);'],
  ['PICKTIP[FW.CARDS[S.hand[sel]].tg]||"pick one of your wedges"', 'pickTip8(S.hand[sel])'],
  // the number of a DEFEND with PATCH or BLAST DOORS; what else may add to a hit
  ['const wv=Math.max(0,I.val-(I.weak?FW.CFG.weakened:0));', 'const wv=Math.max(0,I.val-(I.weak?FW.CFG.weakened:0))+FW.added(V,i,I).n;'], ['t+=`${I.val} block to ${own}', 't+=`${I.val+FW.added(V,i,I).n} block to ${own}'], ['if(I.acts>1)t+=`, ${I.acts} times`;', '{const l=FW.added(V,i,I).may;if(l.length)t+=` <i>(more on some of its actions: ${l.map(k=>FW.PERKS[k].nm).join(", ")})</i>`}if(I.acts>1)t+=`, ${I.acts} times`;'],
  // JAM: when the wedge acts again
  ['else if(!I.acts)t+="jammed: skips this turn"', 'else if(!I.acts)t+=jamSay8(V,i)'], ['charged: ${w.ch} damage when SEND IT ends · ', 'charged: ${FW.felt(V,i,w.ch)} damage at the end of SEND IT, after all wedges have acted · '],
  ['else if(!S.outcome)t="<i>Pick a card', 'else if(!S.outcome)t=planSay()||"<i>Pick a card'],
  ['  const rank={};', '  const lost8=lostIn(V,fc);const rank={};'],
  ['    {const [x,y]=pol(196,a);const nl=I.t==="NULL";h+=`<path ${g} d="${ICON[I.t]}" transform="translate(${x},${y}) scale(1.35)" fill="${nl?"#c9bfe8":I.idle||!I.acts?"none":col}" stroke="${nl?"#c9bfe8":col}" stroke-width="${nl?0:1.2}" fill-rule="evenodd"/>`}\n', '    const seat=seats(a);seat.fix(249,-10.5,14,12);seat.fix(249,10.5,14,12);\n'],
  ['font-size="${t.length>6?14:18}" font-weight="800" fill="${!I.acts?COL.JAM:threat?"var(--bad)":"var(--ink)"}">${t}</text>`}', 'font-size="${t.length>6?14:18}" font-weight="800" fill="${!I.acts?COL.JAM:threat?"var(--bad)":"var(--ink)"}">${t}</text>`;seat.fix(238,0,t.length*(t.length>6?7.6:9.6),16)}'],
  ['if(n.o!==w.o)f=`', 'let L8=String(w.hp).length*13.5;if(n.o!==w.o||lost8[i]||n.hp!==w.hp)L8+=14+(n.o!==w.o?15:lost8[i]?30:String(n.hp).length*9.5);seat.fix(160,0,L8,18);if(n.o===w.o&&lost8[i])f=`<tspan font-size="15" font-weight="800" fill="var(--bad)"> ›⇄⇄</tspan>`;else if(n.o!==w.o)f=`'],
  ['${w.core?"♥":""}${w.hp}${f}</text>`}\n', '${w.core?"♥":""}${w.hp}${f}</text>`;if(!fc)seat.fix(160,0,String(w.hp).length*13.5,18)}\n    {const [x,y]=seat.find(30,30,ICON8);const nl=I.t==="NULL";h+=`<path ${g} d="${ICON[I.t]}" transform="translate(${x},${y}) scale(1.35)" fill="${nl?"#c9bfe8":I.idle||!I.acts?"none":col}" stroke="${nl?"#c9bfe8":col}" stroke-width="${nl?0:1.2}" fill-rule="evenodd"/>`}\n'],
  ['cs.forEach((c,n)=>{const [x,y]=pol(134,a+(n-(cs.length-1)/2)*11.5);h+=chip(x,y,c[0],c[1],c[2])})}', 'const wide=c=>c[0].length*7.4+8,row=cs.map((c,n)=>seat.at(134,(n-(cs.length-1)/2)*11.5,wide(c),18)),good=row.every(seat.free);cs.forEach((c,n)=>{const q=good?row[n]:seat.find(wide(c),18,CHIP8);if(good)seat.take(q);h+=chip(q[0],q[1],c[0],c[1],c[2])});\n      if(V.bz||w.ch>0){if(w.sl>0)h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="#dfe9f5" opacity=".3" pointer-events="none"/>`;for(const [t,k] of [w.sl>0?["SEALED "+w.sl,"#dfe9f5"]:0,w.ch>0?["CHARGE "+FW.felt(V,i,w.ch),"var(--bad)"]:0].filter(x=>x)){const [x,y]=seat.find(t.length*7.4+8,18,LONG8);h+=chip(x,y,t,k,0)}}}'],
  ['      if(w.sl>0){h+=`<path d="${sector(a-14.2,a+14.2,R0,R1)}" fill="${WH}" opacity=".45" pointer-events="none"/>`;const [x,y]=pol(R0+34,a);h+=chip(x,y,"SEALED "+w.sl,WH,0)}\n      if(w.ch>0){const [x,y]=pol(R0+56,a);h+=chip(x,y,"CHARGE "+w.ch,"var(--bad)",0)}\n', ''],
  ['<h2>AUTOCLAVE · phase ${z.ph} of 3</h2><span style="color:var(--dim);font-size:13px">${z.ph===1?"phase 2 at "+B.ph2+" corp wedges left":z.ph===2?"phase 3 at "+B.ph3+" corp wedges left":"final phase"} · ${left} left. A wedge', '<h2>Phase ${z.ph} of 3</h2><span style="color:var(--dim);font-size:13px">The corp has ${left} wedge${left===1?"":"s"}. ${z.ph<3?"Phase "+(z.ph+1)+" starts when it has "+(z.ph===1?B.ph2:B.ph3)+" or fewer.":"This is the last phase."} A wedge'],
  ['CARDTXT={', 'CARDTXT={VIRUS:"1 damage at the end of each turn, block does not stop it; then it is 1 less.",JAM:"For your wedges: its action puts JAM on whoever it reaches. A wedge with JAM skips its next action.",MARK:"The next hit on a wedge with MARK does 2 more.",'],
  ['`<div class="row"><b style="color:${z.off[a]?"var(--dim)":"var(--bad)"}">${B.names[a]}</b><span>${z.off[a]?"OFF · site held":"ON"}</span></div><span style="color:var(--dim);font-size:12px">${B.lines[a]}</span>`', '`<div class="row" title="${B.lines[a]}"><b style="color:${z.off[a]?"var(--dim)":"var(--bad)"}">${B.names[a]}</b><span>${z.off[a]?"OFF · site held":"ON"}</span></div>${z.off[a]?"":`<span style="color:var(--dim);font-size:12px">${B.lines[a]}</span>`}`'],
  ['DRAIN:"The action goes to the other side."', 'DRAIN:"The action goes to the other side. From a HEAL it is damage, and block does not stop it."'], ['FOLLOWUP:"If the target already has it, the action repeats once."', 'FOLLOWUP:"If the target already has it, the action repeats once. A second one on the same wedge adds nothing."'], ['AIM:"Reaches the wedges under the needles instead of its neighbors."', 'AIM:"Reaches the wedges under the needles instead of its neighbors. None there: it does nothing."'],
  // what a barrier does, from the rule itself
  ['A wedge that crosses a BARRIER is cleansed (statuses and block, either side). Outlined wedges are SEALED when the turn ends.', '${barrier8(z)} Outlined wedges are SEALED when the turn ends.'],
  ['DEADLINE:"Late actions +1."', 'DEADLINE:"What your DELAY wedges do again after the corp is +1."'],
  ['PUPPET:"A haywire corp wedge acts once now."', 'PUPPET:"A corp wedge with HAYWIRE acts once now, on both its neighbors, either side."'],
  ['SOLDER:"Mode cards you play on your own wedges are permanent."', 'SOLDER:"TURRET MODE, WALL MODE, SIGNAL MODE and FIELD MEDIC on your own wedges stay for the fight."'],
  ['WEAKENED:"A wedge\'s next n actions are 1 smaller.",TOXIN:"The next n heals on a wedge are damage instead."', 'WEAKENED:"The next action of a wedge is 1 smaller.",TOXIN:"The next heal on a wedge is damage instead."']
];

/** How Campaign B draws a street: its generator and the names it uses, with the values of its levers. */
function streetgen() {
  const h = read(path.join(WEB, 'campaign_auto.html')), rnd = line(h, 'function rnd(s)'), LV = STREET_LEVERS;
  return '/* Made by make_net.js from ../campaign_auto.html: the street generator of Campaign B, word for word, with the values its levers had there. Do not edit. */\n(function (root) {\n"use strict";\nconst CL=' + JSON.stringify(LV) + ';\nconst TK=(function(){\n' + swap(rnd, 'if(__XP.rng)__XP.rng(s);', '') + '\n' + line(h, 'function shuffle(s,a)') + '\n' + line(h, 'const pick=(s,a)') + '\n' + line(h, 'const COUNTERK=') + '\n' + line(h, 'const NEWK=') +
    '\nreturn{rnd,shuffle,pick,COUNTERK,NEWK,ARCHS:{},LV:{cnt3Pct:CL.cnt3Pct}}})();\n' + line(h, 'const ARCHK=') + '\n' + line(h, 'const STORY_LBL=') + '\n' + line(h, 'const PLACES_MID=') + '\n' + cut(h, 'const isFightNode=n=>', '/** Distinct routes from layer 1') + 'const StreetGen={CL,rnd:TK.rnd,shuffle:TK.shuffle,pick:TK.pick,ARCHK,COUNTERK:TK.COUNTERK,NEWK:TK.NEWK,STORY_LBL,isFightNode,isEliteNode,routeAround,streetGen,streetNodes,streetNode};\nif (typeof module === "object" && module.exports) module.exports = StreetGen; else root.StreetGen = StreetGen;\n})(typeof self !== "undefined" ? self : this);\n';
}
const STREET_LEVERS = { streetDepth: 8, hqDepth: 10, streetMin: 2, streetMax: 4, streetStarts: 3, streetMaxLinks: 2, streetBranch: 1, linkExtraPct: 45, rackMid: 4, eliteFrom: 3, eliteTo: 6, elitePct: 85, mfFrom: 3, mfTo: 5, mfExtraPct: 10, terminalPct: 25, archMax: 2, counterPct: 35, counterAimPct: 0, gap1130: 1, cnt3Pct: 20, purgeBossPct: 0, blastBossPct: 0, streetSeedMul: 7919, stTier1a: 1, stTier1b: 3, stTier1c: 3, stTier2a: 2, stTier2b: 4, stTier2c: 4, stTier3a: 5, stTier3b: 6, stTier3c: 6, stTier4a: 5, stTier4b: 6, stTier4c: 6 };

/** The golden fights and offers of the four-wedge page as one packed file: {name: content}. */
function goldens() {
  const dir = 'tools/proto_web/export_fourwedge/golden/', top = execFileSync('git', ['rev-parse', '--show-toplevel'], { cwd: HERE, encoding: 'utf8' }).trim(), names = execFileSync('git', ['ls-tree', '--name-only', SOURCE, dir], { cwd: top, encoding: 'utf8' }).split('\n').filter(x => x.endsWith('.json') && !x.endsWith('index.json')), o = {};
  names.forEach(f => { o[f.slice(dir.length)] = JSON.parse(show('export_fourwedge/golden/' + f.slice(dir.length))); }); return JSON.stringify(o);
}
function raid() {
  return '/* Made by make_net.js from ../raid_mock_slowburn13/ (maps.js, ground.js, word for word) and raid_rules.js. Do not edit. */\n' + [path.join(RAID, 'maps.js'), path.join(RAID, 'ground.js'), path.join(HERE, 'raid_rules.js')].map(f => '// ---- ' + path.basename(f) + ' ----\n' + read(f)).join('\n');
}
const raidApi = () => '/* Made by make_net.js from ../raid_mock_slowburn13/node_api.js, on the rules of this folder. Do not edit. */\n' + API_EDITS.reduce((t, [from, to]) => swap(t, from, to), read(path.join(RAID, 'node_api.js')));
const API_EDITS = [["require('./sim.js')", "require('./raid_rules.js')"], ["d === G.home ? 'HQ' : S.SITE[G.districts[d].kind].name", 'S.siteName(c.seed, d)'], ["c.held.map(d => S.SITE[S.siteKind(c, d)].name)", 'c.held.map(d => S.siteName(c.seed, d))'], ["', where it happened it cannot stay.'", "', a place on their way: where it happened is not yours or not free.'"]];
const LINES_CSS = '\n  .kinds8 { display: grid; grid-template-columns: 1fr 1fr; gap: 3px; } .kinds8 button { margin: 0; min-width: 0; font-size: 12.5px; padding-inline: 6px; } .kinds8 .at { float: none; display: block; } .kinds8 .at.no { display: none; }\n  #mapbox { position: relative; } #lines8 { position: absolute; left: 0; top: 0; pointer-events: none; } .chip8 { position: absolute; background: rgba(10,13,19,.86); border-left: 4px solid; padding: 2px 6px; font: 600 12px/16px system-ui, sans-serif; color: #e8edf7; border-radius: 3px; } .ln { text-decoration: underline dotted; text-underline-offset: 2px; cursor: help; pointer-events: auto; }\n  #panel { max-height: calc(100vh - 182px); overflow-y: auto; scrollbar-width: thin; scrollbar-color: #4a5670 transparent; } #panel > #tip:last-child:not(:empty) { position: sticky; bottom: 0; background: #0a0d13; border-top: 1px solid #2b3447; padding: 4px 0; }\n';
/** The page of Slow Burn 13 as a function (env): the script it had, on the fake document and window it is given. joined_page.js starts it. */
function raidUi() {
  const html = read(path.join(RAID, 'index.html')), css = html.match(/<style>([\s\S]*?)<\/style>/)[1], body = html.slice(html.indexOf('</style>') + 8, html.indexOf('<script src=')); let code = html.slice(html.lastIndexOf('<script>') + 8, html.lastIndexOf('</script>'));
  RAID_EDITS.forEach(([from, to]) => { code = swap(code, from, to); });
  return '/* Made by make_net.js from ../raid_mock_slowburn13/index.html. Do not edit. */\nself.JoinedRaid = { css: ' + JSON.stringify(scoped(css) + LINES_CSS) + ',\n body: ' + JSON.stringify(body) + ',\n run: function (env) {\n' +
    'const window = env.window, document = env.document, localStorage = env.localStorage, location = env.location, addEventListener = env.window.addEventListener, SlowBurn = env.S;\n' + code + '\nreturn { frame, begin, act, onward, help, busy: () => running || !!rush, ui: window.UI };\n} };\n';
}
/** The raid lines on the page of the raids. */
const LINES_UI = String.raw`/** The list of posts: a site under attack for itself, the others once a kind, with how many; what a kind does is said below the list while you point at it. A kind stands for its next site without anybody. */
function postList8() {
  const must = s.places.filter(q => q.must), on = d => s.crew.filter(x => s.at[x.sign] === d).map(x => x.sign), name = q => !q.kind ? 'YOUR HQ' : q.must ? S.siteName(camp.seed, q.d) : S.SITE[q.kind].name, say = q => q.kind ? S.SITE[q.kind].say(1) : 'When it falls the raid is over.', free = who || s.crew.some(x => !s.places.some(q => q.d === s.at[x.sign])), kinds = [...new Set(s.places.filter(q => !q.must).map(q => q.kind))];
  const bare8 = s.places.filter(q => !q.must && !on(q.d).length).length, some8 = kinds.filter(k => s.places.some(q => !q.must && q.kind === k && on(q.d).length)), rows8 = free ? kinds : some8;
  const row = l => { const here = [].concat(...l.map(q => on(q.d))), empty = l.find(q => !on(q.d).length), full = l.find(q => on(q.d).length), q = (free ? empty || full : full || empty);
    return btn('post:' + q.d, '<span class="at' + (here.length ? '' : ' no') + '">' + (here.map(k => k + (s.locks[k] !== undefined ? ', LOCKED' : '')).join(' + ') || (q.must ? 'nobody' : '')) + '</span><b>' + name(q) + '</b>' + (l.length > 1 ? ' x' + l.length : '') + (q.must && !s.goals ? ' <span class="hard">they come here</span>' : '') + (q.must ? '<small>' + say(q) + '</small>' : '')).replace('<button ', '<button data-tip="' + (name(q) + ': ' + say(q)).replace(/"/g, '&quot;') + '" '); };
  return '<h2>' + (s.goals ? 'They come for these ' + must.length + ', in this order' : 'Posts') + '</h2>' + must.map(q => row([q])).join('') + (s.goals && kinds.length ? '<h2>Not under attack</h2>' : '') + (kinds.length ? '<div class="kinds8">' + rows8.map(k => row(s.places.filter(q => !q.must && q.kind === k))).join('') + '</div>' + (bare8 ? '<div class="note" style="margin:3px 0">' + bare8 + (bare8 > 1 ? ' sites' : ' site') + ' with nobody' + (free ? '' : ': click a person to post them elsewhere') + '.</div>' : '') + '</div><div class="note" id="tip" style="min-height:38px">Point at a site: what it does with somebody there. Any one of a kind does the same.</div><div class="tight">' : '');
}
const PERSON = ['#ff8fd0', '#6fd0ff', '#c8e64a', '#b592ff', '#ff9d5c', '#9fb0ff'], colorOf = sign => PERSON[Math.max(0, camp.crew.findIndex(q => q.sign === sign)) % PERSON.length], all8 = () => camp.phase === 'raid' && s ? S.linesNow(s) : [];
const giftsOf8 = k => s && s.gifts ? s.gifts.filter(g => g.what === k || g.what === 'ANY' && S.kindsOf(s.crew).includes(k)).length : 0, near8 = g => S.GROW.LINES_OF[g.id].name + ' of ' + g.who;
const giftSay = k => { const l = s.gifts.filter(g => g.what === k || g.what === 'ANY' && S.kindsOf(s.crew).includes(k)); return l.length ? '<small style="color:#9df0a8">+' + l.length + ' only on their ground: ' + giftNames8(l) + '</small>' : ''; };
/** Whose lines give these pieces, each once, with how many when it gives several. */
const giftNames8 = l => [...new Set(l.map(near8))].map(n => { const k = l.filter(g => near8(g) === n).length; return n + (k > 1 && l.length > k ? ' (' + k + ')' : ''); }).join(', ');
/** Roadblocks in hand: those for any street and those bound to somebody's ground apart; with LAST MINUTE how many may go up while you plan. */
const wallsHead8 = () => { const w = S.wallsNow(s); return w.free + ' for any street'; }, wallsSay8 = () => { const w = S.wallsNow(s); return (w.bound.length ? '<div class="kit">Besides these: ' + w.bound.map(q => count(q.n, 'roadblock') + ' only for ' + q.of).join(', ') + '.</div>' : '') + (w.may === null ? '' : '<div class="kit"><b>LAST MINUTE:</b> ' + (w.may ? w.may + ' of all these may still go up while you plan' : 'no more go up while you plan') + '. The rest while they walk.</div>'); };
/** Names of raid lines; what each does is said when it is pointed at. */
const lineNames = l => l.map(q => '<u class="ln" title="' + q.say.replace(/"/g, '&quot;') + '"' + (q.on ? '' : ' style="opacity:.45"') + '>' + q.name + '</u>').join(', ');
/** On somebody's card while posts are chosen and later: what they bring here, and whether the way they come passes it. */
const linesOf8 = sign => { const l = all8().filter(q => q.who === sign), area = l.filter(q => !q.cell), d = area.length ? area[0].d : undefined; return l.length ? '<br><b style="color:' + colorOf(sign) + '">In this raid:</b> ' + lineNames(l) + (!area.length || s.phase === 'done' ? '' : d === undefined ? '<br><span class="note">Works only where they are posted.</span>' : S.wayIn(s, d) ? '' : '<br><b class="hard">Their way does not pass here now: ' + (area.length === l.length ? 'none of it' : 'only ' + l.filter(q => q.cell).map(q => q.name).join(' and ')) + (l.filter(q => q.cell).length > 1 ? ' work.</b>' : ' works.</b>')) : ''; };
/** What raid lines have done since the last step, each once at a place: the page writes it there, in the color of whose line it is. */
const works8 = () => { const o = {}; if (s.phase === 'run') s.works.filter(q => q.step === s.steps).forEach(q => { o[q.id + ':' + (q.n !== undefined ? 'n' + q.n : 'e' + q.e)] = q; }); return Object.values(o).slice(-4).map(q => ({ n: q.n, e: q.e, color: colorOf(q.who), t: (S.GROW.LINES_OF[q.id] || S.GROW.SMALL[q.id]).name + (q.say ? ': ' + q.say : '') })); };
const linesNow8 = () => { const l = all8(), who8 = [...new Set(l.map(q => q.who))]; return !l.length ? '' : '<h2>Raid lines</h2>' + who8.map(k => '<div class="kit"><b style="color:' + colorOf(k) + '">' + k + '</b> ' + lineNames(l.filter(q => q.who === k)) + '</div>').join('') + (s.phase === 'run' && s.gifts.some(g => g.what === 'WALL') ? '<div class="kit">In hand: ' + count(s.gifts.filter(g => g.what === 'WALL').length, 'roadblock') + ' only for the ground of ' + [...new Set(s.gifts.filter(g => g.what === 'WALL').map(g => g.who))].join(', ') + '.</div>' : ''); };
/** Who has lines that work on some ground, and where: {sign: district}. */
const grounds = () => { const o = {}; all8().filter(q => !q.cell && q.d !== undefined).forEach(q => { o[q.who] = q.d; }); return o; };
/** The raid map: the streets where somebody's lines work, in their color; dashed over each other where two overlap. */
function lineTint(c) { if (s.phase === 'done') return; const m = S.mapOf(s), o = grounds(), l = Object.keys(o); l.forEach((k, i) => { const a = S.areaOf(s, o[k]); c.globalAlpha = walking() ? 0.22 : 0.34; m.edges.forEach(e => { if (e.kind === 'works' || e.kind === 'dead' || !a[e.a] || !a[e.b]) return; line(c, course(e.i).map(px), 13, colorOf(k), l.length > 1 ? [14, 14 * (l.length - 1)] : undefined); if (l.length > 1) line(c, course(e.i, e.b).map(px), 5, colorOf(k)); }); c.globalAlpha = 1; }); }
/** The city while you choose the posts: the ground of whoever stands there. */
function cityTint(c) { const w = world(), o = grounds(); Object.keys(o).forEach(k => { w.districts[o[k]].lots.forEach(i => { poly(c, S.LOTS[i].pts.map(px)); c.globalAlpha = 0.33; c.fillStyle = colorOf(k); c.fill(); c.globalAlpha = 1; }); }); }
/** The best place for a box of size w x h: near one of mine, on none of the rectangles hard, off the points soft when it can be; null when every place lies on something hard. */
function boxPlace8(w, h, mine, hard, soft, W, H) {
  let b = null; for (let y = 30; y < H - h - 70; y += 14) for (let x = 6; x < W - w - 6; x += 18) { if (hard.some(q => x < q[0] + q[2] + 5 && x + w + 5 > q[0] && y < q[1] + q[3] + 5 && y + h + 5 > q[1])) continue; const cx = x + w / 2, cy = y + h / 2, v = Math.min(...mine.map(p => Math.hypot(p[0] - cx, p[1] - cy))) + 60 * soft.filter(p => p[0] > x - 14 && p[0] < x + w + 14 && p[1] > y - 14 && p[1] < y + h + 14).length; if (!b || v < b.v) b = { v, x, y }; }
  return b;
}
/** On the raid map, beside each ground: who, and the names of their lines. They lie over the map as words of their own, so that pointing at one says what it does. */
const rings8 = () => { const k = S.KINDS.includes(held) ? held : s.phase === 'plan' && !held && tool && s.stock.traps ? tool : null; if (!k) return []; const u = S.front(s), n = u ? Math.max(u.n, 0) : S.mapOf(s).exit, q = S.mapOf(s).nodes[n], P = S.partners(s, k, [q.x, q.y], 3); return P.traps.map(at).concat(P.streets.map(mid)).map(p => round(p, 27)); };
function chips() {
  let box = $('lines8'); if (!box) { box = document.createElement('div'); box.id = 'lines8'; $('mapbox').appendChild(box); } box.innerHTML = ''; if (camp.phase !== 'raid' || onMap() || rush || !['plan', 'run'].includes(s.phase)) return; fit(); const m = S.mapOf(s), o = grounds(), I = info(), soft = m.nodes.filter(n => I.free.near.has(n.i)).map(n => at(n.i)), hard = I.labels.map(q => q.box).concat(waiting(I).map(q => [q.x - 2, q.y - 2, q.w + 4, 48]), spotsOf(I.places).map(p => round(px(p), 24)), s.traps.map(t => round(at(t.n), 17)), [m.exit, m.entry].concat((s.goals || []).map(q => q.n)).map(n => round(at(n), 17)), posts8().map(q => round(q.p, 13)), m.gates.map(e => round(gateAt(e), 10)), s.blocks.concat(s.shut).map(e => round(mid(e), 12)), I.feats.map(q => round(mid(q.f.edges[0]), 12)), rings8());
  Object.keys(o).forEach(k => { const l = all8().filter(q => q.who === k && !q.cell), a = S.areaOf(s, o[k]), mine = m.nodes.filter(n => a[n.i]).map(n => at(n.i)).filter(p => onScreen(p)); if (!mine.length) return; const w = Math.min(250, Math.max(90, l.reduce((v, q) => v + q.name.length * 7 + 12, 0))), h = 20 + 16 * Math.ceil(l.reduce((v, q) => v + q.name.length * 7 + 12, 0) / w), w1 = k.length * 9 + 14, full = boxPlace8(w, h, mine, hard, soft, view.W, view.H), b = full || boxPlace8(w1, 20, mine, hard, soft, view.W, view.H); if (!b) return; const W8 = full ? w : w1;
    hard.push([b.x, b.y, W8, full ? h : 20]); const e = document.createElement('div'); e.className = 'chip8'; e.style.cssText = 'left:' + b.x + 'px;top:' + b.y + 'px;width:' + W8 + 'px;border-color:' + colorOf(k); e.innerHTML = full ? '<b style="color:' + colorOf(k) + '">' + k + '</b> ' + lineNames(l) : '<b class="ln" title="' + l.map(q => q.name + ': ' + q.say).join(' ').replace(/"/g, '&quot;') + '" style="color:' + colorOf(k) + '">' + k + '</b>'; box.appendChild(e); });
}`;
/** What the page of the raids does differently here: the joined page starts it, starts over for it, and says how many would be left for the last netrun. */
const RAID_EDITS = [
  ["camp = S.newCampaign(seed, jump || false);", "camp = env.camp();"],
  ["if (k === 'over') { begin(camp.seed + 1); return; }", "if (k === 'over') return;"],
  ["const crew = '<div class=\"note\">Crew: '", "const crew = env.leftSay(s) + '<div class=\"note\">Crew: '"],
  ["{ const q = window.location && window.location.search ? new URLSearchParams(window.location.search) : null; begin(q && parseInt(q.get('seed'), 10) || 1, q && q.get('last') ? 'last' : q && q.get('raid') === '3'); }", ""],
  ["(i ? 'THEN HERE' : 'RAID ' + (camp.raid + 1) + ' COMES HERE') : 'RAID ' + (camp.raid + 1) +", "(i ? 'THEN HERE' : env.raidName() + ' COMES HERE') : env.raidName() +"],
  // J2.1: no netruns while you keep a play, so their way is that of the next raid as things stand; what an upgrade is paid for; raids are counted, not four
  ["ways = camp.phase === 'map' || camp.phase === 'work' ? camp.runs.map((q, i) => S.preview(camp, i)) : [];", "ways = camp.phase === 'work' && camp.base ? [S.wayOf(S.raidOf(camp))] : [];"],
  ["afters.set(k, S.preview(camp, i, q));", "afters.set(k, S.wayOf(S.raidOf(Object.assign({}, camp, { lasting: camp.lasting.concat(S.whole(camp, q)) }))));"],
  ["h = camp.results.length ? toll(camp.results[camp.results.length - 1]) : ''; if (chosen) return h + swap('drop:'); return (camp.results.length || camp.raid ? h :", "h = env.netPaid() ? '<div class=\"note\">The netrun paid an upgrade.</div>' : camp.results.length ? toll(camp.results[camp.results.length - 1]) : ''; if (chosen) return h + swap('drop:'); return (camp.results.length || env.netPaid() ? h :"],
  ["return !camp.results.length && !camp.raid ? 'Pick your first upgrade.' : 'The raid paid. Pick 1 of '", "return env.first() ? 'Pick your first upgrade.' : (env.netPaid() ? 'The netrun paid. Pick 1 of ' : 'The raid paid. Pick 1 of ')"],
  ["const toll = r => '<div class=\"note\">Heat ' + L.HEAT[r.raid] + ': ' +", "const toll = r => '<div class=\"note\">' + (r.cell && r.cell.length ? r.cell.join(' ') + '<br>' : '') + 'Raid at Heat ' + (r.heat || L.HEAT[r.raid]) + ': ' +"],
  ["d === w.home ? 'YOUR HQ: THE LAST RAID COMES HERE' : d === camp.next ? 'RAID ' + (camp.raid + 1) + ' COMES HERE'", "d === camp.next ? env.raidName() + ' COMES HERE' : d === w.home ? 'YOUR HQ'"],
  ["Red streets: the last raid comes to your HQ, whatever you hold.", "Red streets: the raid at Heat 100 comes to your HQ, whatever you hold."],
  ["more = camp.raid + 1 < L.RAIDS && camp.hq > q.cost;", "more = camp.hq > q.cost;"],
  ["The site is lost, with all that stands there' + (camp.raid + 1 < L.RAIDS ?", "The site is lost, with all that stands there' + (S.siteKind(camp, camp.next) ?"],
  // J2.6: whoever is locked at a site stands there, for the whole raid
  ["btn('who:' + q.sign, at_(q) + '<b>'", "btn('who:' + q.sign, at_(q) + (s.locks[q.sign] !== undefined ? '<b style=\"color:#ffcf7a\">LOCKED</b> ' : '') + '<b>'"],
  ["btn('start', 'START', 'go') + '</div>' + (S.canPost(s)", "btn('start', 'START', 'go') + '</div>' + (s.round ? '' : locks8()) + (S.canPost(s)"],
  ["function toPost(d) {", "/** Who is locked where in this raid, in a line, or ''. */\nconst locks8 = () => { const l = s.crew.filter(q => s.locks[q.sign] !== undefined); return l.length ? '<div class=\"kit\"><b style=\"color:#ffcf7a\">Locked until this raid is over:</b> ' + l.map(q => q.sign + ' at the ' + S.siteName(camp.seed, s.locks[q.sign])).join(', ') + '.' + (!s.who && !s.goals ? ' <b class=\"hard\">Nobody holds the site they come for.</b>' : '') + '</div>' : ''; };\nfunction toPost(d) {"],
  ["(q.up ? 'ON TO YOUR UPGRADES' : 'ON TO YOUR STREETS')", "'GO ON'"], ["btn('posts', camp.raid ? 'Change posts' :", "btn('posts', !s.who || camp.crew.length ? 'Change posts' :"],
  // J2.7: a raid line that does something says so where it happens, as combos do
  ["S.COMBO[b.kind].name, b.n !== undefined ? at(b.n) : mid(b.e), GOLD, 27));", "S.COMBO[b.kind].name, b.n !== undefined ? at(b.n) : mid(b.e), GOLD, 27)); works8().forEach(q => put('works', q.t, q.n !== undefined ? at(q.n) : mid(q.e), q.color, 25));"],
  // the HQ, a sticker and the street have screens of their own
  ["function onward() { s = camp.s || s;", "function onward() { if (!env.here()) return; s = camp.s || s;"],
  // J2.5: they may start at the corp HQ, which has a number below 0; twelve sites fit
  ["if (from >= 0) full.push(round(", "if (w.districts[from]) full.push(round("], ["if (from >= 0) { const taken", "if (w.districts[from]) { const taken"],
  [`+ '<h2>' + (s.goals ? 'They come for these ' + must + ', in this order' : 'Posts') + '</h2>' + s.places.map((q, i) => (i === must && s.goals ? '<h2>Not under attack</h2>' : '') + btn('post:' + q.d, (l => '<span class="at' + (l.length ? '' : ' no') + '">' + (l.join(' + ') || 'nobody') + '</span>')(there(q)) + '<b>' + place(q) + '</b>' + (q.must && !s.goals ? ' <span class="hard">they come here</span>' : '') + '<small>' + (q.kind ? S.SITE[q.kind].say(1) : 'When it falls the raid is over.') + '</small>')).join('')`, "+ postList8()"],
  // J2.5: every site has a name of its own; what a named combo is, on pointing; how fast they walk
  ["const kindOf = i => i === world().home ? 'HQ' : S.SITE[world().districts[i].kind].name;", "const kindOf = i => S.siteName(camp.seed, i);\n/** The named combos in a text explain themselves when they are pointed at. */\nconst named8 = t => t.replace(new RegExp('\\\\b(' + S.COMBOS.map(k => S.COMBO[k].name).join('|') + ')\\\\b', 'g'), n => { const k = S.COMBOS.find(q => S.COMBO[q].name === n); return '<u class=\"ln\" title=\"' + (n + ': ' + S.COMBO[k].two + '. ' + (S.TWELVE[k] ? S.TWELVE[k] + ' ' : '') + S.comboLine(k, S.rankIn(camp.power, S.COMBO[k].fam))).replace(/\"/g, '&quot;') + '\">' + n + '</u>'; });"],
  ["site = d => S.SITE[d.kind].name;", "site = d => d.i < 0 ? S.SITE[d.kind].name : kindOf(d.i);"],
  ["(d ? S.SITE[d.kind].name : 'HQ') + '.')", "(d ? kindOf(d.d) : 'HQ') + '.')"],
  ["const place = q => q.kind ? S.SITE[q.kind].name : 'YOUR HQ', at_ =", "const place = q => q.kind ? kindOf(q.d) : 'YOUR HQ', at_ ="],
  ["ups().map(q => btn(to + q, '<b>' + mine(q) + '</b><small>' + S.POWER[q].say(", "ups().map(q => btn(to + q, '<b>' + mine(q) + '</b><small>' + named8(S.POWER[q].say("], ["S.rankIn(camp.power, q)) + '</small>')).join('') + (to === 'swap:'", "S.rankIn(camp.power, q))) + '</small>')).join('') + (to === 'swap:'"],
  ["'</b> ' + S.POWER[k].say(S.rankIn(l, k)) + '</div>').join('') : ''", "'</b> ' + named8(S.POWER[k].say(S.rankIn(l, k))) + '</div>').join('') : ''"],
  ["'</small><small>' + S.cardOf(k, S.nextRank(camp, k)) + (t =>", "'</small><small>' + named8(S.cardOf(k, S.nextRank(camp, k))) + (t =>"],
  ["return '<h2>In the column: ' + here.length + '</h2><div class=\"col\">'", "return '<h2>In the column: ' + here.length + '</h2><div class=\"note\">Everybody walks 1 block a step, a BIKE ' + S.speed('BIKE') + '.</div><div class=\"col\">'"],
  ["'Where it happened it cannot stay; gold ring: a place on their way. '", "'Where it happened is not yours or not free. Gold ring: ' + (onWay8(q) ? 'a place on their way. ' : 'a place that takes it. ')"],
  // J2.5: whoever stayed: the bar says what the result is, not what it would have been; 5% at a whole HQ; the book counts the campaign and this raid
  ["(extra(S.fate(s, 0)) || 'no loss')", "(extra(Object.assign(S.fate(s, 0), w === 'done' && s.result.stayed ? { up: 0, back: 0, leaves: 1, gone: true } : {})) || 'no loss')"],
  ["comesTo(q.stay) + '</small><small>", "comesTo(q.stay) + (s.goals ? '' : ' No upgrade, no health back, 1 play kept.') + '</small><small>"],
  ["f.back ? '+' + f.back + '%' : '', f.leaves > 1 ?", "f.back ? '+' + f.back + '%' + (camp.hq >= L.HQ ? ' (none: HQ full)' : '') : '', f.leaves > 1 ?"],
  ["(f.back ? ', +' + f.back + '%' : '')", "(f.back ? ', +' + f.back + '%' + (camp.hq >= L.HQ ? ' (none: your HQ is full)' : '') : '')"],
  ["'<b>COMBOS</b> ' + book.seen.size + ' of ' + S.NAMED.length;", "'<b>COMBOS</b> ' + (made8 => 'this campaign ' + made8(camp && camp.combos, camp && camp.phase === 'raid' && s && s.combo) + ' of ' + S.NAMED.length + (camp && camp.phase === 'raid' ? ', this raid ' + made8(s && s.combo) : ''))((...l) => new Set([].concat(...l.map(x => x || [])).map(q => q.kind).filter(S.isNamed)).size);"],
  ["'as long as before.'", "'as long as before. ' + goodFor8(q)"],
  ["const effects = new Map(),", "/** Whether a work would stand on the way they take after some netrun on offer; and what it is good for where it makes that way no longer. */\nconst onWay8 = q => { const l = [].concat(S.whole(camp, q)), W = camp.runs.length ? camp.runs.map((_, i) => S.preview(camp, i)) : [S.wayOf(S.raidOf(camp))]; return W.some(p => l.some(x => x.n !== undefined && p.way.includes(x.n) || x.e !== undefined && p.streets.includes(x.e) || (x.all || []).some(y => Array.isArray(y) ? p.streets.includes(y[0]) : (x.kind === 'GRID' ? p.way : p.streets).includes(y)))); }, goodFor8 = q => !onWay8(q) ? 'They do not come through here: it helps only against a way around.' : q.kind === 'GRID' ? 'They take it all the same, and are slower on it.' : 'Another way is as short: it helps once you shut that one too.';\nconst effects = new Map(),"],
  // J2.8: what cannot go up any more is gray and says why; how many roadblocks for what; one card a raid; the overpass has a name of its own
  ["return !b && !t && !s.yard && !s.rewire ? '' : '<h2>To place</h2>", "const no8 = (kind, name) => btn('hold:none', name, '', true).replace('<button ', '<button title=\"' + S.noHand(s, kind) + '\" '), any8 = S.blocksLeft(s) > 0, traps8 = S.KINDS.filter(k => s.kit[k] > 0 || giftsOf8(k) > 0); return !b && !t && !s.yard && !s.rewire && !any8 && !traps8.length ? '' : '<h2>To place</h2>"],
  ["(s.market ? ' free, MARKET' : '')) : '')", "(s.market ? ' free, MARKET' : '')) : any8 ? no8('block', '<b>ROADBLOCK</b>') : '')"],
  ["(t ? S.KINDS.filter(k => s.kit[k] > 0).map(k => B8(k, dot(k) + '<b>' + trapName(k) + '</b>')).join('') : '')", "traps8.map(k => t ? B8(k, dot(k) + '<b>' + trapName(k) + '</b>') : no8('trap', dot(k) + '<b>' + trapName(k) + '</b>')).join('')"],
  ["'<h2>Burn a card for good?</h2><div class=\"held\">'", "'<h2>Burn a card for good?</h2><div class=\"note\">' + S.cardsSay(s) + '</div><div class=\"held\">'"],
  ["'<h2>Roadblocks this round: ' + S.blocksLeft(s) + (s.bricks.some(n => n) ? ' (' + s.bricks.map((n, i) => n ? n + ' only round the ' + S.placeName(s, S.now8(s, i)) : '').filter(x => x).join(', ') + ')' : '') + '</h2>", "'<h2>Roadblocks this round: ' + wallsHead8() + '</h2>' + wallsSay8() + '"],
  ["'BRIDGE' : 'CONTAINER'))]); if", "'BRIDGE' : S.DROP))]); if"], ["'BRIDGE' : 'CONTAINER'));", "'BRIDGE' : S.DROP));"], ["(left > 1 ? left + ' CONTAINERS' : 'CONTAINER')", "(left > 1 ? left + ' ' + S.DROP + 'S' : S.DROP)"],
  ["S.notSay(s, mineT.kind), false", "[S.lastsSay(s, o.corner), S.notSay(s, mineT.kind)].filter(x => x).join(' '), false"],
  // J2.8: a trap that nobody listens to now says so in words
  ["  I.feats.forEach(q => { const e = q.f.edges[0], bridge =", "  [...new Set(s.traps.map(t => t.n))].forEach(n => { if (muteOf(I, n)) put('mute', 'THEY DO NOT LISTEN: COMMANDER', at(n), '#ffb1a8', 19, C8(n)); });\n  I.feats.forEach(q => { const e = q.f.edges[0], bridge ="],
  // raid lines: each person's ground tinted in a color of their own, their name and lines on it, their pieces in the hand
  ["const PANEL = {", LINES_UI + "\nconst PANEL = {"],
  ["if (all && s.goals && inHand8()) streetsOf(c);", "lineTint(c); if (all && s.goals && inHand8()) streetsOf(c);"],
  ["  const crewed = mode() === 'crew', who8 =", "  if (mode() === 'crew') cityTint(c); const crewed = mode() === 'crew', who8 ="],
  ["function refresh() { meet(); paintBook(); facts = null; bubble = onMap() ? null : bubble; words(); $('panel').innerHTML = PANEL[mode()](); frame(); }", "function refresh() { meet(); paintBook(); facts = null; bubble = onMap() ? null : bubble; words(); $('panel').innerHTML = PANEL[mode()](); frame(); chips(); }"],
  ["usable = k => s.kit[k] > 0 ||", "usable = k => s.kit[k] > 0 || giftsOf8(k) > 0 ||"],
  ["plan && (s.stock.traps > 0 || s.radio > 0) || piece", "plan && (s.stock.traps > 0 || s.radio > 0 || giftsOf8(tool) > 0) || piece"],
  ["'</b> x' + s.kit[k] + marks(k) +", "'</b> x' + s.kit[k] + (giftsOf8(k) ? ' +' + giftsOf8(k) : '') + marks(k) +"],
  ["(s.kit[k] && s.bag.some(q => q.kind === k) ? '<small>' + bagSay(k) + '</small>' : '')", "(s.kit[k] && s.bag.some(q => q.kind === k) ? '<small>' + bagSay(k) + '</small>' : '') + giftSay(k)"],
  ["+ column() + kitShort(),\n  rush:", "+ linesNow8() + column() + kitShort(),\n  rush:"],
  ["'</div>')(S.movesLeft(s)) : '')\n    + reserve()", "'</div>')(S.movesLeft(s)) : '')\n    + reserve() + linesNow8()"],
  ["S.CLASS[q.kind].hold() : '') + '</small>', who === q.sign ? 'on' : '')", "S.CLASS[q.kind].hold() : '') + (s.crew.length < 5 || who === q.sign ? linesOf8(q.sign) : '') + '</small>', who === q.sign ? 'on' : '')"],
  ["window.addEventListener('resize', () => frame());", "window.addEventListener('resize', () => { if (!camp) return; frame(); if (s) chips(); });"]
];
const pack = t => zlib.gzipSync(t, { level: 9 }), GZ = 'goldens.gz';
const FILES = { 'fw.js': fw, 'fight_ui.js': fightUi, 'streetgen.js': streetgen, 'raid.js': raid, 'raid_api.js': raidApi, 'raid_ui.js': raidUi, [GZ]: goldens };
/** Whether a made file holds what it would hold now; the packed one is compared unpacked. */
function fresh(f) { const at = path.join(HERE, f); if (!fs.existsSync(at)) return false; return (f === GZ ? zlib.gunzipSync(fs.readFileSync(at)).toString() : read(at)) === FILES[f](); }
module.exports = { SOURCE, read, swap, cut, scoped, engine, unhooked, FILES, fresh, HERE, RAID, WEB, goldens: () => JSON.parse(zlib.gunzipSync(fs.readFileSync(path.join(HERE, GZ)))) };
function main() {
  const check = process.argv.includes('--check'); let bad = 0;
  Object.keys(FILES).forEach(f => { if (check) { const same = fresh(f); if (!same) bad++; console.log((same ? 'up to date  ' : 'OLD         ') + f); return; } const now = f === GZ ? pack(FILES[f]()) : FILES[f](); fs.writeFileSync(path.join(HERE, f), now); console.log(f + ' ' + Math.round(now.length / 1024) + ' KB'); });
  process.exitCode = bad ? 1 : 0;
}
if (require.main === module) main();
